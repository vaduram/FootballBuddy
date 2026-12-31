import Foundation

// A composed run as a plan of the guided engine (GuidedPlan.swift), and the numbers a run shows while it goes.
// The app's own numbers here are design choices (docs/RUNS.md).

/// Which step of a repeated block this is: "2 of 6".
public struct RunLap: Codable, Sendable, Hashable {
    public var lap: Int
    public var of: Int

    public init(lap: Int, of: Int) {
        self.lap = lap
        self.of = of
    }
}

public enum RunEstimate {
    /// For the planned length of a distance step without a pace: 6:00 per km (design choice).
    public static let paceSecondsPerKm = 360.0
    /// For the planned length of a calorie step: 10 kcal a minute (design choice, only for a length shown beforehand).
    public static let kcalPerMinute = 10.0

    /// Seconds a step is expected to take; `nil` for an open one.
    public static func seconds(_ step: RunStep) -> Int? {
        switch step.end {
        case .open: return nil
        case .time(let s): return s
        case .distance(let m):
            if let pacer = step.pacerSeconds { return pacer }
            let perKm = step.paceKmh.map { 3600 / (($0.lowerBound + $0.upperBound) / 2) } ?? paceSecondsPerKm
            return Int((Double(m) / 1000 * perKm).rounded())
        case .energy(let k): return Int((Double(k) / kcalPerMinute * 60).rounded())
        }
    }

    /// The whole run: the known seconds, and whether an open step or an estimate is in it.
    public struct Total: Equatable, Sendable {
        public var seconds: Int
        /// Metres of the distance steps; `nil` when a step ends another way, so the run has no known length.
        public var meters: Int?
        public var isOpen: Bool
        /// The seconds contain a guess (a distance or calorie step).
        public var isRough: Bool
    }

    public static func total(_ run: MyRun) -> Total {
        var total = Total(seconds: 0, meters: 0, isOpen: false, isRough: false)
        for item in run.expanded {
            if let seconds = seconds(item.step) { total.seconds += seconds } else { total.isOpen = true }
            switch item.step.end {
            case .distance(let m):
                total.meters = total.meters.map { $0 + m }
                if item.step.pacerSeconds == nil { total.isRough = true }
            case .energy: total.isRough = true; total.meters = nil
            default: total.meters = nil
            }
        }
        return total
    }
}

extension MyRun {
    /// The plan the watch runs: every step written out, in the engine's warm-up, main and cool-down parts.
    public func plan(id: UUID = UUID(), created: Date = Date(), maxHeartRate: Double? = nil) -> GuidedPlan {
        let steps = expanded.map { item -> GuidedStep in
            let part: GuidedPart = item.step.kind == .warmUp ? .warmUp : item.step.kind == .coolDown ? .coolDown : .main
            var step = GuidedStep(part: part, exercise: item.step.kind == .work ? .easyRun : .recoveryJog)
            step.own = item.step.kind
            switch item.step.end {
            case .open: break
            case .time(let s): step.seconds = s
            case .distance(let m): step.goalMeters = m
            case .energy(let k): step.goalKcal = k
            }
            step.paceKmh = item.step.paceKmh
            step.heartRate = item.step.heartRate
            step.pacerSeconds = item.step.pacerSeconds
            if let lap = item.lap, let of = item.laps { step.lap = RunLap(lap: lap, of: of) }
            return step
        }
        var plan = GuidedPlan(id: id, workout: .ownRun, created: created, level: nil, levels: 1, steps: steps,
                              maxHeartRate: maxHeartRate)
        plan.own = self
        return plan
    }
}

extension GuidedPlan {
    /// The one work step a quick goal or a single goal has, for the half-way cue; `nil` for anything with more steps.
    public var singleGoalStep: GuidedStep? {
        guard own != nil, steps.count == 1, let step = steps.first, step.seconds != nil || step.goalMeters != nil || step.goalKcal != nil
        else { return nil }
        return step
    }

    /// Any step ends on active energy: the watch then asks Health to read it.
    public var needsEnergy: Bool { steps.contains { $0.goalKcal != nil } }
}

/// How the current step of an own run goes.
public enum RunProgress {
    /// 0...1 of the block's end; `nil` for an open one. `elapsed` are the block's active seconds.
    public static func fraction(_ block: GuidedBlock, elapsed: Double, meters: Double, kcal: Double?) -> Double? {
        let value: Double
        if let goal = block.meters {
            value = meters / Double(goal)
        } else if let goal = block.kcal {
            guard let kcal else { return nil }
            value = kcal / Double(goal)
        } else if let seconds = block.seconds, seconds > 0 {
            value = elapsed / Double(seconds)
        } else {
            return nil
        }
        return min(1, max(0, value))
    }

    /// Seconds per kilometre over the whole run so far; `nil` in its first 100 m, where the GPS error rules.
    public static func averagePaceSeconds(meters: Double, seconds: Double) -> Double? {
        meters >= 100 && seconds > 0 ? seconds / meters * 1000 : nil
    }

    /// A calorie goal without any energy from Health after this long says so (design choice).
    public static let energyTimeoutSeconds = 90.0

    public static func energyIsMissing(kcal: Double?, seconds: Double) -> Bool {
        kcal == nil && seconds >= energyTimeoutSeconds
    }
}

/// A distance in a time: ahead or behind an even pace.
public struct PacerStatus: Equatable, Sendable {
    /// Positive: ahead. Metres against an even pace at this moment.
    public var meters: Double
    /// Positive: ahead. Seconds saved against an even pace at this distance.
    public var seconds: Double

    public init(goalMeters: Int, goalSeconds: Int, meters: Double, elapsed: Double) {
        let speed = Double(goalMeters) / Double(max(1, goalSeconds))
        self.meters = meters - speed * min(elapsed, Double(goalSeconds))
        seconds = meters / speed - elapsed
    }

    /// Within this many seconds of the even pace it reads "on pace" (design choice: the GPS error of a watch).
    public static let onPaceSeconds = 3.0

    public var isOnPace: Bool { abs(seconds) < Self.onPaceSeconds }
}

/// One finished kilometre.
public struct RunSplit: Codable, Equatable, Sendable {
    /// 1 for the first kilometre.
    public var kilometer: Int
    public var seconds: Double

    public init(kilometer: Int, seconds: Double) {
        self.kilometer = kilometer
        self.seconds = seconds
    }
}

/// Kilometre splits from a running total of metres and active seconds; the crossing is interpolated between two updates.
public struct RunSplitTracker: Codable, Sendable {
    public private(set) var splits: [RunSplit] = []
    private var lastMeters = 0.0
    private var lastTime = 0.0
    private var lastSplitTime = 0.0

    public init() {}

    /// The kilometres finished by this update, oldest first.
    public mutating func add(meters: Double, time: Double) -> [RunSplit] {
        guard meters > lastMeters else {
            // A distance never shrinks; time passing while standing still counts into the next split.
            lastTime = max(lastTime, time)
            return []
        }
        var found: [RunSplit] = []
        var next = Double(splits.count + 1) * 1000
        while meters >= next {
            let share = (next - lastMeters) / (meters - lastMeters)
            let crossed = lastTime + share * (max(time, lastTime) - lastTime)
            let split = RunSplit(kilometer: splits.count + 1, seconds: crossed - lastSplitTime)
            splits.append(split)
            found.append(split)
            lastSplitTime = crossed
            next += 1000
        }
        lastMeters = meters
        lastTime = max(lastTime, time)
        return found
    }

    /// The seconds of each whole kilometre of a recorded track (a gap in the track adds its time).
    public static func splits(_ segments: [TrackSegment]) -> [Double] {
        var tracker = RunSplitTracker()
        var total = 0.0
        guard let start = segments.first?.start else { return [] }
        _ = tracker.add(meters: 0, time: 0)
        for segment in segments {
            _ = tracker.add(meters: total, time: segment.start - start)
            tracker.lastTime = max(tracker.lastTime, segment.start - start)
            total += segment.meters
            _ = tracker.add(meters: total, time: segment.end - start)
        }
        return tracker.splits.map(\.seconds)
    }
}

/// The values the pickers of the quick goals open on: the ones used last (the first ones are design choices).
public struct RunPickerValues: Codable, Sendable, Equatable {
    public var minutes = 30
    public var meters = 5_000
    public var kcal = 300
    public var pacerMeters = 5_000
    public var pacerMinutes = 30

    public static let minuteRange = 1...360
    public static let meterRange = 500...50_000
    public static let meterStep = 500
    public static let kcalRange = 50...3_000
    public static let kcalStep = 10

    public init() {}

    public static func decode(_ data: Data?) -> RunPickerValues {
        data.flatMap { try? JSONDecoder().decode(RunPickerValues.self, from: $0) } ?? RunPickerValues()
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(self) }
}
