import Foundation

/// Where the player's matches usually lie: the middle half of the last matches before this one. For the bands under a
/// match's numbers; no advice reads it.
public struct UsualRange: Sendable, Equatable {
    /// App choices: enough matches for a middle half, and recent enough to be the player of today.
    public static let minMatches = 5
    public static let recentMatches = 10

    public var low: Double
    public var high: Double

    public init(low: Double, high: Double) {
        self.low = low
        self.high = high
    }

    /// `nil` until there are `minMatches` earlier matches with the value. Matches with too little GPS stay out, as they do in
    /// the season (`SeasonCalculator.minimumGPSShare`).
    public static func matches(before summary: SessionSummary, in summaries: [SessionSummary],
                               _ value: (SessionSummary) -> Double?) -> UsualRange? {
        let earlier = summaries
            .filter { $0.kind == .match && $0.startDate < summary.startDate && $0.meters > 0
                && ($0.gpsShare ?? 1) >= SeasonCalculator.minimumGPSShare }
            .sorted { $0.startDate > $1.startDate }
            .compactMap(value)
            .prefix(recentMatches)
        guard earlier.count >= minMatches, let low = Stats.percentile(Array(earlier), 0.25),
              let high = Stats.percentile(Array(earlier), 0.75) else { return nil }
        return UsualRange(low: low, high: high)
    }

    /// Where `value` and the range lie on a track, 0...1. The track shows as much room again on each side of the range.
    public func track(_ value: Double) -> (low: Double, high: Double, value: Double) {
        let room = max(high - low, abs(high) * 0.1, 0.001)
        let start = low - room, length = high + room - start
        return ((low - start) / length, (high - start) / length, min(max((value - start) / length, 0), 1))
    }
}
