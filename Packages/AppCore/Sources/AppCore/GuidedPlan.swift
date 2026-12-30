import Foundation

// Guided extras on the watch: the phone turns a library workout at the player's level into concrete
// steps with the personal numbers (bpm from max HR, metres and pace from VIFT, WORKOUTS.md §5) and
// sends them; the watch expands the steps into timed blocks and tap-to-finish blocks. App defaults
// (evidence D): a rest range becomes its middle rounded to 5 s, a "~70 %" heart rate a ±5 % band,
// strength sets without a stated rest get 60 s (30 s in mobility and the body-area routines B1–B4), a short-rest sprint lasts 1 s per
// 6 m, and a set count or bout count range takes its top (the player can skip or end early).

public enum GuidedPart: String, Codable, Sendable, Hashable, CaseIterable {
    case warmUp = "w", main = "m", coolDown = "c"
}

/// How to do a step, besides its numbers.
public enum GuidedCue: Sendable, Hashable {
    case maxIntent, talkTest, fastNotSprint, shuttle
    case lowering(Int), hold(Int)
    /// Seconds one rep takes, without a lowering or a hold.
    case tempo(Int)
    case repsInReserve(ClosedRange<Int>), percentEffort(ClosedRange<Int>), cadence(ClosedRange<Int>)

    var code: String {
        switch self {
        case .maxIntent: "mi"
        case .talkTest: "tt"
        case .fastNotSprint: "fs"
        case .shuttle: "sh"
        case .lowering(let s): "lw\(s)"
        case .hold(let s): "ho\(s)"
        case .tempo(let s): "tp\(s)"
        case .repsInReserve(let r): "ri\(r.lowerBound)-\(r.upperBound)"
        case .percentEffort(let r): "pe\(r.lowerBound)-\(r.upperBound)"
        case .cadence(let r): "cd\(r.lowerBound)-\(r.upperBound)"
        }
    }

    /// Unknown codes (from a newer phone) are dropped, not fatal.
    init?(code: String) {
        let head = String(code.prefix(2)), tail = code.dropFirst(2)
        func range() -> ClosedRange<Int>? {
            let parts = tail.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 2, parts[0] <= parts[1] else { return nil }
            return parts[0]...parts[1]
        }
        switch head {
        case "mi": self = .maxIntent
        case "tt": self = .talkTest
        case "fs": self = .fastNotSprint
        case "sh": self = .shuttle
        case "lw": guard let s = Int(tail) else { return nil }; self = .lowering(s)
        case "ho": guard let s = Int(tail) else { return nil }; self = .hold(s)
        case "tp": guard let s = Int(tail) else { return nil }; self = .tempo(s)
        case "ri": guard let r = range() else { return nil }; self = .repsInReserve(r)
        case "pe": guard let r = range() else { return nil }; self = .percentEffort(r)
        case "cd": guard let r = range() else { return nil }; self = .cadence(r)
        default: return nil
        }
    }
}

extension RestKind: Codable {}
extension WorkoutVariant: Codable {}

/// One line of the plan with its numbers resolved: "4 × 4 min at 171–181 bpm, 3 min easy jog between".
public struct GuidedStep: Sendable, Hashable {
    public var part: GuidedPart
    public var exercise: Exercise
    public var sets: Int = 1
    /// Bouts (runs, sprints, holds) per set; strength repetitions are `reps`.
    public var bouts: Int = 1
    /// Length of one bout; `nil`: the player taps Done.
    public var seconds: Int?
    /// Distance of one bout.
    public var meters: ClosedRange<Int>?
    /// Strength repetitions per set.
    public var reps: ClosedRange<Int>?
    public var side: StepSide?
    /// Between bouts of a set.
    public var rest: Int?
    public var restKind: RestKind = .passive
    /// Between sets, and after the step before the next exercise.
    public var setRest: Int?
    public var setRestKind: RestKind = .passive
    /// Beats per minute; a lower bound of 0 means "below".
    public var heartRate: ClosedRange<Int>?
    public var restHeartRate: ClosedRange<Int>?
    /// Straight-line runs from VIFT, km/h.
    public var paceKmh: ClosedRange<Double>?
    public var effort: ClosedRange<Int>?
    public var cues: [GuidedCue] = []
    /// "3 × 60 m" in the warm-up: one block, Done when all are run.
    public var grouped = false
    /// A mobility set's exercise (Mobility.swift); `exercise` then only stands in for watches that don't know it.
    public var mobility: MobilityExerciseID?
    /// Which part of a combined session (`GuidedPlan.parts`) the step is of; `nil` in a plain plan and the shared warm-up.
    public var segment: Int?
    /// The walk and the drills before a later part of a combined session: not reps of its main set.
    public var isTransition = false
    /// A step of the player's own run (MyRun.swift); `exercise` then only stands in.
    public var own: RunStepKind?
    /// An own step that ends by itself after these GPS metres, or this much active energy (kcal).
    public var goalMeters: Int?
    public var goalKcal: Int?
    /// The pacer's time for `goalMeters`.
    public var pacerSeconds: Int?
    public var lap: RunLap?
    /// A band, a backpack or a chair added to the exercise.
    public var load: StepLoad?

    public init(part: GuidedPart, exercise: Exercise) {
        self.part = part
        self.exercise = exercise
    }

    /// Timed bouts of a one-sided hold run once per side.
    var sidesPerBout: Int { seconds != nil && side != nil && !grouped ? 2 : 1 }
}

extension GuidedStep: Codable {
    enum CodingKeys: String, CodingKey {
        case part = "p", exercise = "e", sets = "s", bouts = "b", seconds = "t", meters = "m", reps = "r", side = "d"
        case rest = "rb", restKind = "rk", setRest = "rs", setRestKind = "sk", heartRate = "h", restHeartRate = "hr"
        case paceKmh = "v", effort = "f", cues = "c", grouped = "g", mobility = "mo"
        case segment = "sg", isTransition = "tn"
        case own = "ow", goalMeters = "gm", goalKcal = "kc", pacerSeconds = "ps", lap = "lp", load = "lo"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        part = try c.decode(GuidedPart.self, forKey: .part)
        exercise = try c.decode(Exercise.self, forKey: .exercise)
        sets = try c.decodeIfPresent(Int.self, forKey: .sets) ?? 1
        bouts = try c.decodeIfPresent(Int.self, forKey: .bouts) ?? 1
        seconds = try c.decodeIfPresent(Int.self, forKey: .seconds)
        meters = try c.decodeIfPresent([Int].self, forKey: .meters).flatMap(Self.range)
        reps = try c.decodeIfPresent([Int].self, forKey: .reps).flatMap(Self.range)
        side = try c.decodeIfPresent(StepSide.self, forKey: .side)
        rest = try c.decodeIfPresent(Int.self, forKey: .rest)
        restKind = try c.decodeIfPresent(RestKind.self, forKey: .restKind) ?? .passive
        setRest = try c.decodeIfPresent(Int.self, forKey: .setRest)
        setRestKind = try c.decodeIfPresent(RestKind.self, forKey: .setRestKind) ?? .passive
        heartRate = try c.decodeIfPresent([Int].self, forKey: .heartRate).flatMap(Self.range)
        restHeartRate = try c.decodeIfPresent([Int].self, forKey: .restHeartRate).flatMap(Self.range)
        paceKmh = try c.decodeIfPresent([Double].self, forKey: .paceKmh).flatMap { $0.count == 2 && $0[0] <= $0[1] ? $0[0]...$0[1] : nil }
        effort = try c.decodeIfPresent([Int].self, forKey: .effort).flatMap(Self.range)
        cues = (try c.decodeIfPresent([String].self, forKey: .cues) ?? []).compactMap(GuidedCue.init(code:))
        grouped = try c.decodeIfPresent(Bool.self, forKey: .grouped) ?? false
        mobility = try? c.decodeIfPresent(MobilityExerciseID.self, forKey: .mobility)
        segment = try c.decodeIfPresent(Int.self, forKey: .segment)
        isTransition = try c.decodeIfPresent(Bool.self, forKey: .isTransition) ?? false
        own = try c.decodeIfPresent(RunStepKind.self, forKey: .own)
        goalMeters = try c.decodeIfPresent(Int.self, forKey: .goalMeters)
        goalKcal = try c.decodeIfPresent(Int.self, forKey: .goalKcal)
        pacerSeconds = try c.decodeIfPresent(Int.self, forKey: .pacerSeconds)
        lap = try c.decodeIfPresent(RunLap.self, forKey: .lap)
        load = try? c.decodeIfPresent(StepLoad.self, forKey: .load)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(part, forKey: .part)
        try c.encode(exercise, forKey: .exercise)
        if sets != 1 { try c.encode(sets, forKey: .sets) }
        if bouts != 1 { try c.encode(bouts, forKey: .bouts) }
        try c.encodeIfPresent(seconds, forKey: .seconds)
        try c.encodeIfPresent(meters.map(Self.array), forKey: .meters)
        try c.encodeIfPresent(reps.map(Self.array), forKey: .reps)
        try c.encodeIfPresent(side, forKey: .side)
        try c.encodeIfPresent(rest, forKey: .rest)
        if restKind != .passive { try c.encode(restKind, forKey: .restKind) }
        try c.encodeIfPresent(setRest, forKey: .setRest)
        if setRestKind != .passive { try c.encode(setRestKind, forKey: .setRestKind) }
        try c.encodeIfPresent(heartRate.map(Self.array), forKey: .heartRate)
        try c.encodeIfPresent(restHeartRate.map(Self.array), forKey: .restHeartRate)
        try c.encodeIfPresent(paceKmh.map { [$0.lowerBound, $0.upperBound] }, forKey: .paceKmh)
        try c.encodeIfPresent(effort.map(Self.array), forKey: .effort)
        if !cues.isEmpty { try c.encode(cues.map(\.code), forKey: .cues) }
        if grouped { try c.encode(true, forKey: .grouped) }
        try c.encodeIfPresent(mobility, forKey: .mobility)
        try c.encodeIfPresent(segment, forKey: .segment)
        if isTransition { try c.encode(true, forKey: .isTransition) }
        try c.encodeIfPresent(own, forKey: .own)
        try c.encodeIfPresent(goalMeters, forKey: .goalMeters)
        try c.encodeIfPresent(goalKcal, forKey: .goalKcal)
        try c.encodeIfPresent(pacerSeconds, forKey: .pacerSeconds)
        try c.encodeIfPresent(lap, forKey: .lap)
        try c.encodeIfPresent(load, forKey: .load)
    }

    static func array(_ r: ClosedRange<Int>) -> [Int] { r.lowerBound == r.upperBound ? [r.lowerBound] : [r.lowerBound, r.upperBound] }

    static func range(_ a: [Int]) -> ClosedRange<Int>? {
        switch a.count {
        case 1: a[0]...a[0]
        case 2 where a[0] <= a[1]: a[0]...a[1]
        default: nil
        }
    }
}

/// A workout ready for the watch, at the level and with the numbers of the day it was sent.
public struct GuidedPlan: Codable, Sendable, Hashable, Identifiable {
    public static let userInfoKey = "guidedPlan"

    public var id: UUID
    public var workout: WorkoutID
    public var created: Date
    /// 1-based level of a multi-level workout; `nil` for variants and single-level workouts.
    public var level: Int?
    public var levels: Int
    public var variant: WorkoutVariant
    public var deload: Bool
    public var steps: [GuidedStep]
    /// A mobility or yoga set (`GuidedPlanner.mobilityPlan`): every block timed, with side switches and moves.
    public var mobility: MobilitySetKey?
    /// Circuits (S7, C1): every main step once per round.
    public var rounds: Int?
    public var exerciseRest: Int?
    public var roundRest: Int?
    /// The max heart rate the bpm were computed from, for the watch's default rest target; `nil` in plans from older phones.
    public var maxHeartRate: Double?
    /// G17: the day of the 30-15 IFT behind the distances when it was older than 12 weeks as the plan was sent; the watch
    /// says so. `nil` otherwise and in plans from older phones; older watch apps ignore the key.
    public var oldTestDate: Date?
    /// The workouts of a combined session in order (`GuidedCombo`); `nil` for a plain plan.
    public var parts: [GuidedPlanPart]?
    /// Parts the watch may add by itself on the day the plan was sent.
    public var addable: [GuidedSegment]?
    /// The player's own run this plan was made from (`MyRun.plan`), kept with the run so it can be saved and run again.
    /// Such a plan's `workout` is `.ownRun`, which older watch apps cannot read: they ask to be updated.
    public var own: MyRun?
    /// The areas and levels of a home strength session (`HomeRoutine.guidedPlan`).
    public var home: HomeStrengthTag?

    enum CodingKeys: String, CodingKey {
        case mobility = "mo"
        case id, workout = "w", created = "t", level = "l", levels = "n", variant = "v", deload = "d", steps = "s"
        case rounds = "r", exerciseRest = "er", roundRest = "rr", maxHeartRate = "mh", oldTestDate = "ot"
        case parts = "pt", addable = "ad", own = "or", home = "hm"
    }

    public init(id: UUID = UUID(), workout: WorkoutID, created: Date, level: Int?, levels: Int, variant: WorkoutVariant = .standard,
                deload: Bool = false, steps: [GuidedStep], rounds: Int? = nil, exerciseRest: Int? = nil, roundRest: Int? = nil,
                maxHeartRate: Double? = nil) {
        self.id = id
        self.workout = workout
        self.created = created
        self.level = level
        self.levels = levels
        self.variant = variant
        self.deload = deload
        self.steps = steps
        self.rounds = rounds
        self.exerciseRest = exerciseRest
        self.roundRest = roundRest
        self.maxHeartRate = maxHeartRate
    }

    public var activity: WorkoutActivity { workout.workout.activity }
    /// A combined session is as hard as its hardest part (design choice D).
    public var targetEffort: ClosedRange<Int> {
        if let mobility { return MobilityCatalog.set(mobility).targetEffort }
        let targets = (parts ?? []).map(\.workout.workout.targetEffort)
        return targets.max { $0.upperBound < $1.upperBound } ?? workout.workout.targetEffort
    }
    /// Runs only: the watch tracks GPS for pace and distance.
    public var usesGPS: Bool { activity == .running }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    public static func decode(_ data: Data) -> GuidedPlan? { try? JSONDecoder().decode(GuidedPlan.self, from: data) }

    /// Sent with `transferUserInfo`, which carries property-list values only.
    public func userInfo() throws -> [String: Any] { [Self.userInfoKey: try encoded()] }

    public init?(userInfo: [String: Any]) {
        guard let data = userInfo[Self.userInfoKey] as? Data, let plan = Self.decode(data) else { return nil }
        self = plan
    }
}

/// One thing the watch shows at a time: a bout of work (timed or tap Done) or a timed rest.
public struct GuidedBlock: Codable, Sendable, Hashable {
    public enum Kind: String, Codable, Sendable, Hashable {
        case work, rest
    }

    public var kind: Kind
    public var part: GuidedPart
    /// The plan step it belongs to; a rest belongs to the step before it.
    public var step: Int
    /// `nil`: the player taps Done.
    public var seconds: Int?
    public var set = 1
    public var sets = 1
    public var bout = 1
    public var bouts = 1
    public var round: Int?
    public var rounds: Int?
    /// 1 or 2 for a timed hold done once per side.
    public var side: Int?
    public var restKind: RestKind?
    /// Rests with a target (the 4×4 jog at about 70 %).
    public var restHeartRate: ClosedRange<Int>?
    /// What a rest separates.
    public var restRole: GuidedRestRole?
    /// A rest that ends when the heart rate is down (`GuidedPlan.blocks(restUntil:)`); `seconds` is then its longest.
    public var heartRateRest: HeartRateRest?
    /// An own step that ends by itself at these metres or kcal since the block began.
    public var meters: Int?
    public var kcal: Int?

    public var isManual: Bool { seconds == nil }
    /// Nothing but the player ends it.
    public var waitsForTap: Bool { seconds == nil && meters == nil && kcal == nil }
}

public enum GuidedRestRole: String, Codable, Sendable, Hashable {
    /// Between bouts of a set ("15 s between runs").
    case bouts
    /// Between sets or series, or after a step before the next exercise.
    case sets
    /// Between the exercises or rounds of a circuit.
    case circuit
    /// Between the workouts of a combined session.
    case part
}

extension GuidedPlan {
    /// The workouts the watch can guide: swimming is left out (water lock, no lap set-up).
    public static func supports(_ workout: Workout) -> Bool { workout.activity != .swimming }

    /// The timeline the watch runs through.
    public var blocks: [GuidedBlock] {
        if mobility != nil { return mobilityBlocks }
        var out: [GuidedBlock] = []
        let main = steps.indices.filter { steps[$0].part == .main }
        for i in steps.indices where steps[i].part == .warmUp { out += stepBlocks(i) }
        if let rounds, rounds > 1 {
            out += circuitBlocks(main, rounds: rounds)
        } else {
            for (n, i) in main.enumerated() {
                let step = steps[i]
                if step.isTransition, step.exercise == .walk, let seconds = step.seconds {
                    out.append(restBlock(i, seconds, .walk, .part))
                    continue
                }
                out += stepBlocks(i)
                if n < main.count - 1, !steps[main[n + 1]].isTransition, step.sets * step.bouts > 1, !step.grouped, let rest = step.setRest ?? step.rest {
                    out.append(restBlock(i, rest, step.setRest != nil ? step.setRestKind : step.restKind, .sets,
                                         heartRate: step.restHeartRate))
                }
            }
        }
        for i in steps.indices where steps[i].part == .coolDown { out += stepBlocks(i) }
        return out
    }

    private func restBlock(_ step: Int, _ seconds: Int, _ kind: RestKind, _ role: GuidedRestRole,
                           heartRate: ClosedRange<Int>? = nil) -> GuidedBlock {
        var block = GuidedBlock(kind: .rest, part: steps[step].part, step: step, seconds: seconds)
        block.restKind = kind
        block.restHeartRate = heartRate
        block.restRole = role
        return block
    }

    private func work(_ i: Int, set: Int, sets: Int, bout: Int, bouts: Int) -> [GuidedBlock] {
        let step = steps[i]
        var block = GuidedBlock(kind: .work, part: step.part, step: i, seconds: step.seconds, set: set, sets: sets, bout: bout, bouts: bouts)
        guard step.sidesPerBout == 2 else { return [block] }
        var second = block
        block.side = 1
        second.side = 2
        return [block, second]
    }

    private func stepBlocks(_ i: Int) -> [GuidedBlock] {
        let step = steps[i]
        if let kind = step.own {
            var block = GuidedBlock(kind: kind == .recovery ? .rest : .work, part: step.part, step: i, seconds: step.seconds)
            if let lap = step.lap {
                block.bout = lap.lap
                block.bouts = lap.of
            }
            block.meters = step.goalMeters
            block.kcal = step.goalKcal
            if kind == .recovery { block.restRole = .bouts }
            return [block]
        }
        if step.grouped { return work(i, set: 1, sets: 1, bout: 1, bouts: 1) }
        var out: [GuidedBlock] = []
        for set in 1...max(1, step.sets) {
            for bout in 1...max(1, step.bouts) {
                out += work(i, set: set, sets: step.sets, bout: bout, bouts: step.bouts)
                if bout < step.bouts, let rest = step.rest, rest > 0 {
                    out.append(restBlock(i, rest, step.restKind, .bouts, heartRate: step.restHeartRate))
                }
            }
            if set < step.sets, let rest = step.setRest ?? step.rest, rest > 0 {
                out.append(restBlock(i, rest, step.setRest != nil ? step.setRestKind : step.restKind, .sets,
                                     heartRate: step.restHeartRate))
            }
        }
        return out
    }

    private func circuitBlocks(_ main: [Int], rounds: Int) -> [GuidedBlock] {
        var out: [GuidedBlock] = []
        for round in 1...rounds {
            for (n, i) in main.enumerated() {
                out += work(i, set: 1, sets: 1, bout: 1, bouts: 1).map { block in
                    var block = block
                    block.round = round
                    block.rounds = rounds
                    return block
                }
                if n < main.count - 1, let rest = exerciseRest, rest > 0 { out.append(restBlock(i, rest, .passive, .circuit)) }
            }
            if round < rounds, let rest = roundRest, let last = main.last { out.append(restBlock(last, rest, .passive, .circuit)) }
        }
        return out
    }

    /// Seconds a tap-to-finish block is expected to take, for the planned length only (app defaults, evidence D):
    /// a strength rep 3 s, or its stated lowering or hold plus 2 s, both sides for a per-side set, plus 10 s to
    /// get into position; a grouped warm-up item (one build-up run, one warm-up set) a minute with its recovery;
    /// a sprint 15 s.
    public func estimatedSeconds(_ block: GuidedBlock) -> Int {
        if let seconds = block.seconds { return seconds }
        let step = steps[block.step]
        if step.own != nil {
            let end: RunEnd = block.meters.map(RunEnd.distance) ?? block.kcal.map(RunEnd.energy) ?? .open
            return RunEstimate.seconds(RunStep(.work, end, paceKmh: step.paceKmh, pacerSeconds: step.pacerSeconds)) ?? 0
        }
        if step.grouped { return 60 * max(1, step.sets * step.bouts) }
        if step.meters != nil { return 15 }
        guard let reps = step.reps else { return step.side == nil ? 40 : 70 }
        let perRep = step.cues.lazy.compactMap { cue -> Int? in
            switch cue {
            case .lowering(let s), .hold(let s): s + 2
            case .tempo(let s): s
            default: nil
            }
        }.first ?? 3
        return 10 + reps.upperBound * perRep * (step.side == nil ? 1 : 2)
    }

    /// Moving on to the next exercise or side without a rest block between (app default, evidence D).
    public static let transitionSeconds = 15

    /// The countdown, every block, and a transition wherever one piece of work follows another.
    public var plannedSeconds: Int {
        let timeline = blocks
        // An own run has exactly the player's steps: no time added between them.
        let transitions = own != nil ? 0 : zip(timeline, timeline.dropFirst()).filter { $0.kind == .work && $1.kind == .work }.count
        return Int(GuidedRun.countdownSeconds) + timeline.reduce(0) { $0 + estimatedSeconds($1) } + transitions * Self.transitionSeconds
    }

    public var plannedMinutes: Int { max(1, Int((Double(plannedSeconds) / 60).rounded())) }

    public var workBlockCount: Int { blocks.filter { $0.kind == .work }.count }

    /// Shortens the continuous main parts (an easy run, a spin) to fit today's limit; never below 5 min.
    mutating func fit(minutes limit: Int) {
        let excess = plannedSeconds - Int(GuidedRun.countdownSeconds) - limit * 60
        let flexible = steps.indices.filter { i in
            steps[i].part == .main && steps[i].sets * steps[i].bouts == 1 && (steps[i].seconds ?? 0) >= 600
        }
        guard excess > 0, !flexible.isEmpty else { return }
        let total = flexible.reduce(0) { $0 + (steps[$1].seconds ?? 0) }
        for i in flexible {
            let seconds = steps[i].seconds ?? 0
            let cut = Double(excess) * Double(seconds) / Double(total)
            steps[i].seconds = max(WorkoutRules.shortestCappedMinutes * 60, Int(((Double(seconds) - cut) / 60).rounded(.down)) * 60)
        }
    }
}

/// Builds the plan the phone sends.
public enum GuidedPlanner {
    /// S7 and C1 go round by round.
    public static let circuits: Set<WorkoutID> = [.homeLegs, .coreCircuit]
    public static let strengthSetRest = 60
    public static let mobilitySetRest = 30
    /// G14 (decided 4 Dec 2026): the body-area routines B1–B4 rest 30 s between sets and bouts, as mobility: light
    /// exercises, not strength training.
    public static let bodyAreaSetRest = 30
    /// Rests shorter than this make a sprint set a timed cycle (R8: start every 20–25 s).
    public static let cycleRestLimit = 30

    public static func plan(_ workout: Workout, progress: WorkoutProgress, permit: WorkoutPermit?, anchors: WorkoutAnchors,
                            id: UUID = UUID(), created: Date = Date()) -> GuidedPlan {
        let variant = permit?.variant ?? (progress.phase == .maintenance && workout.id == .nordic ? .maintenance : .standard)
        let main = WorkoutProgression.mainSet(workout, progress: progress, variant: variant,
                                              shorterDay: permit?.trimsSets(workout) == true)
        // The flying runs keep R6's own warm-up with its build-ups: they are flat out.
        let warmUp = variant == .speedLite ? WorkoutCatalog.warmUpRuns : workout.warmUp
        let convert = { (steps: [WorkoutStep], part: GuidedPart) in
            steps.map { step($0, part: part, activity: workout.activity, anchors: anchors, bodyArea: workout.category == .bodyArea) }
        }
        let showsLevel = variant == .standard && workout.levels.count > 1
        var plan = GuidedPlan(id: id, workout: workout.id, created: created,
                              level: showsLevel ? min(max(0, progress.level), workout.levels.count - 1) + 1 : nil,
                              levels: workout.levels.count, variant: variant, deload: progress.deloadWeek && variant == .standard,
                              steps: convert(warmUp, .warmUp) + convert(main, .main) + convert(workout.coolDown, .coolDown),
                              maxHeartRate: anchors.maxHeartRate)
        if circuits.contains(workout.id), variant == .standard, let last = main.last {
            plan.rounds = main.map { $0.sets?.upperBound ?? 1 }.max()
            plan.exerciseRest = last.rest.map { restSeconds($0.seconds) }
            plan.roundRest = (last.setRest ?? last.rest).map { restSeconds($0.seconds) } ?? strengthSetRest
        }
        if workout.usesVIFT, !variant.isMatchMinus2Primer, anchors.viftKmh != nil, anchors.viftOld {
            plan.oldTestDate = anchors.viftDate
        }
        if let permit, permit.minutesCap != nil || permit.minutesScale < 1 {
            var limit = variant.isMatchMinus2Primer ? permit.minutes(for: workout).upperBound : Int.max
            if let cap = permit.minutesCap { limit = min(limit, cap) }
            if permit.minutesScale < 1 {
                // Set-based workouts already lost a set (L14); the continuous parts of recovery and easy ones take the scale.
                limit = min(limit, permit.trimsSets(workout) ? permit.minutes(for: workout).upperBound
                            : Int((Double(plan.plannedMinutes) * permit.minutesScale).rounded()))
            }
            plan.fit(minutes: limit)
        }
        return plan
    }

    /// The middle of a rest range, rounded to 5 s.
    static func restSeconds(_ range: ClosedRange<Int>) -> Int {
        Int((Double(range.lowerBound + range.upperBound) / 2 / 5).rounded()) * 5
    }

    static func middle(_ range: ClosedRange<Int>) -> Int { (range.lowerBound + range.upperBound) / 2 }

    /// A short-rest sprint (R8) as a timed bout: about 6 m a second, at least 4 s.
    static func sprintSeconds(_ meters: Int) -> Int { max(4, Int((Double(meters) / 6).rounded(.up))) }

    /// "~70 %" becomes 65–75 %.
    static func heartBand(_ percent: ClosedRange<Int>) -> ClosedRange<Int> {
        percent.lowerBound == percent.upperBound ? (percent.lowerBound - 5)...(percent.upperBound + 5) : percent
    }

    static func heartRate(_ anchors: [IntensityAnchor], max: Double?) -> ClosedRange<Int>? {
        guard let max else { return nil }
        for anchor in anchors {
            switch anchor {
            case .heartRate(let percent): return WorkoutFormat.beats(heartBand(percent), max: max)
            case .heartRateBelow(let percent): return 0...Int((max * Double(percent) / 100).rounded())
            default: continue
            }
        }
        return nil
    }

    static func step(_ source: WorkoutStep, part: GuidedPart, activity: WorkoutActivity, anchors: WorkoutAnchors,
                     bodyArea: Bool = false) -> GuidedStep {
        var step = GuidedStep(part: part, exercise: source.exercise)
        step.side = source.side
        step.heartRate = heartRate(source.anchors, max: anchors.maxHeartRate)
        step.restHeartRate = source.rest.flatMap { heartRate($0.anchors, max: anchors.maxHeartRate) }
        var vift: (percent: ClosedRange<Int>, seconds: Int, shuttle: Bool)?
        for anchor in source.anchors {
            switch anchor {
            case .effort(let r): step.effort = r
            case .repsInReserve(let r): step.cues.append(.repsInReserve(r))
            case .percentEffort(let r): step.cues.append(.percentEffort(r))
            case .maxIntent: step.cues.append(.maxIntent)
            case .talkTest: step.cues.append(.talkTest)
            case .lowering(let s): step.cues.append(.lowering(s))
            case .hold(let s): step.cues.append(.hold(s))
            case .cadence(let r): step.cues.append(.cadence(r))
            case .vift(let percent, let seconds, let shuttle): vift = (percent, seconds, shuttle)
            case .heartRate, .heartRateBelow: break
            }
        }
        if let rest = source.rest {
            step.rest = restSeconds(rest.seconds)
            step.restKind = rest.kind
        }
        if let rest = source.setRest {
            step.setRest = restSeconds(rest.seconds)
            step.setRestKind = rest.kind
        }
        step.sets = source.sets?.upperBound ?? 1

        switch source.work {
        case .minutes(let minutes) where vift != nil:
            // 15/15 and 30/30: series of `minutes`, each a run and an equal passive rest.
            let (percent, seconds, shuttle) = vift!
            step.bouts = max(1, middle(minutes) * 60 / (2 * seconds))
            step.seconds = seconds
            step.rest = seconds
            step.restKind = .passive
            if let speed = anchors.viftKmh {
                step.meters = WorkoutFormat.meterRange(percent, viftKmh: speed, seconds: seconds, shuttle: shuttle)
                if !shuttle {
                    let pace = { (p: Int) in (Double(p) / 100 * speed * 10).rounded() / 10 }
                    step.paceKmh = pace(percent.lowerBound)...pace(percent.upperBound)
                }
            } else {
                step.cues.append(.fastNotSprint)
            }
            if shuttle { step.cues.append(.shuttle) }
        case .minutes(let minutes):
            step.seconds = middle(minutes) * 60
            step.bouts = source.reps?.upperBound ?? 1
        case .seconds(let seconds):
            step.seconds = middle(seconds)
            step.bouts = source.reps?.upperBound ?? 1
        case .meters(let meters):
            step.meters = meters
            step.bouts = source.reps?.upperBound ?? 1
            if let rest = step.rest, rest < cycleRestLimit {
                step.seconds = sprintSeconds(meters.upperBound)
            }
        case nil:
            step.reps = source.reps
        }

        // "4 × 4 min" are four bouts of one step, not four sets: the watch counts "Rep 2 of 4".
        if step.seconds != nil, step.bouts == 1, step.sets > 1, source.setRest == nil {
            step.bouts = step.sets
            step.sets = 1
        }
        if part != .main && step.seconds == nil {
            step.grouped = true
        } else if part == .main, step.seconds == nil, step.meters != nil, step.sets == 1, step.bouts > 1,
                  step.rest == nil, step.setRest == nil {
            step.grouped = true
        }
        if part == .main, !step.grouped, step.rest == nil, step.setRest == nil, step.sets * step.bouts > 1 {
            let rest: Int?
            switch activity {
            case _ where bodyArea: rest = bodyAreaSetRest
            case .gym, .core: rest = strengthSetRest
            case .mobility: rest = mobilitySetRest
            case .running, .swimming, .cycling: rest = nil
            }
            if step.bouts > 1 { step.rest = rest } else { step.setRest = rest }
        }
        return step
    }
}

/// The last plans the phone sent, newest first; the watch starts them without the phone.
public enum GuidedPlanInbox {
    public static let capacity = 5

    /// A newer plan of the same workout (or mobility set) replaces the older one (its level and numbers are current).
    public static func adding(_ plan: GuidedPlan, to plans: [GuidedPlan]) -> [GuidedPlan] {
        let others = plans.filter { $0.id != plan.id && ($0.workoutIDs != plan.workoutIDs || $0.mobility?.set != plan.mobility?.set) }
        return Array(([plan] + others).sorted { $0.created > $1.created }.prefix(capacity))
    }

    public static func encode(_ plans: [GuidedPlan]) -> Data? { try? JSONEncoder().encode(plans) }

    public static func decode(_ data: Data?) -> [GuidedPlan] {
        guard let data, let plans = try? JSONDecoder().decode([GuidedPlan].self, from: data) else { return [] }
        return plans
    }
}
