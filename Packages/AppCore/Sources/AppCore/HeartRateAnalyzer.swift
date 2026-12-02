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

    public static let chartPadding = 5.0
    public static let chartMinimumSpan = 40.0
    public static let chartLimits = 30.0...230.0

    /// The session heart-rate chart's y axis (app design choices, not from a study): the readings with
    /// 5 bpm either side, rounded out to tens, at least 40 bpm tall so a steady line is not blown up into
    /// noise, inside 30–230 bpm so one corrupt reading cannot stretch it.
    public static func chartDomain(_ bpm: [Double]) -> ClosedRange<Double> {
        let values = bpm.filter(\.isFinite)
        guard let low = values.min(), let high = values.max() else { return chartLimits }
        var lower = ((low - chartPadding) / 10).rounded(.down) * 10
        var upper = ((high + chartPadding) / 10).rounded(.up) * 10
        let missing = chartMinimumSpan - (upper - lower)
        if missing > 0 {
            lower -= (missing / 20).rounded(.up) * 10
            upper = max(upper, lower + chartMinimumSpan)
        }
        lower = min(max(lower, chartLimits.lowerBound), chartLimits.upperBound - chartMinimumSpan)
        upper = max(min(upper, chartLimits.upperBound), chartLimits.lowerBound + chartMinimumSpan)
        return lower...upper
    }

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
