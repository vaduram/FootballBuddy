import Foundation

// Readiness-driven adjustment (docs/research/algorithms/PLANNING.md R13): today's traffic light stays the
// daily rule, a trend layer looks at the last mornings, and one graded step eases the day advice, the week
// plan and the training plan alike. The check-in is the most sensitive marker (Saw 2016) and perceived
// fatigue follows daily high-intensity load (Thorpe 2015); the trend thresholds are app defaults.

/// The last mornings' readiness, oldest first, today last.
public struct ReadinessTrend: Sendable, Hashable {
    public var mornings: [ReadinessLevel]

    public init(mornings: [ReadinessLevel]) {
        self.mornings = mornings
    }

    /// R13 (app defaults): red on two mornings in a row; orange or red on ≥ 3 of the last 5.
    public static let offMorningsWindow = 5
    public static let offMorningsLimit = 3

    public var redTwoMornings: Bool {
        mornings.count >= 2 && mornings.suffix(2).allSatisfy { $0 == .red }
    }

    public var offMornings: Int {
        mornings.suffix(Self.offMorningsWindow).filter { $0 == .orange || $0 == .red }.count
    }

    public var lighterWeek: Bool { offMornings >= Self.offMorningsLimit }

    /// Levels for the `days` mornings up to `today`, from the per-day map the app builds; missing days are unknown.
    public static func from(_ levels: [Date: ReadinessLevel], today: Date, days: Int = offMorningsWindow,
                            calendar: Calendar) -> ReadinessTrend {
        let day = calendar.startOfDay(for: today)
        return ReadinessTrend(mornings: (0..<days).reversed().map { back in
            calendar.date(byAdding: .day, value: -back, to: day).flatMap { levels[$0] } ?? .unknown
        })
    }
}

/// One graded step for today, shared by the day advice, the week plan's extras and the training plan.
public struct TrainingAdjustment: Sendable, Hashable {
    /// Each step keeps everything the previous one removed (PLANNING.md R13, "remove the hardest extras first,
    /// then shorten").
    public enum Step: Int, Sendable, Comparable {
        case none
        /// Intervals out.
        case noIntervals
        /// Also a conditioning session and a second strength session out, sessions 15 % shorter.
        case fewer
        /// Strength once and mobility only, sessions 30 % shorter.
        case minimal

        public static func < (a: Step, b: Step) -> Bool { a.rawValue < b.rawValue }
    }

    public enum Cause: Sendable, Hashable {
        case orangeToday
        case redToday
        case loadWellAbove
        /// Orange or red on this many of the last five mornings.
        case offMornings(Int)
        case redTwoMornings

        var isOffMornings: Bool {
            if case .offMornings = self { return true }
            return false
        }

        var step: Step {
            switch self {
            case .orangeToday: .noIntervals
            case .redToday, .loadWellAbove, .offMornings: .fewer
            case .redTwoMornings: .minimal
            }
        }
    }

    public var step: Step
    /// Strongest first.
    public var causes: [Cause]
    /// Two weeks clearly under the usual load with nothing off: add work back (R13).
    public var addBack: Bool

    public static let none = TrainingAdjustment(step: .none, causes: [], addBack: false)

    /// R13 under-load (app defaults): the last 14 days below 0.7 × two usual weeks.
    public static let underLoadDays = 14
    public static let underLoadShare = 0.7

    public static func decide(readiness: ReadinessLevel, trend: ReadinessTrend? = nil, loadWellAbove: Bool,
                              underLoaded: Bool = false) -> TrainingAdjustment {
        var causes: [Cause] = []
        if trend?.redTwoMornings == true { causes.append(.redTwoMornings) }
        switch readiness {
        case .red: causes.append(.redToday)
        case .orange: causes.append(.orangeToday)
        case .green, .unknown: break
        }
        if loadWellAbove { causes.append(.loadWellAbove) }
        if let trend, trend.lighterWeek { causes.append(.offMornings(trend.offMornings)) }
        causes.sort { $0.step > $1.step }
        let step = causes.first?.step ?? .none
        let quiet = (trend?.mornings.suffix(3).allSatisfy { $0 != .red } ?? true) && readiness == .green
        return TrainingAdjustment(step: step, causes: causes, addBack: step == .none && underLoaded && quiet)
    }

    /// The last 14 days (today included) under 0.7 × two usual weeks; `false` while the usual week is unknown.
    public static func underLoaded(_ loads: [SessionLoad], usualWeek: Double?, now: Date, calendar: Calendar) -> Bool {
        guard let usualWeek, usualWeek > 0,
              let start = calendar.date(byAdding: .day, value: -(underLoadDays - 1), to: calendar.startOfDay(for: now)) else { return false }
        let sum = loads.filter { $0.start >= start && $0.start <= now }.reduce(0) { $0 + $1.load }
        return sum < underLoadShare * usualWeek * Double(underLoadDays) / 7
    }

    /// The app's under-load check: the 14 days and the usual week both from the same `loads`, rated and estimated
    /// sessions and logged extras (LOAD.md 3.2 D(day); 3.7: a missing rating must not read as low load). The usual week
    /// is their mean 7-day load over the load card's window (days 8–35 back); `trend` only gates it, so nothing comes
    /// back while the load card has no usual week.
    public static func underLoaded(_ loads: [SessionLoad], trend: LoadTrend, now: Date, calendar: Calendar) -> Bool {
        guard trend.comparableUsual != nil else { return false }
        return underLoaded(loads, usualWeek: usualWeek(loads, now: now, calendar: calendar), now: now, calendar: calendar)
    }

    /// Mean 7-day load of days 8–35 back (the load card's usual window) from these loads.
    static func usualWeek(_ loads: [SessionLoad], now: Date, calendar: Calendar) -> Double {
        let today = calendar.startOfDay(for: now)
        guard let recentStart = calendar.date(byAdding: .day, value: -(ReadinessCalculator.loadRecentDays - 1), to: today),
              let usualStart = calendar.date(byAdding: .day, value: -7 * ReadinessCalculator.loadUsualWeeks, to: recentStart) else {
            return 0
        }
        return loads.filter { $0.start >= usualStart && $0.start < recentStart }.reduce(0) { $0 + $1.load }
            / Double(ReadinessCalculator.loadUsualWeeks)
    }

    /// Under-load brings work back only without a break or illness flag (LOAD.md 3.7, WORKOUTS.md 3.2 B): not
    /// while a comeback or break plan runs (`running`), and not after a day marked ill in the under-load window.
    public func respectingBreaks(running kind: TrainingPlanKind?, wellness: [WellnessEntry], now: Date,
                                 calendar: Calendar) -> TrainingAdjustment {
        guard addBack else { return self }
        let start = calendar.date(byAdding: .day, value: -(Self.underLoadDays - 1), to: calendar.startOfDay(for: now)) ?? now
        let ill = wellness.contains { $0.ill == true && Days.noon($0.day) >= start && calendar.storedDay($0.day) <= now }
        var copy = self
        copy.addBack = !(ill || kind == .comeback || kind == .seasonBreak)
        return copy
    }

    /// Before an important match the taper decides the week (PLANNING.md R7): no work comes back in its 7 days, so the
    /// day advice, the week plan and the library show the taper alone. `daysToImportantMatch`: days to the next match
    /// when the player marked it important.
    public func respectingTaper(daysToImportantMatch days: Int?) -> TrainingAdjustment {
        guard addBack, let days, (1...MatchTaper.windowDays).contains(days) else { return self }
        var copy = self
        copy.addBack = false
        return copy
    }

    /// The week's extras after this step. Strength keeps one session: once a week is the smallest dose that holds it.
    /// `focus`: the plan week's; a pre-season base week keeps intervals out even when work comes back (PLANNING.md R8).
    public func apply(_ target: PlanWeekTarget, focus: PlanFocus? = nil) -> PlanWeekTarget {
        var t = target
        if addBack {
            t.conditioning = min(2, t.conditioning + 1)
            if focus != .base { t.intervals = true }
            return t
        }
        if step >= .noIntervals {
            t.intervals = false
            t.hardSessions = 0
        }
        if step >= .fewer {
            t.conditioning = max(0, t.conditioning - 1)
            t.strength = min(t.strength, 1)
            t.minutesScale *= 0.85
        }
        if step >= .minimal {
            t.conditioning = 0
            t.upperCore = 0
            t.minutesScale = target.minutesScale * 0.7
        }
        return t
    }

    /// The message the plan shows; `nil` when nothing changed.
    public var planEase: PlanEase? {
        if addBack { return .addBack }
        switch causes.first {
        case .redTwoMornings?: return .redTwoMornings
        case .offMornings?: return .offMornings
        case .redToday?: return .readinessRed
        case .loadWellAbove?: return .load
        case .orangeToday?: return .readinessOrange
        case nil: return nil
        }
    }

    /// Hard extras (gym strength, intervals) stay out of the week plan for this many days from today.
    public var hardExtrasOffDays: Int {
        causes.contains { $0 == .redTwoMornings || $0.isOffMornings } ? 3 : 0
    }
}

extension ReadinessCalculator {
    /// Each morning's level from `start` to `input.now`, keyed by the start of the day: the signs as the Today
    /// light counts them (past days with the whole day's data), red on a day marked ill. For the plan gate and
    /// the readiness trend, so the notes `evaluate` adds are not computed.
    public static func levels(_ input: ReadinessInput, from start: Date, calendar: Calendar) -> [Date: ReadinessLevel] {
        levels(input, on: mornings(from: start, to: input.now, calendar: calendar), calendar: calendar)
    }

    /// The same for chosen mornings only; days after `input.now` are left out.
    public static func levels(_ input: ReadinessInput, on days: [Date], calendar: Calendar) -> [Date: ReadinessLevel] {
        let context = input.context(calendar: calendar)
        let today = calendar.startOfDay(for: input.now)
        var result: [Date: ReadinessLevel] = [:]
        for day in Set(days.map { calendar.startOfDay(for: $0) }) where day <= today {
            result[day] = level(input, on: day, today: today, context: context, calendar: calendar)
        }
        return result
    }

    /// `levels(_:from:calendar:)` with the past mornings kept in `memory` (PERFORMANCE.md V8). A past morning is judged
    /// at 23:59 of its day and never reads `input.now`, so its level holds while the data, the matches over by now, the
    /// calendar and the language stay the same; today's level reads the clock and is worked out on every call.
    public static func levels(_ input: ReadinessInput, from start: Date, calendar: Calendar,
                              memory: inout ReadinessLevelMemory) -> [Date: ReadinessLevel] {
        let key = input.pastMorningsKey(calendar: calendar, language: .current)
        if memory.key != key { memory = ReadinessLevelMemory(key: key) }
        let today = calendar.startOfDay(for: input.now)
        var context: ReadinessContext?
        var result: [Date: ReadinessLevel] = [:]
        for day in Set(mornings(from: start, to: input.now, calendar: calendar).map { calendar.startOfDay(for: $0) })
        where day <= today {
            if day < today, let known = memory.levels[day] {
                result[day] = known
                continue
            }
            let shared = context ?? input.context(calendar: calendar)
            context = shared
            let level = level(input, on: day, today: today, context: shared, calendar: calendar)
            result[day] = level
            if day < today { memory.levels[day] = level }
        }
        return result
    }

    static func mornings(from start: Date, to now: Date, calendar: Calendar) -> [Date] {
        let today = calendar.startOfDay(for: now)
        var day = calendar.startOfDay(for: start)
        var days: [Date] = []
        while day <= today {
            days.append(day)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return days
    }

    static func level(_ input: ReadinessInput, on day: Date, today: Date, context: ReadinessContext,
                      calendar: Calendar) -> ReadinessLevel {
        let date = day == today ? input.now : calendar.clockTime(24 * 60 - 1, on: day) ?? day
        let ill = input.wellness.contains { $0.ill == true && calendar.isStoredDay($0.day, sameDayAs: day) }
        return ill ? .red : readiness(components(input, at: date, context: context, calendar: calendar)).level
    }
}

/// The past mornings' levels that `ReadinessCalculator.levels(_:from:calendar:memory:)` keeps between calls, with the
/// key they were worked out under.
public struct ReadinessLevelMemory: Sendable {
    var key: ReadinessInput.Key?
    var levels: [Date: ReadinessLevel] = [:]

    public init() {}

    init(key: ReadinessInput.Key) {
        self.key = key
    }
}

extension WorkoutProgression {
    /// The red mornings the progression gate reads (WORKOUTS.md 3.6, "no red readiness on the following
    /// morning"): only the mornings after logged library workouts are judged, so the whole log stays cheap.
    public static func redMornings(after log: [ActivityLogEntry], readiness input: ReadinessInput,
                                   calendar: Calendar) -> Set<Date> {
        let mornings = log.filter { $0.done && ($0.workout != nil || $0.gym != nil) }
            .compactMap { calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: $0.day(in: calendar))) }
        return Set(ReadinessCalculator.levels(input, on: mornings, calendar: calendar).filter { $0.value == .red }.keys)
    }
}

extension ReadinessTrend {
    /// The week plan's days after the trend: no gym strength or intervals on the first `days` days.
    public static func withoutHardExtras(_ week: [PlannedDay], days: Int, note: String) -> [PlannedDay] {
        guard days > 0 else { return week }
        return week.enumerated().map { i, planned in
            guard i < days else { return planned }
            var copy = planned
            let kept = planned.suggestions.filter { $0.kind != .gymStrength && $0.kind != .intervals }
            if kept.count != planned.suggestions.count {
                copy.suggestions = kept
                if kept.isEmpty && !planned.isMatchDay { copy.note = note }
            }
            return copy
        }
    }
}
