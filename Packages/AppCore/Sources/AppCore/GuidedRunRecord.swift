import Foundation

// A guided run the player started in the app, kept for looking at afterwards: what the watch recorded (`GuidedRunRecording`,
// sent to the phone as a file) and what the phone keeps of it (`GuidedRunRecord`: the numbers, the reps, a thin route and heart
// rate line, not the raw fixes). It is its own kind of record, separate from the match and training sessions, so a run never
// enters the football analysis (sprints, pitch lookup, match trends, personal speed zones). Design: docs/RUN_LOG.md.

/// One block of the guided timeline as it actually ran, with the targets of its step.
public struct GuidedBlockMark: Codable, Sendable, Hashable {
    public var work: Bool
    public var part: GuidedPart
    /// Seconds since the start of the workout.
    public var start: Double
    public var end: Double
    /// The planned length of the block; `nil` for a tap-to-finish one.
    public var plannedSeconds: Int?
    public var targetMeters: ClosedRange<Int>?
    public var targetPaceKmh: ClosedRange<Double>?
    public var targetHeartRate: ClosedRange<Int>?

    public init(work: Bool, part: GuidedPart, start: Double, end: Double, plannedSeconds: Int? = nil,
                targetMeters: ClosedRange<Int>? = nil, targetPaceKmh: ClosedRange<Double>? = nil,
                targetHeartRate: ClosedRange<Int>? = nil) {
        self.work = work
        self.part = part
        self.start = start
        self.end = end
        self.plannedSeconds = plannedSeconds
        self.targetMeters = targetMeters
        self.targetPaceKmh = targetPaceKmh
        self.targetHeartRate = targetHeartRate
    }

    /// `pace` is the target the watch used, which may be the player's own pace for the plan.
    public init(block: GuidedBlock, step: GuidedStep, pace: ClosedRange<Double>?, start: Double, end: Double) {
        self.init(work: block.kind == .work, part: block.part, start: start, end: end, plannedSeconds: block.seconds,
                  targetMeters: step.meters, targetPaceKmh: pace, targetHeartRate: step.heartRate)
    }

    private enum CodingKeys: String, CodingKey {
        case work = "w", part = "p", start = "s", end = "e", plannedSeconds = "t", targetMeters = "m", targetPaceKmh = "v",
             targetHeartRate = "h"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        work = try c.decode(Bool.self, forKey: .work)
        part = try c.decode(GuidedPart.self, forKey: .part)
        start = try c.decode(Double.self, forKey: .start)
        end = try c.decode(Double.self, forKey: .end)
        plannedSeconds = try c.decodeIfPresent(Int.self, forKey: .plannedSeconds)
        targetMeters = try c.decodeIfPresent([Int].self, forKey: .targetMeters).flatMap(GuidedStep.range)
        targetPaceKmh = try c.decodeIfPresent([Double].self, forKey: .targetPaceKmh)
            .flatMap { $0.count == 2 && $0[0] <= $0[1] ? $0[0]...$0[1] : nil }
        targetHeartRate = try c.decodeIfPresent([Int].self, forKey: .targetHeartRate).flatMap(GuidedStep.range)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(work, forKey: .work)
        try c.encode(part, forKey: .part)
        try c.encode(start, forKey: .start)
        try c.encode(end, forKey: .end)
        try c.encodeIfPresent(plannedSeconds, forKey: .plannedSeconds)
        try c.encodeIfPresent(targetMeters.map(GuidedStep.array), forKey: .targetMeters)
        try c.encodeIfPresent(targetPaceKmh.map { [$0.lowerBound, $0.upperBound] }, forKey: .targetPaceKmh)
        try c.encodeIfPresent(targetHeartRate.map(GuidedStep.array), forKey: .targetHeartRate)
    }
}

/// What the watch sends after a guided run: the raw samples and the timeline. Sent as a compressed file, like a session.
public struct GuidedRunRecording: Codable, Sendable, Hashable, Identifiable {
    public static let transferType = "guidedRun"

    public var id: UUID
    public var planID: UUID
    public var workout: WorkoutID
    public var start: Date
    /// Seconds from the start to the end of the workout, the player's pauses included.
    public var seconds: Double
    public var effort: Int?
    /// Seconds since `start`.
    public var locations: [LocationSample]
    public var heartRates: [HeartRateSample]
    public var blocks: [GuidedBlockMark]
    /// Steps HealthKit counted during the workout; `nil` from a watch that did not count them (older recordings).
    public var steps: Int?

    public init(id: UUID = UUID(), planID: UUID, workout: WorkoutID, start: Date, seconds: Double, effort: Int?,
                locations: [LocationSample], heartRates: [HeartRateSample], blocks: [GuidedBlockMark], steps: Int? = nil) {
        self.id = id
        self.planID = planID
        self.workout = workout
        self.start = start
        self.seconds = seconds
        self.effort = effort
        self.locations = locations
        self.heartRates = heartRates
        self.blocks = blocks
        self.steps = steps
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    public static func decode(_ data: Data) -> GuidedRunRecording? { try? JSONDecoder().decode(GuidedRunRecording.self, from: data) }

    /// The file name in the watch's outbox.
    public var fileName: String { "\(id.uuidString).run.json" }
}

/// One timed or distance rep of an interval run.
public struct GuidedRunRep: Codable, Sendable, Hashable {
    public var seconds: Double
    public var meters: Double?
    public var averageSpeedKmh: Double?
    public var averageHeartRate: Double?
    /// Whether the rep kept its target; `nil` when it had none the data can judge (`GuidedRunBuilder.targetMet`).
    public var targetMet: Bool?

    public init(seconds: Double, meters: Double? = nil, averageSpeedKmh: Double? = nil, averageHeartRate: Double? = nil,
                targetMet: Bool? = nil) {
        self.seconds = seconds
        self.meters = meters
        self.averageSpeedKmh = averageSpeedKmh
        self.averageHeartRate = averageHeartRate
        self.targetMet = targetMet
    }
}

/// A guided run as the phone keeps it.
public struct GuidedRunRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var planID: UUID
    public var workout: WorkoutID
    public var start: Date
    /// The whole workout, pauses included.
    public var seconds: Double
    public var effort: Int?
    /// Metres of the GPS track; `nil` without a usable track.
    public var meters: Double?
    /// Metres over the seconds the track covers, km/h.
    public var averageSpeedKmh: Double?
    /// The speed held for 2 s, the way a match's top speed is defined (`MovementSummary.sustainedTopSpeed`), km/h.
    public var topSpeedKmh: Double?
    /// The fastest kilometre inside the run, seconds; `nil` under 1 km or when the track cannot say.
    public var fastestKilometerSeconds: Double?
    public var averageHeartRate: Double?
    public var maxHeartRate: Double?
    /// The lower bounds of the heart-rate zones used, bpm, and the seconds in each.
    public var zoneBounds: [Double]
    public var zoneSeconds: [Double]
    /// Only for runs with at least two main-part reps.
    public var reps: [GuidedRunRep]
    /// A thin copy of the track (a point every few metres, at most `GuidedRunBuilder.maxRoutePoints`).
    public var route: [GeoCoordinate]
    /// Heart rate averaged per 10 s, for the chart: seconds since the start.
    public var heartLine: [HeartRateSample]
    /// Steps per minute over the seconds the track covers (the whole run when it has no track); `nil` without a step count.
    public var averageCadence: Double?

    public init(id: UUID, planID: UUID, workout: WorkoutID, start: Date, seconds: Double, effort: Int? = nil, meters: Double? = nil,
                averageSpeedKmh: Double? = nil, topSpeedKmh: Double? = nil, fastestKilometerSeconds: Double? = nil,
                averageHeartRate: Double? = nil, maxHeartRate: Double? = nil, zoneBounds: [Double] = [], zoneSeconds: [Double] = [],
                reps: [GuidedRunRep] = [], route: [GeoCoordinate] = [], heartLine: [HeartRateSample] = [],
                averageCadence: Double? = nil) {
        self.id = id
        self.planID = planID
        self.workout = workout
        self.start = start
        self.seconds = seconds
        self.effort = effort
        self.meters = meters
        self.averageSpeedKmh = averageSpeedKmh
        self.topSpeedKmh = topSpeedKmh
        self.fastestKilometerSeconds = fastestKilometerSeconds
        self.averageHeartRate = averageHeartRate
        self.maxHeartRate = maxHeartRate
        self.zoneBounds = zoneBounds
        self.zoneSeconds = zoneSeconds
        self.reps = reps
        self.route = route
        self.heartLine = heartLine
        self.averageCadence = averageCadence
    }

    public var title: String { workout.title() }

    /// Reps that kept their target and reps that had one the data can judge; `nil` when none had.
    public var repsOnTarget: (met: Int, judged: Int)? {
        let judged = reps.compactMap(\.targetMet)
        return judged.isEmpty ? nil : (judged.filter { $0 }.count, judged.count)
    }

    /// Seconds per kilometre at the average speed.
    public var averagePaceSeconds: Double? { averageSpeedKmh.flatMap { $0 > 0 ? 3600 / $0 : nil } }

    /// Session effort (CR-10) times the minutes, the load every other session carries.
    public var load: Double? { effort.map { Double($0) * seconds / 60 } }

    /// The fastest kilometre as a speed, km/h.
    public var fastestKilometerKmh: Double? { fastestKilometerSeconds.map { 3600 / $0 } }
}

/// "5:12" for seconds per kilometre; the same in every language.
public enum RunFormat {
    public static func pace(secondsPerKilometer: Double) -> String { Format.duration(secondsPerKilometer) }

    /// Seconds per kilometre at a speed in km/h; `nil` when it is not moving.
    public static func paceSeconds(kmh: Double) -> Double? { kmh > 0.5 ? 3600 / kmh : nil }
}

/// The runs on the phone, newest last, one per id.
public struct GuidedRunLog: Codable, Sendable, Hashable {
    public var runs: [GuidedRunRecord]

    public init(runs: [GuidedRunRecord] = []) { self.runs = runs }

    public var isEmpty: Bool { runs.isEmpty }

    /// A second delivery of the same file replaces the first.
    public mutating func add(_ run: GuidedRunRecord) {
        runs.removeAll { $0.id == run.id }
        runs.append(run)
        runs.sort { $0.start < $1.start }
    }

    public mutating func remove(_ id: UUID) { runs.removeAll { $0.id == id } }

    public func run(_ id: UUID) -> GuidedRunRecord? { runs.first { $0.id == id } }

    /// Backup restore: the runs on the phone stay, the other device's are added.
    public static func merged(phone: GuidedRunLog, other: GuidedRunLog) -> GuidedRunLog {
        var result = phone
        for run in other.runs where !phone.runs.contains(where: { $0.id == run.id }) { result.add(run) }
        return result
    }

    private enum CodingKeys: String, CodingKey { case runs }

    /// A run this version cannot read is left out; the rest stays.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        runs = c.decodeLenientList(GuidedRunRecord.self, forKey: .runs, in: decoder)
    }
}

/// Turns the watch's recording into the record the phone keeps.
public enum GuidedRunBuilder {
    public static let maxRoutePoints = 400
    /// A route point is kept when it is this far from the last one kept (design choice: a visible polyline, not a track).
    public static let routeSpacingMeters = 8.0
    /// The heart-rate line keeps one value per this many seconds.
    public static let heartLineSeconds = 10.0
    /// A 1 km window faster than this is taken for a GPS error, not a run (design choice: 24 km/h is 2:30 per km).
    public static let maxPlausibleKilometerKmh = 24.0
    /// Distance reps count as met within this share of the planned range, for the GPS error of a watch (about 5 %,
    /// the same allowance `GuidedGuide.paceBand` makes).
    public static let distanceTolerance = 0.05

    public static func build(_ recording: GuidedRunRecording, heartZones: ZoneScale) -> GuidedRunRecord {
        let segments = MovementAnalyzer.segments(recording.locations)
        let movement = MovementAnalyzer.summarize(segments)
        let hasTrack = !segments.isEmpty && movement.trackedSeconds > 0
        let heartRates = HeartRateProfile.valid(recording.heartRates).sorted { $0.time < $1.time }
        let heart = HeartRateAnalyzer.summarize(heartRates, zones: heartZones)

        var run = GuidedRunRecord(id: recording.id, planID: recording.planID, workout: recording.workout, start: recording.start,
                                  seconds: recording.seconds, effort: recording.effort)
        if hasTrack {
            run.meters = movement.meters
            run.averageSpeedKmh = movement.meters / movement.trackedSeconds * 3.6
            run.topSpeedKmh = movement.sustainedTopSpeed > 0 ? movement.sustainedTopSpeed * 3.6 : nil
            run.fastestKilometerSeconds = fastestKilometer(segments)
        }
        if let heart {
            run.averageHeartRate = heart.average
            run.maxHeartRate = heart.maximum
            run.zoneBounds = heartZones.bands.map(\.lowerBound)
            run.zoneSeconds = heart.zones.map(\.seconds)
        }
        if let steps = recording.steps, steps > 0 {
            let moving = hasTrack ? movement.trackedSeconds : recording.seconds
            run.averageCadence = moving > 0 ? Double(steps) / moving * 60 : nil
        }
        run.reps = reps(recording, heartRates: heartRates)
        run.route = route(recording.locations)
        run.heartLine = heartLine(heartRates)
        return run
    }

    /// The least seconds the track needs for 1000 m, from the segments (a gap in the track adds time, never distance).
    public static func fastestKilometer(_ segments: [TrackSegment]) -> Double? {
        var times: [Double] = []
        var distances: [Double] = []
        var total = 0.0
        for segment in segments where segment.duration > 0 {
            if times.last != segment.start {
                times.append(segment.start)
                distances.append(total)
            }
            total += segment.meters
            times.append(segment.end)
            distances.append(total)
        }
        guard total >= 1000 else { return nil }
        var best: Double?
        var j = 1
        for i in times.indices {
            let target = distances[i] + 1000
            if target > total { break }
            j = max(j, i + 1)
            while j < distances.count, distances[j] < target { j += 1 }
            guard j < distances.count, distances[j] > distances[j - 1] else { continue }
            let share = (target - distances[j - 1]) / (distances[j] - distances[j - 1])
            let end = times[j - 1] + share * (times[j] - times[j - 1])
            let seconds = end - times[i]
            guard seconds > 0, 1000 / seconds * 3.6 <= maxPlausibleKilometerKmh else { continue }
            best = min(best ?? seconds, seconds)
        }
        return best
    }

    /// The main-part work blocks, when the run has at least two (a single steady run has no table).
    static func reps(_ recording: GuidedRunRecording, heartRates: [HeartRateSample]) -> [GuidedRunRep] {
        let work = recording.blocks.filter { $0.work && $0.part == .main }
        guard work.count >= 2 else { return [] }
        return work.map { block in
            let seconds = block.end - block.start
            let meters = seconds > 0 ? GuidedGuide.meters(recording.locations, from: block.start, to: block.end) : nil
            let speed = meters.flatMap { seconds > 0 ? $0 / seconds * 3.6 : nil }
            let inside = heartRates.filter { $0.time >= block.start && $0.time <= block.end }
            let average = inside.isEmpty ? nil : inside.reduce(0) { $0 + $1.bpm } / Double(inside.count)
            return GuidedRunRep(seconds: seconds, meters: meters, averageSpeedKmh: speed, averageHeartRate: average,
                                targetMet: targetMet(block, seconds: seconds, meters: meters, speedKmh: speed, heartRates: inside))
        }
    }

    /// Whether the rep kept its target, judged the way the watch guided it (one kind of target per block): the pace when the step
    /// has one (the band of `GuidedGuide.paceBand`), else the heart rate (the band plus `GuidedNudger.marginBpm`, over the part of
    /// the block after `GuidedGuide.settleSeconds`; none for a bout too short for the heart rate to settle), else the distance
    /// of a distance rep (the planned range with `distanceTolerance`). `nil` when the data cannot say. A design choice.
    static func targetMet(_ block: GuidedBlockMark, seconds: Double, meters: Double?, speedKmh: Double?,
                          heartRates: [HeartRateSample]) -> Bool? {
        if let pace = block.targetPaceKmh {
            guard let speedKmh else { return nil }
            return GuidedGuide.paceBand(pace).contains(speedKmh)
        }
        if let target = block.targetHeartRate {
            guard let settle = GuidedGuide.settleSeconds(blockSeconds: block.plannedSeconds ?? Int(seconds)) else { return nil }
            let late = heartRates.filter { $0.time >= block.start + settle }
            guard !late.isEmpty else { return nil }
            let average = late.reduce(0) { $0 + $1.bpm } / Double(late.count)
            let margin = GuidedNudger.marginBpm
            return average >= (target.lowerBound > 0 ? Double(target.lowerBound) - margin : 0)
                && average <= Double(target.upperBound) + margin
        }
        if let target = block.targetMeters {
            guard let meters else { return nil }
            return meters >= Double(target.lowerBound) * (1 - distanceTolerance)
                && meters <= Double(target.upperBound) * (1 + distanceTolerance)
        }
        return nil
    }

    static func route(_ locations: [LocationSample]) -> [GeoCoordinate] {
        let usable = locations.sorted { $0.time < $1.time }
            .filter { ($0.horizontalAccuracy ?? 0) <= TrackFilter().maxHorizontalAccuracy }
        var kept: [GeoCoordinate] = []
        for fix in usable {
            if let last = kept.last, Geo.distanceMeters(last, fix.coordinate) < routeSpacingMeters { continue }
            kept.append(fix.coordinate)
        }
        guard kept.count > maxRoutePoints else { return kept }
        let stride = Double(kept.count - 1) / Double(maxRoutePoints - 1)
        return (0..<maxRoutePoints).map { kept[Int((Double($0) * stride).rounded())] }
    }

    static func heartLine(_ heartRates: [HeartRateSample]) -> [HeartRateSample] {
        var buckets: [Int: (sum: Double, count: Int)] = [:]
        for sample in heartRates {
            let key = Int((sample.time / heartLineSeconds).rounded(.down))
            let entry = buckets[key] ?? (0, 0)
            buckets[key] = (entry.sum + sample.bpm, entry.count + 1)
        }
        return buckets.keys.sorted().map { key in
            let entry = buckets[key] ?? (0, 1)
            return HeartRateSample(time: (Double(key) + 0.5) * heartLineSeconds, bpm: entry.sum / Double(entry.count))
        }
    }
}
