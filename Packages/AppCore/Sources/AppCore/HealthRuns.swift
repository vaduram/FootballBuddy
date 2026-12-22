import Foundation

// Runs other apps saved to Apple Health (Apple's Workout app, Strava, Garmin Connect, ...), shown in Sessions next to the runs
// recorded here. Reading HealthKit is the iPhone's job (`HealthRunReader`); what to read and how to measure it is decided here.
// Design: docs/RUN_LOG.md.

/// One running workout found in Health, before its route and heart rate are read.
public struct HealthWorkoutInfo: Sendable, Hashable {
    public var id: UUID
    public var start: Date
    public var end: Date
    public var sourceBundleID: String
    public var sourceName: String

    public init(id: UUID, start: Date, end: Date, sourceBundleID: String, sourceName: String) {
        self.id = id
        self.start = start
        self.end = end
        self.sourceBundleID = sourceBundleID
        self.sourceName = sourceName
    }

    public var seconds: Double { end.timeIntervalSince(start) }
}

/// What the iPhone read for one workout: its route as fixes and its heart rate, in seconds since the start.
public struct HealthRunInput: Sendable {
    public var id: UUID
    public var start: Date
    public var seconds: Double
    /// The distance Health holds for the workout; used only when the workout has no usable route.
    public var meters: Double?
    public var sourceName: String
    public var locations: [LocationSample]
    public var heartRates: [HeartRateSample]
    /// The library workout this run was, for a run this app's own watch saved without a record (`HealthRunPlanner.workout`).
    public var workout: WorkoutID?

    public init(id: UUID, start: Date, seconds: Double, meters: Double?, sourceName: String, locations: [LocationSample],
                heartRates: [HeartRateSample], workout: WorkoutID? = nil) {
        self.workout = workout
        self.id = id
        self.start = start
        self.seconds = seconds
        self.meters = meters
        self.sourceName = sourceName
        self.locations = locations
        self.heartRates = heartRates
    }
}

public enum HealthRunPlanner {
    /// How far back the workouts are read (design choice).
    public static let lookbackDays = 90
    /// Two runs that overlap by more than this many seconds are one run recorded twice, e.g. by the watch and by a phone app
    /// (design choice).
    public static let sameRunOverlapSeconds = RunSpan.sameRunSeconds
    /// A workout shorter than this is not a run to keep (design choice: a stopped-at-once recording).
    public static let minimumSeconds = 60.0

    public static func since(now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: -lookbackDays, to: now) ?? now.addingTimeInterval(-Double(lookbackDays) * 86_400)
    }

    /// The workouts whose route and heart rate are worth reading: not kept or deleted before, not the same run as one already in the
    /// log or one the player deleted (the watch saves every guided run to Health too, so this app's own workouts are read only when
    /// no record covers them: a run from an older version, or a recording that never arrived), and one of two recordings of the same
    /// run counted once (the earlier start). Oldest first.
    public static func toRead(_ workouts: [HealthWorkoutInfo], log: GuidedRunLog, now: Date,
                              calendar: Calendar = .current) -> [HealthWorkoutInfo] {
        let from = since(now: now, calendar: calendar)
        let known = Set(log.runs.map(\.id)).union(log.ignoredHealthWorkouts)
        func overlap(_ aStart: Date, _ aEnd: Date, _ bStart: Date, _ bEnd: Date) -> Double {
            min(aEnd, bEnd).timeIntervalSince(max(aStart, bStart))
        }
        var kept: [HealthWorkoutInfo] = []
        for workout in workouts.sorted(by: { ($0.start, $0.id.uuidString) < ($1.start, $1.id.uuidString) }) {
            guard workout.start >= from, workout.seconds >= minimumSeconds, !known.contains(workout.id) else { continue }
            let sameAsKept = log.runs.contains {
                overlap(workout.start, workout.end, $0.start, $0.start.addingTimeInterval($0.seconds)) > sameRunOverlapSeconds
            } || log.ignoredSpans.contains {
                overlap(workout.start, workout.end, $0.start, $0.start.addingTimeInterval($0.seconds)) > sameRunOverlapSeconds
            } || kept.contains { overlap(workout.start, workout.end, $0.start, $0.end) > sameRunOverlapSeconds }
            if !sameAsKept { kept.append(workout) }
        }
        return kept
    }

    /// The library workout an own run was, from the activity log: a done running workout of the same day (the latest one); `nil` when
    /// none matches, and the run is titled plainly.
    public static func workout(on start: Date, log: [ActivityLogEntry], calendar: Calendar = .current) -> WorkoutID? {
        log.last { entry in
            entry.done && calendar.isDate(entry.day, inSameDayAs: start) && entry.workout?.workout.activity == .running
        }?.workout
    }

    /// The app's bundle id or one under it (the watch app is `<bundle>.watchkitapp`).
    public static func isOwn(_ sourceBundleID: String, ownBundleID: String) -> Bool {
        !ownBundleID.isEmpty && (sourceBundleID == ownBundleID || sourceBundleID.hasPrefix(ownBundleID + "."))
    }
}
