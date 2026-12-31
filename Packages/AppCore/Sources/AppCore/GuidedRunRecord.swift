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
    /// Which workout of a combined session the block was of.
    public var segment: Int?

    public init(work: Bool, part: GuidedPart, start: Double, end: Double, plannedSeconds: Int? = nil,
                targetMeters: ClosedRange<Int>? = nil, targetPaceKmh: ClosedRange<Double>? = nil,
                targetHeartRate: ClosedRange<Int>? = nil, segment: Int? = nil) {
        self.work = work
        self.part = part
        self.start = start
        self.end = end
        self.plannedSeconds = plannedSeconds
        self.targetMeters = targetMeters
        self.targetPaceKmh = targetPaceKmh
        self.targetHeartRate = targetHeartRate
        self.segment = segment
    }

    /// `pace` is the target the watch used, which may be the player's own pace for the plan.
    public init(block: GuidedBlock, step: GuidedStep, pace: ClosedRange<Double>?, start: Double, end: Double) {
        self.init(work: block.kind == .work && !step.isTransition, part: block.part, start: start, end: end,
                  plannedSeconds: block.seconds, targetMeters: step.meters, targetPaceKmh: pace, targetHeartRate: step.heartRate,
                  segment: step.segment)
    }

    private enum CodingKeys: String, CodingKey {
        case work = "w", part = "p", start = "s", end = "e", plannedSeconds = "t", targetMeters = "m", targetPaceKmh = "v",
             targetHeartRate = "h", segment = "sg"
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
        segment = try c.decodeIfPresent(Int.self, forKey: .segment)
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
        try c.encodeIfPresent(segment, forKey: .segment)
    }
}

/// What the watch sends after a guided run: the raw samples and the timeline. Sent as a compressed file, like a session.
public struct GuidedRunRecording: Codable, Sendable, Hashable, Identifiable {
    public static let transferType = "guidedRun"
    public static let fileSuffix = ".run.json"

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
    /// The workouts of a combined session in order; `nil` for a plain one.
    public var workouts: [WorkoutID]?
    /// The player's own run the watch ran (`GuidedPlan.own`); `nil` for a library workout.
    public var own: MyRun?

    public init(id: UUID = UUID(), planID: UUID, workout: WorkoutID, start: Date, seconds: Double, effort: Int?,
                locations: [LocationSample], heartRates: [HeartRateSample], blocks: [GuidedBlockMark], steps: Int? = nil,
                workouts: [WorkoutID]? = nil, own: MyRun? = nil) {
        self.own = own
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
        self.workouts = workouts
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    public static func decode(_ data: Data) -> GuidedRunRecording? { try? JSONDecoder().decode(GuidedRunRecording.self, from: data) }

    /// The file name in the watch's outbox.
    public var fileName: String { "\(id.uuidString)\(Self.fileSuffix)" }
}

/// One timed or distance rep of an interval run.
public struct GuidedRunRep: Codable, Sendable, Hashable {
    public var seconds: Double
    public var meters: Double?
    public var averageSpeedKmh: Double?
    public var averageHeartRate: Double?
    /// Whether the rep kept its target; `nil` when it had none the data can judge (`GuidedRunBuilder.targetMet`).
    public var targetMet: Bool?
    /// Which workout of a combined session (`GuidedRunRecord.workouts`) the rep was of.
    public var segment: Int?

    public init(seconds: Double, meters: Double? = nil, averageSpeedKmh: Double? = nil, averageHeartRate: Double? = nil,
                targetMet: Bool? = nil, segment: Int? = nil) {
        self.seconds = seconds
        self.meters = meters
        self.averageSpeedKmh = averageSpeedKmh
        self.averageHeartRate = averageHeartRate
        self.targetMet = targetMet
        self.segment = segment
    }
}

/// Seconds and metres in each speed zone of a run, with the lower bounds (km/h) of the zones used. The titles are not kept:
/// they come from `ZoneScale.footballSpeedKmh` by position.
public struct RunSpeedZones: Codable, Sendable, Hashable {
    public var bounds: [Double]
    public var seconds: [Double]
    public var meters: [Double]

    public init(bounds: [Double], seconds: [Double], meters: [Double]) {
        self.bounds = bounds
        self.seconds = seconds
        self.meters = meters
    }

    public init(_ zones: [SpeedZoneTotal]) {
        self.init(bounds: zones.map(\.band.lowerBound), seconds: zones.map(\.seconds), meters: zones.map(\.meters))
    }

    /// The zones as the session detail lists them.
    public var totals: [SpeedZoneTotal] {
        let titles = ZoneScale.footballSpeedKmh.bands.map(\.title)
        return bounds.indices.map { index in
            SpeedZoneTotal(band: ZoneBand(id: "z\(index)", title: index < titles.count ? titles[index] : "", lowerBound: bounds[index]),
                           seconds: seconds.indices.contains(index) ? seconds[index] : 0,
                           meters: meters.indices.contains(index) ? meters[index] : 0)
        }
    }
}

/// When a run the player deleted took place, so a Health workout of the same run (the watch saves every guided run to Health too) is not
/// brought back as a new run.
public struct RunSpan: Codable, Sendable, Hashable {
    public var start: Date
    public var seconds: Double
    /// Two runs that overlap by more than this many seconds are one run recorded twice (design choice).
    public static let sameRunSeconds = 60.0

    public init(start: Date, seconds: Double) {
        self.start = start
        self.seconds = seconds
    }
}

/// A guided run as the phone keeps it, or a run another app saved to Apple Health (`healthSource`, no plan, no reps).
public struct GuidedRunRecord: Codable, Sendable, Hashable, Identifiable {
    /// For a Health run the id of its `HKWorkout`, so the same workout is never kept twice.
    public var id: UUID
    public var planID: UUID?
    public var workout: WorkoutID?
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
    /// Seconds and metres per football speed zone of the track; `nil` for a run kept before the zones were added or without a track.
    public var speedZones: RunSpeedZones?
    /// The name of the app that saved the run to Apple Health; `nil` for a run recorded by this app. Empty when Health gives none.
    public var healthSource: String?
    /// The workouts of a combined session in order; `nil` for a plain run.
    public var workouts: [WorkoutID]?
    /// The player's own run this was, so it can be saved and run again.
    public var own: MyRun?
    /// Seconds of each whole kilometre, for own runs.
    public var splits: [Double]?

    public init(id: UUID, planID: UUID?, workout: WorkoutID?, start: Date, seconds: Double, effort: Int? = nil, meters: Double? = nil,
                averageSpeedKmh: Double? = nil, topSpeedKmh: Double? = nil, fastestKilometerSeconds: Double? = nil,
                averageHeartRate: Double? = nil, maxHeartRate: Double? = nil, zoneBounds: [Double] = [], zoneSeconds: [Double] = [],
                reps: [GuidedRunRep] = [], route: [GeoCoordinate] = [], heartLine: [HeartRateSample] = [],
                averageCadence: Double? = nil, speedZones: RunSpeedZones? = nil, healthSource: String? = nil, workouts: [WorkoutID]? = nil) {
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
        self.speedZones = speedZones
        self.healthSource = healthSource
        self.workouts = workouts
    }

    public var workoutIDs: [WorkoutID] { workouts ?? workout.map { [$0] } ?? [] }

    public var isFromHealth: Bool { healthSource != nil }

    /// Whether this record is the run a log entry counts: a library workout by its day, an own run (several a day share one
    /// workout id) by the time it ended.
    func records(_ entry: ActivityLogEntry, calendar: Calendar) -> Bool {
        guard let workout = entry.workout, workoutIDs.contains(workout) else { return false }
        guard workout == .ownRun else { return calendar.isDate(start, inSameDayAs: entry.day) }
        return entry.day >= start && entry.day <= start.addingTimeInterval(seconds + 300)
    }

    /// Whether this run and an interval share more than `RunSpan.sameRunSeconds`: the same run, recorded twice.
    public func overlaps(start otherStart: Date, seconds otherSeconds: Double) -> Bool {
        min(start.addingTimeInterval(seconds), otherStart.addingTimeInterval(otherSeconds)).timeIntervalSince(max(start, otherStart))
            > RunSpan.sameRunSeconds
    }

    public var title: String {
        if let own { return MyRunFormat.name(own) }
        return workoutIDs.isEmpty ? RunStrings.current.healthRunTitle : GuidedCombo.title(workoutIDs)
    }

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

    /// "5:38 /km".
    public static func paceWithUnit(secondsPerKilometer: Double) -> String {
        pace(secondsPerKilometer: secondsPerKilometer) + " /km"
    }

    /// Seconds per kilometre at a speed in km/h; `nil` when it is not moving.
    public static func paceSeconds(kmh: Double) -> Double? { kmh > 0.5 ? 3600 / kmh : nil }
}

/// The runs on the phone, newest last, one per id.
public struct GuidedRunLog: Codable, Sendable, Hashable {
    public var runs: [GuidedRunRecord]
    /// Health workouts the player deleted here; they are not read again.
    public var ignoredHealthWorkouts: [UUID]
    /// Runs recorded here that the player deleted (the newest `maxIgnoredSpans`).
    public var ignoredSpans: [RunSpan]
    /// Health runs the player took out of the load (Undo on the entry); they stay in the list.
    public var uncountedRuns: [UUID]
    public static let maxIgnoredSpans = 200

    public init(runs: [GuidedRunRecord] = [], ignoredHealthWorkouts: [UUID] = [], ignoredSpans: [RunSpan] = [],
                uncountedRuns: [UUID] = []) {
        self.runs = runs
        self.ignoredHealthWorkouts = ignoredHealthWorkouts
        self.ignoredSpans = ignoredSpans
        self.uncountedRuns = uncountedRuns
    }

    public var isEmpty: Bool { runs.isEmpty && ignoredHealthWorkouts.isEmpty && ignoredSpans.isEmpty }

    /// A second delivery of the same file replaces the first.
    /// A run recorded here replaces the Health workout of the same run, when that was read before the recording arrived.
    public mutating func add(_ run: GuidedRunRecord) {
        runs.removeAll { $0.id == run.id }
        if !run.isFromHealth {
            runs.removeAll { $0.isFromHealth && $0.overlaps(start: run.start, seconds: run.seconds) }
        }
        runs.append(run)
        runs.sort { $0.start < $1.start }
    }

    /// A deleted run is remembered, or the next read of Health would bring it back (a Health run by its workout, a run recorded
    /// here by its time: the watch saved it to Health too).
    public mutating func remove(_ id: UUID) {
        if let run = run(id) {
            if run.isFromHealth {
                if !ignoredHealthWorkouts.contains(id) { ignoredHealthWorkouts.append(id) }
            } else {
                ignoredSpans.append(RunSpan(start: run.start, seconds: run.seconds))
                if ignoredSpans.count > Self.maxIgnoredSpans { ignoredSpans.removeFirst(ignoredSpans.count - Self.maxIgnoredSpans) }
            }
        }
        runs.removeAll { $0.id == id }
        uncountedRuns.removeAll { $0 == id }
    }

    /// Out of the training load: the next check does not bring its entry back.
    public mutating func uncount(_ id: UUID) {
        if !uncountedRuns.contains(id) { uncountedRuns.append(id) }
    }

    public func run(_ id: UUID) -> GuidedRunRecord? { runs.first { $0.id == id } }

    /// Backup restore: the runs on the phone stay, the other device's are added.
    public static func merged(phone: GuidedRunLog, other: GuidedRunLog) -> GuidedRunLog {
        var result = phone
        for run in other.runs where !phone.runs.contains(where: { $0.id == run.id }) { result.add(run) }
        for id in other.ignoredHealthWorkouts where !result.ignoredHealthWorkouts.contains(id) { result.ignoredHealthWorkouts.append(id) }
        for span in other.ignoredSpans where !result.ignoredSpans.contains(span) { result.ignoredSpans.append(span) }
        for id in other.uncountedRuns { result.uncount(id) }
        result.runs.removeAll { run in run.isFromHealth && result.ignoredHealthWorkouts.contains(run.id) }
        return result
    }

    private enum CodingKeys: String, CodingKey { case runs, ignoredHealthWorkouts, ignoredSpans, uncountedRuns }

    /// A run this version cannot read is left out; the rest stays.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        runs = c.decodeLenientList(GuidedRunRecord.self, forKey: .runs, in: decoder)
        ignoredHealthWorkouts = (try? c.decodeIfPresent([UUID].self, forKey: .ignoredHealthWorkouts)) ?? []
        ignoredSpans = (try? c.decodeIfPresent([RunSpan].self, forKey: .ignoredSpans)) ?? []
        uncountedRuns = (try? c.decodeIfPresent([UUID].self, forKey: .uncountedRuns)) ?? []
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

    /// `speedZones` are the player's football speed zones; the run's seconds and metres per zone use them, like a session's.
    public static func build(_ recording: GuidedRunRecording, heartZones: ZoneScale,
                             speedZones: ZoneScale = .footballSpeedKmh) -> GuidedRunRecord {
        var run = GuidedRunRecord(id: recording.id, planID: recording.planID, workout: recording.workout, start: recording.start,
                                  seconds: recording.seconds, effort: recording.effort)
        let measured = measure(&run, locations: recording.locations, heartRates: recording.heartRates, heartZones: heartZones,
                               speedZones: speedZones)
        if let steps = recording.steps, steps > 0 {
            let moving = measured.trackedSeconds ?? recording.seconds
            run.averageCadence = moving > 0 ? Double(steps) / moving * 60 : nil
        }
        run.reps = reps(recording, heartRates: measured.heartRates)
        run.workouts = recording.workouts
        if let own = recording.own {
            run.own = own
            let splits = RunSplitTracker.splits(MovementAnalyzer.segments(recording.locations))
            run.splits = splits.isEmpty ? nil : splits
        }
        return run
    }

    /// A run another app saved to Apple Health: the same numbers from its route and heart rate, no plan and no reps. Without a
    /// route the distance is the workout's own and the average speed follows from it; top speed, fastest kilometre and speed zones
    /// need a track and stay empty.
    public static func build(_ input: HealthRunInput, heartZones: ZoneScale, speedZones: ZoneScale = .footballSpeedKmh) -> GuidedRunRecord {
        var run = GuidedRunRecord(id: input.id, planID: nil, workout: input.workout, start: input.start, seconds: input.seconds,
                                  healthSource: input.sourceName)
        measure(&run, locations: input.locations, heartRates: input.heartRates, heartZones: heartZones, speedZones: speedZones)
        if run.meters == nil, let meters = input.meters, meters > 0, input.seconds > 0 {
            run.meters = meters
            run.averageSpeedKmh = meters / input.seconds * 3.6
        }
        return run
    }

    /// The cleaned heart rate, and the seconds the track covers (`nil` without a track).
    @discardableResult
    private static func measure(_ run: inout GuidedRunRecord, locations: [LocationSample], heartRates rawHeartRates: [HeartRateSample],
                                heartZones: ZoneScale, speedZones: ZoneScale) -> (heartRates: [HeartRateSample], trackedSeconds: Double?) {
        let segments = MovementAnalyzer.segments(locations)
        let movement = MovementAnalyzer.summarize(segments, zones: speedZones)
        let hasTrack = !segments.isEmpty && movement.trackedSeconds > 0
        let heartRates = HeartRateProfile.valid(rawHeartRates).sorted { $0.time < $1.time }
        let heart = HeartRateAnalyzer.summarize(heartRates, zones: heartZones)

        if hasTrack {
            run.meters = movement.meters
            run.averageSpeedKmh = movement.meters / movement.trackedSeconds * 3.6
            run.topSpeedKmh = movement.sustainedTopSpeed > 0 ? movement.sustainedTopSpeed * 3.6 : nil
            run.fastestKilometerSeconds = fastestKilometer(segments)
            run.speedZones = RunSpeedZones(movement.zones)
        }
        if let heart {
            run.averageHeartRate = heart.average
            run.maxHeartRate = heart.maximum
            run.zoneBounds = heartZones.bands.map(\.lowerBound)
            run.zoneSeconds = heart.zones.map(\.seconds)
        }
        run.route = route(locations)
        run.heartLine = heartLine(heartRates)
        return (heartRates, hasTrack ? movement.trackedSeconds : nil)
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
                                targetMet: targetMet(block, seconds: seconds, meters: meters, speedKmh: speed, heartRates: inside),
                                segment: block.segment)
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
