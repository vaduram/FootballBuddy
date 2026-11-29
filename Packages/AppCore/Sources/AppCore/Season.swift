import Foundation

/// A football season: by default July to June, the way most leagues run.
public struct Season: Hashable, Sendable {
    public var start: Date
    /// Exclusive.
    public var end: Date
    /// "2026/27", or "2026" when the season follows the calendar year.
    public var label: String

    public func contains(_ date: Date) -> Bool { date >= start && date < end }

    public static let defaultStartMonth = 7

    public static func containing(_ date: Date, startMonth: Int = defaultStartMonth,
                                  calendar: Calendar = Trends.weekCalendar()) -> Season {
        let month = min(12, max(1, startMonth))
        let parts = calendar.dateComponents([.year, .month], from: date)
        let year = (parts.month ?? 1) >= month ? (parts.year ?? 2000) : (parts.year ?? 2000) - 1
        return season(startingIn: year, month: month, calendar: calendar)
    }

    public func previous(startMonth: Int = defaultStartMonth, calendar: Calendar = Trends.weekCalendar()) -> Season {
        let year = calendar.component(.year, from: start) - 1
        return Season.season(startingIn: year, month: min(12, max(1, startMonth)), calendar: calendar)
    }

    private static func season(startingIn year: Int, month: Int, calendar: Calendar) -> Season {
        let start = calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? Date(timeIntervalSince1970: 0)
        let end = calendar.date(from: DateComponents(year: year + 1, month: month, day: 1)) ?? start
        let label = month == 1 ? "\(year)" : "\(year)/\(String(format: "%02d", (year + 1) % 100))"
        return Season(start: start, end: end, label: label)
    }
}

/// Totals that make sense per 90 minutes of football.
public struct Per90: Hashable, Sendable {
    public var kilometres: Double
    public var highSpeedMeters: Double
    public var sprints: Double
    /// `nil` when none of the sessions has accelerations (older recordings).
    public var accelerations: Double?
}

public struct SeasonTrend: Hashable, Sendable {
    public enum Basis: Hashable, Sendable { case previousSeason, firstHalf }
    public var basis: Basis
    /// Percent change of km per 90 against the basis.
    public var kilometresChange: Double
    public var sprintsChange: Double
}

public struct SeasonSummary: Hashable, Sendable {
    public enum Per90Basis: Hashable, Sendable { case matches, allSessions }

    public var season: Season
    public var sessions: Int
    public var matches: Int
    public var trainings: Int
    /// Minutes of all recorded sessions.
    public var minutes: Double
    /// Minutes played in matches (the diary's minutes where entered).
    public var matchMinutes: Double
    public var kilometres: Double
    public var goals: Int
    public var assists: Int
    public var ratingAverage: Double?
    public var ratedMatches: Int
    /// m/s
    public var topSpeed: Double
    public var load: Double
    public var per90: Per90?
    public var per90Basis: Per90Basis
    public var wins: Int
    public var draws: Int
    public var losses: Int
    /// Up to three, best rated first, then the most distance per minute.
    public var bestMatches: [SessionSummary]
    public var trend: SeasonTrend?

    /// Plain-language caveats for small samples, in the current language.
    public func notes(_ strings: SeasonStrings = .current) -> [String] {
        var out: [String] = []
        if per90Basis == .allSessions, sessions > 0 { out.append(strings.noMatchYet) }
        if matches > 0, matches < SeasonCalculator.settledMatches { out.append(strings.fewMatches(matches)) }
        return out
    }
}

public enum SeasonCalculator {
    /// Per-90 numbers need at least this many match minutes, else they come from all sessions.
    public static let minimumMatchMinutes = 90.0
    /// Below this many matches the per-90 numbers still move a lot.
    public static let settledMatches = 3

    /// Minutes played as the player counts them: the diary's minutes for a match where entered.
    public static func minutes(of summary: SessionSummary) -> Double {
        if summary.kind == .match, let played = summary.diary?.minutesPlayed { return Double(played) }
        return summary.activeSeconds / 60
    }

    /// The recorded active minutes (half-time and pauses left out). Distance, high-speed running and
    /// sprints come from exactly this time, so per-90 numbers divide by it, not by the diary's minutes.
    public static func playedMinutes(of summary: SessionSummary) -> Double {
        summary.activeSeconds / 60
    }

    public static func summary(_ all: [SessionSummary], season: Season, startMonth: Int = Season.defaultStartMonth,
                               calendar: Calendar = Trends.weekCalendar()) -> SeasonSummary {
        let inSeason = all.filter { season.contains($0.startDate) }
        let matches = inSeason.filter { $0.kind == .match }
        let matchMinutes = matches.reduce(0) { $0 + minutes(of: $1) }
        let basis: SeasonSummary.Per90Basis =
            matches.reduce(0) { $0 + playedMinutes(of: $1) } >= minimumMatchMinutes ? .matches : .allSessions
        let basisSessions = basis == .matches ? matches : inSeason

        var wins = 0, draws = 0, losses = 0
        for match in matches {
            guard let goalsFor = match.goalsFor, let goalsAgainst = match.goalsAgainst else { continue }
            if goalsFor > goalsAgainst { wins += 1 } else if goalsFor == goalsAgainst { draws += 1 } else { losses += 1 }
        }
        let ratings = matches.compactMap { $0.diary?.rating }

        var trend: SeasonTrend?
        let previousSeason = season.previous(startMonth: startMonth, calendar: calendar)
        let previous = all.filter { previousSeason.contains($0.startDate) }
        let previousMatches = previous.filter { $0.kind == .match }
        let previousBasis: SeasonSummary.Per90Basis =
            previousMatches.reduce(0) { $0 + playedMinutes(of: $1) } >= minimumMatchMinutes ? .matches : .allSessions
        // Match minutes and training minutes are not comparable, so only the same basis counts.
        if previousBasis == basis, let now = per90(basisSessions),
           let before = per90(previousBasis == .matches ? previousMatches : previous) {
            trend = makeTrend(.previousSeason, now: now, before: before)
        } else {
            let sorted = basisSessions.sorted { $0.startDate < $1.startDate }
            if sorted.count >= 4 {
                let half = sorted.count / 2
                if let first = per90(Array(sorted[..<half])), let second = per90(Array(sorted[half...])) {
                    trend = makeTrend(.firstHalf, now: second, before: first)
                }
            }
        }

        let best = matches.sorted { a, b in
            let ra = a.diary?.rating ?? 0, rb = b.diary?.rating ?? 0
            if ra != rb { return ra > rb }
            return a.meters / max(playedMinutes(of: a), 1) > b.meters / max(playedMinutes(of: b), 1)
        }

        return SeasonSummary(
            season: season,
            sessions: inSeason.count,
            matches: matches.count,
            trainings: inSeason.count - matches.count,
            minutes: inSeason.reduce(0) { $0 + $1.activeSeconds / 60 },
            matchMinutes: matchMinutes,
            kilometres: inSeason.reduce(0) { $0 + $1.meters } / 1000,
            goals: matches.reduce(0) { $0 + ($1.diary?.goals ?? 0) },
            assists: matches.reduce(0) { $0 + ($1.diary?.assists ?? 0) },
            ratingAverage: ratings.isEmpty ? nil : Double(ratings.reduce(0, +)) / Double(ratings.count),
            ratedMatches: ratings.count,
            topSpeed: inSeason.map(\.robustTopSpeed).max() ?? 0,
            load: inSeason.compactMap(\.load).reduce(0, +),
            per90: per90(basisSessions),
            per90Basis: basis,
            wins: wins, draws: draws, losses: losses,
            bestMatches: Array(best.prefix(3)),
            trend: trend
        )
    }

    /// `nil` when the sessions add up to less than `minimumMatchMinutes` of recorded active time.
    public static func per90(_ sessions: [SessionSummary]) -> Per90? {
        let total = sessions.reduce(0) { $0 + playedMinutes(of: $1) }
        guard total >= minimumMatchMinutes else { return nil }
        let scale = 90 / total
        let withAccelerations = sessions.filter { $0.accelerations != nil }
        let accelerationMinutes = withAccelerations.reduce(0) { $0 + playedMinutes(of: $1) }
        return Per90(
            kilometres: sessions.reduce(0) { $0 + $1.meters } / 1000 * scale,
            highSpeedMeters: sessions.reduce(0) { $0 + $1.highSpeedMeters } * scale,
            sprints: Double(sessions.reduce(0) { $0 + $1.sprints }) * scale,
            accelerations: accelerationMinutes > 0
                ? Double(withAccelerations.reduce(0) { $0 + ($1.accelerations ?? 0) }) * 90 / accelerationMinutes
                : nil
        )
    }

    private static func makeTrend(_ basis: SeasonTrend.Basis, now: Per90, before: Per90) -> SeasonTrend {
        func change(_ a: Double, _ b: Double) -> Double { b > 0 ? (a - b) / b * 100 : 0 }
        return SeasonTrend(basis: basis, kilometresChange: change(now.kilometres, before.kilometres),
                           sprintsChange: change(now.sprints, before.sprints))
    }
}
