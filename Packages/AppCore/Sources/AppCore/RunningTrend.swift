import Foundation

/// Fast running and sprints across matches, judged against match-to-match noise
/// (FITNESS.md §2.6–2.7): the mean of the last 4 matches against the 4 before, counted as a real
/// change only beyond 2 · CV · √(2/4) [Hopkins 2004 2×-noise rule, adaptation inferred].
/// The matches are `SeasonCalculator.qualifyingMatches`.
public struct RunningTrend: Sendable, Hashable {
    public enum Metric: String, Sendable, CaseIterable {
        /// Metres at or above the high-speed entry, per 90 minutes.
        case highSpeed
        /// Sprints per 90 minutes.
        case sprints
    }

    public enum Verdict: Sendable, Hashable { case up, down, steady }

    public var metric: Metric
    /// The values come from the personal zones (all matches used the same ones); otherwise standard.
    public var personalZones: Bool
    /// Qualifying matches (`SeasonCalculator.qualifyingMatches`).
    public var matches: Int
    /// Mean per 90 of the last (up to) 4 qualifying matches.
    public var recentMean: Double
    public var recentLow: Double
    public var recentHigh: Double
    /// Mean per 90 of the 4 matches before; `nil` until 8 matches.
    public var previousMean: Double?
    public var changePercent: Double?
    /// The change that counts as real, in percent.
    public var thresholdPercent: Double
    /// The player's own match-to-match variation was used instead of the default.
    public var ownVariation: Bool
    /// `nil` until `RunningTrendCalculator.minimumMatches`.
    public var verdict: Verdict?

    /// Where the usual range and the last matches sit on one scale, each 0...1.
    public struct Band: Sendable, Hashable {
        public var low, high, value: Double
    }

    /// The mean of the matches before plus and minus the noise threshold, with room on both sides; `nil` without a verdict.
    public var band: Band? {
        guard verdict != nil, let before = previousMean, before > 0 else { return nil }
        let low = max(0, before * (1 - thresholdPercent / 100)), high = before * (1 + thresholdPercent / 100)
        let room = (high - low) / 2
        let from = max(0, min(low - room, recentMean)), to = max(high + room, recentMean)
        guard to > from else { return nil }
        func place(_ x: Double) -> Double { (x - from) / (to - from) }
        return Band(low: place(low), high: place(high), value: place(recentMean))
    }
}

public enum RunningTrendCalculator {
    public static let window = 4
    public static let minimumMatches = 2 * window
    /// After this many matches the player's own coefficient of variation replaces the default.
    public static let ownVariationMatches = 6
    /// The own CV never goes below this, so a few near-identical matches do not turn every
    /// small difference into a "real" change [Inferred].
    public static let minimumVariation = 0.10
    /// The own CV looks at most this many recent matches.
    static let variationMatches = 20
    /// Default within-player CV, 30 % for both metrics: the top of the 16–30 % Gregson 2010 found in professionals,
    /// because a watch adds its own noise (1 Hz CV 11–32 % at high speed, Coutts & Duffield 2010; research Dec 2026,
    /// topic 01, suggests 25–30 %). The notes give only that range, so 30 % is our cautious choice until the
    /// validation day gives a measured value [Inferred]. Was 20 % for high-speed running before.
    public static func defaultVariation(_ metric: RunningTrend.Metric) -> Double {
        0.30
    }

    /// Two matches use the same zones when both entries differ by less than this (km/h).
    static let sameZonesTolerance = 0.5

    public static func trend(_ metric: RunningTrend.Metric, summaries: [SessionSummary]) -> RunningTrend? {
        let matches = SeasonCalculator.qualifyingMatches(summaries)
            .sorted { $0.startDate > $1.startDate }
        guard !matches.isEmpty else { return nil }

        let compared = Array(matches.prefix(minimumMatches))
        let personal = usesSamePersonalZones(compared)
        func perNinety(_ s: SessionSummary) -> Double {
            let minutes = SeasonCalculator.playedMinutes(of: s)
            let value: Double
            switch metric {
            case .highSpeed: value = personal ? s.highSpeedMeters : (s.womenStandardHighSpeedMeters ?? s.standardHighSpeedMeters ?? s.highSpeedMeters)
            case .sprints: value = Double(personal ? s.sprints : (s.womenStandardSprints ?? s.standardSprints ?? s.sprints))
            }
            return value / minutes * 90
        }

        let values = matches.map(perNinety)
        let recent = Array(values.prefix(window))
        let mean = recent.reduce(0, +) / Double(recent.count)

        var variation = defaultVariation(metric)
        var own = false
        // Personal values of older matches may come from other zones, so the own CV reads only the recent
        // matches that share the zones of the compared ones.
        let variationValues = personal
            ? Array(zip(matches, values).prefix(variationMatches).prefix { sharesZones($0.0, with: compared[0]) }.map(\.1))
            : Array(values.prefix(variationMatches))
        if variationValues.count >= ownVariationMatches, let cv = withinWindowVariation(variationValues) {
            variation = max(cv, minimumVariation)
            own = true
        }
        let threshold = 2 * variation * (2 / Double(window)).squareRoot() * 100

        var result = RunningTrend(metric: metric, personalZones: personal, matches: matches.count, recentMean: mean,
                                  recentLow: recent.min() ?? 0, recentHigh: recent.max() ?? 0, previousMean: nil,
                                  changePercent: nil, thresholdPercent: threshold, ownVariation: own, verdict: nil)
        guard values.count >= minimumMatches else { return result }
        let previous = Array(values[window..<minimumMatches])
        let before = previous.reduce(0, +) / Double(previous.count)
        result.previousMean = before
        if before > 0 {
            let change = (mean - before) / before * 100
            result.changePercent = change
            result.verdict = change > threshold ? .up : change < -threshold ? .down : .steady
        } else {
            // No relative change from zero: the range is shown without an up or down.
            result.verdict = .steady
        }
        return result
    }

    /// Match-to-match SD pooled within consecutive windows of `window` matches, over the mean:
    /// a real rise or fall between windows does not inflate it. `nil` when the mean is zero.
    static func withinWindowVariation(_ values: [Double]) -> Double? {
        var squares = 0.0
        var freedom = 0
        for start in stride(from: 0, to: values.count, by: window) {
            let chunk = values[start..<min(start + window, values.count)]
            guard chunk.count > 1 else { continue }
            let mean = chunk.reduce(0, +) / Double(chunk.count)
            squares += chunk.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
            freedom += chunk.count - 1
        }
        let mean = values.reduce(0, +) / Double(max(values.count, 1))
        guard freedom > 0, mean > 0 else { return nil }
        return (squares / Double(freedom)).squareRoot() / mean
    }

    private static func sharesZones(_ match: SessionSummary, with reference: SessionSummary) -> Bool {
        guard let t = match.speedThresholds, let first = reference.speedThresholds else { return false }
        return abs(t.highSpeedKmh - first.highSpeedKmh) < sameZonesTolerance
            && abs(t.sprintKmh - first.sprintKmh) < sameZonesTolerance
    }

    /// True when every match carries personal thresholds and they agree; then the personal values
    /// are comparable. Otherwise the standard values are.
    static func usesSamePersonalZones(_ matches: [SessionSummary]) -> Bool {
        let thresholds = matches.map(\.speedThresholds)
        guard let first = thresholds.first ?? nil, !first.isStandard else { return false }
        return thresholds.allSatisfy { t in
            guard let t else { return false }
            return abs(t.highSpeedKmh - first.highSpeedKmh) < sameZonesTolerance
                && abs(t.sprintKmh - first.sprintKmh) < sameZonesTolerance
        }
    }
}
