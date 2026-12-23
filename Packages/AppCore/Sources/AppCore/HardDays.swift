import Foundation

// Hard days and the planner's memory of the last days (docs/research/algorithms/PLANNING.md B2, B3,
// R1, R3, R4). Load counts how much; hard days count how hard. Light days add load, never hard days.
// The streak limits come from the residual-fatigue model, so the two never disagree.

/// Why a day counted as hard.
public enum HardDayReason: String, Sendable, Hashable {
    case match, effort, load, heartRate
}

public struct HardDay: Sendable, Hashable {
    public var day: Date
    public var reason: HardDayReason
}

/// The intensity ledger for today.
public struct HardDayLedger: Sendable, Hashable {
    /// Consecutive hard days ending yesterday.
    public var streak: Int
    /// The days of the streak, oldest first.
    public var streakDays: [HardDay]
    /// Hard days in the last 7 days, today included.
    public var lastSevenDays: Int
    /// Median hard days per 7 days over the six weeks before; `nil` with less than four weeks.
    public var usualPerWeek: Double?
    /// Effort × minutes of the last 7 days, today included, rated and estimated alike.
    public var weekLoad: Double
    /// Sessions in those 7 days whose load is estimated.
    public var estimatedSessions: Int
    public var todayIsHard: Bool
}

/// After how many hard days in a row the planner caps today at light, and at recovery.
public struct StreakLimits: Sendable, Hashable {
    public var light: Int
    public var recovery: Int

    /// PLANNING.md R3: light after 2, recovery after 3.
    public static let typical = StreakLimits(light: 2, recovery: 3)
}

public enum HardDays {
    /// PLANNING.md B2 (app defaults): a match of 45 min or more, a session at effort ≥ 7 for ≥ 20 min, a day's load
    /// ≥ 0.65 × the player's typical match, or ≥ 15 minutes above 80 % of heart-rate reserve, rated or not
    /// (decision Z3, 4 Dec 2026; PLANNING.md R1 pitfalls, LOAD.md 3.6).
    public static let matchMinutes = 45.0
    public static let hardEffort = 7
    public static let hardEffortMinutes = 20.0
    public static let matchShare = 0.65
    public static let heartRateHardMinutes = 15.0
    static let usualWeeks = 6
    static let minimumUsualWeeks = 4

    /// `nil` when the day was not hard.
    public static func hardReason(_ day: [SessionLoad], matchLoad: Double) -> HardDayReason? {
        if day.contains(where: { $0.kind == .match && $0.activeMinutes >= matchMinutes }) { return .match }
        if day.contains(where: { ($0.source == .rated || $0.source == .estimatedEffort) && ($0.effort ?? 0) >= hardEffort && $0.activeMinutes >= hardEffortMinutes }) {
            return .effort
        }
        if day.reduce(0, { $0 + $1.load }) >= matchShare * matchLoad { return .load }
        if day.contains(where: { ($0.heartRate?.hardMinutes ?? 0) >= heartRateHardMinutes }) {
            return .heartRate
        }
        return nil
    }

    static func byDay(_ loads: [SessionLoad], calendar: Calendar) -> [Date: [SessionLoad]] {
        Dictionary(grouping: loads) { calendar.startOfDay(for: $0.start) }
    }

    public static func ledger(_ loads: [SessionLoad], matchLoad: Double, now: Date, calendar: Calendar) -> HardDayLedger {
        let today = calendar.startOfDay(for: now)
        let days = byDay(loads.filter { $0.start <= now }, calendar: calendar)
        func shift(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today) ?? today }
        func hard(_ day: Date) -> HardDayReason? { days[day].flatMap { hardReason($0, matchLoad: matchLoad) } }

        var streakDays: [HardDay] = []
        var offset = -1
        while let reason = hard(shift(offset)) {
            streakDays.insert(HardDay(day: shift(offset), reason: reason), at: 0)
            offset -= 1
        }
        let week = (-6...0).map(shift)
        let weekLoads = week.flatMap { days[$0] ?? [] }

        var usual: Double?
        if let first = days.keys.min() {
            let counts = (1...usualWeeks).compactMap { w -> Double? in
                let window = (-(7 * w + 6)...(-(7 * w))).map(shift)
                guard let start = window.first, start >= first else { return nil }
                return Double(window.filter { hard($0) != nil }.count)
            }
            if counts.count >= minimumUsualWeeks { usual = Stats.median(counts) }
        }
        return HardDayLedger(streak: streakDays.count, streakDays: streakDays,
                             lastSevenDays: week.filter { hard($0) != nil }.count, usualPerWeek: usual,
                             weekLoad: weekLoads.reduce(0) { $0 + $1.load },
                             estimatedSessions: weekLoads.filter(\.isEstimated).count, todayIsHard: hard(today) != nil)
    }

    /// The streaks at which the residual-fatigue model reaches its light and recovery thresholds, for N
    /// hard days of 455 (effort 7 × 65 min) checked each morning after a typical 720 match reference.
    /// With the default parameters this gives PLANNING.md's 2 and 3; a personal fit moves each by at most one.
    public static func limits(_ parameters: FatigueParameters) -> StreakLimits {
        let typicalHard = 455.0
        func index(after n: Int) -> Double {
            let check = Date(timeIntervalSince1970: 0)
            let loads = (0..<n).map { i in
                let end = check.addingTimeInterval(-(ResidualFatigue.morningAfterDays + Double(i)) * 86_400)
                return SessionLoad(id: UUID(), kind: .training, start: end, end: end, activeMinutes: 65, load: typicalHard,
                                   source: .rated, effort: 7, heartRate: nil, mechanical: nil, highSpeedShare: nil,
                                   intensity: .hard)
            }
            return ResidualFatigue.state(loads, at: check, parameters: parameters, matchLoad: MatchReference.defaultLoad).index
        }
        func first(reaching threshold: Double, around typical: Int) -> Int {
            let found = (1...typical + 1).first { index(after: $0) >= threshold } ?? typical + 1
            return min(typical + 1, max(typical - 1, found))
        }
        let light = first(reaching: parameters.lightThreshold, around: StreakLimits.typical.light)
        let recovery = max(light, first(reaching: parameters.recoveryThreshold, around: StreakLimits.typical.recovery))
        return StreakLimits(light: light, recovery: recovery)
    }
}

/// The last match, for the MD+1 exception (PLANNING.md R1 step 1).
public struct MatchExposure: Sendable, Hashable {
    public var day: Date
    public var minutes: Double
    public var load: Double?
    public var typicalLoad: Double

    public static let shortMinutes = 45.0
    public static let lowShare = 0.5

    /// Under 45 minutes, or under half the player's typical match load: an optional top-up the day after.
    public var isShortAppearance: Bool {
        minutes < Self.shortMinutes || (load.map { $0 < Self.lowShare * typicalLoad } ?? false)
    }
}

/// What the planner remembers of the last days.
public struct TrainingMemory: Sendable, Hashable {
    public var hardDays: HardDayLedger
    public var fatigue: FatigueState
    /// The highest fatigue level of this week's mornings so far (`ResidualFatigue.weekPeak`).
    public var fatigueWeekPeak: FatigueLevel = .none
    public var limits: StreakLimits
    public var lastMatch: MatchExposure?
    /// The weekday (1 = Sunday) whose team training is usually the hardest, from six weeks of sessions.
    public var hardWeekday: Int?
    /// Every session of the last 60 days in its channels.
    public var loads: [SessionLoad]
    /// A session in the last 42 days had heart rate that passed the quality gate.
    public var hasHeartRate: Bool
    /// The typical match is the player's own (three or more matches), so match equivalents mean something.
    public var hasMatchReference: Bool

    static let windowDays = 60

    /// `extras` are library workouts logged with effort and minutes (WorkoutLoad.swift).
    public static func build(sessions: [SessionSummary], calibration: LoadCalibration, now: Date,
                             calendar: Calendar, extras: [SessionLoad] = []) -> TrainingMemory {
        let start = now.addingTimeInterval(-Double(windowDays) * 86_400)
        let recent = sessions.filter { $0.startDate >= start && $0.startDate <= now }
        let sessionLoads = recent.map(calibration.load)
        let loads = (sessionLoads + extras.filter { $0.start >= start && $0.start <= now }).sorted { $0.start < $1.start }
        let matchLoad = calibration.match.load
        let morning = ResidualFatigue.morning(of: now, calendar: calendar)
        let fatigue = ResidualFatigue.state(loads, at: morning, parameters: calibration.fatigue, matchLoad: matchLoad,
                                            typicalMatch: calibration.match.loadMatches == 0)
        let weekPeak = ResidualFatigue.weekPeak(loads, now: now, calendar: calendar, parameters: calibration.fatigue, matchLoad: matchLoad)
        let today = calendar.startOfDay(for: now)
        let lastMatch = recent.filter { $0.kind == .match && calendar.startOfDay(for: $0.startDate) < today }
            .max { $0.startDate < $1.startDate }
            .map { MatchExposure(day: calendar.startOfDay(for: $0.startDate), minutes: $0.activeSeconds / 60,
                                 load: $0.load, typicalLoad: matchLoad) }
        let historyStart = now.addingTimeInterval(-Double(LoadCalibration.historyDays) * 86_400)
        return TrainingMemory(
            hardDays: HardDays.ledger(loads, matchLoad: matchLoad, now: now, calendar: calendar),
            fatigue: fatigue, fatigueWeekPeak: weekPeak, limits: HardDays.limits(calibration.fatigue), lastMatch: lastMatch,
            hardWeekday: hardWeekday(sessionLoads.filter { $0.start >= historyStart && $0.kind == .training }, calendar: calendar),
            loads: loads, hasHeartRate: loads.contains { $0.start >= historyStart && $0.heartRate != nil },
            hasMatchReference: calibration.match.highSpeedMatches >= MatchReference.minimumMatches
        )
    }

    /// The weekday with the highest median training load, when at least two weekdays have two sessions.
    static func hardWeekday(_ loads: [SessionLoad], calendar: Calendar) -> Int? {
        let byWeekday = Dictionary(grouping: loads) { calendar.component(.weekday, from: $0.start) }
            .filter { $0.value.count >= 2 }
            .compactMapValues { Stats.median($0.map(\.load)) }
        guard byWeekday.count >= 2, let best = byWeekday.max(by: { $0.value < $1.value }) else { return nil }
        let others = byWeekday.filter { $0.key != best.key }.map(\.value)
        // A clear hardest day only: 10 % above every other weekday (110 against 100 counts; 100 * 1.1 is not exactly 110).
        return others.allSatisfy { best.value * 10 >= $0 * 11 } ? best.key : nil
    }
}

/// The rest-day rule: hard-day streak and residual fatigue merged into one level, then adjusted by
/// today's readiness (LOAD.md 3.6 tiers, PLANNING.md R3).
public struct RestDayCall: Sendable, Hashable {
    public enum Source: Sendable, Hashable { case streak, fatigue }
    public enum Adjustment: Sendable, Hashable {
        /// Recovery level, but every known readiness sign is normal (≥ 2 of them): light instead.
        case coping
        /// Light level and a readiness sign is off: recovery instead.
        case signOff
    }

    public var ceiling: TrainingType
    public var level: FatigueLevel
    public var source: Source
    public var adjustment: Adjustment?

    public static func decide(_ memory: TrainingMemory, readiness: Readiness) -> RestDayCall? {
        let streak = memory.hardDays.streak
        let streakLevel: FatigueLevel = streak >= memory.limits.recovery ? .recovery : streak >= memory.limits.light ? .light : .none
        let fatigueLevel = memory.fatigue.level
        let level = max(streakLevel, fatigueLevel)
        guard level != .none else { return nil }
        let source: Source = streakLevel >= fatigueLevel ? .streak : .fatigue
        let known = readiness.components.filter(\.hasVerdict)
        let deviations = known.filter { $0.status == .deviation }.count
        switch level {
        case .recovery where deviations == 0 && known.count >= 2:
            return RestDayCall(ceiling: .light, level: level, source: source, adjustment: .coping)
        case .light where deviations >= 1:
            return RestDayCall(ceiling: .recovery, level: level, source: source, adjustment: .signOff)
        default:
            return RestDayCall(ceiling: level.ceiling ?? .light, level: level, source: source, adjustment: nil)
        }
    }

    /// The plain reason sentences, strongest first.
    public func reasons(_ memory: TrainingMemory, calendar: Calendar, language: AppLanguage) -> [String] {
        let l = L10n.load(language)
        var lines: [String] = []
        switch (source, level) {
        case (.streak, .recovery):
            lines.append(l.reasonStreakRecovery(memory.hardDays.streak, LoadText.days(memory.hardDays.streakDays, calendar: calendar, language: language)))
        case (.streak, _):
            lines.append(l.reasonStreakLight(memory.hardDays.streak, LoadText.days(memory.hardDays.streakDays, calendar: calendar, language: language)))
        case (.fatigue, .recovery):
            lines.append(memory.fatigue.isMechanical ? l.reasonLegsRecovery(memory.fatigue.percent) : l.reasonFatigueRecovery(memory.fatigue.percent))
        case (.fatigue, _):
            lines.append(memory.fatigue.isMechanical ? l.reasonLegsLight(memory.fatigue.percent) : l.reasonFatigueLight(memory.fatigue.percent))
        }
        switch adjustment {
        case .coping: lines.append(l.reasonCoping)
        case .signOff: lines.append(l.reasonSignOff)
        case nil: break
        }
        return lines
    }
}
