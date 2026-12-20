import Foundation

/// What the app has learned about the player from their sessions. Every value comes from
/// the robust per-session figures, so one sensor glitch cannot move the player's zones.
public struct PlayerProfile: Sendable, Equatable {
    /// Personal maxima come from this many days back only, so an artefact does not stay forever
    /// and the maximum heart rate can follow age (docs/research/algorithms/FITNESS.md §2.5, §2.9).
    public static let windowDays = 365
    /// App default: a maximum heart rate above the age estimate needs a second session this close (bpm).
    public static let maxHeartRateConfirmationBpm = 3.0

    public var sessions: Int
    /// Best sustained top speed of the last 12 months, km/h.
    public var topSpeedKmh: Double?
    /// Highest sustained heart rate of the last 12 months the zones may use: a value at or below
    /// the age estimate as measured; a higher one at once when it comes from a chest strap or a 30-15 IFT (the player ran
    /// to exhaustion), otherwise once another session came within `maxHeartRateConfirmationBpm` of it. Without an age
    /// estimate every value needs that.
    public var maxHeartRate: Double?

    public init(_ summaries: [SessionSummary], now: Date, ageEstimate: Double? = nil) {
        let windowStart = now.addingTimeInterval(-Double(Self.windowDays) * 86_400)
        let recent = summaries.filter { $0.startDate >= windowStart }
        sessions = summaries.count
        topSpeedKmh = recent.map(\.robustTopSpeed).filter { $0 > 0 }.max().map { $0 * 3.6 }
        let candidates = recent.compactMap { summary -> (rate: Double, direct: Bool)? in
            guard let rate = summary.sustainedMaxHeartRate ?? summary.maxHeartRate, rate > 0 else { return nil }
            return (rate, summary.measuresMaximumDirectly)
        }
        let rates = candidates.map(\.rate)
        maxHeartRate = candidates.filter { candidate in
            if let ageEstimate, candidate.rate <= ageEstimate { return true }
            if candidate.direct { return true }
            return rates.filter { abs($0 - candidate.rate) <= Self.maxHeartRateConfirmationBpm }.count >= 2
        }.map(\.rate).max()
    }
}

extension SessionSummary {
    /// The heart rate comes from a source whose maximum the zones may learn at once (research Dec 2026, note 02, evidence
    /// low, our choice, decision P44): a chest strap (`HeartRateProfile.sensor`), or a 30-15 IFT, which ends at exhaustion.
    /// A wrist recording of an ordinary session still needs a second session to confirm it.
    var measuresMaximumDirectly: Bool {
        heartRateProfile?.sensor == .strap || fitnessTest?.kind == .ift3015
    }
}
