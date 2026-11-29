public struct SessionReport: Sendable, Hashable {
    /// Active seconds of the intervals; without intervals, from the first to the last recorded sample.
    public var duration: Double
    public var movement: MovementSummary
    public var heartRate: HeartRateSummary?

    /// With `intervals`, only what was recorded inside them counts, so half-time, pauses and a break
    /// split off afterwards add neither distance nor minutes.
    public init(
        locations: [LocationSample],
        heartRates: [HeartRateSample],
        intervals: [ActiveInterval] = [],
        maxHeartRate: Double,
        filter: TrackFilter = TrackFilter(),
        speedZones: ZoneScale = .footballSpeedKmh,
        sprintRule: SprintRule = SprintRule(),
        speedChangeRule: SpeedChangeRule = SpeedChangeRule()
    ) {
        let played = intervals.isEmpty ? heartRates : heartRates.filter { sample in intervals.contains { $0.contains(sample.time) } }
        if intervals.isEmpty {
            let times = locations.map(\.time) + heartRates.map(\.time)
            duration = (times.max() ?? 0) - (times.min() ?? 0)
        } else {
            duration = intervals.reduce(0) { $0 + $1.duration }
        }
        movement = MovementAnalyzer.summarize(
            MovementAnalyzer.segments(locations, within: intervals, filter: filter),
            zones: speedZones,
            sprint: sprintRule,
            speedChange: speedChangeRule
        )
        heartRate = HeartRateAnalyzer.summarize(played, zones: .heartRate(maxHeartRate: maxHeartRate), intervals: intervals)
    }
}
