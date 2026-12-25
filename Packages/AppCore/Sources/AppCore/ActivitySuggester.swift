import Foundation

/// Extra activities a player may do on top of team trainings and matches.
public enum ActivityKind: String, Codable, Sendable, CaseIterable, Identifiable {
    case gymStrength
    case gymUpperCore
    case swimming
    case cycling
    case mobility
    case easyRun
    case intervals

    public var id: String { rawValue }

    public func title(in language: AppLanguage = .current) -> String {
        L10n.schedule(language).activityTitle(self)
    }

    public func howTo(in language: AppLanguage = .current) -> String {
        L10n.schedule(language).activityHowTo(self)
    }

    var defaultMinutes: Int {
        switch self {
        case .gymStrength: 45
        case .gymUpperCore: 30
        case .swimming, .cycling: 30
        case .mobility: 20
        case .easyRun: 30
        case .intervals: 35
        }
    }

    /// S5 (decided 4 Dec 2026): the body areas a week-plan suggestion of this kind loads: for the gym kinds the gym
    /// catalogue's regions of the exercises their how-to names, for the others the regions of the library card they stand
    /// for. An off-season plan's session has its own card (`ActivitySuggestion.regions`).
    public var regions: Set<BodyRegion> {
        switch self {
        case .gymStrength: Self.gymRegions([.backSquat, .forwardLunge, .romanianDeadlift, .nordic, .standingCalfRaise])
        case .gymUpperCore: Self.gymRegions([.pushUp, .barbellBenchPress, .barbellRow, .frontPlank, .sidePlank])
        case .swimming: WorkoutCatalog.workout(.easySwim).regions
        case .cycling: WorkoutCatalog.workout(.easySpin).regions
        case .mobility: WorkoutCatalog.workout(.mobility).regions
        case .easyRun: WorkoutCatalog.workout(.easyRun).regions
        case .intervals: WorkoutCatalog.workout(.fourByFour).regions
        }
    }

    private static func gymRegions(_ exercises: [Exercise]) -> Set<BodyRegion> {
        exercises.reduce(into: []) { $0.formUnion(GymCatalog.info($1)?.regions ?? []) }
    }
}

/// What the player did with a suggestion; `done == false` means dismissed.
public struct ActivityLogEntry: Codable, Sendable, Hashable {
    public var day: Date
    public var kind: ActivityKind
    public var done: Bool
    /// The library workout, when the player logged one from "Add a training" (Workouts.swift).
    public var workout: WorkoutID?
    public var minutes: Int?
    /// Session effort 0–10; with `minutes` it gives the extra's load (WorkoutLoad.swift).
    public var effort: Int?
    /// A guided workout ended before all its work: it counts in the load, not as a completed session
    /// for the progression. `nil` for everything else.
    public var partial: Bool?
    /// A set built in the gym section: its class and category come from its exercises (GymRules.swift).
    public var gym: GymEntryTag?
    /// The mobility or yoga set, when the player logged one (Mobility.swift); `workout` is then `nil`.
    public var mobility: MobilitySetKey?
    /// The watch's guided result logged it, not "Done" on the phone; `nil` for everything else and for entries from before
    /// the field existed. A partial or unrated watch entry is an attempt a later result replaces (`isWatchAttempt`).
    public var fromWatch: Bool?
    /// `effort` was filled in from the data because the player skipped the question (`EffortEstimate`): it counts in the
    /// load, nothing learns from it, and the player can still rate the session. `nil` for a rating.
    public var effortEstimated: Bool?
    /// The guided session this entry is one part of, when it combined several workouts (`GuidedResult.logEntries`).
    public var session: UUID?
    /// The run from Apple Health this entry counts (`GuidedRunRecord.id`, `HealthRunLoad`).
    public var healthRun: UUID?
    /// The share of the main work done when it was not all of it (0 to 1): guided results and gym sets. `nil` when all was
    /// done, or on entries from before the field existed. Says whether a try uses up the limits (`usesUpLimits`).
    public var workShare: Double?
    /// The areas and levels of a home strength session (`workout` is then `.homeRoutine`).
    public var home: HomeStrengthTag?

    public init(day: Date, kind: ActivityKind, done: Bool, workout: WorkoutID? = nil, minutes: Int? = nil, effort: Int? = nil,
                partial: Bool? = nil, gym: GymEntryTag? = nil, mobility: MobilitySetKey? = nil, fromWatch: Bool? = nil,
                effortEstimated: Bool? = nil, session: UUID? = nil, healthRun: UUID? = nil, workShare: Double? = nil,
                home: HomeStrengthTag? = nil) {
        self.day = day
        self.kind = kind
        self.done = done
        self.workout = workout
        self.minutes = minutes
        self.effort = effort
        self.partial = partial
        self.gym = gym
        self.mobility = mobility
        self.fromWatch = fromWatch
        self.effortEstimated = effortEstimated
        self.session = session
        self.healthRun = healthRun
        self.workShare = workShare
        self.home = home
    }

    /// Counts as this library workout: logged from it, or a gym set evaluated as it or containing it
    /// (Nordic and Copenhagen inside a set, GYM.md §6.6 decision 11).
    public func counts(as id: WorkoutID) -> Bool {
        workout == id || gym?.template == id || gym?.includes.contains(id) == true
    }
}

public struct ActivitySuggestion: Sendable, Hashable, Identifiable {
    public var day: Date
    public var kind: ActivityKind
    public var minutes: Int
    public var reason: String
    /// "After team training, or at least 6 hours apart." when it shares the day with a team training.
    public var timing: String?
    /// The library card the off-season plan picked for this day.
    public var workout: WorkoutID? = nil

    public var id: String { "\(Int(day.timeIntervalSince1970))-\(kind.rawValue)" + (workout.map { "-\($0.rawValue)" } ?? "") }

    /// S5: the body areas this suggestion loads: its library card's, or its kind's.
    public var regions: Set<BodyRegion> { workout.map { WorkoutCatalog.workout($0).regions } ?? kind.regions }
}

public struct PlannedDay: Sendable, Identifiable {
    public var day: Date
    public var isMatchDay: Bool
    /// "vs FK Dubina" for a fixture on this day.
    public var matchLabel: String?
    /// "MD-3", "MD+1" relative to the nearest match; `nil` without matches nearby.
    public var matchDayCode: String?
    public var teamSessions: [TeamSession]
    public var suggestions: [ActivitySuggestion]
    public var logged: [ActivityLogEntry]
    public var note: String?

    public var id: Date { day }
}

public struct ActivityPlanContext: Sendable {
    public var today: Date
    public var schedule: WeeklySchedule
    public var fixtures: [Fixture]
    public var recordedMatches: [Date]
    public var manualNextMatch: Date?
    public var available: Set<ActivityKind>
    public var readiness: ReadinessLevel
    public var lastNightHours: Double?
    public var loadWellAbove: Bool
    public var log: [ActivityLogEntry]
    /// The active training plan's week; replaces the default weekly caps.
    public var plan: PlanWeekTarget?
    /// Today's ceiling from the hard-day streak and leftover fatigue (`RestDayCall`): light keeps gym and
    /// intervals out today and tomorrow, recovery leaves only mobility today (LOAD.md 3.7).
    public var restDay: TrainingType?
    /// Marked ill in today's check-in: today rests, nothing is suggested, as on Today (`Readiness.ill`).
    public var ill = false
    /// The pain log, not the hard days, set `restDay` to recovery: today's line says so, in the library's words.
    public var painRecovery = false
    /// S5: the areas the pain log keeps extras off, today and on the following days (`PainLog.areaFilter`).
    public var painFilter = PainAreaFilter.none
    /// The highest fatigue level of this week's mornings so far, today's included (`TrainingMemory.fatigueWeekPeak`). At
    /// recovery the rest of the calendar week takes the library's rule (LOAD.md 3.7): no intervals, strength at most once,
    /// conditioning one less.
    public var fatigueWeekPeak: FatigueLevel = .none

    /// True for a day in the same calendar week as `today` (half open, `Trends.week(containing:)`) when that week reached
    /// the recovery level; the same rule `WorkoutPlanner` hands the library (`fatigueRecoveryThisWeek`).
    func recoveryWeek(on day: Date, calendar: Calendar) -> Bool {
        guard fatigueWeekPeak == .recovery,
              let week = Trends.week(containing: today, calendar: Trends.weekCalendar(timeZone: calendar.timeZone)) else { return false }
        return week.contains(day)
    }

    public init(today: Date, schedule: WeeklySchedule, fixtures: [Fixture], recordedMatches: [Date], manualNextMatch: Date?,
                available: Set<ActivityKind>, readiness: ReadinessLevel, lastNightHours: Double?, loadWellAbove: Bool,
                log: [ActivityLogEntry], plan: PlanWeekTarget? = nil) {
        self.today = today
        self.schedule = schedule
        self.fixtures = fixtures
        self.recordedMatches = recordedMatches
        self.manualNextMatch = manualNextMatch
        self.available = available
        self.readiness = readiness
        self.lastNightHours = lastNightHours
        self.loadWellAbove = loadWellAbove
        self.log = log
        self.plan = plan
    }
}

/// Opt-in extras around the team's week, from docs/research/WEEK_PLANNING.md: lower-body strength on
/// MD-4/MD-3 (often right after the hardest team session), nothing hard the day before or after a match,
/// easy movement the day after a match is optional (evidence mixed), no extra on MD+2 (the day advice calls it a light
/// session, L12), one strength session a week keeps strength in season, extra conditioning only for players who train
/// with the team at most twice a week. A day whose extra was done or turned down gets no other one (L21). Nothing loads an
/// area the pain log keeps extras off: today any logged area, on later days one at 4/10 or more (S5, `PainAreaFilter`).
/// App defaults, not a validated model; every suggestion says why.
public enum ActivitySuggester {
    public static func week(_ c: ActivityPlanContext, calendar: Calendar, days: Int = 7,
                            language: AppLanguage = .current) -> [PlannedDay] {
        if let plan = c.plan, plan.teamPaused, let layout = plan.layout {
            return breakWeek(c, plan: plan, layout: layout, calendar: calendar, days: days, language: language)
        }
        let s = L10n.schedule(language)
        let today = calendar.startOfDay(for: c.today)
        let dates = (0..<days).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let matchDays = matchDays(c, calendar: calendar)
        let schedule = c.plan?.teamPaused == true ? WeeklySchedule(sessions: []) : c.schedule
        let teamPerWeek = schedule.perWeek

        struct Info {
            var day: Date
            var to: Int?
            var since: Int?
            var team: [TeamSession]
            var isMatch: Bool { to == 0 }
        }
        let infos: [Info] = dates.map { day in
            let next = matchDays.filter { $0 >= day }.min()
            let last = matchDays.filter { $0 < day }.max()
            let to = next.flatMap { gap(from: day, to: $0, calendar) }
            // A match replaces the team training scheduled for that day.
            return Info(day: day, to: to, since: last.flatMap { gap(from: $0, to: day, calendar) },
                        team: to == 0 ? [] : schedule.sessions(on: day, calendar: calendar))
        }

        let weekCalendar = Trends.weekCalendar(timeZone: calendar.timeZone)
        func weekKey(_ day: Date) -> Date { weekCalendar.dateInterval(of: .weekOfYear, for: day)?.start ?? day }
        let thisWeek = weekKey(today)
        // The plan week a day belongs to: the days in the following calendar week take the plan's next week (a pre-season's
        // lighter last week, a comeback's next step, or the usual caps once the plan is over), not this week's counts.
        func plan(_ day: Date) -> PlanWeekTarget? {
            guard let plan = c.plan, weekKey(day) != thisWeek else { return c.plan }
            return plan.nextWeek ?? plan
        }
        func cap(_ slot: ActivitySlot, _ day: Date) -> Int {
            let eased = c.recoveryWeek(on: day, calendar: calendar) && slot == .conditioning ? 1 : 0
            if let plan = plan(day) { return max(0, plan.count(slot) - eased) }
            switch slot {
            case .strength:
                return teamPerWeek == 2 && StrengthBlock.isActive(log: c.log, on: day, calendar: calendar, startedOnly: true) ? 2 : teamPerWeek >= 2 ? 1 : 2
            case .conditioning: return teamPerWeek >= 3 ? 0 : max(0, 1 - eased)
            case .upperCore: return 1
            case .mobility: return 3
            }
        }
        var used: [Date: [ActivitySlot: Int]] = [:]
        // Short mobility sets and breathing stay out of the weekly counts (MOBILITY.md decision 4).
        for entry in c.log where entry.done && entry.countsTowardWeeklyLimits && !entry.isAbortedAttempt {
            used[weekKey(entry.day(in: calendar)), default: [:]][entry.kind.slot, default: 0] += 1
        }
        func capLeft(_ kind: ActivityKind, _ day: Date) -> Bool {
            used[weekKey(day)]?[kind.slot, default: 0] ?? 0 < cap(kind.slot, day)
        }
        func logged(_ day: Date) -> [ActivityLogEntry] {
            c.log.filter { calendar.isDate($0.day(in: calendar), inSameDayAs: day) }
        }
        /// What counts as done or turned down: a broken-off unrated attempt does not.
        func counted(_ day: Date) -> [ActivityLogEntry] { logged(day).filter { !$0.isAbortedAttempt } }
        // L21 (PLANNING.md §6, decided 4 Dec 2026): a day whose extra was marked done (a short mobility set or breathing
        // aside) or turned down gets no other one.
        func closed(_ day: Date) -> Bool {
            counted(day).contains { !$0.done || $0.countsTowardWeeklyLimits }
        }

        let todayRed = c.readiness == .red
        let todayEasyOnly = c.readiness == .orange || (c.lastNightHours.map(ReadinessCalculator.isShortNight) ?? false)
        var assigned: [Int: ActivitySuggestion] = [:]
        var strengthDays: [Date] = c.log.filter { $0.done && !$0.isAbortedAttempt && $0.kind == .gymStrength }.map { calendar.startOfDay(for: $0.day(in: calendar)) }

        let restToday = c.restDay == .recovery
        let restText = c.painRecovery ? L10n.workouts(language).painStopMessage : L10n.load(language).extrasRestDay
        func allowed(_ kind: ActivityKind, _ i: Int) -> Bool {
            let info = infos[i]
            guard c.available.contains(kind), !info.isMatch, assigned[i] == nil, !closed(info.day),
                  !counted(info.day).contains(where: { $0.kind == kind }), capLeft(kind, info.day) else { return false }
            if i == 0 && c.ill { return false }
            // S5: nothing that loads an area the pain log keeps extras off on that day.
            if !c.painFilter.allows(kind.regions, dayOffset: i) { return false }
            if i == 0 && (todayRed || restToday) && kind != .mobility { return false }
            let hard = kind == .gymStrength || kind == .intervals
            if hard && (c.loadWellAbove || (i == 0 && todayEasyOnly) || (i <= 1 && c.restDay != nil)) { return false }
            if c.recoveryWeek(on: info.day, calendar: calendar)
                && (kind == .intervals || (kind == .gymStrength && used[weekKey(info.day)]?[.strength, default: 0] ?? 0 >= 1)) { return false }
            if i == 0 && todayEasyOnly && (kind == .easyRun || kind == .gymUpperCore) { return false }
            return true
        }
        func assign(_ kind: ActivityKind, _ i: Int, minutes: Int? = nil, reason: String, timing: String? = nil) {
            let info = infos[i]
            let length = minutes ?? kind.defaultMinutes
            assigned[i] = ActivitySuggestion(day: info.day, kind: kind, minutes: plan(info.day)?.scaled(length) ?? length,
                                             reason: reason, timing: timing)
            used[weekKey(info.day), default: [:]][kind.slot, default: 0] += 1
            if kind == .gymStrength { strengthDays.append(info.day) }
        }

        // Day after a match: easy movement, optional. Not when it is also the day before the next match (at most
        // 15 minutes of mobility, below), and not on a red morning or a rest day (mobility only today).
        for (i, info) in infos.enumerated() where info.since == 1 && !info.isMatch && info.team.isEmpty && info.to != 1 {
            if closed(info.day) || (i == 0 && (todayRed || restToday || c.ill)) { continue }
            for kind in [ActivityKind.swimming, .cycling, .mobility] where c.available.contains(kind) && assigned[i] == nil
                && !counted(info.day).contains(where: { $0.kind == kind }) && c.painFilter.allows(kind.regions, dayOffset: i) {
                assigned[i] = ActivitySuggestion(day: info.day, kind: kind, minutes: kind == .mobility ? 20 : 25,
                                                 reason: s.reasonRecovery)
            }
        }

        // Lower-body strength: MD-4/MD-3, or any day well away from matches; never close to a match.
        let strengthCandidates = infos.indices.compactMap { i -> (Int, Double)? in
            let info = infos[i]
            guard (info.to ?? 99) >= 3, (info.since ?? 99) >= 3 else { return nil }
            var score: Double = (3...4).contains(info.to ?? 0) ? 3 : 2
            if !info.team.isEmpty { score += 0.5 }
            return (i, score)
        }.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0 < $1.0 }
        for (i, _) in strengthCandidates where allowed(.gymStrength, i) {
            let info = infos[i]
            guard strengthDays.allSatisfy({ abs(gap(from: $0, to: info.day, calendar) ?? 99) >= 2 }) else { continue }
            let reason = (3...4).contains(info.to ?? 0) ? s.reasonStrengthSlot(info.to ?? 0) : s.reasonStrengthNoMatch
            assign(.gymStrength, i, reason: reason, timing: info.team.isEmpty ? nil : s.timingAfterTeamTraining)
        }

        // Extra conditioning only for players with at most two team sessions a week, unless a plan says otherwise. The seven
        // days hold at most this week's number and one interval session; each day's own plan week caps it too.
        func intervalsAllowed(_ day: Date) -> Bool { plan(day)?.intervals ?? (teamPerWeek <= 1) }
        var conditioningLeft = c.plan?.conditioning ?? 1
        var intervalsPlaced = false
        let conditioningDays = infos.indices.filter { i in
            let info = infos[i]
            return info.team.isEmpty && (info.to ?? 99) >= 2 && (info.since ?? 99) >= 3
        }.sorted { a, b in
            let ga = min(infos[a].to ?? 9, infos[a].since ?? 9), gb = min(infos[b].to ?? 9, infos[b].since ?? 9)
            return ga != gb ? ga > gb : a < b
        }
        conditioning: for i in conditioningDays where conditioningLeft > 0 {
            let info = infos[i]
            let kinds: [ActivityKind] = intervalsAllowed(info.day)
                ? [.intervals, .easyRun, .cycling, .swimming] : [.easyRun, .cycling, .swimming]
            for kind in kinds where allowed(kind, i) {
                if kind == .intervals && (intervalsPlaced || (info.to ?? 99) < 3 || (info.since ?? 99) < 3) { continue }
                let fromPlan = c.plan != nil && !(weekKey(info.day) != thisWeek && c.plan?.endsThisWeek == true)
                assign(kind, i, reason: kind == .intervals ? (fromPlan ? L10n.plans(language).reasonIntervals : s.reasonIntervals)
                    : s.reasonEasyAerobic)
                intervalsPlaced = intervalsPlaced || kind == .intervals
                conditioningLeft -= 1
                continue conditioning
            }
        }

        // Upper body and core: light on the legs, fits between football days.
        for i in infos.indices where (infos[i].to ?? 99) >= 2 && infos[i].since != 2 && infos[i].team.isEmpty
            && allowed(.gymUpperCore, i) {
            assign(.gymUpperCore, i, reason: s.reasonUpperCore)
            break
        }

        // Mobility: the day before a match at most, otherwise on free days.
        for (i, info) in infos.enumerated() where assigned[i] == nil && !info.isMatch && allowed(.mobility, i) {
            if info.to == 1 {
                if info.team.isEmpty { assign(.mobility, i, minutes: 15, reason: s.reasonMobilityDayBefore) }
            } else if i == 0 && todayRed {
                assign(.mobility, i, minutes: 15, reason: s.reasonTodayRed)
            } else if i == 0 && restToday {
                assign(.mobility, i, minutes: 15, reason: restText)
            } else if info.team.isEmpty && info.since != 2 {
                assign(.mobility, i, reason: s.reasonMobilityFree)
            }
        }

        return infos.enumerated().map { i, info in
            var note: String?
            if i == 0 && c.ill {
                note = L10n.readiness(language).reasonIll
            } else if info.isMatch {
                note = s.noteMatchDay
            } else if assigned[i] == nil {
                if i == 0 && todayRed {
                    note = s.reasonTodayRed
                } else if i == 0 && c.restDay != nil {
                    note = restToday ? restText : L10n.load(language).extrasNoHard
                } else if i == 0 && todayEasyOnly && info.team.isEmpty {
                    note = c.readiness == .orange ? s.reasonTodayOrange : s.reasonShortNight
                } else if info.since == 2 && info.team.isEmpty {
                    // L12: the light session the day advice names for this day.
                    note = s.noteLightAfterMatch
                } else if info.team.isEmpty {
                    note = c.loadWellAbove ? s.reasonLoadHigh : s.noteRest
                }
            }
            let fixture = c.fixtures.first { calendar.isDate($0.kickoff(in: calendar), inSameDayAs: info.day) }
            return PlannedDay(day: info.day, isMatchDay: info.isMatch, matchLabel: info.isMatch ? fixture?.label : nil,
                              matchDayCode: code(to: info.to, since: info.since),
                              teamSessions: info.team, suggestions: assigned[i].map { [$0] } ?? [],
                              logged: logged(info.day), note: note)
        }
    }

    /// Days with a match: fixtures, recorded matches and the manual next-match date.
    static func matchDays(_ c: ActivityPlanContext, calendar: Calendar) -> Set<Date> {
        var days = Set(c.fixtures.map { calendar.startOfDay(for: $0.kickoff(in: calendar)) })
        days.formUnion(c.recordedMatches.map { calendar.startOfDay(for: $0) })
        if let manual = c.manualNextMatch, MatchSchedule.nextFixture(c.fixtures, now: c.today, calendar: calendar) == nil {
            days.insert(calendar.startOfDay(for: MatchSchedule.manualDate(manual, calendar: calendar)))
        }
        return days
    }

    static func code(to: Int?, since: Int?) -> String? {
        if to == 0 { return "MD" }
        if let since, since <= 2, since < (to ?? 99) { return "MD+\(since)" }
        if let to, to <= 5 { return "MD-\(to)" }
        return nil
    }

    static func gap(from: Date, to: Date, _ calendar: Calendar) -> Int? {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day
    }
}
