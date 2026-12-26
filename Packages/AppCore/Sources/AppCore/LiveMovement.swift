import Foundation

/// The sprints, accelerations and top speed counted while recording, by the rules of the finished analysis.
public struct LiveMovement: Sendable {
    private var sprintCounter: LiveSprintCounter
    private var segments: LiveSegmenter
    private var accelerationCounter: LiveAccelerationCounter
    private var topSpeedTracker = LiveTopSpeed()

    public init(sprintRule: SprintRule = SprintRule(), speedChangeRule: SpeedChangeRule = SpeedChangeRule(),
                filter: TrackFilter = TrackFilter()) {
        sprintCounter = LiveSprintCounter(rule: sprintRule, filter: filter)
        segments = LiveSegmenter(filter: filter)
        accelerationCounter = LiveAccelerationCounter(rule: speedChangeRule)
    }

    public var sprints: Int { sprintCounter.count }
    public var accelerations: Int { accelerationCounter.count }
    /// m/s held over two GPS segments (`MovementSummary.sustainedTopSpeed`); `nil` until there is one.
    public var topSpeed: Double? { topSpeedTracker.speed > 0 ? topSpeedTracker.speed : nil }

    /// Without the sprint counter, which holds a whole sprint.
    var bufferedItems: Int {
        segments.bufferedFixes + accelerationCounter.buffered + topSpeedTracker.buffered
    }

    public mutating func add(_ fix: LocationSample) {
        sprintCounter.add(fix)
        if let segment = segments.add(fix) { add(segment) }
    }

    /// The open interval ends (pause, half-time, end); the next fix starts a new track.
    public mutating func endInterval() {
        sprintCounter.endInterval()
        if let segment = segments.finish() { add(segment) }
        accelerationCounter.close()
        topSpeedTracker.close()
    }

    private mutating func add(_ segment: TrackSegment) {
        accelerationCounter.add(segment)
        topSpeedTracker.add(segment)
    }
}

/// `MovementAnalyzer.segments` fed one fix at a time: a fix waits for the next one, which may show it was a spike.
struct LiveSegmenter: Sendable {
    private let filter: TrackFilter
    private var segmenter: TrackSegmenter
    private var previous: LocationSample?
    private var pending: LocationSample?

    init(filter: TrackFilter) {
        self.filter = filter
        segmenter = TrackSegmenter(filter: filter)
    }

    var bufferedFixes: Int { (previous == nil ? 0 : 1) + (pending == nil ? 0 : 1) }

    mutating func add(_ fix: LocationSample) -> TrackSegment? {
        if let accuracy = fix.horizontalAccuracy, accuracy < 0 || accuracy > filter.maxHorizontalAccuracy { return nil }
        // The first fix of a track has nothing before it, so it is never a spike.
        guard let previous else {
            self.previous = fix
            return segmenter.add(fix)
        }
        guard let pending else {
            self.pending = fix
            return nil
        }
        let segment = MovementAnalyzer.isSpike(previous, pending, fix, filter: filter) ? nil : segmenter.add(pending)
        self.previous = pending
        self.pending = fix
        return segment
    }

    mutating func finish() -> TrackSegment? {
        let segment = pending.flatMap { segmenter.add($0) }
        previous = nil
        pending = nil
        segmenter.reset()
        return segment
    }
}

/// `AccelerationAnalyzer.changes` over segments as they come: the same median and the same scan, keeping only the samples
/// a later one can still decide about.
struct LiveAccelerationCounter: Sendable {
    private let rule: SpeedChangeRule
    private var chain: [TrackSegment] = []
    private var times: [Double] = []
    private var speeds: [Double] = []
    private var rising = false
    private(set) var count = 0

    init(rule: SpeedChangeRule) {
        self.rule = rule
    }

    var buffered: Int { chain.count + times.count }

    mutating func add(_ segment: TrackSegment) {
        guard (segment.accuracy ?? 0) <= rule.maxAccuracy else { return }
        if let last = chain.last, abs(last.end - segment.start) >= 1e-6 { close() }
        chain.append(segment)
        if chain.count > 3 { chain.removeFirst() }
        guard chain.count == 3 else { return }
        times.append((chain[1].start + chain[1].end) / 2)
        speeds.append(AccelerationAnalyzer.runningMedian(chain.map(\.speed), radius: 1)[1])
        scan(complete: false)
    }

    mutating func close() {
        scan(complete: true)
        chain = []
        times = []
        speeds = []
        rising = false
    }

    private mutating func scan(complete: Bool) {
        var found = 0
        let next = AccelerationAnalyzer.scan(times: times, speed: speeds, rule: rule, speedingUp: true,
                                             complete: complete, rising: &rising) { _, _ in found += 1 }
        count += found
        times.removeFirst(min(next, times.count))
        speeds.removeFirst(min(next, speeds.count))
    }
}

/// `MovementSummary.sustainedTopSpeed` over segments as they come. A pair counts once the segment after it is known,
/// because that one can still show the second was a jump.
struct LiveTopSpeed: Sendable {
    private var window: [TrackSegment] = []
    private(set) var speed = 0.0

    var buffered: Int { window.count }

    mutating func add(_ segment: TrackSegment) {
        window.append(segment)
        if window.count > 4 { window.removeFirst() }
        if window.count >= 3 { take(window.count - 3) }
    }

    mutating func close() {
        if window.count >= 2 { take(window.count - 2) }
        window = []
    }

    private mutating func take(_ first: Int) {
        let a = window[first], b = window[first + 1]
        let usable = MovementAnalyzer.sprintUsable(window, checksAccuracy: false)
        guard a.end == b.start, usable[first], usable[first + 1] else { return }
        speed = max(speed, min(a.speed, b.speed))
    }
}
