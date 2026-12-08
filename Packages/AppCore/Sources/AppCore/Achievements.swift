import Foundation

// Achievements reward doing the basics regularly: checking in, the FIFA 11+ warm-up, sleep, light
// recovery and turning up every week (docs/research/ACHIEVEMENTS.md). None of them rewards more
// load (no "hardest week" badge, no level for hard days), personal bests only count when they
// clearly beat an established best and are never a target, and days the player marked ill or
// logged pain never break a streak. Three parts: badges (below), endless levels
// (AchievementLadders.swift) and monthly challenges (MonthlyChallenges.swift).

public enum AchievementCategory: String, CaseIterable, Sendable {
    case streak, milestone, community, personalBest
}

public enum AchievementUnit: String, CaseIterable, Sendable {
    case days, weeks, nights, sessions, kilometres, mornings, matches, pitches, seasons, tests, friends, challenges
}

public enum AchievementKind: String, CaseIterable, Sendable {
    // Streaks
    case checkIn7, checkIn30, warmUp4, activeWeeks4, activeWeeks12, sleep7
    // Milestones
    case firstMatch, firstCheckIn, firstWarmUp, firstPitch, firstHRV, wholePitch, fullMonth
    // Community, only while the player shares
    case communityJoined, firstFriend, competitionComparison
    // Personal bests
    case topSpeed, longestSprint

    public var category: AchievementCategory {
        switch self {
        case .checkIn7, .checkIn30, .warmUp4, .activeWeeks4, .activeWeeks12, .sleep7: .streak
        case .firstMatch, .firstCheckIn, .firstWarmUp, .firstPitch, .firstHRV, .wholePitch, .fullMonth: .milestone
        case .communityJoined, .firstFriend, .competitionComparison: .community
        case .topSpeed, .longestSprint: .personalBest
        }
    }

    /// What `Achievement.progress` counts up to; for personal bests the sessions needed before a best counts.
    public var target: Int {
        switch self {
        case .checkIn7, .sleep7: 7
        case .checkIn30: 30
        case .warmUp4, .activeWeeks4: 4
        case .activeWeeks12: 12
        case .firstMatch, .firstCheckIn, .firstWarmUp, .firstPitch, .firstHRV, .wholePitch, .fullMonth,
             .communityJoined, .firstFriend, .competitionComparison: 1
        case .topSpeed, .longestSprint: Achievements.personalBestHistory
        }
    }

    public var unit: AchievementUnit {
        switch self {
        case .checkIn7, .checkIn30: .days
        case .warmUp4, .activeWeeks4, .activeWeeks12: .weeks
        case .sleep7: .nights
        default: .sessions
        }
    }

    /// Badges a version before levels and challenges did not have: their first unlock is not celebrated.
    var isNewWithLevels: Bool {
        [.firstCheckIn, .firstWarmUp, .wholePitch, .fullMonth].contains(self) || category == .community
    }
}

public struct Achievement: Sendable, Equatable, Identifiable {
    public var kind: AchievementKind
    /// When it was earned; for a personal best, the session of the latest record. `nil` while locked.
    public var earnedOn: Date?
    /// Towards `kind.target`, capped at it: the streak still going, the count so far.
    public var progress: Int
    /// Streaks: the run still going (today or yesterday may be the last day); 0 when it broke.
    public var currentStreak: Int
    /// Personal bests: the best so far, m/s for top speed and meters for the longest sprint.
    public var best: Double?

    public var id: String { kind.rawValue }
    public var isEarned: Bool { earnedOn != nil }

    public func title(_ strings: MotivationStrings = L10n.motivation) -> String { strings.title(kind) }
    public func rule(_ strings: MotivationStrings = L10n.motivation) -> String { strings.rule(kind) }

    /// The line under the title: progress while locked, the running streak or the best when earned.
    public func status(_ strings: MotivationStrings = L10n.motivation, language: AppLanguage = .current) -> String? {
        if kind.category == .personalBest {
            if let best, progress >= kind.target {
                let value = kind == .topSpeed ? Format.speedKmh(best, language: language)
                    : Format.number(best, digits: 0, language: language) + " m"
                return isEarned ? value : strings.bestSoFar(value)
            }
            return isEarned ? nil : strings.progress(progress, kind.target, .sessions)
        }
        if isEarned {
            return kind.category == .streak && currentStreak > 0 ? strings.streakNow(currentStreak, kind.unit) : nil
        }
        return kind.target > 1 ? strings.progress(progress, kind.target, kind.unit) : nil
    }
}

/// The community facts the badges read; `nil` while the community is off or the player shares nothing,
/// so no badge ever nudges anyone into sharing.
public struct CommunityProgress: Sendable, Equatable {
    /// When the player agreed to share.
    public var joinedOn: Date
    /// When the player joined their competition's comparison; `nil` when they don't appear in it.
    public var competitionSince: Date?
    /// One date per friend (an accepted follow either way), any order.
    public var friendsSince: [Date]

    public init(joinedOn: Date, competitionSince: Date? = nil, friendsSince: [Date] = []) {
        self.joinedOn = joinedOn
        self.competitionSince = competitionSince
        self.friendsSince = friendsSince
    }
}

public struct AchievementInput: Sendable {
    public var today: Date
    public var sessions: [SessionSummary]
    public var wellness: [WellnessEntry]
    public var sleep: [SleepNight]
    public var morningHRV: [DailyValue]
    public var warmUps: [Date]
    /// A pitch outline is saved (found on the map, marked on the watch or placed by hand).
    public var hasPitch: Bool
    /// Dates saved by the previous evaluation (`AppSettings.achievementDates`); `nil` before the first.
    public var saved: [String: Date]?
    /// Extras the player logged (mobility, runs, library and guided workouts).
    public var activities: [ActivityLogEntry]
    /// Camera jump and sprint tests.
    public var videoTests: [Date]
    /// Kick-offs from the fixture list, for sizing the month's match challenges.
    public var fixtures: [Date]
    /// The pain log: days it leaves at recovery pause the streaks and challenges. Only read here.
    public var pain: [PainEntry]
    /// A running season-break plan pauses the streaks too; the ledger keeps the days of an earlier one (O2).
    public var plan: TrainingPlan?
    /// Goalkeepers don't get the whole-pitch badge.
    public var position: PlayingPosition?
    /// The player asked for extra-activity suggestions (offers the mobility challenge).
    public var extrasOn: Bool
    public var community: CommunityProgress?
    /// `AppSettings.achievementLedger`; `nil` before the first evaluation with levels and challenges.
    public var ledger: AchievementLedger?

    public init(today: Date, sessions: [SessionSummary] = [], wellness: [WellnessEntry] = [], sleep: [SleepNight] = [],
                morningHRV: [DailyValue] = [], warmUps: [Date] = [], hasPitch: Bool = false, saved: [String: Date]? = nil,
                activities: [ActivityLogEntry] = [], videoTests: [Date] = [], fixtures: [Date] = [], pain: [PainEntry] = [],
                plan: TrainingPlan? = nil, position: PlayingPosition? = nil, extrasOn: Bool = false,
                community: CommunityProgress? = nil, ledger: AchievementLedger? = nil) {
        self.today = today
        self.sessions = sessions
        self.wellness = wellness
        self.sleep = sleep
        self.morningHRV = morningHRV
        self.warmUps = warmUps
        self.hasPitch = hasPitch
        self.saved = saved
        self.activities = activities
        self.videoTests = videoTests
        self.fixtures = fixtures
        self.pain = pain
        self.plan = plan
        self.position = position
        self.extrasOn = extrasOn
        self.community = community
        self.ledger = ledger
    }
}

/// Something to celebrate with the toast on Today.
public enum Celebration: Sendable, Equatable, Identifiable {
    case badge(Achievement)
    case level(LevelUnlock)
    case challenge(ChallengeStatus)

    public var id: String {
        switch self {
        case .badge(let a): "badge-\(a.kind.rawValue)-\(Int(a.earnedOn?.timeIntervalSince1970 ?? 0))"
        case .level(let l): "level-\(l.kind.rawValue)-\(l.level)"
        case .challenge(let c): "challenge-\(c.id)"
        }
    }

    public var date: Date {
        switch self {
        case .badge(let a): a.earnedOn ?? .distantPast
        case .level(let l): l.date
        case .challenge(let c): c.completedOn ?? .distantPast
        }
    }

    public func heading(_ strings: MotivationStrings = L10n.motivation) -> String {
        switch self {
        case .badge(let a): a.kind.category == .personalBest ? strings.newBest : strings.unlocked
        case .level: strings.newLevel
        case .challenge: strings.challengeComplete
        }
    }

    public func title(_ strings: MotivationStrings = L10n.motivation) -> String {
        switch self {
        case .badge(let a): a.title(strings)
        case .level(let l): "\(strings.ladderTitle(l.kind)) · \(strings.tier(l.level))"
        case .challenge(let c): c.title(strings)
        }
    }
}

public struct AchievementReport: Sendable, Equatable {
    /// The badges shown, in `AchievementKind` order: community ones only while sharing, no whole-pitch badge for goalkeepers.
    public var achievements: [Achievement]
    /// The levels shown, in `LadderKind` order.
    public var ladders: [LadderProgress]
    public var challenges: ChallengeMonthReport
    /// Past months, newest first.
    public var challengeHistory: [ChallengeMonthReport]
    /// What to save back: earlier unlocks stay even when their data has been trimmed since.
    public var saved: [String: Date]
    /// What to save back as `AppSettings.achievementLedger`.
    public var ledger: AchievementLedger
    /// Badges earned since the previous evaluation and recent enough to celebrate. Empty on the first
    /// evaluation and for old data arriving late (a restored backup, a late watch transfer).
    public var fresh: [Achievement]
    public var freshLevels: [LevelUnlock]
    public var freshChallenges: [ChallengeStatus]

    /// Everything fresh, oldest first: the toast shows the last.
    public var celebrations: [Celebration] {
        (fresh.map(Celebration.badge) + freshLevels.map(Celebration.level) + freshChallenges.map(Celebration.challenge))
            .sorted { $0.date < $1.date }
    }

    /// Badges earned plus levels reached.
    public var earned: Int {
        achievements.filter(\.isEarned).count + ladders.reduce(0) { $0 + $1.level }
    }

    public func achievement(_ kind: AchievementKind) -> Achievement? {
        achievements.first { $0.kind == kind }
    }

    public func ladder(_ kind: LadderKind) -> LadderProgress? {
        ladders.first { $0.kind == kind }
    }
}

/// The input as day numbers, shared by badges, levels and challenges.
struct AchievementData {
    let calendar: Calendar
    let today: Int
    /// Sorted by start.
    let sessions: [(day: Int, summary: SessionSummary)]
    /// Stamp day → the earliest entry's date.
    let checkInDays: [Int: Date]
    let hrvDays: [Int: Date]
    /// Stamp day → hours slept.
    let sleepHours: [Int: Double]
    /// One per day with a warm-up, sorted.
    let warmUpDays: [Int]
    let mobilityDays: Set<Int>
    /// Days with a light recovery activity: mobility, an easy run, swim or ride (effort 4 or less when rated),
    /// or a recorded training rated 3 or less.
    let recoveryDays: Set<Int>
    /// Days with any recorded session or any extra other than mobility.
    let activeDays: Set<Int>
    let fixtureDays: [Int]
    /// Days marked ill, days the pain log left at recovery, days of a running season break and of earlier ones (O2).
    let paused: Set<Int>
    /// Weeks with at least `Achievements.pausedDaysPerWeek` paused days.
    let pausedWeeks: Set<Int>
    let extrasOn: Bool

    init(_ input: AchievementInput, calendar: Calendar) {
        self.calendar = calendar
        let today = Days.day(input.today, calendar)
        self.today = today
        let sorted = input.sessions.sorted { $0.startDate < $1.startDate }.map { (day: Days.day($0.startDate, calendar), summary: $0) }
        sessions = sorted
        checkInDays = Dictionary(input.wellness.map { (Days.stampDay($0.day, calendar), $0.day) }, uniquingKeysWith: min)
        hrvDays = Dictionary(input.morningHRV.map { (Days.stampDay($0.day, calendar), $0.day) }, uniquingKeysWith: min)
        sleepHours = Dictionary(input.sleep.map { (Days.stampDay($0.day, calendar), $0.hours) }, uniquingKeysWith: max)
        warmUpDays = Set(input.warmUps.map { Days.day($0, calendar) }).sorted()
        let done = input.activities.filter(\.done).map { (day: Days.day($0, calendar), entry: $0) }
        mobilityDays = Set(done.filter { $0.entry.kind == .mobility }.map(\.day))
        let light: Set<ActivityKind> = [.easyRun, .swimming, .cycling]
        recoveryDays = Set(done.filter { $0.entry.kind == .mobility || (light.contains($0.entry.kind) && ($0.entry.effort ?? 0) <= 4) }
            .map(\.day))
            .union(sorted.filter { $0.summary.kind == .training && ($0.summary.effort ?? 10) <= 3 }.map(\.day))
        activeDays = Set(sorted.map(\.day)).union(done.filter { $0.entry.kind != .mobility }.map(\.day))
        fixtureDays = input.fixtures.map { Days.day($0, calendar) }
        extrasOn = input.extrasOn

        var paused = Set(input.wellness.filter { $0.ill == true }.map { Days.stampDay($0.day, calendar) })
        let byRegion = Dictionary(grouping: input.pain, by: \.region).values.map { $0.sorted { $0.recordedAt < $1.recordedAt } }
        for entries in byRegion {
            for (i, entry) in entries.enumerated() where entry.level >= PainLog.recoveryLevel || !entry.flags.isEmpty {
                let start = Days.day(entry.since, calendar), recorded = Days.day(entry.recordedAt, calendar)
                var end = min(today, recorded + PainLog.staleAfterDays - 1)
                if i + 1 < entries.count { end = min(end, max(recorded, Days.day(entries[i + 1].recordedAt, calendar) - 1)) }
                if let cleared = entry.clearedAt { end = min(end, Days.day(cleared, calendar) - 1) }
                if end >= start { paused.formUnion(start...end) }
            }
        }
        if let days = Achievements.breakDays(input.plan, today: today, calendar: calendar) { paused.formUnion(days) }
        // O2: a break the player stopped or replaced keeps the days it paused.
        if let earlier = input.ledger?.counted[AchievementLedger.breakDaysKey] { paused.formUnion(earlier.values) }
        self.paused = paused
        pausedWeeks = Set(Dictionary(grouping: paused, by: Days.week).filter { $0.value.count >= Achievements.pausedDaysPerWeek }.keys)
    }

    /// The day of the first light recovery activity one or two days after a match, if any.
    func recovered(matchDay: Int) -> Int? {
        [matchDay + 1, matchDay + 2].first(where: recoveryDays.contains)
    }

    func isRestDay(_ day: Int) -> Bool { !activeDays.contains(day) }
}

public enum Achievements {
    /// Only unlocks dated within this many days of today get a toast.
    public static let celebrationWindowDays = 3
    /// Sessions with the metric before a personal best counts, so early sessions are not all records.
    public static let personalBestHistory = 5
    /// A new top speed must beat the old best by this much, m/s (about 1 km/h).
    public static let topSpeedMargin = 0.3
    /// A new longest sprint must beat the old best by this much, meters.
    public static let sprintMargin = 5.0
    public static let sleepHours = 7.0
    /// A week with this many paused days (ill, pain, season break) neither counts nor breaks a weekly streak (app default).
    public static let pausedDaysPerWeek = 3
    /// Fitness tests count towards their level only this many days apart (FITNESS.md: retest every 3–6 weeks).
    public static let fitnessTestSpacingDays = 21
    /// A season counts towards its level with sessions in this many different weeks (app default).
    public static let seasonWeeks = 8
    /// Seconds in a pitch zone before it counts as visited for the whole-pitch badge (app default).
    public static let zoneSeconds = 30.0

    /// Achievement dates saved before the session and distance milestones became levels.
    static let renamedKeys = ["sessions10": "sessions@10", "sessions50": "sessions@50", "sessions100": "sessions@100",
                              "distance100": "distance@100", "distance500": "distance@500"]

    /// `calendar` gives the time zone; days, weeks and seasons are Gregorian whatever calendar the phone runs.
    public static func evaluate(_ input: AchievementInput, calendar phone: Calendar) -> AchievementReport {
        let calendar = phone.gregorian
        let data = AchievementData(input, calendar: calendar)
        let today = data.today
        let thisWeek = Days.week(today)
        let sessions = data.sessions.map(\.summary)
        let windowStart = today - celebrationWindowDays
        let celebrate = input.saved != nil
        // The first evaluation with levels and challenges saves what the history already shows, quietly.
        let celebrateNew = celebrate && input.ledger != nil
        func recent(_ date: Date) -> Bool { Days.day(date, calendar) >= windowStart }

        var previous = input.saved ?? [:]
        for (old, new) in renamedKeys {
            guard let date = previous.removeValue(forKey: old) else { continue }
            previous[new] = min(previous[new] ?? date, date)
        }
        var saved = previous

        // Monthly challenges first: the level of completed challenges counts them.
        var ledger = (input.ledger ?? AchievementLedger()).recordingBreak(input.plan, today: input.today, calendar: calendar)
        let challenges = MonthlyChallenges.evaluate(ledger.challengeMonths, data)
        ledger.challengeMonths = challenges.months
        let freshChallenges = celebrateNew ? challenges.fresh.filter { $0.completedOn.map(recent) == true } : []

        // Levels
        func record(_ kind: LadderKind, _ values: [Int]) -> [Int] {
            var set = ledger.counted[kind.rawValue] ?? IntRanges()
            set.insert(contentsOf: values)
            ledger.counted[kind.rawValue] = set
            return set.values
        }
        func days(_ values: [Int]) -> [(date: Date, amount: Double)] { values.map { (Days.date($0, calendar), 1) } }
        func dates(_ values: [Date]) -> [(date: Date, amount: Double)] { values.sorted().map { ($0, 1) } }

        var events: [LadderKind: [(date: Date, amount: Double)]] = [:]
        events[.sessions] = dates(sessions.map(\.startDate))
        events[.matches] = dates(sessions.filter { $0.kind == .match }.map(\.startDate))
        events[.distance] = sessions.map { ($0.startDate, $0.meters / 1000) }
        events[.activeWeeks] = dates(weeks(sessions.map(\.startDate), needed: 1, calendar: calendar).map(\.date))
        events[.seasons] = dates(seasonDates(sessions, calendar: calendar))
        var pitchFirsts: [UUID: Date] = [:]
        for session in sessions {
            if let id = session.pitchLink?.pitchID, pitchFirsts[id] == nil { pitchFirsts[id] = session.startDate }
        }
        events[.pitches] = dates(Array(pitchFirsts.values))
        events[.ratedSessions] = dates(sessions.filter { $0.effort != nil }.map(\.startDate))
        events[.matchNotes] = dates(sessions.filter { $0.kind == .match && $0.diary != nil }.map(\.startDate))
        events[.checkIns] = days(record(.checkIns, Array(data.checkInDays.keys)))
        events[.warmUps] = days(record(.warmUps, data.warmUpDays))
        events[.goodNights] = days(record(.goodNights, data.sleepHours.filter { $0.value >= sleepHours }.map(\.key)))
        events[.hrvMornings] = days(record(.hrvMornings, Array(data.hrvDays.keys)))
        events[.mobility] = days(record(.mobility, Array(data.mobilityDays)))
        let recoveredMatches = data.sessions.filter {
            $0.summary.kind == .match && data.recovered(matchDay: $0.day).map { $0 <= today } == true
        }
        events[.recoveryAfterMatches] = days(record(.recoveryAfterMatches, recoveredMatches.map(\.day)))
        // A week is dated by its first finished workout, so a level reached on a Sunday is celebrated that day;
        // a week only the ledger still knows falls back to its Monday. M13 (decided 4 Dec 2026): a mobility or yoga set
        // longer than 10 min counts too; short sets and breathing don't (`countsTowardWeeklyLimits`).
        var guidedWeeks: [Int: Date] = [:]
        for entry in input.activities where entry.done && entry.partial != true
            && (entry.workout != nil || (entry.mobility != nil && entry.countsTowardWeeklyLimits)) {
            let week = Days.week(Days.day(entry, calendar))
            guidedWeeks[week] = min(guidedWeeks[week] ?? entry.day, entry.day)
        }
        events[.guidedWeeks] = record(.guidedWeeks, Array(guidedWeeks.keys))
            .map { (guidedWeeks[$0] ?? Days.date($0 * 7 - 3, calendar), 1) }
        let testDays = sessions.filter { $0.fitnessTest != nil }.map { Days.day($0.startDate, calendar) }
            + input.videoTests.map { Days.day($0, calendar) }
        var lastTest: Int?
        let spacedTests = record(.fitnessTests, testDays).filter { day in
            guard lastTest.map({ day - $0 >= fitnessTestSpacingDays }) ?? true else { return false }
            lastTest = day
            return true
        }
        events[.fitnessTests] = days(spacedTests)
        events[.challenges] = dates(ledger.challengeMonths.flatMap { $0.challenges.compactMap(\.completedOn) })
        if let community = input.community {
            events[.friends] = dates(community.friendsSince)
        }

        var ladders: [LadderProgress] = []
        var freshLevels: [LevelUnlock] = []
        for kind in LadderKind.allCases {
            guard let list = events[kind] else { continue }
            let crossed = Ladders.crossings(kind, list.sorted { $0.date < $1.date })
            let savedLevels = previous.compactMap { key, date -> (threshold: Int, date: Date)? in
                guard key.hasPrefix("\(kind.rawValue)@"), let threshold = Int(key.dropFirst(kind.rawValue.count + 1)) else { return nil }
                return (threshold, date)
            }
            let count = max(crossed.count, savedLevels.map(\.threshold).max() ?? 0)
            let level = kind.level(for: count)
            var earnedOn: Date?
            var newest: LevelUnlock?
            if level > 0 {
                for l in 1...level {
                    let key = kind.key(kind.threshold(l))
                    // A level only a higher saved one vouches for (its data trimmed) takes that one's date.
                    let date = [previous[key], crossed.dates[l]].compactMap { $0 }.min()
                        ?? savedLevels.filter { $0.threshold >= kind.threshold(l) }.map(\.date).min() ?? input.today
                    saved[key] = date
                    earnedOn = date
                    if previous[key] == nil, celebrateNew, recent(date) { newest = LevelUnlock(kind: kind, level: l, date: date) }
                }
            }
            if let newest { freshLevels.append(newest) }
            // Morning HRV needs a chest strap: the level appears once the player has measured.
            if kind == .hrvMornings && count == 0 { continue }
            ladders.append(LadderProgress(kind: kind, count: count, level: level, earnedOn: earnedOn))
        }

        // Badges
        var computed: [AchievementKind: Achievement] = [:]
        func set(_ kind: AchievementKind, _ earned: Date?, progress: Int, current: Int = 0, best: Double? = nil) {
            computed[kind] = Achievement(kind: kind, earnedOn: earned, progress: min(progress, kind.target),
                                         currentStreak: current, best: best)
        }
        func first(_ kind: AchievementKind, _ date: Date?) { set(kind, date, progress: date == nil ? 0 : 1) }

        let checkIns = data.checkInDays.keys.sorted().map { (key: $0, date: data.checkInDays[$0]!) }
        for kind in [AchievementKind.checkIn7, .checkIn30] {
            let s = streak(checkIns, target: kind.target, now: today, paused: data.paused)
            set(kind, s.earned, progress: s.current, current: s.current)
        }
        let goodNights = Days.firsts(input.sleep.filter { $0.hours >= sleepHours }.map { (Days.stampDay($0.day, calendar), $0.day) })
        let sleep = streak(goodNights, target: AchievementKind.sleep7.target, now: today, paused: data.paused)
        set(.sleep7, sleep.earned, progress: sleep.current, current: sleep.current)

        let warmUpWeeks = weeks(input.warmUps, needed: FIFA11Plus.sessionsPerWeek, calendar: calendar)
        let warmUp = streak(warmUpWeeks, target: AchievementKind.warmUp4.target, now: thisWeek, paused: data.pausedWeeks)
        set(.warmUp4, warmUp.earned, progress: warmUp.current, current: warmUp.current)

        let activeWeeks = weeks(sessions.map(\.startDate), needed: 1, calendar: calendar)
        for kind in [AchievementKind.activeWeeks4, .activeWeeks12] {
            let s = streak(activeWeeks, target: kind.target, now: thisWeek, paused: data.pausedWeeks)
            set(kind, s.earned, progress: s.current, current: s.current)
        }

        first(.firstMatch, sessions.first { $0.kind == .match }?.startDate)
        first(.firstCheckIn, input.wellness.map(\.day).min())
        first(.firstWarmUp, input.warmUps.min())
        first(.firstPitch, input.hasPitch ? input.today : nil)
        first(.firstHRV, input.morningHRV.map(\.day).min())
        first(.wholePitch, sessions.first { $0.pitchZonesVisited == PitchZoneTotals.allZones }?.startDate)
        let fullMonths = ledger.challengeMonths.filter { $0.challenges.count >= 2 && $0.completed == $0.challenges.count }
        first(.fullMonth, fullMonths.compactMap { $0.challenges.compactMap(\.completedOn).max() }.min())
        if let community = input.community {
            first(.communityJoined, community.joinedOn)
            first(.firstFriend, community.friendsSince.min())
            first(.competitionComparison, community.competitionSince)
        }

        let speed = personalBest(sessions, margin: topSpeedMargin) { $0.robustTopSpeed }
        set(.topSpeed, speed.record, progress: speed.count, best: speed.best)
        let sprint = personalBest(sessions, margin: sprintMargin) { $0.longestSprintMeters }
        set(.longestSprint, sprint.record, progress: sprint.count, best: sprint.best)

        // Merge with what was saved before.
        var achievements: [Achievement] = []
        var fresh: [Achievement] = []
        for kind in AchievementKind.allCases {
            guard var achievement = computed[kind] else { continue }
            let before = previous[kind.rawValue]
            let isNew: Bool
            switch (before, achievement.earnedOn) {
            case let (before?, now?):
                if kind.category == .personalBest {
                    isNew = now > before
                    achievement.earnedOn = max(before, now)
                } else {
                    // A firstPitch noticed today must not replace the day it was first noticed.
                    isNew = false
                    achievement.earnedOn = min(before, now)
                }
            case let (before?, nil):
                isNew = false
                achievement.earnedOn = before
                achievement.progress = kind.target
            case (nil, _?):
                isNew = true
            case (nil, nil):
                isNew = false
            }
            if let earned = achievement.earnedOn {
                saved[kind.rawValue] = earned
                if isNew, celebrate, celebrateNew || !kind.isNewWithLevels, recent(earned) {
                    fresh.append(achievement)
                }
            }
            if kind == .wholePitch && input.position == .goalkeeper { continue }
            achievements.append(achievement)
        }
        return AchievementReport(achievements: achievements, ladders: ladders, challenges: challenges.current,
                                 challengeHistory: challenges.history, saved: saved, ledger: ledger, fresh: fresh,
                                 freshLevels: freshLevels, freshChallenges: freshChallenges)
    }

    /// Consecutive keys (days or weeks); a gap of paused keys neither counts nor breaks the run. `earned`
    /// is the date that first completed a run of `target`; `current` is the run whose last key is `now`
    /// or the one before (today is not over), or is followed only by paused keys up to then.
    static func streak(_ keys: [(key: Int, date: Date)], target: Int, now: Int,
                       paused: Set<Int> = []) -> (earned: Date?, current: Int) {
        var earned: Date?
        var run = 0
        var last: Int?
        func bridged(_ from: Int, _ to: Int) -> Bool {
            to <= from + 1 || (from + 1..<to).allSatisfy(paused.contains)
        }
        for item in keys {
            run = last.map { bridged($0, item.key) ? run + 1 : 1 } ?? 1
            last = item.key
            if run == target, earned == nil { earned = item.date }
        }
        guard let last, last >= now - 1 || bridged(last, now) else { return (earned, 0) }
        return (earned, run)
    }

    /// The days a season-break plan pauses by day `today`: its first day to today, or to its last planned day. `nil` for
    /// another plan and for a break that has not begun.
    static func breakDays(_ plan: TrainingPlan?, today: Int, calendar: Calendar) -> ClosedRange<Int>? {
        guard let plan, plan.kind == .seasonBreak else { return nil }
        let start = Days.day(plan.start, calendar)
        let end = min(today, plan.weeks.map { start + 7 * $0 - 1 } ?? today)
        return end >= start ? start...end : nil
    }

    /// Weeks (Monday to Sunday) with at least `needed` events on different days, dated by the event that completed the week.
    static func weeks(_ dates: [Date], needed: Int, calendar: Calendar) -> [(key: Int, date: Date)] {
        var days: [Int: Set<Int>] = [:]
        var result: [(key: Int, date: Date)] = []
        for date in dates.sorted() {
            let day = Days.day(date, calendar)
            let week = Days.week(day)
            guard days[week, default: []].insert(day).inserted else { continue }
            if days[week]?.count == needed { result.append((week, date)) }
        }
        return result
    }

    /// For each season (July to June) with sessions in `seasonWeeks` different weeks, the session that completed it.
    static func seasonDates(_ sorted: [SessionSummary], calendar: Calendar) -> [Date] {
        var weeksBySeason: [Date: Set<Int>] = [:]
        var reached: [Date] = []
        for session in sorted {
            let season = Season.containing(session.startDate, calendar: calendar).start
            guard weeksBySeason[season, default: []].insert(Days.week(Days.day(session.startDate, calendar))).inserted else { continue }
            if weeksBySeason[season]?.count == seasonWeeks { reached.append(session.startDate) }
        }
        return reached
    }

    /// The latest session that beat the best of all earlier ones by `margin`, after enough history.
    static func personalBest(_ sorted: [SessionSummary], margin: Double,
                             value: (SessionSummary) -> Double) -> (record: Date?, best: Double?, count: Int) {
        var best: Double?
        var count = 0
        var record: Date?
        for session in sorted {
            let v = value(session)
            guard v > 0 else { continue }
            if let b = best, count >= personalBestHistory, v >= b + margin { record = session.startDate }
            best = max(best ?? v, v)
            count += 1
        }
        return (record, best, count)
    }
}

/// Calendar days as plain integers, so a streak is a run of consecutive numbers whatever the
/// daylight saving changes in between.
enum Days {
    /// Days since 1970-01-01 of the calendar day `date` falls on in `calendar`'s time zone.
    static func day(_ date: Date, _ calendar: Calendar) -> Int {
        let c = calendar.gregorian.dateComponents([.year, .month, .day], from: date)
        return civil(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }

    /// Check-ins, sleep and HRV are stamped with the local midnight of their day. Read at noon, the
    /// stamp keeps its day after the player changes time zone by up to 11 hours.
    static func stampDay(_ date: Date, _ calendar: Calendar) -> Int {
        day(date.addingTimeInterval(12 * 3600), calendar)
    }

    /// The day of a logged extra. "Done" on a planned day stores that day's local midnight without minutes
    /// (a whole quarter hour, as every time zone's midnight is): read as a stamp it keeps its day after a
    /// flight west, where the levels' counted days would otherwise gain a shifted second copy. Anything
    /// logged with its length is the moment it was done.
    static func day(_ entry: ActivityLogEntry, _ calendar: Calendar) -> Int {
        let stamp = entry.minutes == nil && entry.day.timeIntervalSince1970.truncatingRemainder(dividingBy: 900) == 0
        return stamp ? stampDay(entry.day, calendar) : day(entry.day, calendar)
    }

    /// Local midnight of day number `day`.
    static func date(_ day: Int, _ calendar: Calendar) -> Date {
        let c = components(day)
        return calendar.gregorian.date(from: DateComponents(year: c.year, month: c.month, day: c.day))
            ?? Date(timeIntervalSince1970: Double(day) * 86_400)
    }

    /// Monday-based week number; 1970-01-01 was a Thursday.
    static func week(_ day: Int) -> Int {
        let shifted = day + 3
        return shifted >= 0 ? shifted / 7 : (shifted - 6) / 7
    }

    /// Unique keys in ascending order, each with its earliest date.
    static func firsts(_ items: [(Int, Date)]) -> [(key: Int, date: Date)] {
        var byKey: [Int: Date] = [:]
        for (key, date) in items { byKey[key] = min(byKey[key] ?? date, date) }
        return byKey.keys.sorted().map { ($0, byKey[$0]!) }
    }

    /// Howard Hinnant's days_from_civil for the proleptic Gregorian calendar.
    static func civil(year: Int, month: Int, day: Int) -> Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    /// Howard Hinnant's civil_from_days, the inverse of `civil`.
    static func components(_ day: Int) -> (year: Int, month: Int, day: Int) {
        let z = day + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let doe = z - era * 146097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        return (yoe + era * 400 + (m <= 2 ? 1 : 0), m, d)
    }
}
