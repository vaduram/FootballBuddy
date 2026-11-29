public struct SessionReport: Sendable, Hashable {
    /// Seconds from the first to the last recorded sample.
    public var duration: Double
    public var movement: MovementSummary
    public var heartRate: HeartRateSummary?

    public init(
        locations: [LocationSample],
        heartRates: [HeartRateSample],
        maxHeartRate: Double,
        filter: TrackFilter = TrackFilter(),
        speedZones: ZoneScale = .footballSpeedKmh,
        sprintRule: SprintRule = SprintRule(),
        speedChangeRule: SpeedChangeRule = SpeedChangeRule()
    ) {
        let times = locations.map(\.time) + heartRates.map(\.time)
        duration = (times.max() ?? 0) - (times.min() ?? 0)
        movement = MovementAnalyzer.summarize(
            MovementAnalyzer.segments(locations, filter: filter),
            zones: speedZones,
            sprint: sprintRule,
            speedChange: speedChangeRule
        )
        heartRate = HeartRateAnalyzer.summarize(heartRates, zones: .heartRate(maxHeartRate: maxHeartRate))
    }
}
