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

public struct SpeedChangeRule: Sendable, Hashable {
    /// m/s². Football GPS units at 10 Hz mostly count from 3 m/s²; watch GPS gives one fix a
    /// second, and averaging speed over that second flattens the short peaks a 3 m/s² cut-off
    /// needs. See docs/research/ACCELERATIONS.md.
    public var threshold: Double

    public init(threshold: Double = 2) {
        self.threshold = threshold
    }
}

/// Counts accelerations and decelerations from the one-second GPS segments.
///
/// Speed is smoothed with a running median over five seconds. A fix that jumps away and back
/// spoils the two segments around it; the median removes both, while a real change of speed,
/// which lasts, keeps its edge. An effort is a run of one-second speed changes at or beyond
/// the threshold, kept only when the new speed holds for the next second.
public enum AccelerationAnalyzer {
    public static func changes(
        _ segments: [TrackSegment], rule: SpeedChangeRule = SpeedChangeRule()
    ) -> (accelerations: [SpeedChange], decelerations: [SpeedChange]) {
        var accelerations: [SpeedChange] = []
        var decelerations: [SpeedChange] = []
        let radius = 2
        for chain in chains(segments) where chain.count >= 2 * radius + 2 {
            // Only where the full window fits: at the ends of a chain one bad fix could still win the median.
            let inner = radius..<(chain.count - radius)
            let times = Array(chain.map { ($0.start + $0.end) / 2 }[inner])
            let speed = Array(runningMedian(chain.map(\.speed), radius: radius)[inner])
            accelerations += runs(times: times, speed: speed, threshold: rule.threshold, sign: 1)
            decelerations += runs(times: times, speed: speed, threshold: rule.threshold, sign: -1)
        }
        return (accelerations, decelerations)
    }

    /// Splits the track where a GPS gap or a dropped fix breaks the chain of segments.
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

    private static func runs(times: [Double], speed: [Double], threshold: Double, sign: Double) -> [SpeedChange] {
        let n = speed.count
        func rate(_ i: Int) -> Double { sign * (speed[i + 1] - speed[i]) / (times[i + 1] - times[i]) }

        var result: [SpeedChange] = []
        var i = 0
        while i < n - 1 {
            guard rate(i) >= threshold else {
                i += 1
                continue
            }
            var end = i + 1
            var peak = rate(i)
            while end < n - 1, rate(end) >= threshold {
                peak = max(peak, rate(end))
                end += 1
            }
            // The effort spans the whole rise (or fall) around the steep part; 0.1 m/s ignores rounding on flat stretches.
            var first = i
            while first > 0, sign * (speed[first] - speed[first - 1]) > 0.1 { first -= 1 }
            while end < n - 1, sign * (speed[end + 1] - speed[end]) > 0.1 { end += 1 }
            let gain = sign * (speed[end] - speed[first])
            let holds = end + 1 >= n || sign * (speed[end] - speed[end + 1]) <= gain / 2
            if holds {
                result.append(SpeedChange(
                    start: times[first], end: times[end], fromSpeed: speed[first], toSpeed: speed[end], peak: sign * peak
                ))
            }
            i = end
        }
        return result
    }
}
