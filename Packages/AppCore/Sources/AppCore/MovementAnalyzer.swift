public struct TrackFilter: Sendable, Hashable {
    /// Fixes worse than this (meters) are dropped.
    public var maxHorizontalAccuracy: Double
    /// A fix that implies a faster move (m/s) is treated as a GPS jump and skipped.
    public var maxPlausibleSpeed: Double
    /// A longer pause between fixes (seconds) splits the track instead of bridging it.
    public var maxGap: Double

    public init(maxHorizontalAccuracy: Double = 20, maxPlausibleSpeed: Double = 12, maxGap: Double = 10) {
        self.maxHorizontalAccuracy = maxHorizontalAccuracy
        self.maxPlausibleSpeed = maxPlausibleSpeed
        self.maxGap = maxGap
    }
}

public struct TrackSegment: Sendable, Hashable {
    public var start: Double
    public var end: Double
    public var meters: Double

    public init(start: Double, end: Double, meters: Double) {
        self.start = start
        self.end = end
        self.meters = meters
    }

    public var duration: Double { end - start }
    /// m/s
    public var speed: Double { meters / duration }
}

public struct SprintRule: Sendable, Hashable {
    public var thresholdKmh: Double
    public var minDuration: Double

    public init(thresholdKmh: Double = 25.2, minDuration: Double = 1) {
        self.thresholdKmh = thresholdKmh
        self.minDuration = minDuration
    }
}

public struct SprintEvent: Sendable, Hashable {
    public var start: Double
    public var end: Double
    public var meters: Double
    /// m/s
    public var topSpeed: Double

    public var duration: Double { end - start }
}

public struct SpeedZoneTotal: Sendable, Hashable {
    public var band: ZoneBand
    public var seconds: Double
    public var meters: Double
}

public struct MovementSummary: Sendable, Hashable {
    public var meters: Double
    public var trackedSeconds: Double
    /// m/s
    public var topSpeed: Double
    public var zones: [SpeedZoneTotal]
    public var sprints: [SprintEvent]
}

public enum MovementAnalyzer {
    public static func segments(_ samples: [LocationSample], filter: TrackFilter = TrackFilter()) -> [TrackSegment] {
        let accepted = samples
            .filter { sample in
                guard let accuracy = sample.horizontalAccuracy else { return true }
                return accuracy >= 0 && accuracy <= filter.maxHorizontalAccuracy
            }
            .sorted { $0.time < $1.time }

        var result: [TrackSegment] = []
        guard var last = accepted.first else { return result }
        for sample in accepted.dropFirst() {
            let dt = sample.time - last.time
            guard dt > 0 else { continue }
            if dt > filter.maxGap {
                last = sample
                continue
            }
            let meters = Geo.distanceMeters(last.coordinate, sample.coordinate)
            if meters / dt > filter.maxPlausibleSpeed {
                continue
            }
            result.append(TrackSegment(start: last.time, end: sample.time, meters: meters))
            last = sample
        }
        return result
    }

    public static func summarize(
        _ segments: [TrackSegment],
        zones: ZoneScale = .footballSpeedKmh,
        sprint: SprintRule = SprintRule()
    ) -> MovementSummary {
        var zoneSeconds = Array(repeating: 0.0, count: zones.bands.count)
        var zoneMeters = Array(repeating: 0.0, count: zones.bands.count)
        var sprints: [SprintEvent] = []
        var current: SprintEvent?

        func closeSprint() {
            if let event = current, event.duration >= sprint.minDuration {
                sprints.append(event)
            }
            current = nil
        }

        for segment in segments {
            let kmh = segment.speed * 3.6
            if let index = zones.bandIndex(for: kmh) {
                zoneSeconds[index] += segment.duration
                zoneMeters[index] += segment.meters
            }

            guard kmh >= sprint.thresholdKmh else {
                closeSprint()
                continue
            }
            if var event = current, event.end == segment.start {
                event.end = segment.end
                event.meters += segment.meters
                event.topSpeed = max(event.topSpeed, segment.speed)
                current = event
            } else {
                closeSprint()
                current = SprintEvent(start: segment.start, end: segment.end, meters: segment.meters, topSpeed: segment.speed)
            }
        }
        closeSprint()

        return MovementSummary(
            meters: segments.reduce(0) { $0 + $1.meters },
            trackedSeconds: segments.reduce(0) { $0 + $1.duration },
            topSpeed: segments.map(\.speed).max() ?? 0,
            zones: zones.bands.indices.map {
                SpeedZoneTotal(band: zones.bands[$0], seconds: zoneSeconds[$0], meters: zoneMeters[$0])
            },
            sprints: sprints
        )
    }
}
