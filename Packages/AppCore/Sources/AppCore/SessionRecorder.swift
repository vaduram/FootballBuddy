import Foundation

/// What the watch shows while recording.
public struct LiveMetrics: Sendable, Equatable {
    public var period: Int
    public var periodSeconds: Double
    public var totalSeconds: Double
    public var meters: Double
    public var sprints: Int
    public var heartRate: Double?
    /// m/s over the last GPS segment.
    public var speed: Double?
    /// m/s held over two GPS segments, the analysis's top speed.
    public var topSpeed: Double?
    public var accelerations: Int
    /// Strong kicks; `nil` while the detector is not listening.
    public var kicks: Int?
    /// Active energy (kcal), only on the player's own runs.
    public var calories: Int?

    public init(period: Int = 0, periodSeconds: Double = 0, totalSeconds: Double = 0, meters: Double = 0,
                sprints: Int = 0, heartRate: Double? = nil, speed: Double? = nil, topSpeed: Double? = nil,
                accelerations: Int = 0, kicks: Int? = nil, calories: Int? = nil) {
        self.period = period
        self.periodSeconds = periodSeconds
        self.totalSeconds = totalSeconds
        self.meters = meters
        self.sprints = sprints
        self.heartRate = heartRate
        self.speed = speed
        self.topSpeed = topSpeed
        self.accelerations = accelerations
        self.kicks = kicks
        self.calories = calories
    }
}

/// The recording state machine on the watch. Times are seconds since `startDate`.
/// Platform code feeds it fixes and heart rate; it decides what is kept.
public struct SessionRecorder: Sendable {
    public enum State: Sendable, Equatable {
        case ready
        case running(period: Int)
        case paused(period: Int)
        case betweenPeriods(next: Int)
        case finished
    }

    public private(set) var state: State = .ready
    public private(set) var record: SessionRecord

    private var segmenter: TrackSegmenter
    private(set) var openIntervalStart: Double?
    private var meters = 0.0
    private var movement: LiveMovement
    private var lastSpeed: Double?

    public init(
        id: UUID = UUID(),
        kind: SessionKind,
        startDate: Date,
        plannedPeriods: Int = 1,
        plannedPeriodMinutes: Int? = nil,
        capabilities: DeviceCapabilities? = nil,
        watchModel: String? = nil,
        wrist: String? = nil,
        filter: TrackFilter = TrackFilter(),
        sprintRule: SprintRule = SprintRule(),
        speedChangeRule: SpeedChangeRule = SpeedChangeRule()
    ) {
        record = SessionRecord(
            id: id, kind: kind, startDate: startDate, plannedPeriods: plannedPeriods,
            plannedPeriodMinutes: plannedPeriodMinutes, capabilities: capabilities
        )
        record.watchModel = watchModel
        record.wrist = wrist
        segmenter = TrackSegmenter(filter: filter)
        movement = LiveMovement(sprintRule: sprintRule, speedChangeRule: speedChangeRule, filter: filter)
    }

    public var isRecording: Bool {
        if case .running = state { return true }
        return false
    }

    public var currentPeriod: Int {
        switch state {
        case .ready: 0
        case .running(let period), .paused(let period): period
        case .betweenPeriods(let next): next
        case .finished: max(0, record.periodCount - 1)
        }
    }

    // MARK: Transitions (each returns false and changes nothing when not allowed)

    @discardableResult
    public mutating func start(at time: Double) -> Bool {
        guard state == .ready else { return false }
        open(period: 0, at: time)
        return true
    }

    @discardableResult
    public mutating func pause(at time: Double) -> Bool {
        guard case .running(let period) = state else { return false }
        close(at: time)
        state = .paused(period: period)
        return true
    }

    @discardableResult
    public mutating func resume(at time: Double) -> Bool {
        guard case .paused(let period) = state else { return false }
        open(period: period, at: time)
        return true
    }

    /// Half-time: ends the current period; the next starts with `startNextPeriod`.
    @discardableResult
    public mutating func endPeriod(at time: Double) -> Bool {
        let period: Int
        switch state {
        case .running(let p): period = p
        case .paused(let p): period = p
        default: return false
        }
        close(at: time)
        state = .betweenPeriods(next: period + 1)
        return true
    }

    @discardableResult
    public mutating func startNextPeriod(at time: Double) -> Bool {
        guard case .betweenPeriods(let next) = state else { return false }
        open(period: next, at: time)
        return true
    }

    /// Ends the session from any state except `ready`; returns the finished record.
    @discardableResult
    public mutating func finish(at time: Double) -> SessionRecord? {
        switch state {
        case .ready, .finished:
            return nil
        case .running:
            close(at: time)
        case .paused, .betweenPeriods:
            break
        }
        state = .finished
        return record
    }

    // MARK: Samples

    public mutating func add(location: LocationSample) {
        guard isRecording else { return }
        record.locations.append(location)
        movement.add(location)
        guard let segment = segmenter.add(location) else { return }
        meters += segment.meters
        lastSpeed = segment.speed
    }

    public mutating func add(heartRate: HeartRateSample) {
        guard isRecording else { return }
        record.heartRates.append(heartRate)
    }

    /// At most this many kick windows per recording (decision H14, 4 Dec 2026): about 2.5–5 MB at the estimated 5–10 KB a
    /// 2-s window (STORAGE_TRANSFER_BATTERY.md §3.5). Design choice; window size and count to measure on a watch.
    public static let maxMotionWindows = 500

    /// Running alone fills the whole cap in about a quarter of an hour, so each 5 minutes of the session get at most this many:
    /// 500 windows then cover at least 100 minutes of play, where a match has 90. Design choice.
    public static let maxWindowsPerBlock = 25
    public static let windowBlockSeconds = 300.0
    /// Room of its own for the windows around strong kicks. Design choice.
    public static let maxStrongKickWindows = 300

    /// The recording holds `maxMotionWindows`: no more general windows are taken.
    public var motionWindowsFull: Bool { (record.motionWindows?.count ?? 0) >= Self.maxMotionWindows }

    /// `false` when the window is not kept: not recording, or the recording is full. The journal replay goes through here,
    /// so a replayed recording obeys the same cap.
    @discardableResult
    public mutating func add(motionWindow: MotionWindow) -> Bool {
        guard isRecording, !motionWindowsFull else { return false }
        let block = (motionWindow.start / Self.windowBlockSeconds).rounded(.down)
        let inBlock = record.motionWindows?.count { ($0.start / Self.windowBlockSeconds).rounded(.down) == block } ?? 0
        guard inBlock < Self.maxWindowsPerBlock else { return false }
        if record.motionWindows == nil { record.motionWindows = [] }
        record.motionWindows?.append(motionWindow)
        return true
    }

    /// Kicks arrive a few seconds late, so a pause or the end may come between: each is kept by its own time, inside a played
    /// stretch. An empty array says the detector is listening. `false` before the start.
    @discardableResult
    public mutating func add(strongKicks times: [Double]) -> Bool {
        guard state != .ready else { return false }
        record.strongKicks = (record.strongKicks ?? []) + times.filter(wasPlayed)
        return true
    }

    /// Keeps the window around a strong kick at `time`, unless a general window already holds those seconds. Accepted by the
    /// kick's own time, like the kick.
    @discardableResult
    public mutating func add(strongKickWindow window: MotionWindow, kickAt time: Double) -> Bool {
        guard state != .ready, wasPlayed(time), (record.strongKickWindows?.count ?? 0) < Self.maxStrongKickWindows,
              !(record.motionWindows ?? []).contains(where: { $0.holds(kickAt: time) }) else { return false }
        record.strongKickWindows = (record.strongKickWindows ?? []) + [window]
        return true
    }

    private func wasPlayed(_ time: Double) -> Bool {
        openIntervalStart.map { time >= $0 } == true || record.intervals.contains { $0.contains(time) }
    }

    public mutating func mark(_ kind: MarkKind, at time: Double) {
        guard isRecording else { return }
        record.marks.append(SessionMark(time: time, kind: kind))
    }

    /// The live screen shows "--" when the last heart-rate sample is older than this (SENSORS_AND_SAMPLING.md 6.1): an old
    /// number with its zone colour reads as a live one.
    public static let heartRateStaleSeconds = 15.0

    public func metrics(at time: Double) -> LiveMetrics {
        let period = currentPeriod
        let closed = record.intervals(inPeriod: period).reduce(0) { $0 + $1.duration }
        let open = openIntervalStart.map { max(0, time - $0) } ?? 0
        return LiveMetrics(
            period: period,
            periodSeconds: closed + open,
            totalSeconds: record.activeSeconds + open,
            meters: meters,
            sprints: movement.sprints,
            heartRate: isRecording ? record.heartRates.last.flatMap { time - $0.time <= Self.heartRateStaleSeconds ? $0.bpm : nil } : nil,
            speed: isRecording ? lastSpeed : nil,
            topSpeed: movement.topSpeed,
            accelerations: movement.accelerations,
            kicks: record.strongKicks?.count
        )
    }

    // MARK: Private

    private mutating func open(period: Int, at time: Double) {
        openIntervalStart = time
        segmenter.reset()
        lastSpeed = nil
        state = .running(period: period)
    }

    private mutating func close(at time: Double) {
        guard let start = openIntervalStart, case .running(let period) = state else { return }
        record.intervals.append(ActiveInterval(period: period, start: start, end: max(start, time)))
        // A break or end dated back takes the kicks after it along.
        record.strongKicks?.removeAll { $0 > max(start, time) }
        record.strongKickWindows?.removeAll { $0.start + KickWindows.halfSeconds > max(start, time) }
        openIntervalStart = nil
        movement.endInterval()
    }
}
