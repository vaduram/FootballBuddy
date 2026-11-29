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
        return lowered ? [basisText, s.targetLowered] : [basisText]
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
    /// into the same day types the planner uses. `nil` on a match day or after a match today.
    public static func plan(for type: TrainingType, readiness: ReadinessLevel, sessions: [SessionSummary],
                            matchDays: [Date], now: Date, calendar: Calendar) -> LoadTarget? {
        guard let band = band(type) else { return nil }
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

        let matchStarts = Set(matchDays.map { calendar.startOfDay(for: $0) })
        let sameKind = rated.filter { dayType(of: $0.startDate, matchDays: matchStarts, calendar: calendar) == type }
        if basis != .typical, sameKind.count >= minimumSessions, let median = Stats.median(sameKind.compactMap(\.load)) {
            let personalLow = max(low, median * (1 - personalSpread))
            let personalHigh = min(high, median * (1 + personalSpread))
            if personalHigh - personalLow >= 0.1 * usualLoad {
                low = personalLow
                high = personalHigh
                basis = .sameKindOfDay(sessions: sameKind.count)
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
        return LoadTarget(type: type, low: roundedLow, high: roundedHigh, minutes: minutes, effort: band.effort,
                          basis: basis, lowered: lowered)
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
