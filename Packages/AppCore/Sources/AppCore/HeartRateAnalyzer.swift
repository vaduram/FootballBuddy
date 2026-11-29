public struct ZoneDuration: Sendable, Hashable {
    public var band: ZoneBand
    public var seconds: Double
}

public struct HeartRateSummary: Sendable, Hashable {
    public var average: Double
    public var maximum: Double
    /// Highest median of `sustainedWindow` consecutive samples: a single optical-sensor spike
    /// (e.g. locking onto running cadence) cannot set it. `nil` with too few samples.
    public var sustainedMaximum: Double?
    public var zones: [ZoneDuration]
}

public enum HeartRateAnalyzer {
    public static let sustainedWindow = 5

    public static func sustainedMaximum(_ sorted: [HeartRateSample], window: Int = sustainedWindow) -> Double? {
        guard sorted.count >= window else { return nil }
        return (0...(sorted.count - window)).map { start in
            let values = sorted[start..<start + window].map(\.bpm).sorted()
            return values[window / 2]
        }.max()
    }

    /// Seconds at or above `bpm`, with the same holding rule as the zones.
    public static func secondsAtOrAbove(_ samples: [HeartRateSample], bpm: Double, maxHold: Double = 30,
                                        intervals: [ActiveInterval] = []) -> Double {
        let sorted = samples.sorted { $0.time < $1.time }
        return zip(sorted, sorted.dropFirst()).reduce(0) { total, pair in
            let held = held(pair.0, until: pair.1, maxHold: maxHold, intervals: intervals)
            return held > 0 && pair.0.bpm >= bpm ? total + held : total
        }
    }

    /// Until the next reading, at most `maxHold`, and never past the end of the active interval the
    /// reading lies in, so the last reading before half-time or a pause does not count break time.
    static func held(_ sample: HeartRateSample, until next: HeartRateSample, maxHold: Double,
                     intervals: [ActiveInterval]) -> Double {
        let held = min(next.time - sample.time, maxHold)
        guard let end = intervals.first(where: { $0.contains(sample.time) })?.end else { return held }
        return min(held, end - sample.time)
    }

    /// Each sample holds until the next one, but at most `maxHold` seconds,
    /// so a sensor dropout does not stretch one reading over minutes.
    public static func summarize(
        _ samples: [HeartRateSample],
        zones: ZoneScale,
        maxHold: Double = 30,
        intervals: [ActiveInterval] = []
    ) -> HeartRateSummary? {
        let sorted = samples.sorted { $0.time < $1.time }
        guard let first = sorted.first else { return nil }

        var zoneSeconds = Array(repeating: 0.0, count: zones.bands.count)
        var weightedSum = 0.0
        var heldSeconds = 0.0
        for (sample, next) in zip(sorted, sorted.dropFirst()) {
            let held = held(sample, until: next, maxHold: maxHold, intervals: intervals)
            guard held > 0 else { continue }
            weightedSum += sample.bpm * held
            heldSeconds += held
            if let index = zones.bandIndex(for: sample.bpm) {
                zoneSeconds[index] += held
            }
        }

        return HeartRateSummary(
            average: heldSeconds > 0 ? weightedSum / heldSeconds : first.bpm,
            maximum: sorted.map(\.bpm).max() ?? first.bpm,
            sustainedMaximum: sustainedMaximum(sorted),
            zones: zones.bands.indices.map { ZoneDuration(band: zones.bands[$0], seconds: zoneSeconds[$0]) }
        )
    }
}
