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

    /// Share of the active time covered by usable GPS fixes, 0–1 (decision O8): `movement.trackedSeconds` is the time
    /// between consecutive fixes inside the intervals that pass the track filter (accurate enough, at most
    /// `TrackFilter.maxGap` apart). `nil` without active time.
    public var gpsShare: Double? {
        duration > 0 ? min(1, movement.trackedSeconds / duration) : nil
    }
}
