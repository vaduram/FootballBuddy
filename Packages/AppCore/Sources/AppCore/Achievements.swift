import Foundation

// Achievements reward doing the basics regularly: checking in, the FIFA 11+ warm-up, sleep and
// turning up every week. None of them rewards more load (no "hardest week" badge), and personal
// bests only count when they clearly beat an established best.

public enum AchievementCategory: String, CaseIterable, Sendable {
    case streak, milestone, personalBest
}

public enum AchievementUnit: Sendable {
    case days, weeks, nights, sessions, kilometres
}

public enum AchievementKind: String, CaseIterable, Sendable {
    // Streaks
    case checkIn7, checkIn30, warmUp4, activeWeeks4, activeWeeks12, sleep7
    // Milestones
    case firstMatch, sessions10, sessions50, sessions100, distance100, distance500, firstPitch, firstHRV
    // Personal bests
    case topSpeed, longestSprint

    public var category: AchievementCategory {
        switch self {
        case .checkIn7, .checkIn30, .warmUp4, .activeWeeks4, .activeWeeks12, .sleep7: .streak
        case .firstMatch, .sessions10, .sessions50, .sessions100, .distance100, .distance500, .firstPitch, .firstHRV: .milestone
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
        case .firstMatch, .firstPitch, .firstHRV: 1
        case .sessions10: 10
        case .sessions50: 50
        case .sessions100, .distance100: 100
        case .distance500: 500
        case .topSpeed, .longestSprint: Achievements.personalBestHistory
        }
    }

    public var unit: AchievementUnit {
        switch self {
        case .checkIn7, .checkIn30: .days
        case .warmUp4, .activeWeeks4, .activeWeeks12: .weeks
        case .sleep7: .nights
        case .distance100, .distance500: .kilometres
        case .firstMatch, .sessions10, .sessions50, .sessions100, .firstPitch, .firstHRV, .topSpeed, .longestSprint: .sessions
        }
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

    public init(today: Date, sessions: [SessionSummary] = [], wellness: [WellnessEntry] = [], sleep: [SleepNight] = [],
                morningHRV: [DailyValue] = [], warmUps: [Date] = [], hasPitch: Bool = false, saved: [String: Date]? = nil) {
        self.today = today
        self.sessions = sessions
        self.wellness = wellness
        self.sleep = sleep
        self.morningHRV = morningHRV
        self.warmUps = warmUps
        self.hasPitch = hasPitch
        self.saved = saved
    }
}

public struct AchievementReport: Sendable, Equatable {
    /// Every kind, in `AchievementKind` order.
    public var achievements: [Achievement]
    /// What to save back: earlier unlocks stay even when their data has been trimmed since.
    public var saved: [String: Date]
    /// Earned since the previous evaluation and recent enough to celebrate. Empty on the first
    /// evaluation and for old data arriving late (a restored backup, a late watch transfer).
    public var fresh: [Achievement]

    public func achievement(_ kind: AchievementKind) -> Achievement? {
        achievements.first { $0.kind == kind }
    }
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

    public static func evaluate(_ input: AchievementInput, calendar: Calendar) -> AchievementReport {
        let today = Days.day(input.today, calendar)
        let thisWeek = Days.week(today)
        let sessions = input.sessions.sorted { $0.startDate < $1.startDate }

        var computed: [AchievementKind: Achievement] = [:]
        func set(_ kind: AchievementKind, _ earned: Date?, progress: Int, current: Int = 0, best: Double? = nil) {
            computed[kind] = Achievement(kind: kind, earnedOn: earned, progress: min(progress, kind.target),
                                         currentStreak: current, best: best)
        }

        // Streaks
        let checkIns = Days.firsts(input.wellness.map { (Days.stampDay($0.day, calendar), $0.day) })
        for kind in [AchievementKind.checkIn7, .checkIn30] {
            let s = streak(checkIns, target: kind.target, now: today)
            set(kind, s.earned, progress: s.current, current: s.current)
        }
        let goodNights = Days.firsts(input.sleep.filter { $0.hours >= sleepHours }.map { (Days.stampDay($0.day, calendar), $0.day) })
        let sleep = streak(goodNights, target: AchievementKind.sleep7.target, now: today)
        set(.sleep7, sleep.earned, progress: sleep.current, current: sleep.current)

        let warmUpWeeks = weeks(input.warmUps, needed: FIFA11Plus.sessionsPerWeek, calendar: calendar)
        let warmUp = streak(warmUpWeeks, target: AchievementKind.warmUp4.target, now: thisWeek)
        set(.warmUp4, warmUp.earned, progress: warmUp.current, current: warmUp.current)

        let activeWeeks = weeks(sessions.map(\.startDate), needed: 1, calendar: calendar)
        for kind in [AchievementKind.activeWeeks4, .activeWeeks12] {
            let s = streak(activeWeeks, target: kind.target, now: thisWeek)
            set(kind, s.earned, progress: s.current, current: s.current)
        }

        // Milestones
        let firstMatch = sessions.first { $0.kind == .match }
        set(.firstMatch, firstMatch?.startDate, progress: firstMatch == nil ? 0 : 1)
        for kind in [AchievementKind.sessions10, .sessions50, .sessions100] {
            set(kind, sessions.count >= kind.target ? sessions[kind.target - 1].startDate : nil, progress: sessions.count)
        }
        var kilometres = 0.0
        var crossed: [AchievementKind: Date] = [:]
        for session in sessions {
            kilometres += session.meters / 1000
            for kind in [AchievementKind.distance100, .distance500] where crossed[kind] == nil && kilometres >= Double(kind.target) {
                crossed[kind] = session.startDate
            }
        }
        for kind in [AchievementKind.distance100, .distance500] {
            set(kind, crossed[kind], progress: Int(kilometres))
        }
        set(.firstPitch, input.hasPitch ? input.today : nil, progress: input.hasPitch ? 1 : 0)
        let firstHRV = input.morningHRV.map(\.day).min()
        set(.firstHRV, firstHRV, progress: firstHRV == nil ? 0 : 1)

        // Personal bests
        let speed = personalBest(sessions, margin: topSpeedMargin) { $0.robustTopSpeed }
        set(.topSpeed, speed.record, progress: speed.count, best: speed.best)
        let sprint = personalBest(sessions, margin: sprintMargin) { $0.longestSprintMeters }
        set(.longestSprint, sprint.record, progress: sprint.count, best: sprint.best)

        // Merge with what was saved before.
        let previous = input.saved ?? [:]
        var saved = previous
        var achievements: [Achievement] = []
        var fresh: [Achievement] = []
        let windowStart = today - celebrationWindowDays
        for kind in AchievementKind.allCases {
            var achievement = computed[kind]!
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
                if isNew, input.saved != nil, Days.day(earned, calendar) >= windowStart {
                    fresh.append(achievement)
                }
            }
            achievements.append(achievement)
        }
        return AchievementReport(achievements: achievements, saved: saved, fresh: fresh)
    }

    /// Consecutive keys (days or weeks). `earned` is the date that first completed a run of
    /// `target`; `current` is the run whose last key is `now` or the one before (today is not over).
    static func streak(_ keys: [(key: Int, date: Date)], target: Int, now: Int) -> (earned: Date?, current: Int) {
        var earned: Date?
        var run = 0
        var last: Int?
        for item in keys {
            run = last.map { item.key == $0 + 1 ? run + 1 : 1 } ?? 1
            last = item.key
            if run == target, earned == nil { earned = item.date }
        }
        guard let last, last >= now - 1 else { return (earned, 0) }
        return (earned, run)
    }

    /// Weeks (Monday to Sunday) with at least `needed` events, dated by the event that completed the week.
    static func weeks(_ dates: [Date], needed: Int, calendar: Calendar) -> [(key: Int, date: Date)] {
        var counts: [Int: Int] = [:]
        var result: [(key: Int, date: Date)] = []
        for date in dates.sorted() {
            let week = Days.week(Days.day(date, calendar))
            counts[week, default: 0] += 1
            if counts[week] == needed { result.append((week, date)) }
        }
        return result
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
    /// Days since 1970-01-01 of the calendar day `date` falls on in `calendar`.
    static func day(_ date: Date, _ calendar: Calendar) -> Int {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return civil(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }

    /// Check-ins, sleep and HRV are stamped with the local midnight of their day. Read at noon, the
    /// stamp keeps its day after the player changes time zone by up to 11 hours.
    static func stampDay(_ date: Date, _ calendar: Calendar) -> Int {
        day(date.addingTimeInterval(12 * 3600), calendar)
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
}
