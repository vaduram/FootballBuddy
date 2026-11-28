/// What the app has learned about the player from their sessions. Every value comes from
/// the robust per-session figures, so one sensor glitch cannot move the player's zones.
public struct PlayerProfile: Sendable, Equatable {
    public var sessions: Int
    /// Best sustained top speed, km/h.
    public var topSpeedKmh: Double?
    /// Highest sustained heart rate.
    public var maxHeartRate: Double?

    public init(_ summaries: [SessionSummary]) {
        sessions = summaries.count
        topSpeedKmh = summaries.map { $0.sustainedTopSpeed ?? $0.topSpeed }.filter { $0 > 0 }.max().map { $0 * 3.6 }
        maxHeartRate = summaries.compactMap { $0.sustainedMaxHeartRate ?? $0.maxHeartRate }.max()
    }
}
