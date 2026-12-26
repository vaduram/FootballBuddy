/// A quick change of running speed found in the GPS track.
public struct SpeedChange: Sendable, Hashable {
    /// Seconds since the session start.
    public var start: Double
    public var end: Double
    /// m/s, smoothed speed before and after the change.
    public var fromSpeed: Double
    public var toSpeed: Double
    /// m/s², largest one-second change; negative for decelerations.
    public var peak: Double

    public var duration: Double { end - start }
}

/// An acceleration is defined by the speed gained over a few seconds, which one GPS fix a second
/// can resolve, not by an acceleration rate in m/s², which it cannot (Nyquist limit 0.5 Hz).
/// docs/research/algorithms/FITNESS.md 2.8; the thresholds are our choice [Inferred, Low].
public struct SpeedChangeRule: Sendable, Hashable {
    /// m/s gained within `windowSeconds`: 2.5 m/s = 9 km/h.
    public var minGain: Double
    public var windowSeconds: Double
    /// m/s, the player's top speed. An effort starts below `startShare` of it and reaches `reachShare`.
    public var topSpeed: Double
    public var startShare: Double
    public var reachShare: Double
    /// Fixes reported less accurate than this (meters) are left out, instead of heavier smoothing.
    public var maxAccuracy: Double

    /// 27 km/h, until the player has a top speed of their own.
    public static let defaultTopSpeed = 7.5

    public init(topSpeedKmh: Double? = nil, minGain: Double = 2.5, windowSeconds: Double = 3,
                startShare: Double = 0.5, reachShare: Double = 0.6, maxAccuracy: Double = 10) {
        topSpeed = topSpeedKmh.flatMap { $0 > 0 ? $0 / 3.6 : nil } ?? Self.defaultTopSpeed
        self.minGain = minGain
        self.windowSeconds = windowSeconds
        self.startShare = startShare
        self.reachShare = reachShare
        self.maxAccuracy = maxAccuracy
    }

    /// m/s
    public var startBelow: Double { startShare * topSpeed }
    public var reach: Double { reachShare * topSpeed }
}

/// Counts accelerations (and, kept for the data only, decelerations) from the one-second GPS segments.
///
/// Speed is smoothed with a running median over three seconds, so the one fast segment of a fix
/// that jumps ahead is removed while a short real burst survives; a fix that jumps out and back
/// makes two fast segments and is dropped before (`MovementAnalyzer.withoutSpikes`). An
/// acceleration starts below half the player's top speed, gains at least 9 km/h within 3 s,
/// reaches 60 % of the top speed and is still there a second later. A deceleration is the mirror
/// image. Counts depend on these choices: compare them only with the player's own sessions, never
/// with GPS-vest figures.
public enum AccelerationAnalyzer {
    public static func changes(
        _ segments: [TrackSegment], rule: SpeedChangeRule = SpeedChangeRule()
    ) -> (accelerations: [SpeedChange], decelerations: [SpeedChange]) {
        var accelerations: [SpeedChange] = []
        var decelerations: [SpeedChange] = []
        let radius = 1
        let precise = segments.filter { ($0.accuracy ?? 0) <= rule.maxAccuracy }
        for chain in chains(precise) where chain.count >= 2 * radius + 2 {
            // Only where the full window fits: at the ends of a chain one bad fix could still win the median.
            let inner = radius..<(chain.count - radius)
            let times = Array(chain.map { ($0.start + $0.end) / 2 }[inner])
            let speed = Array(runningMedian(chain.map(\.speed), radius: radius)[inner])
            accelerations += efforts(times: times, speed: speed, rule: rule, speedingUp: true)
            decelerations += efforts(times: times, speed: speed, rule: rule, speedingUp: false)
        }
        return (accelerations, decelerations)
    }

    /// Splits the track where a GPS gap, a dropped or an imprecise fix breaks the chain of segments.
    static func chains(_ segments: [TrackSegment]) -> [[TrackSegment]] {
        var result: [[TrackSegment]] = []
        for segment in segments {
            if let last = result.last?.last, abs(last.end - segment.start) < 1e-6 {
                result[result.count - 1].append(segment)
            } else {
                result.append([segment])
            }
        }
        return result
    }

    static func runningMedian(_ values: [Double], radius: Int) -> [Double] {
        values.indices.map { i in
            let reach = min(radius, i, values.count - 1 - i)
            let window = values[(i - reach)...(i + reach)].sorted()
            return window[window.count / 2]
        }
    }

    private static func efforts(times: [Double], speed: [Double], rule: SpeedChangeRule, speedingUp: Bool) -> [SpeedChange] {
        func gain(_ a: Int, _ b: Int) -> Double { speedingUp ? speed[b] - speed[a] : speed[a] - speed[b] }
        var result: [SpeedChange] = []
        var rising = false
        _ = scan(times: times, speed: speed, rule: rule, speedingUp: speedingUp, complete: true, rising: &rising) { end, last in
            // The effort spans the whole rise (or fall); 0.1 m/s ignores rounding on flat stretches.
            var first = end
            while first > 0, gain(first - 1, first) > 0.1 { first -= 1 }
            let peak = (first..<last).map { gain($0, $0 + 1) / (times[$0 + 1] - times[$0]) }.max() ?? 0
            result.append(SpeedChange(start: times[first], end: times[last], fromSpeed: speed[first], toSpeed: speed[last],
                                      peak: speedingUp ? peak : -peak))
        }
        return result
    }

    /// The greedy scan over the smoothed speeds, resumable so that the live count on the watch runs the same rules. `found`
    /// gets the sample that reached the effort and the last one of its rise. With `complete == false` more samples may
    /// follow: the scan stops at the first decision they could change and returns that index, and the next call passes the
    /// samples from there on with the same `rising`.
    static func scan(times: [Double], speed: [Double], rule: SpeedChangeRule, speedingUp: Bool, complete: Bool,
                     rising: inout Bool, found: (_ end: Int, _ last: Int) -> Void) -> Int {
        let n = speed.count
        func gain(_ a: Int, _ b: Int) -> Double { speedingUp ? speed[b] - speed[a] : speed[a] - speed[b] }
        func slow(_ i: Int) -> Bool { speed[i] < rule.startBelow }
        func fast(_ i: Int) -> Bool { speed[i] >= rule.reach }
        func before(_ i: Int) -> Bool { speedingUp ? slow(i) : fast(i) }
        func after(_ i: Int) -> Bool { speedingUp ? fast(i) : slow(i) }
        func topOfRise(from i: Int) -> Int {
            var last = i
            while last + 1 < n, gain(last, last + 1) > 0.1 { last += 1 }
            return last
        }

        var k = 0
        // An effort counted before is still rising: the next one can only start after its top.
        if rising, n > 0 {
            let top = topOfRise(from: 0)
            if !complete, top == n - 1 { return top }
            rising = false
            k = top + 1
        }
        while k < n {
            guard before(k) else {
                k += 1
                continue
            }
            var hit: Int?
            var e = k + 1
            while e < n, times[e] - times[k] <= rule.windowSeconds + 1e-6 {
                if gain(k, e) >= rule.minGain, after(e) {
                    hit = e
                    break
                }
                e += 1
            }
            guard let end = hit else {
                if !complete, e == n { return k }
                k += 1
                continue
            }
            // The new speed must still be there a second later.
            guard end + 1 < n else {
                if !complete { return k }
                k = end + 1
                continue
            }
            guard after(end + 1) else {
                k = end + 1
                continue
            }
            let last = topOfRise(from: end)
            found(end, last)
            if !complete, last == n - 1 {
                rising = true
                return last
            }
            k = last + 1
        }
        return n
    }
}

/// Accelerations mean something only against the player's own sessions of the same kind.
public enum AccelerationHistory {
    public static let minSessions = 5
    public static let recentSessions = 10

    /// Efforts start and end at shares of the MSS, so only sessions analysed with an MSS within this (km/h)
    /// of the compared one count the same way. An app choice: 1 km/h moves the 60 % target by 0.6 km/h.
    static let sameTopSpeedTolerance = 1.0

    /// The median of the player's last 10 sessions of the same kind before this one, counted the
    /// current way (same definition version, MSS within `sameTopSpeedTolerance`); `nil` until there are 5.
    public static func usual(before summary: SessionSummary, in summaries: [SessionSummary]) -> Double? {
        func topSpeedKmh(_ s: SessionSummary) -> Double {
            s.context?.personalTopSpeedKmh.flatMap { $0 > 0 ? $0 : nil } ?? SpeedChangeRule.defaultTopSpeed * 3.6
        }
        let reference = topSpeedKmh(summary)
        let earlier = summaries
            .filter { $0.kind == summary.kind && $0.startDate < summary.startDate
                && ($0.analysisVersion ?? 0) >= SessionSummary.currentAnalysisVersion
                && abs(topSpeedKmh($0) - reference) <= sameTopSpeedTolerance }
            .sorted { $0.startDate > $1.startDate }
            .compactMap(\.accelerations)
            .prefix(recentSessions)
        guard earlier.count >= minSessions else { return nil }
        return Stats.median(earlier.map(Double.init))
    }
}
