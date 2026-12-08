import Foundation

// MARK: Battery

/// What the watch does while a session records and the battery runs down.
public struct BatteryGuard: Sendable {
    public enum Action: Sendable, Equatable {
        case none
        /// Once per session: tell the player the session will be saved automatically.
        case warn
        /// End and save the session now, before the watch switches off.
        case saveAndEnd
    }

    public static let warnPercent = 10
    public static let savePercent = 5

    public private(set) var warned = false

    public init() {}

    /// `level` is 0...1, negative when unknown (battery monitoring off); nothing happens on the charger.
    public mutating func check(level: Double, charging: Bool) -> Action {
        guard level >= 0, !charging else { return .none }
        let percent = Int((level * 100).rounded())
        if percent <= Self.savePercent { return .saveAndEnd }
        if percent <= Self.warnPercent, !warned {
            warned = true
            return .warn
        }
        return .none
    }
}

// MARK: Half-time and end without tapping

/// Thresholds for spotting a break from the GPS track. Defaults are the app's own choice:
/// amateur half-time lasts 10–15 minutes, so a prompt after 7 minutes of standing still
/// still comes in time, and a goalkeeper standing in the box rarely holds still that long.
public struct BreakRule: Sendable {
    public var stationaryMinutes: Double = 7
    /// Fixes within this distance of the recent centre count as standing still.
    public var radiusMeters: Double = 20
    /// Fixes less accurate than this are ignored.
    public var maxAccuracyMeters: Double = 30
    /// Half-time is only suggested after this share of the planned half was played.
    public var halfTimeShare: Double = 0.75
    /// The end of a match is only suggested in the last half after this share of it.
    public var endShare: Double = 0.9
    public var defaultHalfMinutes: Double = 45
    /// When heart rate is known, a break needs an average below this share of the maximum.
    public var maxHeartRateShare: Double = 0.75

    public init() {}
}

public enum BreakSuggestion: Sendable, Equatable {
    case halfTime(since: Double)
    case end(since: Double)

    public var since: Double {
        switch self {
        case .halfTime(let since), .end(let since): since
        }
    }
}

/// The live state the detector needs; the watch fills it from its recorder.
public struct BreakInput: Sendable {
    public var kind: SessionKind
    public var locations: [LocationSample]
    public var heartRates: [HeartRateSample]
    /// Seconds since the session start.
    public var now: Double
    /// Active seconds in the current period up to `now`.
    public var periodSeconds: Double
    public var period: Int
    public var plannedPeriods: Int
    public var plannedPeriodMinutes: Int?
    public var maxHeartRate: Double

    public init(kind: SessionKind, locations: [LocationSample], heartRates: [HeartRateSample], now: Double,
                periodSeconds: Double, period: Int, plannedPeriods: Int, plannedPeriodMinutes: Int?, maxHeartRate: Double) {
        self.kind = kind
        self.locations = locations
        self.heartRates = heartRates
        self.now = now
        self.periodSeconds = periodSeconds
        self.period = period
        self.plannedPeriods = plannedPeriods
        self.plannedPeriodMinutes = plannedPeriodMinutes
        self.maxHeartRate = maxHeartRate
    }
}

public enum BreakDetector {
    /// A suggestion to show the player, or `nil`. It never acts by itself: the watch asks first.
    /// Matches only: a training has long talks by the coach that look the same as a break.
    public static func suggestion(_ input: BreakInput, rule: BreakRule = BreakRule()) -> BreakSuggestion? {
        guard input.kind == .match, let since = stationarySince(input.locations, now: input.now, rule: rule) else { return nil }
        let still = input.now - since
        guard still >= rule.stationaryMinutes * 60 else { return nil }
        let window = input.heartRates.filter { $0.time >= since && $0.time <= input.now }
        if input.maxHeartRate > 0, !window.isEmpty {
            let average = window.reduce(0) { $0 + $1.bpm } / Double(window.count)
            if average >= input.maxHeartRate * rule.maxHeartRateShare { return nil }
        }
        let playedBeforeBreak = input.periodSeconds - still
        let half = Double(input.plannedPeriodMinutes ?? Int(rule.defaultHalfMinutes)) * 60
        if input.period + 1 < input.plannedPeriods {
            return playedBeforeBreak >= half * rule.halfTimeShare ? .halfTime(since: since) : nil
        }
        return playedBeforeBreak >= half * rule.endShare ? .end(since: since) : nil
    }

    /// Since when the player has stood within `radiusMeters` of where they are now, or `nil`
    /// without enough recent GPS to tell. A few stray fixes do not break the stillness.
    public static func stationarySince(_ locations: [LocationSample], now: Double, rule: BreakRule = BreakRule()) -> Double? {
        let usable = locations.filter { $0.time <= now && ($0.horizontalAccuracy ?? 0) <= rule.maxAccuracyMeters }
        let recent = usable.filter { $0.time >= now - 120 }
        guard recent.count >= 20, let centre = medianCoordinate(recent.map(\.coordinate)) else { return nil }
        var since = now
        var outsideInARow = 0
        for sample in usable.reversed() {
            if now - sample.time > 45 * 60 { break }
            if Geo.distanceMeters(sample.coordinate, centre) <= rule.radiusMeters {
                since = sample.time
                outsideInARow = 0
            } else {
                outsideInARow += 1
                if outsideInARow >= 5 { break }
            }
        }
        return since
    }

    static func medianCoordinate(_ coordinates: [GeoCoordinate]) -> GeoCoordinate? {
        guard !coordinates.isEmpty else { return nil }
        let lats = coordinates.map(\.latitude).sorted()
        let lons = coordinates.map(\.longitude).sorted()
        return GeoCoordinate(latitude: lats[lats.count / 2], longitude: lons[lons.count / 2])
    }
}

/// A half-time break the player did not mark, found afterwards on the phone.
public struct HalfTimeSplit: Sendable, Equatable {
    public var breakStart: Double
    public var breakEnd: Double
    /// Match minute when the break started, as players count it.
    public var minute: Int

    public init(breakStart: Double, breakEnd: Double, minute: Int) {
        self.breakStart = breakStart
        self.breakEnd = breakEnd
        self.minute = minute
    }
}

public enum HalfTimeFinder {
    /// For a match planned in halves but recorded as one: the longest stillness in the middle of it.
    public static func suggest(_ record: SessionRecord, rule: BreakRule = BreakRule()) -> HalfTimeSplit? {
        guard record.kind == .match, record.plannedPeriods >= 2, record.periodCount == 1,
              let first = record.intervals.first?.start, let last = record.intervals.last?.end, last > first else { return nil }
        let duration = last - first
        var runs: [(start: Double, end: Double)] = []
        var t = first + 120
        while t <= last {
            if let since = BreakDetector.stationarySince(record.locations, now: t, rule: rule),
               t - since >= rule.stationaryMinutes * 60 {
                if let open = runs.last, since <= open.end + 60 {
                    runs[runs.count - 1] = (min(open.start, since), t)
                } else {
                    runs.append((since, t))
                }
            }
            t += 30
        }
        let candidates = runs.filter { run in
            let share = (run.start - first) / duration
            return share >= 0.3 && share <= 0.75
        }
        guard let best = candidates.max(by: { ($0.end - $0.start) < ($1.end - $1.start) }) else { return nil }
        return HalfTimeSplit(breakStart: best.start, breakEnd: best.end, minute: record.minute(at: best.start))
    }

    /// The record with two halves: active time before the break is the first, after it the second.
    /// Samples stay; those inside the break simply fall outside every interval.
    public static func apply(_ split: HalfTimeSplit, to record: SessionRecord) -> SessionRecord {
        var updated = record
        var intervals: [ActiveInterval] = []
        for interval in record.intervals {
            if interval.start < split.breakStart {
                intervals.append(ActiveInterval(period: 0, start: interval.start, end: min(interval.end, split.breakStart)))
            }
            if interval.end > split.breakEnd {
                intervals.append(ActiveInterval(period: 1, start: max(interval.start, split.breakEnd), end: interval.end))
            }
        }
        updated.intervals = intervals.filter { $0.duration > 0 }
        return updated
    }
}

// MARK: Watch switched off mid-session

public enum InterruptedSession {
    /// A longer silence than this in the journal means the watch was off, not the app restarting.
    public static let resumeGapSeconds: Double = 5 * 60

    /// When the journal is replayed and the workout could not be reattached: the time to end the
    /// session at, so it does not count the hours the watch lay switched off; `nil` to carry on.
    public static func endTime(of recorder: SessionRecorder, now: Double, workoutAlive: Bool) -> Double? {
        guard !workoutAlive, recorder.state != .ready, recorder.state != .finished else { return nil }
        let last = lastActivity(recorder.record)
        return now - last > resumeGapSeconds ? last : nil
    }

    /// What the watch does after replaying the journal (decision H13, 4 Dec 2026).
    public enum Recovery: Equatable, Sendable {
        /// HealthKit kept the workout (or nothing is running to recover): carry on.
        case carryOn
        /// The watch was off: end the session where the record stops.
        case end(at: Double)
        /// The app restarted within `resumeGapSeconds` but HealthKit's workout is gone: start a new one from now, so the
        /// wrist heart rate and running with the wrist down come back. Health gets two workouts, the phone one session.
        case newWorkout
    }

    public static func recovery(of recorder: SessionRecorder, now: Double, workoutAlive: Bool) -> Recovery {
        guard !workoutAlive, recorder.state != .ready, recorder.state != .finished else { return .carryOn }
        return endTime(of: recorder, now: now, workoutAlive: false).map { .end(at: $0) } ?? .newWorkout
    }

    /// The last moment the record knows anything about.
    public static func lastActivity(_ record: SessionRecord) -> Double {
        [record.locations.last?.time, record.heartRates.last?.time, record.intervals.last?.end, record.marks.last?.time]
            .compactMap { $0 }.max() ?? 0
    }
}

// MARK: Heart rate strap

public enum StrapAutoConnect {
    /// Connects only when exactly one strap the player used before is advertising; a teammate's
    /// strap next to the pitch is never picked, and two known straps leave the choice to the player.
    public static func pick(advertising: [UUID], known: Set<UUID>) -> UUID? {
        let matches = Set(advertising).intersection(known)
        return matches.count == 1 ? matches.first : nil
    }
}
