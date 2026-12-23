import Foundation

/// The invitation to a fitness test on Today: the first one gives the player a starting point, later ones show the change.
public enum FitnessInvite: Sendable, Equatable {
    /// No test with a result yet.
    case first
    /// Days since the latest test with a result.
    case again(days: Int)

    /// FITNESS.md recommends 3–6 weeks between tests; four weeks is our choice inside that range.
    public static let retestDays = 28
    /// "Not now" hides the card this long; after `maxCloses` since the last test it stays away.
    public static let quietDays = 14
    public static let maxCloses = 3
    /// No invitation on a match day, the day before it or the two days after it.
    public static let daysBeforeMatch = 1
    public static let daysAfterMatch = 2

    /// `limited`: the player is ill, returning from an illness or logged a pain.
    public static func make(tests: [DatedFitnessTest], closed: [Date], matchDays: [Date], limited: Bool, now: Date,
                            calendar: Calendar) -> FitnessInvite? {
        guard !limited else { return nil }
        func days(_ from: Date, _ to: Date) -> Int { FitnessTestTrend.days(from: from, to: to, calendar: calendar) }
        guard !matchDays.contains(where: { (-daysAfterMatch...daysBeforeMatch).contains(days(now, $0)) }) else { return nil }
        let latest = tests.filter(\.outcome.hasResult).map(\.date).max()
        let closes = closed.filter { $0 > (latest ?? .distantPast) }
        if closes.count >= maxCloses { return nil }
        if let last = closes.max(), days(last, now) < quietDays { return nil }
        guard let latest else { return .first }
        let since = days(latest, now)
        return since >= retestDays ? .again(days: since) : nil
    }
}

extension FitnessTestOutcome {
    /// A heart rate at the reference speed or a completed 30-15 stage. A test without either is no starting point.
    public var hasResult: Bool { score() != nil || viftKmh != nil }
}

/// The player's first scored submax test, and the latest one read against it.
public struct FitnessBaseline: Sendable, Equatable {
    public var date: Date
    /// bpm at `SubmaxScore.referenceKmh`.
    public var heartRate: Double
    /// `nil` until a second test at least `FitnessTestTrend.minDays` later.
    public var change: FitnessTestComparison?

    /// The first test measured with the latest test's sensor: strap and watch are never compared.
    public static func make(_ tests: [DatedFitnessTest], calendar: Calendar) -> FitnessBaseline? {
        let scored = FitnessTestTrend.scored(tests)
        guard let latest = scored.last, let first = scored.first(where: { $0.source == latest.source }) else { return nil }
        return FitnessBaseline(date: first.date, heartRate: first.score.heartRate,
                               change: FitnessTestTrend.trend([first.test, latest.test], calendar: calendar))
    }
}
