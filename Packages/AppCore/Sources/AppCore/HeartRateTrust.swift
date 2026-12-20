import Foundation

/// When the minutes above 90 % of the maximum heart rate may be shown as a number (research Dec 2026, report 6.2 row 10,
/// decision P16). The wrist sensor most likely loses readings in the hardest moments (inferred, note 27), and an age
/// estimate of the maximum can be off by up to ±20 beats (95 % limits of ±18 to ±23, note 02), so with both the 90 % line
/// would be drawn at random. A chest strap (or another
/// external sensor the app recognises by its sampling rate) or a measured maximum removes one of the two causes.
public enum HeartRateTrust {
    /// - Parameters:
    ///   - sensor: where the session's heart rate came from (`HeartRateProfile.sensor`); `nil` counts as the wrist.
    ///   - basis: where the maximum the 90 % line uses came from; learned from sessions, from a test and typed in count as measured.
    public static func showsMinutesAbove90(sensor: HeartRateSensor?, basis: MaxHeartRateBasis) -> Bool {
        sensor == .strap || !basis.isEstimated
    }
}

/// The share of the played time that has a heart-rate value, and the same share while the player ran fast, so the
/// player sees when time in zones and the load cannot be trusted (research Dec 2026, note 27: the gaps most likely sit
/// in the most intense moments, an inference; decision C5). Derived from the sample times and the track, nothing is stored.
public struct HeartRateCoverage: Sendable, Hashable {
    /// 0...1: played seconds with a value by the rules of `HeartRateProfile` (a reading counts across a gap of up to
    /// `HeartRateProfile.interpolateSeconds`, or 5 s beside it), over all played seconds.
    public var share: Double
    /// Same, over the seconds of fast running; `nil` with fewer than `minimumFastSeconds` of it.
    public var fastShare: Double?

    /// App defaults (design choices): fast running shorter than this says too little, and it is shown only when it is
    /// at least this much lower than the whole.
    public static let minimumFastSeconds = 30.0
    public static let clearDifference = 0.10

    /// Whether the fast-running share is lower than the whole by `clearDifference` or more.
    public var showsFastShare: Bool {
        guard let fastShare else { return false }
        return share - fastShare >= Self.clearDifference
    }

    public var percent: Int { Int((min(1, max(0, share)) * 100).rounded()) }
    public var fastPercent: Int? { fastShare.map { Int((min(1, max(0, $0)) * 100).rounded()) } }

    /// `nil` without heart rate or without played time.
    public static func build(samples: [HeartRateSample], intervals: [ActiveInterval],
                             fastRunning: [ClosedRange<Double>] = []) -> HeartRateCoverage? {
        let sorted = HeartRateProfile.valid(samples).sorted { $0.time < $1.time }
        guard let first = sorted.first, let last = sorted.last else { return nil }
        let spans: [(Double, Double)] = intervals.isEmpty
            ? [(first.time, last.time)]
            : intervals.map { ($0.start, $0.end) }.sorted { $0.0 < $1.0 }
        var total = 0.0, covered = 0.0, fast = 0.0, fastCovered = 0.0
        var index = 0
        for (start, end) in spans where end > start {
            var t = start
            while t < end {
                let step = min(1, end - t)
                let mid = t + step / 2
                let hasValue = HeartRateProfile.value(at: mid, in: sorted, index: &index) != nil
                let isFast = fastRunning.contains { $0.contains(mid) }
                total += step
                if hasValue { covered += step }
                if isFast {
                    fast += step
                    if hasValue { fastCovered += step }
                }
                t += step
            }
        }
        guard total > 0 else { return nil }
        return HeartRateCoverage(share: covered / total,
                                 fastShare: fast >= minimumFastSeconds ? fastCovered / fast : nil)
    }
}
