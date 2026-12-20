public struct ZoneDuration: Sendable, Hashable {
    public var band: ZoneBand
    public var seconds: Double
}

public struct HeartRateSummary: Sendable, Hashable {
    public var average: Double
    public var maximum: Double
    /// Highest median of `sustainedWindow` consecutive samples: a single optical-sensor spike
    /// (e.g. locking onto running cadence) cannot set it, and with the wrist sensor (readings about 5 s apart) neither can a
    /// window that holds a jump of more than `artefactJumpBpm`, unless every window holds one. `nil` with too few samples.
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

    /// A step between neighbouring wrist readings bigger than this is an artefact, not a heartbeat change: FITNESS.md §2.4
    /// ("HR jumps by > 25 bpm between consecutive 5-s samples", an inferred rule, evidence low; note 02 of the December 2026
    /// research, design choice).
    public static let artefactJumpBpm = 25.0

    /// The highest median of `window` consecutive readings. With `skippingJumps` a window that holds a step over
    /// `artefactJumpBpm` between two neighbours is no candidate (used for the wrist sensor, whose maximum the player's
    /// zones may learn). When every window holds such a step the plain rule answers: `nil` would send
    /// `PlayerProfile` to the raw maximum of the session, the one value a spike does set.
    public static func sustainedMaximum(_ sorted: [HeartRateSample], window: Int = sustainedWindow,
                                        skippingJumps: Bool = false) -> Double? {
        guard sorted.count >= window else { return nil }
        let best = (0...(sorted.count - window)).compactMap { start -> Double? in
            let slice = sorted[start..<start + window]
            if skippingJumps, zip(slice, slice.dropFirst()).contains(where: { abs($1.bpm - $0.bpm) > artefactJumpBpm }) {
                return nil
            }
            let values = slice.map(\.bpm).sorted()
            return values[window / 2]
        }.max()
        return best ?? (skippingJumps ? sustainedMaximum(sorted, window: window) : nil)
    }

    /// The stretches of time the player ran at `aboveKmh` or faster, from the GPS segments. A segment counts at its own
    /// mean speed; the sprint gates of `MovementAnalyzer` are not applied (an app default: this only decides which gap seconds
    /// are not guessed).
    public static func fastRunning(_ segments: [TrackSegment], aboveKmh: Double) -> [ClosedRange<Double>] {
        let threshold = aboveKmh / 3.6
        var windows: [ClosedRange<Double>] = []
        for segment in segments.sorted(by: { $0.start < $1.start }) where segment.duration > 0 && segment.speed >= threshold {
            if let last = windows.last, segment.start <= last.upperBound {
                windows[windows.count - 1] = last.lowerBound...max(last.upperBound, segment.end)
            } else {
                windows.append(segment.start...segment.end)
            }
        }
        return windows
    }

    /// Seconds of `from...to` that lie inside `windows` (sorted, not overlapping).
    static func overlap(_ windows: [ClosedRange<Double>], from: Double, to: Double) -> Double {
        windows.reduce(0) { $0 + max(0, min($1.upperBound, to) - max($1.lowerBound, from)) }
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
    ///
    /// The zones follow one more rule (our choice: the research gives the direction, not the number). The watch holds back
    /// readings that movement has spoiled (Apple's white paper as note 27 cites it), so the gaps most likely sit where the
    /// player moves hardest (the note's inference, confidence medium), and carrying the last reading across such a gap
    /// understates the load. Time inside a gap (longer than `HeartRateGaps.minimumSeconds` between two readings) during
    /// which the player ran inside `fastRunning` is not assigned to any zone; it counts as no heart rate. Everywhere else the
    /// `maxHold` rule stands. The average, the maximum and `secondsAtOrAbove` keep the plain holding rule, so what is stored
    /// with the session does not change.
    public static func summarize(
        _ samples: [HeartRateSample],
        zones: ZoneScale,
        maxHold: Double = 30,
        intervals: [ActiveInterval] = [],
        fastRunning: [ClosedRange<Double>] = []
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
            var zoned = held
            if next.time - sample.time > HeartRateGaps.minimumSeconds {
                zoned -= overlap(fastRunning, from: sample.time, to: sample.time + held)
            }
            if zoned > 0, let index = zones.bandIndex(for: sample.bpm) {
                zoneSeconds[index] += zoned
            }
        }

        return HeartRateSummary(
            average: heldSeconds > 0 ? weightedSum / heldSeconds : first.bpm,
            maximum: sorted.map(\.bpm).max() ?? first.bpm,
            sustainedMaximum: sustainedMaximum(sorted, skippingJumps: HeartRateProfile.detectSensor(sorted) == .optical),
            zones: zones.bands.indices.map { ZoneDuration(band: zones.bands[$0], seconds: zoneSeconds[$0]) }
        )
    }
}
