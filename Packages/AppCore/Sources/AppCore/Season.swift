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

/// Totals per 90 minutes played in matches (FITNESS.md §2.10): pooled Σ value / Σ minutes × 90
/// over appearances of at least 30 minutes. High-speed running and sprints use the standard bands
/// (19.8 and 25.2 km/h; 19.0 and 23.0 with women's values chosen), so the numbers compare with other players and with studies.
public struct Per90: Hashable, Sendable {
    public var kilometres: Double
    /// Metres at or above the standard fast-running entry (19.8 km/h; 19.0 with women's values).
    public var highSpeedMeters: Double
    /// Sprints at or above the standard sprint entry (25.2 km/h; 23.0 with women's values) held for 2 s.
    public var sprints: Double
    /// `nil` when none of the sessions has accelerations (older recordings).
    public var accelerations: Double?
    /// Metres at or above 25.2 km/h.
    public var sprintMeters: Double = 0
    public var appearances: Int = 0
    public var minutes: Double = 0
    /// 95 % half-widths from the match-to-match spread; `nil` with fewer than 2 appearances.
    public var margin: Per90Margin? = nil

    /// Shown as a range until `SeasonCalculator.settledMatches` appearances.
    public var showsRange: Bool { appearances < SeasonCalculator.settledMatches }
}

/// ± 1.96 · SD between matches / √n, the SD minutes-weighted over per-90 values of single matches.
public struct Per90Margin: Hashable, Sendable {
    public var kilometres: Double
    public var highSpeedMeters: Double
    public var sprints: Double
    public var sprintMeters: Double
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
    /// From matches only; `nil` below 90 minutes of appearances of at least 30 minutes.
    public var per90: Per90?
    /// Matches under `SeasonCalculator.minimumAppearanceMinutes` (`MatchExclusion.short`), left out of the per-90
    /// numbers, the card and the trends.
    public var shortAppearances: Int
    /// Matches with GPS for less than `SeasonCalculator.minimumGPSShare` of the time, left out of the per-90 numbers,
    /// the card and the trends (decision O8).
    public var partialGPSMatches: Int
    /// Matches imported from another device, left out of the per-90 numbers, the card and the trends; the season
    /// totals count them (decision O9).
    public var importedMatches: Int
    public var wins: Int
    public var draws: Int
    public var losses: Int
    /// Up to three, best rated first, then the most distance per minute.
    public var bestMatches: [SessionSummary]
    public var trend: SeasonTrend?
    /// The format the per-90 numbers and the trend are averaged over: the most frequent one among the counted matches.
    public var per90Format: MatchFormat? = nil
    /// Counted matches of another format, left out of the per-90 numbers and the trend (`per90Format`).
    public var otherFormatMatches: Int = 0

    /// One line saying which format the per-90 numbers are from, when the season has more than one; `nil` otherwise.
    public func formatNote(language: AppLanguage = .current) -> String? {
        guard otherFormatMatches > 0, let per90Format else { return nil }
        return MatchRecordStrings.strings(language).otherFormatsLeftOut(per90Format.title(in: language), otherFormatMatches)
    }

    /// Plain-language caveats for small samples, in the current language.
    public func notes(_ strings: SeasonStrings = .current) -> [String] {
        var out: [String] = []
        if per90 == nil, sessions > 0 { out.append(strings.noMatchYet) }
        if let per90, per90.showsRange { out.append(strings.fewMatches(per90.appearances)) }
        if shortAppearances > 0 { out.append(strings.shortAppearances(shortAppearances)) }
        if partialGPSMatches > 0 { out.append(strings.partialGPSMatches(partialGPSMatches)) }
        if importedMatches > 0 { out.append(strings.importedMatches(importedMatches)) }
        return out
    }
}

public enum SeasonCalculator {
    /// Per-90 numbers need at least this many minutes of qualifying matches.
    public static let minimumMatchMinutes = 90.0
    /// Shorter appearances inflate per-minute rates (substitutes run more per minute), so they are
    /// left out [Biol Sport 2023; cut-off inferred, as `LiteratureBenchmarks.minMatchMinutes`].
    public static let minimumAppearanceMinutes = LiteratureBenchmarks.minMatchMinutes
    /// Below this many appearances the per-90 numbers are shown as a range.
    public static let settledMatches = 5

    /// A match counts for the card, the per-90 numbers and the trends only with GPS for at least this share of its
    /// played time (decision O8, 4 Dec 2026; FITNESS.md §2.7 "hide the value if > 25 % excluded" [Inferred]).
    public static let minimumGPSShare = 0.75

    /// Why a match stays out of the card, the per-90 numbers and the trends. Checked in this order, so each match
    /// is named once; the season totals count every match.
    public enum MatchExclusion: Sendable, Hashable {
        /// Recorded without distance (location off, no fix): minutes but nothing to divide.
        case noGPS
        /// From another device's file (`SessionSummary.importedFrom`), which may record less often and include the
        /// breaks (decision O9).
        case imported
        /// GPS for less than `minimumGPSShare` of the played time: part of the distance is missing (decision O8).
        case partialGPS
        /// Fewer than `minimumAppearanceMinutes` played: short spells inflate per-minute numbers.
        case short
    }

    /// Why a match does not count; `nil` when it does. A summary from before analysis version 10 has no GPS share
    /// and is not held back for that.
    public static func exclusion(_ match: SessionSummary) -> MatchExclusion? {
        if !(match.meters > 0) { return .noGPS }
        if match.importedFrom != nil { return .imported }
        if let share = match.gpsShare, share < minimumGPSShare { return .partialGPS }
        if playedMinutes(of: match) < minimumAppearanceMinutes { return .short }
        return nil
    }

    /// The matches the card, the per-90 numbers and the trends use: none of the `exclusion` reasons applies.
    public static func qualifyingMatches(_ summaries: [SessionSummary]) -> [SessionSummary] {
        summaries.filter { $0.kind == .match && exclusion($0) == nil }
    }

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
        let counted = qualifyingMatches(matches)
        let format = FormatBasis.dominant(counted)
        let basisSessions = format?.matches ?? []
        let exclusions = matches.compactMap { exclusion($0) }

        var wins = 0, draws = 0, losses = 0
        for match in matches {
            guard let goalsFor = match.goalsFor, let goalsAgainst = match.goalsAgainst else { continue }
            if goalsFor > goalsAgainst { wins += 1 } else if goalsFor == goalsAgainst { draws += 1 } else { losses += 1 }
        }
        let ratings = matches.compactMap { $0.diary?.rating }

        var trend: SeasonTrend?
        let previousSeason = season.previous(startMonth: startMonth, calendar: calendar)
        let previousMatches = qualifyingMatches(all.filter { previousSeason.contains($0.startDate) })
            .filter { format == nil || $0.matchFormat == format?.format }
        if let now = per90(basisSessions), let before = per90(previousMatches) {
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
            shortAppearances: exclusions.filter { $0 == .short }.count,
            partialGPSMatches: exclusions.filter { $0 == .partialGPS }.count,
            importedMatches: exclusions.filter { $0 == .imported }.count,
            wins: wins, draws: draws, losses: losses,
            bestMatches: Array(best.prefix(3)),
            trend: trend,
            per90Format: format?.format,
            otherFormatMatches: format?.leftOut ?? 0
        )
    }

    /// Standard-band values, falling back to the zones in use for summaries saved before them.
    static func highSpeed(_ s: SessionSummary) -> Double { s.standardHighSpeedMeters ?? s.highSpeedMeters }
    static func sprints(_ s: SessionSummary) -> Double { Double(s.standardSprints ?? s.sprints) }
    static func sprintMeters(_ s: SessionSummary) -> Double { s.standardSprintMeters ?? 0 }

    /// What the player's own screens (card, season per 90, running trends) read: the women's standard bands when the player
    /// chose women's values, otherwise the men's ones above. What is shared and the load model keep reading the men's numbers.
    static func ownHighSpeed(_ s: SessionSummary) -> Double { s.womenStandardHighSpeedMeters ?? highSpeed(s) }
    static func ownSprints(_ s: SessionSummary) -> Double { s.womenStandardSprints.map(Double.init) ?? sprints(s) }
    static func ownSprintMeters(_ s: SessionSummary) -> Double { s.womenStandardSprintMeters ?? sprintMeters(s) }

    /// Pooled per-90 values of the given sessions (pass `qualifyingMatches`); `nil` when they add
    /// up to less than `minimumMatchMinutes`.
    public static func per90(_ sessions: [SessionSummary]) -> Per90? {
        let total = sessions.reduce(0) { $0 + playedMinutes(of: $1) }
        guard total >= minimumMatchMinutes else { return nil }
        let withAccelerations = sessions.filter { $0.accelerations != nil }
        func pooled(_ list: [SessionSummary], _ value: (SessionSummary) -> Double) -> Double? {
            let m = list.reduce(0) { $0 + playedMinutes(of: $1) }
            return m > 0 ? list.reduce(0) { $0 + value($1) } / m * 90 : nil
        }
        func margin(_ list: [SessionSummary], _ value: (SessionSummary) -> Double) -> Double? {
            guard list.count >= 2, let mean = pooled(list, value) else { return nil }
            let weights = list.map { playedMinutes(of: $0) }
            let weightSum = weights.reduce(0, +)
            let rates = list.map { value($0) / playedMinutes(of: $0) * 90 }
            let n = Double(list.count)
            let variance = zip(rates, weights).reduce(0) { $0 + $1.1 * ($1.0 - mean) * ($1.0 - mean) } / weightSum * n / (n - 1)
            return 1.96 * variance.squareRoot() / n.squareRoot()
        }
        let km: (SessionSummary) -> Double = { $0.meters / 1000 }
        let accelerations: (SessionSummary) -> Double = { Double($0.accelerations ?? 0) }
        return Per90(
            kilometres: pooled(sessions, km) ?? 0,
            highSpeedMeters: pooled(sessions, ownHighSpeed) ?? 0,
            sprints: pooled(sessions, ownSprints) ?? 0,
            accelerations: pooled(withAccelerations, accelerations),
            sprintMeters: pooled(sessions, ownSprintMeters) ?? 0,
            appearances: sessions.count,
            minutes: total,
            margin: sessions.count >= 2 ? Per90Margin(
                kilometres: margin(sessions, km) ?? 0,
                highSpeedMeters: margin(sessions, ownHighSpeed) ?? 0,
                sprints: margin(sessions, ownSprints) ?? 0,
                sprintMeters: margin(sessions, ownSprintMeters) ?? 0,
                accelerations: margin(withAccelerations, accelerations)
            ) : nil
        )
    }

    private static func makeTrend(_ basis: SeasonTrend.Basis, now: Per90, before: Per90) -> SeasonTrend {
        func change(_ a: Double, _ b: Double) -> Double { b > 0 ? (a - b) / b * 100 : 0 }
        return SeasonTrend(basis: basis, kilometresChange: change(now.kilometres, before.kilometres),
                           sprintsChange: change(now.sprints, before.sprints))
    }
}
