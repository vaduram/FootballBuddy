import Foundation

/// A stretch of steady running inside an ordinary session: the raw material of the
/// heart-rate-at-speed trend (docs/research/algorithms/FITNESS.md 2.2, Tier A).
public struct SteadyRun: Codable, Sendable, Hashable {
    /// Session seconds.
    public var start: Double
    public var seconds: Double
    /// Mean GPS speed over the whole run.
    public var speedKmh: Double
    /// Mean heart rate over the run's last minute, once the heart rate has settled.
    public var heartRate: Double
    /// Inferred from how often heart rate arrived: a chest strap sends every second, the watch sensor about every 5 s.
    public var source: FitnessHeartRateSource

    public init(start: Double, seconds: Double, speedKmh: Double, heartRate: Double, source: FitnessHeartRateSource) {
        self.start = start
        self.seconds = seconds
        self.speedKmh = speedKmh
        self.heartRate = heartRate
        self.source = source
    }
}

/// Finds steady runs: at least 3 minutes where the 5-s median speed stays within ±1 km/h of the
/// run's mean, the mean being 7–13 km/h. Heart rate needs 3–4 min to settle and is averaged over
/// the last 60 s (Buchheit 2014). Thresholds without a citation are our choice [Inferred].
public enum SteadyRunDetector {
    public static let minSeconds = 180.0
    /// One value per steady stretch, taken at minute 3–4 like a test stage; longer running adds
    /// cardiac drift, not information [Inferred].
    public static let maxSeconds = 240.0
    public static let speedRangeKmh = 7.0...13.0
    public static let toleranceKmh = 1.0
    public static let heartRateWindow = 60.0
    /// The watch sensor gives about 12 values a minute.
    public static let minHeartSamples = 6
    public static let maxHeartRateSpread = 8.0
    /// Share of the run's seconds with a GPS speed.
    public static let minCoverage = 0.8
    /// Heart rate stays up after repeated sprints: a run starting within 10 min of 2 sprints in 3 min is left out.
    public static let sprintClusterSeconds = 180.0
    public static let afterSprintsSeconds = 600.0
    /// A strap sends about every second; the watch sensor about every 5 s.
    public static let strapMaxGapSeconds = 2.0

    public static func runs(_ record: SessionRecord, sprintStarts: [Double] = [], filter: TrackFilter = TrackFilter()) -> [SteadyRun] {
        guard record.fitnessTest == nil else { return [] }
        let segments = MovementAnalyzer.segments(record.locations, filter: filter)
        guard let first = segments.first?.start, let last = segments.last?.end, last > first else { return [] }
        let origin = first.rounded(.down)
        let count = Int((last - origin).rounded(.up))
        var raw = [Double?](repeating: nil, count: count)
        for segment in segments where segment.duration > 0 {
            var t = max(segment.start, origin)
            while t < segment.end {
                let index = Int((t - origin).rounded(.down))
                if index >= 0 && index < count { raw[index] = segment.speed * 3.6 }
                t += 1
            }
        }
        let smooth = median(raw, radius: 2)
        let heartRates = HeartRateProfile.valid(record.heartRates).sorted { $0.time < $1.time }
        let sprints = sprintStarts.sorted()

        var result: [SteadyRun] = []
        var i = 0
        while i < count {
            guard let window = steadyWindow(smooth, from: i) else {
                i += 1
                continue
            }
            let start = origin + Double(window.lowerBound)
            let seconds = Double(window.count)
            if let run = run(start: start, seconds: seconds, raw: raw[window], heartRates: heartRates),
               !followsSprints(start, sprints) {
                result.append(run)
            }
            // The rest of this steady stretch would only repeat the same run with more drift.
            let pace = mean(smooth[window])
            var j = window.upperBound
            while j < count, let value = smooth[j], abs(value - pace) <= toleranceKmh { j += 1 }
            i = max(j, i + 1)
        }
        return result
    }

    /// The longest window from `start` (up to `maxSeconds`) whose speeds all stay within the tolerance
    /// of its mean, when it is long enough, covered enough and in the speed range. It ends at its last speed:
    /// a trailing GPS gap would put seconds of unknown pace into the heart rate's last minute.
    static func steadyWindow(_ speeds: [Double?], from start: Int) -> Range<Int>? {
        guard speeds[start] != nil else { return nil }
        let limit = min(speeds.count, start + Int(maxSeconds))
        var low = Double.infinity, high = -Double.infinity, sum = 0.0, values = 0
        var end = start
        while end < limit {
            if let v = speeds[end] {
                let newLow = min(low, v), newHigh = max(high, v)
                let mean = (sum + v) / Double(values + 1)
                guard newHigh - mean <= toleranceKmh, mean - newLow <= toleranceKmh else { break }
                low = newLow
                high = newHigh
                sum += v
                values += 1
            }
            end += 1
        }
        while end > start, speeds[end - 1] == nil { end -= 1 }
        let length = end - start
        guard Double(length) >= minSeconds, values > 0, Double(values) / Double(length) >= minCoverage,
              speedRangeKmh.contains(sum / Double(values)) else { return nil }
        return start..<end
    }

    static func run(start: Double, seconds: Double, raw: ArraySlice<Double?>, heartRates: [HeartRateSample]) -> SteadyRun? {
        let speeds = raw.compactMap { $0 }
        guard !speeds.isEmpty else { return nil }
        let end = start + seconds
        let window = heartRates.filter { $0.time >= end - heartRateWindow && $0.time < end }
        guard window.count >= minHeartSamples, let stats = Stats(window.map(\.bpm)), stats.sd <= maxHeartRateSpread else { return nil }
        let gaps = zip(window, window.dropFirst()).map { $1.time - $0.time }
        let source: FitnessHeartRateSource = (Stats.median(gaps) ?? .infinity) <= strapMaxGapSeconds ? .strap : .watch
        return SteadyRun(start: start, seconds: seconds, speedKmh: speeds.reduce(0, +) / Double(speeds.count),
                         heartRate: stats.mean, source: source)
    }

    static func followsSprints(_ start: Double, _ sprints: [Double]) -> Bool {
        zip(sprints, sprints.dropFirst()).contains { first, second in
            second - first <= sprintClusterSeconds && start - second >= 0 && start - second <= afterSprintsSeconds
        }
    }

    static func median(_ values: [Double?], radius: Int) -> [Double?] {
        values.indices.map { i in
            guard values[i] != nil else { return nil }
            let window = values[max(0, i - radius)...min(values.count - 1, i + radius)].compactMap { $0 }
            return Stats.median(window)
        }
    }

    static func mean(_ values: ArraySlice<Double?>) -> Double {
        let present = values.compactMap { $0 }
        return present.isEmpty ? 0 : present.reduce(0, +) / Double(present.count)
    }
}

/// Heart rate at the player's own reference speed, from steady runs, with a change rule built on
/// the player's own noise.
public struct HeartRateAtSpeed: Sendable, Equatable {
    public struct Point: Sendable, Equatable {
        public var date: Date
        /// Converted to `referenceKmh` along the player's line.
        public var bpm: Double
    }

    /// The median speed of the player's first 5 runs, rounded to 0.5 km/h, so later runs need little conversion.
    public var referenceKmh: Double
    public var source: FitnessHeartRateSource
    /// bpm per km/h.
    public var slope: Double
    /// Standard deviation of the converted values over 12 weeks; 5 bpm until there are 8 runs.
    public var noiseBpm: Double
    /// The last 12 weeks, oldest first.
    public var points: [Point]
    public var recentMean: Double?
    public var previousMean: Double?
    public var recentCount: Int
    public var previousCount: Int
    /// The change the windows would have to differ by.
    public var thresholdBpm: Double?
    /// `nil` until both 4-week windows have 3 runs; `falling` means a lower heart rate, which usually means fitter.
    public var direction: TrainingStatus.Direction?

    /// The player's usual range for the chart's shaded band: the mean of the 12 weeks of runs plus and minus their own
    /// spread. Our choice of one spread; `nil` until there are `HeartRateAtSpeedTrend.minRunsForNoise` runs, when the
    /// spread is the player's own and not the 5 bpm default.
    public var usualBand: ClosedRange<Double>? {
        guard points.count >= HeartRateAtSpeedTrend.minRunsForNoise, let mean = Stats(points.map(\.bpm))?.mean else { return nil }
        return (mean - noiseBpm)...(mean + noiseBpm)
    }
}

public enum HeartRateAtSpeedTrend {
    public static let windowDays = 28
    public static let historyDays = 84
    public static let minRunsPerWindow = 3
    public static let referenceRuns = 5
    public static let minRunsForNoise = 8
    public static let defaultNoiseBpm = 5.0
    public static let defaultSlope = 5.0
    public static let plausibleSlope = 2.0...12.0
    /// Pairs of runs closer than this in speed say nothing about the slope.
    public static let minSpeedSpreadKmh = 0.5
    /// One test's typical error (Buchheit 2014) as a floor under the player's own noise.
    public static let minChangePercent = 3.0

    struct DatedRun {
        var date: Date
        var run: SteadyRun
    }

    public static func compute(summaries: [SessionSummary], now: Date) -> HeartRateAtSpeed? {
        let all = summaries.flatMap { summary in
            (summary.steadyRuns ?? []).map { DatedRun(date: summary.startDate.addingTimeInterval($0.start), run: $0) }
        }
        .filter { $0.date <= now }
        .sorted { $0.date < $1.date }
        let historyStart = now.addingTimeInterval(-Double(historyDays) * 86_400)
        let recentStart = now.addingTimeInterval(-Double(windowDays) * 86_400)
        let previousStart = now.addingTimeInterval(-2 * Double(windowDays) * 86_400)

        func qualifies(_ source: FitnessHeartRateSource) -> Bool {
            let runs = all.filter { $0.run.source == source }
            return runs.filter { $0.date > recentStart }.count >= minRunsPerWindow
                && runs.filter { $0.date > previousStart && $0.date <= recentStart }.count >= minRunsPerWindow
        }
        // Strap and watch sensor are never mixed; the strap wins when both have enough, and on a tie.
        let sources: [FitnessHeartRateSource] = [.strap, .watch]
        let recentCounts = sources.map { source in all.filter { $0.run.source == source && $0.date > historyStart }.count }
        let busiest = recentCounts.max().flatMap { most in most > 0 ? sources[recentCounts.firstIndex(of: most) ?? 0] : nil }
        guard let source = sources.first(where: qualifies) ?? busiest else { return nil }

        let runs = all.filter { $0.run.source == source }
        let history = runs.filter { $0.date > historyStart }
        guard !history.isEmpty, let reference = Stats.median(runs.prefix(referenceRuns).map(\.run.speedKmh)) else { return nil }
        let referenceKmh = (reference * 2).rounded() / 2
        let fitted = LineFit.theilSen(history.map { (x: $0.run.speedKmh, y: $0.run.heartRate) }, minSpread: minSpeedSpreadKmh)?.slope
        let slope = fitted.flatMap { plausibleSlope.contains($0) ? $0 : nil } ?? defaultSlope
        let points = history.map { HeartRateAtSpeed.Point(date: $0.date, bpm: $0.run.heartRate + slope * (referenceKmh - $0.run.speedKmh)) }
        let noise = points.count >= minRunsForNoise ? (Stats(points.map(\.bpm))?.sd ?? defaultNoiseBpm) : defaultNoiseBpm

        let recent = points.filter { $0.date > recentStart }.map(\.bpm)
        let previous = points.filter { $0.date > previousStart && $0.date <= recentStart }.map(\.bpm)
        var trend = HeartRateAtSpeed(referenceKmh: referenceKmh, source: source, slope: slope, noiseBpm: noise, points: points,
                                     recentMean: Stats(recent)?.mean, previousMean: Stats(previous)?.mean,
                                     recentCount: recent.count, previousCount: previous.count)
        if recent.count >= minRunsPerWindow, previous.count >= minRunsPerWindow, let now = trend.recentMean, let before = trend.previousMean {
            // Hopkins: when noise exceeds the smallest signal, only a change beyond 2 × the noise of the difference counts.
            let threshold = max(2 * noise * (1 / Double(recent.count) + 1 / Double(previous.count)).squareRoot(),
                                before * minChangePercent / 100)
            let change = now - before
            trend.thresholdBpm = threshold
            trend.direction = change <= -threshold ? .falling : change >= threshold ? .rising : .steady
        }
        return trend
    }
}
