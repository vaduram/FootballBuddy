/// Stretches inside the played time with no heart-rate sample. Derived from the sample times, nothing is stored.
public struct HeartRateGap: Sendable, Hashable {
    public var start: Double
    public var end: Double
    public var duration: Double { end - start }
}

public struct HeartRateGaps: Sendable, Hashable {
    public var gaps: [HeartRateGap]
    public var totalSeconds: Double { gaps.reduce(0) { $0 + $1.duration } }
    public var longestSeconds: Double { gaps.map(\.duration).max() ?? 0 }

    /// A gap is longer than this many seconds without a sample. Same as the live display's staleness limit
    /// (`SessionRecorder.heartRateStaleSeconds`, SENSORS_AND_SAMPLING.md §6.1: "mezery delší než ~15 s").
    public static let minimumSeconds = SessionRecorder.heartRateStaleSeconds

    /// Gaps between consecutive samples inside each active interval, counting the stretch from the interval's start to
    /// its first sample and from its last sample to its end. Without intervals the span from the first to the last
    /// sample is checked. `nil` when the session has no heart rate at all (no sensor is not a gap).
    public static func find(samples: [HeartRateSample], intervals: [ActiveInterval],
                            minimum: Double = minimumSeconds) -> HeartRateGaps? {
        let times = samples.map(\.time).filter(\.isFinite).sorted()
        guard let first = times.first, let last = times.last else { return nil }
        let spans = intervals.isEmpty ? [ActiveInterval(period: 0, start: first, end: last)] : intervals
        var gaps: [HeartRateGap] = []
        for span in spans where span.end > span.start {
            let inside = times.filter { $0 >= span.start && $0 <= span.end }
            let points = [span.start] + inside + [span.end]
            for (from, to) in zip(points, points.dropFirst()) where to - from > minimum {
                gaps.append(HeartRateGap(start: from, end: to))
            }
        }
        return HeartRateGaps(gaps: gaps)
    }
}
