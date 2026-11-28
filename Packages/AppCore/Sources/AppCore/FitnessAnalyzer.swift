import Foundation

/// Experimental fitness marker learned from ordinary sessions: the heart rate this player has
/// at a given running speed. The research report (section 4) backs the principle with a
/// standardised submaximal run; football is not steady running, so this is a noisy trend,
/// not a test result.
public enum FitnessAnalyzer {
    /// A 30 s average a footballer actually holds; 11 km/h or more is rare over 30 s in a match.
    public static let referenceSpeedKmh = 8.0
    /// Heart rate lags running speed; each heart-rate sample is paired with the speed over the
    /// preceding window.
    public static let window = 30.0
    public static let minTrackedInWindow = 20.0
    public static let speedRangeKmh = 4.0...18.0
    public static let minPairs = 30
    public static let minSpeedSpreadKmh = 1.5

    public struct Estimate: Sendable, Equatable {
        public var bpm: Double
        public var pairs: Int
        /// bpm per km/h
        public var slope: Double
    }

    public static func heartRateAtReferenceSpeed(_ record: SessionRecord, filter: TrackFilter = TrackFilter()) -> Estimate? {
        let segments = MovementAnalyzer.segments(record.locations, filter: filter)
        guard !segments.isEmpty else { return nil }
        var pairs: [(speed: Double, bpm: Double)] = []
        var startIndex = 0
        for sample in record.heartRates.sorted(by: { $0.time < $1.time }) {
            let from = sample.time - window
            while startIndex < segments.count && segments[startIndex].end <= from {
                startIndex += 1
            }
            var meters = 0.0, seconds = 0.0
            var i = startIndex
            while i < segments.count && segments[i].start < sample.time {
                let s = segments[i]
                let overlap = min(s.end, sample.time) - max(s.start, from)
                if overlap > 0 {
                    meters += s.meters * overlap / s.duration
                    seconds += overlap
                }
                i += 1
            }
            guard seconds >= minTrackedInWindow else { continue }
            let kmh = meters / seconds * 3.6
            if speedRangeKmh.contains(kmh) {
                pairs.append((kmh, sample.bpm))
            }
        }
        guard pairs.count >= minPairs else { return nil }
        let n = Double(pairs.count)
        let meanSpeed = pairs.reduce(0) { $0 + $1.speed } / n
        let meanBpm = pairs.reduce(0) { $0 + $1.bpm } / n
        let sxx = pairs.reduce(0) { $0 + ($1.speed - meanSpeed) * ($1.speed - meanSpeed) }
        let sxy = pairs.reduce(0) { $0 + ($1.speed - meanSpeed) * ($1.bpm - meanBpm) }
        guard sxx > 0, (sxx / (n - 1)).squareRoot() >= minSpeedSpreadKmh else { return nil }
        let slope = sxy / sxx
        // Only within the speeds the player actually ran.
        let speeds = pairs.map(\.speed)
        guard let low = speeds.min(), let high = speeds.max(), (low...high).contains(referenceSpeedKmh), slope > 0 else {
            return nil
        }
        return Estimate(bpm: meanBpm + slope * (referenceSpeedKmh - meanSpeed), pairs: pairs.count, slope: slope)
    }
}
