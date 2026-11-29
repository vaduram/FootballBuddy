import Foundation

/// What a slot in the week's extras trains; plans and the suggester count sessions per slot.
public enum ActivitySlot: String, Sendable, CaseIterable {
    case strength, conditioning, upperCore, mobility
}

extension ActivityKind {
    public var slot: ActivitySlot {
        switch self {
        case .gymStrength: .strength
        case .intervals, .easyRun, .swimming, .cycling: .conditioning
        case .gymUpperCore: .upperCore
        case .mobility: .mobility
        }
    }
}

/// The phases of an amateur season, from docs/research/WEEK_PLANNING.md (section 6).
public enum TrainingPlanKind: String, Codable, Sendable, CaseIterable, Identifiable {
    /// Build-up before the first match, 3–6 weeks.
    case preseason
    /// Maintenance while matches come every week; open-ended.
    case inSeason
    /// Winter break or summer off-season without team training; open-ended or until pre-season.
    case seasonBreak
    /// Back after two or more weeks without football, 2–4 weeks.
    case comeback

    public var id: String { rawValue }

    public static let preseasonWeeks = 3...6
    public static let comebackWeeks = 2...4

    /// Length when nothing else decides it; `nil` for open-ended plans.
    public var defaultWeeks: Int? {
        switch self {
        case .preseason: 5
        case .comeback: 3
        case .inSeason, .seasonBreak: nil
        }
    }

    public func summary(in language: AppLanguage = .current) -> String { L10n.plans(language).summaries[self] ?? "" }
    public func basis(in language: AppLanguage = .current) -> String { L10n.plans(language).bases[self] ?? "" }
}

/// The emphasis of one plan week.
public enum PlanFocus: String, Sendable, CaseIterable {
    case base, build, sharpen
    case maintain
    case recharge, keepFit
    case easeIn, rebuild, backToNormal

    public func title(in language: AppLanguage = .current) -> String { L10n.plans(language).focusTitles[self] ?? rawValue }
    public func detail(in language: AppLanguage = .current) -> String { L10n.plans(language).focusDetails[self] ?? "" }
}

/// How many extra sessions of each slot a plan week asks for; the suggester uses it instead of its
/// own weekly caps.
public struct PlanWeekTarget: Sendable, Hashable {
    public var strength: Int
    public var conditioning: Int
    public var upperCore: Int
    public var mobility: Int
    /// An interval session may fill a conditioning slot.
    public var intervals: Bool
    /// Suggested minutes are multiplied by this (0.7 = 30 % shorter).
    public var minutesScale: Double
    /// The team does not train (a break), so its weekly sessions are left out of the plan.
    public var teamPaused: Bool

    public init(strength: Int, conditioning: Int, upperCore: Int, mobility: Int, intervals: Bool,
                minutesScale: Double = 1, teamPaused: Bool = false) {
        self.strength = strength
        self.conditioning = conditioning
        self.upperCore = upperCore
        self.mobility = mobility
        self.intervals = intervals
        self.minutesScale = minutesScale
        self.teamPaused = teamPaused
    }

    public func count(_ slot: ActivitySlot) -> Int {
        switch slot {
        case .strength: strength
        case .conditioning: conditioning
        case .upperCore: upperCore
        case .mobility: mobility
        }
    }

    public var total: Int { ActivitySlot.allCases.reduce(0) { $0 + count($1) } }

    func scaled(_ minutes: Int) -> Int {
        guard minutesScale != 1 else { return minutes }
        return max(10, Int((Double(minutes) * minutesScale / 5).rounded()) * 5)
    }
}

public struct PlanWeek: Sendable, Hashable {
    /// 0-based.
    public var index: Int
    public var focus: PlanFocus
    public var target: PlanWeekTarget
}

/// The plan the player chose. Weeks follow calendar weeks starting with the one containing `start`.
public struct TrainingPlan: Codable, Sendable, Hashable {
    public var kind: TrainingPlanKind
    public var start: Date
    /// `nil` for an open-ended plan.
    public var weeks: Int?

    public init(kind: TrainingPlanKind, start: Date, weeks: Int?) {
        self.kind = kind
        self.start = start
        self.weeks = weeks
    }
}

/// A suggestion the player turned down; the same kind is not offered again for two weeks.
public struct PlanDismissal: Codable, Sendable, Hashable {
    public var kind: TrainingPlanKind
    public var day: Date

    public init(kind: TrainingPlanKind, day: Date) {
        self.kind = kind
        self.day = day
    }
}

public enum PlanEase: String, Sendable {
    /// One readiness sign is off today.
    case readinessOrange
    /// Several readiness signs are off today.
    case readinessRed
    /// This week's load is well above the player's usual.
    case load

    public func message(in language: AppLanguage = .current) -> String {
        let s = L10n.plans(language)
        switch self {
        case .readinessOrange: return s.easeOrange
        case .readinessRed: return s.easeRed
        case .load: return s.easeLoad
        }
    }
}

public struct PlanWeekProgress: Sendable, Hashable, Identifiable {
    public enum State: String, Sendable { case done, partial, missed, current, upcoming }

    public var index: Int
    public var start: Date
    public var focus: PlanFocus
    public var planned: Int
    public var done: Int
    public var skipped: Int
    public var state: State

    public var id: Int { index }
}

/// What the plan screens show for today.
public struct PlanSnapshot: Sendable {
    public var plan: TrainingPlan
    public var title: String
    /// 0-based; can exceed the last week when the plan is finished.
    public var weekIndex: Int
    public var week: PlanWeek
    /// The week's target after easing for readiness or load.
    public var target: PlanWeekTarget
    public var ease: PlanEase?
    public var isFinished: Bool
    public var weeks: [PlanWeekProgress]

    /// "Week 2 of 5", or "Week 3" for an open-ended plan.
    public func weekText(in language: AppLanguage = .current) -> String {
        let s = L10n.plans(language)
        return plan.weeks.map { s.weekOf(min(weekIndex, $0 - 1) + 1, $0) } ?? s.week(weekIndex + 1)
    }

    /// "Pre-season build-up · Week 2 of 5" for Today.
    public func todayLine(in language: AppLanguage = .current) -> String {
        isFinished ? "\(title) · \(L10n.plans(language).finished)" : "\(title) · \(weekText(in: language))"
    }
}

public struct PlanSuggestion: Sendable, Hashable {
    public var plan: TrainingPlan
    public var title: String
    public var reason: String
}

/// Week-by-week templates and their bookkeeping. The numbers are app defaults derived from the
/// sources in docs/research/WEEK_PLANNING.md, not a validated programme.
public enum TrainingPlanner {
    /// No match for longer than this counts as a break.
    static let breakDays = 21
    /// A first match at most this far away starts a pre-season.
    static let preseasonMaxDays = 49
    /// Pre-season takes about this long before the next match; the break plan ends then.
    static let preseasonLeadDays = 35
    /// This long without football suggests easing back in.
    static let comebackDays = 14
    /// A dismissed suggestion stays quiet this long.
    static let dismissalDays = 14
    /// Without a known next match, a calendar whose last match is older than this says nothing.
    static let staleCalendarDays = 70

    // MARK: Templates

    /// The week's target for a player whose team trains `teamPerWeek` times (ignored during a break).
    public static func week(_ kind: TrainingPlanKind, index: Int, of total: Int?, teamPerWeek: Int) -> PlanWeek {
        let t = PlanWeekTarget.self
        let focus: PlanFocus
        var target: PlanWeekTarget
        switch kind {
        case .preseason:
            let n = max(total ?? kind.defaultWeeks ?? 5, 2)
            if index >= n - 1 {
                focus = .sharpen
                target = t.init(strength: 1, conditioning: 1, upperCore: 0, mobility: 2, intervals: true, minutesScale: 0.7)
            } else if index == 0 {
                focus = .base
                target = t.init(strength: 1, conditioning: 2, upperCore: 1, mobility: 2, intervals: false, minutesScale: 0.8)
            } else if index == 1 && n >= 5 {
                focus = .base
                target = t.init(strength: 2, conditioning: 2, upperCore: 1, mobility: 2, intervals: false)
            } else {
                focus = .build
                target = t.init(strength: 2, conditioning: 2, upperCore: 1, mobility: 2, intervals: true)
            }
        case .inSeason:
            focus = .maintain
            target = t.init(strength: teamPerWeek >= 2 ? 1 : 2, conditioning: teamPerWeek >= 3 ? 0 : 1, upperCore: 1,
                            mobility: 2, intervals: teamPerWeek <= 1)
        case .seasonBreak:
            if index == 0 {
                focus = .recharge
                target = t.init(strength: 0, conditioning: 1, upperCore: 0, mobility: 2, intervals: false, minutesScale: 0.8,
                                teamPaused: true)
            } else {
                focus = .keepFit
                target = t.init(strength: 1, conditioning: 2, upperCore: 1, mobility: 1, intervals: true, teamPaused: true)
            }
        case .comeback:
            let n = max(total ?? kind.defaultWeeks ?? 3, 2)
            if index == 0 {
                focus = .easeIn
                target = t.init(strength: 1, conditioning: 1, upperCore: 0, mobility: 2, intervals: false, minutesScale: 0.7)
            } else if index >= n - 1 {
                focus = .backToNormal
                target = t.init(strength: 1, conditioning: 1, upperCore: 1, mobility: 2, intervals: true)
            } else {
                focus = .rebuild
                target = t.init(strength: 1, conditioning: 2, upperCore: 1, mobility: 2, intervals: false, minutesScale: 0.85)
            }
        }
        // Three or more team sessions already carry the running and the intensity.
        if !target.teamPaused && kind != .inSeason && teamPerWeek >= 3 {
            target.conditioning = max(0, target.conditioning - (teamPerWeek - 2))
            target.intervals = false
        }
        return PlanWeek(index: index, focus: focus, target: target)
    }

    /// Fewer and easier sessions while readiness is off or the load is well above usual. Strength keeps
    /// one session: once a week is the smallest dose that holds it.
    public static func ease(_ target: PlanWeekTarget, readiness: ReadinessLevel, loadWellAbove: Bool) -> (PlanWeekTarget, PlanEase?) {
        var t = target
        var ease: PlanEase?
        if loadWellAbove {
            t.conditioning = max(0, t.conditioning - 1)
            t.strength = min(t.strength, 1)
            t.intervals = false
            t.minutesScale *= 0.85
            ease = .load
        }
        switch readiness {
        case .red:
            t.conditioning = max(0, t.conditioning - (ease == nil ? 1 : 0))
            t.upperCore = 0
            t.intervals = false
            ease = .readinessRed
        case .orange:
            t.intervals = false
            if ease == nil { ease = .readinessOrange }
        case .green, .unknown:
            break
        }
        return (t, ease)
    }

    // MARK: Progress

    public static func snapshot(_ plan: TrainingPlan, today: Date, teamPerWeek: Int, readiness: ReadinessLevel,
                                loadWellAbove: Bool, log: [ActivityLogEntry], calendar: Calendar = Trends.weekCalendar(),
                                language: AppLanguage = .current) -> PlanSnapshot {
        let start = weekStart(plan.start, calendar)
        let current = weeksBetween(start, weekStart(today, calendar), calendar)
        let index = max(0, current)
        let finished = plan.weeks.map { index >= $0 } ?? false
        let week = Self.week(plan.kind, index: plan.weeks.map { min(index, $0 - 1) } ?? index, of: plan.weeks,
                             teamPerWeek: teamPerWeek)
        let (target, ease) = finished ? (week.target, nil) : Self.ease(week.target, readiness: readiness, loadWellAbove: loadWellAbove)

        let last = plan.weeks.map { $0 - 1 } ?? index + 1
        let first = plan.weeks == nil ? max(0, index - 7) : 0
        let weeks: [PlanWeekProgress] = first > last ? [] : (first...last).compactMap { i in
            guard let weekDay = calendar.date(byAdding: .weekOfYear, value: i, to: start) else { return nil }
            let template = Self.week(plan.kind, index: i, of: plan.weeks, teamPerWeek: teamPerWeek)
            let goal = i == index ? target : template.target
            let entries = log.filter { weekStart($0.day, calendar) == weekDay }
            var done = 0
            for slot in ActivitySlot.allCases {
                done += min(goal.count(slot), entries.filter { $0.done && $0.kind.slot == slot }.count)
            }
            let skipped = min(max(0, goal.total - done), entries.filter { !$0.done }.count)
            let state: PlanWeekProgress.State
            if i == index && !finished {
                state = .current
            } else if i > index {
                state = .upcoming
            } else if done >= goal.total {
                state = .done
            } else {
                state = done > 0 ? .partial : .missed
            }
            return PlanWeekProgress(index: i, start: weekDay, focus: template.focus, planned: goal.total, done: done,
                                    skipped: skipped, state: state)
        }
        return PlanSnapshot(plan: plan, title: title(plan, calendar: calendar, language: language), weekIndex: index,
                            week: week, target: target, ease: ease, isFinished: finished, weeks: weeks)
    }

    public static func title(_ plan: TrainingPlan, calendar: Calendar = .current, language: AppLanguage = .current) -> String {
        title(plan.kind, start: plan.start, calendar: calendar, language: language)
    }

    /// The break is called a winter break when it starts between November and March.
    public static func title(_ kind: TrainingPlanKind, start: Date, calendar: Calendar = .current,
                             language: AppLanguage = .current) -> String {
        let s = L10n.plans(language)
        guard kind == .seasonBreak else { return s.titles[kind] ?? kind.rawValue }
        let month = calendar.component(.month, from: start)
        return [11, 12, 1, 2, 3].contains(month) ? s.titleWinterBreak : s.titleOffSeason
    }

    // MARK: Suggestion from the fixtures

    /// The plan that fits the fixture calendar, or `nil` when it already runs, was turned down lately
    /// or the calendar does not tell. `lastFootball` is the last recorded training or match.
    public static func suggest(today: Date, fixtures: [Fixture], recordedMatches: [Date], lastFootball: Date?,
                               current: TrainingPlan?, dismissed: PlanDismissal?, calendar: Calendar = Trends.weekCalendar(),
                               language: AppLanguage = .current) -> PlanSuggestion? {
        let s = L10n.plans(language)
        let day = calendar.startOfDay(for: today)
        let matchDays = Set(fixtures.map { calendar.startOfDay(for: $0.kickoff) } + recordedMatches.map { calendar.startOfDay(for: $0) })
        let next = matchDays.filter { $0 >= day }.min()
        let last = matchDays.filter { $0 < day }.max()
        let toNext = next.map { days(day, $0, calendar) }
        let sinceLast = last.map { days($0, day, calendar) }
        let sinceFootball = lastFootball.map { days(calendar.startOfDay(for: $0), day, calendar) }
        let thisWeek = weekStart(day, calendar)

        let plan: TrainingPlan
        let reason: String
        if let toNext, toNext <= breakDays {
            if let sinceFootball, sinceFootball >= comebackDays {
                let weeks = min(max(sinceFootball / 7, TrainingPlanKind.comebackWeeks.lowerBound), TrainingPlanKind.comebackWeeks.upperBound)
                plan = TrainingPlan(kind: .comeback, start: thisWeek, weeks: weeks)
                reason = s.reasonComeback(sinceFootball, weeks)
            } else {
                plan = TrainingPlan(kind: .inSeason, start: thisWeek, weeks: nil)
                reason = s.reasonInSeason
            }
        } else if let toNext, toNext <= preseasonMaxDays, let next {
            let range = TrainingPlanKind.preseasonWeeks
            let weeks = min(max(weeksBetween(thisWeek, weekStart(next, calendar), calendar), range.lowerBound), range.upperBound)
            plan = TrainingPlan(kind: .preseason, start: thisWeek, weeks: weeks)
            reason = s.reasonPreseason(weeks)
        } else if let toNext {
            let weeks = max(1, (toNext - preseasonLeadDays) / 7)
            plan = TrainingPlan(kind: .seasonBreak, start: thisWeek, weeks: weeks)
            reason = s.reasonBreakUntil(toNext / 7)
        } else if let sinceLast, sinceLast <= staleCalendarDays {
            plan = TrainingPlan(kind: .seasonBreak, start: thisWeek, weeks: nil)
            reason = s.reasonBreak
        } else {
            return nil
        }

        if let current {
            let index = weeksBetween(weekStart(current.start, calendar), thisWeek, calendar)
            let running = current.weeks.map { index < $0 } ?? true
            if current.kind == plan.kind && running { return nil }
            // A finite plan runs to its end; only open-ended ones give way to the next phase.
            if running && current.weeks != nil { return nil }
        }
        if let dismissed, dismissed.kind == plan.kind, days(calendar.startOfDay(for: dismissed.day), day, calendar) < dismissalDays {
            return nil
        }
        return PlanSuggestion(plan: plan, title: title(plan, calendar: calendar, language: language), reason: reason)
    }

    // MARK: Calendar helpers

    static func weekStart(_ date: Date, _ calendar: Calendar) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    static func weeksBetween(_ a: Date, _ b: Date, _ calendar: Calendar) -> Int {
        Int((Double(days(a, b, calendar)) / 7).rounded(.down))
    }

    static func days(_ a: Date, _ b: Date, _ calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
    }
}
