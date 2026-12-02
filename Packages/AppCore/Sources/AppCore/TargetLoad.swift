import Foundation

// Today's load target (effort × minutes) for the day type DayPlanner suggests. Method and sources:
// docs/research/DAY_PLANNING.md, section 1. The bands are our choice, not validated thresholds.

/// A load range for today plus one way to reach it ("about 70 min at effort 7–8").
public struct LoadTarget: Sendable, Equatable {
    public enum Basis: Sendable, Equatable {
        /// Median of the player's rated sessions on the same kind of day of the match week.
        case sameKindOfDay(sessions: Int)
        /// Median of the player's rated training sessions of the last six weeks.
        case usualSession(sessions: Int)
        /// Fewer than three rated sessions: a typical amateur session.
        case typical
    }

    public var type: TrainingType
    public var low: Int
    public var high: Int
    public var minutes: Int
    public var effort: ClosedRange<Int>
    public var basis: Basis
    /// Several readiness signs were off, so the upper half of the range was dropped.
    public var lowered: Bool
    /// Minutes above 80 % of heart-rate reserve that fit the day (LOAD.md 3.4); `nil` without heart rate.
    public var hardMinutes: ClosedRange<Int>? = nil
    /// High-speed running in match equivalents; `nil` until three own matches set the reference.
    public var highSpeed: ClosedRange<Double>? = nil
    /// The week's budget stepped the day down or trimmed the range.
    public var budget: WeeklyBudget? = nil
    /// The hard-day streak or leftover fatigue lowered the day type given to the plan.
    public var fatigueLowered = false
    /// The 7 days before an important match trimmed the range (PLANNING.md R7).
    public var taper: TaperBudget? = nil
    /// A team session on MD-2/MD-1: the ceiling for the player's own effort and its share of the main day in %.
    public var teamCeiling: Int? = nil
    public var teamCeilingPercent: Int? = nil

    public func headline(language: AppLanguage = .current) -> String {
        let s = L10n.plan(language)
        return type == .recovery ? s.targetRest(high) : s.targetRange(low, high)
    }

    public func hint(language: AppLanguage = .current) -> String {
        let s = L10n.plan(language)
        return type == .recovery ? s.targetRestHint(minutes) : s.targetHint(minutes, effort.lowerBound, effort.upperBound)
    }

    /// Where the range comes from, then the readiness note when it applied.
    public func basisLines(language: AppLanguage = .current) -> [String] {
        let s = L10n.plan(language)
        let basisText = switch basis {
        case .sameKindOfDay(let n): s.basisSameDay(n)
        case .usualSession(let n): s.basisUsual(n)
        case .typical: s.basisTypical
        }
        var lines = lowered ? [basisText, s.targetLowered] : [basisText]
        let l = L10n.load(language)
        if fatigueLowered { lines.append(l.fatigueLowered) }
        let p = L10n.planning(language)
        if let budget, budget.lowered {
            lines.append(budget.planGoal
                ? p.budgetOverPlan(Int(budget.projected.rounded()), Int(budget.limit.rounded()))
                : l.budgetLowered(Int(budget.projected.rounded()), Int(budget.usualWeek.rounded())))
        }
        if let teamCeiling, let teamCeilingPercent { lines.append(p.teamCeiling(teamCeiling, teamCeilingPercent)) }
        if let taper, taper.trimmed { lines.append(p.taperTrimmed(Int(taper.projected.rounded()), Int(taper.limit.rounded()))) }
        return lines
    }

    /// "no more than 5 hard minutes, high-speed running up to 0.15 of a typical match"; `nil` without data.
    public func intensityHint(language: AppLanguage = .current) -> String? {
        let l = L10n.load(language)
        var parts: [String] = []
        if let hardMinutes {
            if hardMinutes.upperBound == 0 {
                parts.append(l.hardMinutesNone)
            } else if hardMinutes.lowerBound > 0 {
                parts.append(l.hardMinutesRange(hardMinutes.lowerBound, hardMinutes.upperBound))
            } else {
                parts.append(type == .activation ? l.hardMinutesBursts(hardMinutes.upperBound) : l.hardMinutesMax(hardMinutes.upperBound))
            }
        }
        if let highSpeed, highSpeed.upperBound > 0 {
            let high = LoadText.decimal(highSpeed.upperBound, digits: 2, language: language)
            parts.append(highSpeed.lowerBound > 0
                ? l.highSpeedRange(LoadText.decimal(highSpeed.lowerBound, digits: 2, language: language), high)
                : l.highSpeedMax(high))
        }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}

/// The week's budget (LOAD.md 3.4 step 3, PLANNING.md R2): what the calendar week already holds, today's
/// upper bound and the team sessions still scheduled, against 1.3 x the usual week. Here effort x minutes
/// adds up linearly, so four light sessions really are worth two hard ones.
public struct WeeklyBudget: Sendable, Equatable {
    /// Effort x minutes from Monday to yesterday, rated and estimated.
    public var done: Double
    /// Usual sessions x team trainings from tomorrow to Sunday, match days left out (LOAD.md 3.4).
    public var planned: Double
    public var usualWeek: Double
    public var limit: Double
    /// done + today's upper bound + planned, before any change.
    public var projected: Double
    public var lowered: Bool
    /// The limit comes from the training plan: its weekly goal (PLANNING.md R8, R11), or 1.3 x the usual week scaled by
    /// the plan week's factor (a sharpen or ease-in week). The text then quotes the limit, not the usual week.
    public var planGoal = false

    /// App default, the same "clearly above usual" line as elsewhere; a description, not a zone.
    public static let wellAbove = ReadinessCalculator.wellAboveUsualLoad

    /// LOAD.md 3.4 (inferred): build weeks of a pre-season 1.1, its sharpen week 0.6 (taper volume
    /// -41 to -60 %, Bosquet 2007), the first comeback week 0.7, otherwise 1.0.
    public static func planFactor(_ focus: PlanFocus?) -> Double {
        switch focus {
        case .build: 1.1
        case .sharpen: 0.6
        case .easeIn: 0.7
        default: 1.0
        }
    }
}

/// What the target needs beyond the day type: memory of the last days, the team schedule, the usual week.
public struct TargetContext: Sendable {
    public var memory: TrainingMemory
    public var readiness: Readiness?
    public var schedule: WeeklySchedule?
    /// The usual week the load card shows; the budget needs it.
    public var usualWeek: Double?
    public var planFactor: Double
    /// The training plan's weekly goal (upper bound); when set it is the budget line instead of 1.3 x the usual
    /// week x `planFactor` (PLANNING.md R8, R11: anchored to the pre-break week, not to the detrained recent one).
    public var weekLimit: Double?
    /// Match days the player marked as important (PLANNING.md R7).
    public var importantMatches: [Date] = []
    /// The pain log asks for no training at all (an emergency answer or a knock to the head): no load to aim for.
    public var noTraining = false

    public init(memory: TrainingMemory, readiness: Readiness? = nil, schedule: WeeklySchedule? = nil, usualWeek: Double? = nil,
                planFactor: Double = 1) {
        self.memory = memory
        self.readiness = readiness
        self.schedule = schedule
        self.usualWeek = usualWeek
        self.planFactor = planFactor
    }
}

/// How today's sessions compare with the target.
public enum LoadOutcome: Sendable, Equatable {
    case under(Int)
    case onTarget(Int)
    case over(Int)
    /// A session today has no effort rating, so its load is unknown.
    case needsEffort

    public func text(language: AppLanguage = .current) -> String {
        let s = L10n.plan(language)
        return switch self {
        case .under(let load): s.outcomeUnder(load)
        case .onTarget(let load): s.outcomeOnTarget(load)
        case .over(let load): s.outcomeOver(load)
        case .needsEffort: s.outcomeNeedsEffort
        }
    }
}

public enum TargetLoad {
    public static let historyDays = 42
    public static let minimumSessions = 3
    /// Effort 6 × 75 minutes: an ordinary amateur team session, used until three sessions are rated.
    public static let typicalSessionLoad = 450.0
    public static let typicalSessionMinutes = 75.0
    /// The player's own same-day median is used ± this share, inside the day type's band.
    static let personalSpread = 0.15
    static let recoveryMaxMinutes = 30

    struct Band {
        var factors: ClosedRange<Double>
        var effort: ClosedRange<Int>
    }

    /// Shares of the player's usual session and the effort that goes with each day type.
    static func band(_ type: TrainingType) -> Band? {
        switch type {
        case .main: Band(factors: 1.0...1.25, effort: 7...8)
        case .moderate: Band(factors: 0.75...1.0, effort: 5...6)
        case .light: Band(factors: 0.45...0.7, effort: 3...4)
        case .activation: Band(factors: 0.3...0.5, effort: 4...5)
        case .recovery: Band(factors: 0...0.15, effort: 1...2)
        case .matchDay: nil
        }
    }

    /// `matchDays` are kickoffs and recorded matches, past and future: they sort earlier sessions
    /// into the same day types the planner uses. `nil` on a match day or after a match today, and on a day that rests
    /// outright: marked ill ("rest today", as the advice and the library say) or no training after the pain log.
    public static func plan(for planned: TrainingType, readiness: ReadinessLevel, sessions: [SessionSummary],
                            matchDays: [Date], now: Date, calendar: Calendar, context: TargetContext? = nil) -> LoadTarget? {
        if context?.readiness?.ill == true || context?.noTraining == true { return nil }
        var type = planned
        var fatigueLowered = false
        if let context, type != .matchDay,
           let call = RestDayCall.decide(context.memory, readiness: context.readiness ?? Readiness(level: readiness, components: [])),
           call.ceiling.intensity < type.intensity {
            type = call.ceiling
            fatigueLowered = true
        }
        guard var band = band(type) else { return nil }
        if sessions.contains(where: { $0.kind == .match && calendar.isDate($0.startDate, inSameDayAs: now) }) {
            return nil
        }
        let today = calendar.startOfDay(for: now)
        guard let start = calendar.date(byAdding: .day, value: -historyDays, to: today) else { return nil }
        let rated = sessions.filter {
            $0.kind == .training && ($0.load ?? 0) > 0 && $0.startDate >= start && $0.startDate < today
        }

        let usualLoad: Double
        let usualMinutes: Double
        var basis: LoadTarget.Basis
        if rated.count >= minimumSessions, let load = Stats.median(rated.compactMap(\.load)),
           let minutes = Stats.median(rated.map { $0.activeSeconds / 60 }) {
            usualLoad = load
            usualMinutes = minutes
            basis = .usualSession(sessions: rated.count)
        } else {
            usualLoad = typicalSessionLoad
            usualMinutes = typicalSessionMinutes
            basis = .typical
        }
        var low = band.factors.lowerBound * usualLoad
        var high = band.factors.upperBound * usualLoad

        var budget: WeeklyBudget?
        if let context, type != .recovery, let usualWeek = context.usualWeek.flatMap({ $0 > 0 ? $0 : nil }) ?? context.weekLimit {
            budget = weeklyBudget(context, usualWeek: usualWeek, usualLoad: usualLoad, high: high,
                                  matchDays: Set(matchDays.map { calendar.startOfDay(for: $0) }), now: now, calendar: calendar)
            if let b = budget, b.lowered {
                type = type.oneStepDown
                if let lower = Self.band(type) {
                    band = lower
                    low = band.factors.lowerBound * usualLoad
                    high = band.factors.upperBound * usualLoad
                }
                // PLANNING.md R2: the room left in the week can only shrink the range.
                high = max(low, min(high, b.limit - b.done - b.planned))
            }
        }

        let matchStarts = Set(matchDays.map { calendar.startOfDay(for: $0) })
        let sameKind = rated.filter { dayType(of: $0.startDate, matchDays: matchStarts, calendar: calendar) == type }
        if basis != .typical, budget?.lowered != true, sameKind.count >= minimumSessions, let median = Stats.median(sameKind.compactMap(\.load)) {
            let personalLow = max(low, median * (1 - personalSpread))
            let personalHigh = min(high, median * (1 + personalSpread))
            if personalHigh - personalLow >= 0.1 * usualLoad {
                low = personalLow
                high = personalHigh
                basis = .sameKindOfDay(sessions: sameKind.count)
            }
        }

        var teamCeiling: (load: Double, share: Double)?
        var taper: TaperBudget?
        if let context {
            let futureMatches = matchStarts.filter { $0 > today }
            let toMatch = futureMatches.min().flatMap { calendar.dateComponents([.day], from: today, to: $0).day }
            if let schedule = context.schedule, !schedule.sessions(on: today, calendar: calendar).isEmpty,
               let share = MatchTaper.teamCeilingShare(toMatch: toMatch) {
                // PLANNING.md R2/R7: MD-2 and MD-1 team sessions at most 0.8 / 0.65 x the player's main day.
                let main = MatchTaper.mainDayMedian(rated: rated, matchDays: matchStarts, usualLoad: usualLoad, calendar: calendar)
                let ceiling = share * main
                if type == planned && (type == .moderate || type == .activation) {
                    low = MatchTaper.ceilingFloor * ceiling
                    high = ceiling
                } else {
                    high = min(high, ceiling)
                    low = min(low, high)
                }
                teamCeiling = (ceiling, share)
            }
            if let usualWeek = context.usualWeek, usualWeek > 0, type != .recovery, let next = futureMatches.min(),
               MatchTaper.isImportant(next, important: context.importantMatches, calendar: calendar),
               let b = MatchTaper.budget(memory: context.memory, schedule: context.schedule, usualWeek: usualWeek, usualLoad: usualLoad,
                                         high: high, match: next, matchDays: matchStarts, now: now, calendar: calendar) {
                // Intensity kept: the day type stays, only the range shrinks to the room left before the match.
                if b.trimmed { high = max(low, min(high, b.limit - b.done - b.planned)) }
                taper = b
            }
        }

        let lowered = readiness == .red
        if lowered {
            high = (low + high) / 2
        }

        let roundedLow = Int((low / 10).rounded(.down)) * 10
        let roundedHigh = max(roundedLow + 10, Int((high / 10).rounded()) * 10)
        let effortMid = Double(band.effort.lowerBound + band.effort.upperBound) / 2
        let longest = type == .recovery ? recoveryMaxMinutes : max(60, roundToFive(usualMinutes * 1.1))
        let minutes = min(longest, max(15, roundToFive((low + high) / 2 / effortMid)))
        var target = LoadTarget(type: type, low: roundedLow, high: roundedHigh, minutes: minutes, effort: band.effort,
                                basis: basis, lowered: lowered)
        if let memory = context?.memory {
            target.fatigueLowered = fatigueLowered
            target.budget = budget
            target.taper = taper
            if let teamCeiling {
                target.teamCeiling = Int((teamCeiling.load / 10).rounded()) * 10
                target.teamCeilingPercent = Int((teamCeiling.share * 100).rounded())
            }
            if memory.hasHeartRate { target.hardMinutes = hardMinutesHint(type) }
            if memory.hasMatchReference { target.highSpeed = highSpeedHint(type) }
        }
        return target
    }

    /// LOAD.md 3.4 step 4 (inferred bands): hard minutes and high-speed running per day type.
    static func hardMinutesHint(_ type: TrainingType) -> ClosedRange<Int>? {
        switch type {
        case .main: 10...25
        case .moderate: 5...12
        case .light, .activation: 0...5
        case .recovery: 0...0
        case .matchDay: nil
        }
    }

    static func highSpeedHint(_ type: TrainingType) -> ClosedRange<Double>? {
        switch type {
        case .main: 0.3...0.6
        case .moderate: 0...0.3
        case .light: 0...0.15
        case .activation: 0...0.1
        case .recovery: 0...0
        case .matchDay: nil
        }
    }

    static func weeklyBudget(_ context: TargetContext, usualWeek: Double, usualLoad: Double, high: Double,
                             matchDays: Set<Date>, now: Date, calendar: Calendar) -> WeeklyBudget? {
        let weekCalendar = Trends.weekCalendar(timeZone: calendar.timeZone)
        guard let week = weekCalendar.dateInterval(of: .weekOfYear, for: now) else { return nil }
        let today = calendar.startOfDay(for: now)
        let done = context.memory.loads.filter { $0.start >= week.start && $0.start < today }.reduce(0) { $0 + $1.load }
        var planned = 0.0
        if let schedule = context.schedule {
            var day = calendar.date(byAdding: .day, value: 1, to: today) ?? week.end
            while day < week.end {
                if !matchDays.contains(day) {
                    planned += Double(schedule.sessions(on: day, calendar: calendar).count) * usualLoad
                }
                day = calendar.date(byAdding: .day, value: 1, to: day) ?? week.end
            }
        }
        let limit = context.weekLimit ?? WeeklyBudget.wellAbove * usualWeek * context.planFactor
        let projected = done + high + planned
        return WeeklyBudget(done: done, planned: planned, usualWeek: usualWeek, limit: limit, projected: projected,
                            lowered: projected > limit, planGoal: context.weekLimit != nil || context.planFactor != 1)
    }

    /// Today's training sessions against the target; `nil` until there is one.
    public static func outcome(_ target: LoadTarget, sessions: [SessionSummary], now: Date, calendar: Calendar) -> LoadOutcome? {
        let today = sessions.filter { $0.kind == .training && calendar.isDate($0.startDate, inSameDayAs: now) }
        guard !today.isEmpty else { return nil }
        let loads = today.compactMap(\.load)
        guard loads.count == today.count else { return .needsEffort }
        let total = Int(loads.reduce(0, +).rounded())
        if total < target.low { return .under(total) }
        if total > target.high { return .over(total) }
        return .onTarget(total)
    }

    /// The planner's schedule rules for a day that already passed (no readiness, no congestion).
    static func dayType(of date: Date, matchDays: Set<Date>, calendar: Calendar) -> TrainingType? {
        let day = calendar.startOfDay(for: date)
        guard !matchDays.contains(day) else { return nil }
        let since = matchDays.filter { $0 < day }.max().flatMap { calendar.dateComponents([.day], from: $0, to: day).day }
        let to = matchDays.filter { $0 > day }.min().flatMap { calendar.dateComponents([.day], from: day, to: $0).day }
        if since == 1 { return .recovery }
        if to == 1 { return .activation }
        if since == 2 { return .light }
        if to == 2 { return .moderate }
        return .main
    }

    private static func roundToFive(_ value: Double) -> Int {
        Int((value / 5).rounded()) * 5
    }
}
