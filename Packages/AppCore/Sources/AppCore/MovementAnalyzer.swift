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
    /// The worse reported horizontal accuracy (meters) of the two fixes; `nil` when neither reports one.
    public var accuracy: Double?

    public init(start: Double, end: Double, meters: Double, accuracy: Double? = nil) {
        self.start = start
        self.end = end
        self.meters = meters
        self.accuracy = accuracy
    }

    public var duration: Double { end - start }
    /// m/s
    public var speed: Double { meters / duration }
}

/// What counts as a sprint. The gates are app defaults (docs/research/algorithms/FITNESS.md §2.6),
/// chosen so that a GPS artefact does not count while real sprints, which at 1 Hz last several
/// fixes, still do.
public struct SprintRule: Sendable, Hashable {
    /// Two consecutive 1-s segments: a fix that jumps ahead makes only one fast segment (one that
    /// jumps out and back is dropped before, `MovementAnalyzer.withoutSpikes`).
    public static let minimumSegments = 2
    /// The shortest minimum duration the app allows, in seconds.
    public static let minimumDuration = 2.0
    /// m/s per second between the speeds of neighbouring segments. Each speed is a 1-s mean, which
    /// smooths a player's real accelerations and decelerations to clearly less than this (inferred
    /// from published sprint velocity curves), so a bigger step is a position jump.
    public static let maxSpeedChange = 6.0
    /// Fixes reported worse than this (meters) never make a sprint.
    public static let maxHorizontalAccuracy = 10.0

    public var thresholdKmh: Double
    public var minDuration: Double

    public init(thresholdKmh: Double = 25.2, minDuration: Double = SprintRule.minimumDuration) {
        self.thresholdKmh = thresholdKmh
        self.minDuration = minDuration
    }
}

public struct SprintEvent: Sendable, Hashable {
    public var start: Double
    public var end: Double
    public var meters: Double
    /// m/s, held over two consecutive segments like the session's top speed.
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
    /// m/s held over two consecutive GPS segments, so a single GPS jump cannot set it.
    public var sustainedTopSpeed: Double
    public var zones: [SpeedZoneTotal]
    public var sprints: [SprintEvent]
    public var accelerations: [SpeedChange]
    public var decelerations: [SpeedChange]
}

public enum MovementAnalyzer {
    public static func segments(_ samples: [LocationSample], filter: TrackFilter = TrackFilter()) -> [TrackSegment] {
        var segmenter = TrackSegmenter(filter: filter)
        return withoutSpikes(samples.sorted { $0.time < $1.time }, filter: filter)
            .compactMap { segmenter.add($0) }
    }

    /// Drops a fix that jumps out and back: both of its segments are faster than the straight line
    /// from the fix before to the fix after, and it lies further off that line than a player can bend
    /// their path (`SprintRule.maxSpeedChange`). Such a fix makes two fast segments, so the two-segment
    /// rules for sprints and top speed and the 3-s median of accelerations would all keep it. A fix
    /// that only jumps ahead or behind leaves one slow segment, which those rules already handle.
    static func withoutSpikes(_ sorted: [LocationSample], filter: TrackFilter) -> [LocationSample] {
        let usable = sorted.filter { fix in
            fix.horizontalAccuracy.map { !($0 < 0 || $0 > filter.maxHorizontalAccuracy) } ?? true
        }
        guard usable.count >= 3 else { return usable }
        var keep = [Bool](repeating: true, count: usable.count)
        for i in 1..<(usable.count - 1) {
            keep[i] = !isSpike(usable[i - 1], usable[i], usable[i + 1], filter: filter)
        }
        return usable.indices.filter { keep[$0] }.map { usable[$0] }
    }

    /// Whether `fix`, between these two usable neighbours, jumps out and back (`withoutSpikes`).
    static func isSpike(_ before: LocationSample, _ fix: LocationSample, _ after: LocationSample, filter: TrackFilter) -> Bool {
        let a = before.coordinate, b = fix.coordinate, c = after.coordinate
        let t1 = fix.time - before.time, t2 = after.time - fix.time
        guard t1 > 0, t2 > 0, t1 <= filter.maxGap, t2 <= filter.maxGap else { return false }
        let chord = Geo.distanceMeters(a, c) / (t1 + t2)
        guard Geo.distanceMeters(a, b) / t1 > chord, Geo.distanceMeters(b, c) / t2 > chord else { return false }
        let share = t1 / (t1 + t2)
        let onLine = GeoCoordinate(latitude: a.latitude + (c.latitude - a.latitude) * share,
                                   longitude: a.longitude + (c.longitude - a.longitude) * share)
        // A constant acceleration g bends the path off the chord by g·t1·t2/2 at the middle fix.
        return Geo.distanceMeters(b, onLine) > SprintRule.maxSpeedChange * t1 * t2 / 2
    }

    /// The fixes inside each interval as their own track, restarting at every interval as the live
    /// recorder does after a pause; all fixes as one track when there are no intervals.
    public static func segments(_ samples: [LocationSample], within intervals: [ActiveInterval],
                                filter: TrackFilter = TrackFilter()) -> [TrackSegment] {
        guard !intervals.isEmpty else { return segments(samples, filter: filter) }
        return intervals.sorted { $0.start < $1.start }.flatMap { interval in
            segments(samples.filter { interval.contains($0.time) }, filter: filter)
        }
    }

    public static func summarize(
        _ segments: [TrackSegment],
        zones: ZoneScale = .footballSpeedKmh,
        sprint: SprintRule = SprintRule(),
        speedChange: SpeedChangeRule = SpeedChangeRule()
    ) -> MovementSummary {
        var zoneSeconds = Array(repeating: 0.0, count: zones.bands.count)
        var zoneMeters = Array(repeating: 0.0, count: zones.bands.count)
        var sprints: [SprintEvent] = []
        var current: SprintEvent?
        var currentSegments = 0
        let usable = sprintUsable(segments)
        let plausible = sprintUsable(segments, checksAccuracy: false)
        let fastFromKmh = min(zones.bands.first { $0.id == ZoneBand.highSpeedID }?.lowerBound ?? sprint.thresholdKmh,
                              sprint.thresholdKmh)

        func closeSprint() {
            if let event = current, currentSegments >= SprintRule.minimumSegments, event.duration >= sprint.minDuration {
                sprints.append(event)
            }
            current = nil
            currentSegments = 0
        }

        for (index, segment) in segments.enumerated() {
            let kmh = segment.speed * 3.6
            if let band = zones.bandIndex(for: zoneSpeed(segments, index, usable: usable[index], fastFromKmh: fastFromKmh)) {
                zoneSeconds[band] += segment.duration
                zoneMeters[band] += segment.meters
            }

            guard kmh >= sprint.thresholdKmh, usable[index] else {
                closeSprint()
                continue
            }
            if var event = current, event.end == segment.start {
                event.end = segment.end
                event.meters += segment.meters
                event.topSpeed = max(event.topSpeed, min(segments[index - 1].speed, segment.speed))
                current = event
                currentSegments += 1
            } else {
                closeSprint()
                current = SprintEvent(start: segment.start, end: segment.end, meters: segment.meters, topSpeed: 0)
                currentSegments = 1
            }
        }
        closeSprint()
        let changes = AccelerationAnalyzer.changes(segments, rule: speedChange)

        return MovementSummary(
            meters: segments.reduce(0) { $0 + $1.meters },
            trackedSeconds: segments.reduce(0) { $0 + $1.duration },
            topSpeed: segments.map(\.speed).max() ?? 0,
            sustainedTopSpeed: segments.indices.dropFirst()
                .filter { segments[$0 - 1].end == segments[$0].start && plausible[$0 - 1] && plausible[$0] }
                .map { min(segments[$0 - 1].speed, segments[$0].speed) }
                .max() ?? 0,
            zones: zones.bands.indices.map {
                SpeedZoneTotal(band: zones.bands[$0], seconds: zoneSeconds[$0], meters: zoneMeters[$0])
            },
            sprints: sprints,
            accelerations: changes.accelerations,
            decelerations: changes.decelerations
        )
    }

    /// The speed (km/h) a segment counts at in the zones. A segment the sprint gates reject (inaccurate fixes,
    /// a speed that jumps from its neighbours) counts at the slower touching neighbour's speed, and always
    /// below the high-speed band, so a rejected segment adds no high-speed or sprint metres.
    private static func zoneSpeed(_ segments: [TrackSegment], _ index: Int, usable: Bool, fastFromKmh: Double) -> Double {
        let segment = segments[index]
        let kmh = segment.speed * 3.6
        guard !usable, kmh >= fastFromKmh else { return kmh }
        var speed = kmh
        if index > 0, segments[index - 1].end == segment.start { speed = min(speed, segments[index - 1].speed * 3.6) }
        if index + 1 < segments.count, segments[index + 1].start == segment.end { speed = min(speed, segments[index + 1].speed * 3.6) }
        return min(speed, fastFromKmh.nextDown)
    }

    /// Per segment, whether a sprint may use it: its fixes are reported accurate enough, and its speed
    /// neither jumps up from nor falls away to a touching neighbour faster than `SprintRule.maxSpeedChange`.
    static func sprintUsable(_ segments: [TrackSegment], checksAccuracy: Bool = true) -> [Bool] {
        segments.indices.map { i in
            let segment = segments[i]
            if checksAccuracy, let accuracy = segment.accuracy, accuracy > SprintRule.maxHorizontalAccuracy { return false }
            func change(to other: TrackSegment) -> Double {
                let seconds = abs((segment.start + segment.end) - (other.start + other.end)) / 2
                return seconds > 0 ? (segment.speed - other.speed) / seconds : 0
            }
            if i > 0, segments[i - 1].end == segment.start, change(to: segments[i - 1]) > SprintRule.maxSpeedChange {
                return false
            }
            if i + 1 < segments.count, segments[i + 1].start == segment.end, change(to: segments[i + 1]) > SprintRule.maxSpeedChange {
                return false
            }
            return true
        }
    }
}
