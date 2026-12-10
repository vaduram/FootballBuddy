import Foundation

// Sets × reps × rest × tempo per variant (docs/research/GYM.md §3.1). Where the research gives a range,
// the app takes the value named in GymPrescription.make; the ranges come from ACSM 2009 [G22], Lum & Barbosa
// 2019 [G23] and the library cards S1, S3, S4, S5, C2. Picking a single value inside a range is evidence D.

/// What an exercise does inside its set; it decides the dose and how the load moves.
public enum GymRole: String, Codable, Sendable, CaseIterable {
    /// The first heavy compound lift of a strength set.
    case primary
    /// Other compound lifts.
    case secondary
    /// Isolation lifts.
    case accessory
    /// Reps with the body's weight.
    case bodyweight
    /// Nordic or Copenhagen: the dose of their library card (S4, S5).
    case card
    case jump
    /// Swings, loaded jumps, throws: as fast as possible, never to failure.
    case loadedPower
    /// A short maximal isometric push.
    case maxPush
    case hold
    case carry
}

public enum GymTempo: String, Codable, Sendable, CaseIterable {
    /// Down in about 2 s, up as fast as possible.
    case controlled
    /// Lower in 3 s (Nordic, Copenhagen).
    case slowLowering
    /// As fast as possible.
    case explosive
    /// As high or far as possible, land quietly.
    case jump
    /// Push as hard and as fast as possible against something that does not move.
    case maxPush
    /// Hard but in a good position.
    case hold
    case steady
}

/// How an exercise's load or dose moves from set to set and session to session (GymLoadEngine).
public enum GymProgressionMode: String, Codable, Sendable {
    /// Weight from the estimated maximum (Epley) and the rating (GYM.md §3.5–3.6).
    case estimate
    /// One equipment step up after "easy", down after "hard" (power and carries: never to failure).
    case byFeel
    /// One rep more next time.
    case reps
    /// Five seconds more next time.
    case seconds
    /// The dose stays (jumps, maximal pushes, the library cards).
    case fixed
}

public struct GymPrescription: Codable, Sendable, Hashable {
    public var role: GymRole
    public var sets: Int
    /// Reps per set; per side when `perSide`.
    public var reps: Int?
    /// The range double progression moves in (GYM.md §3.6).
    public var repsLow: Int?
    public var repsHigh: Int?
    public var seconds: Int? = nil
    public var meters: Int? = nil
    /// Target reps in reserve; `rirLow`–`rirHigh` is what the screen shows.
    public var rir: Double?
    public var rirLow: Int?
    public var rirHigh: Int?
    public var restSeconds: Int
    public var tempo: GymTempo
    public var perSide: Bool

    public var mode: GymProgressionMode {
        switch role {
        case .primary, .secondary, .accessory: .estimate
        case .loadedPower, .carry: .byFeel
        case .bodyweight: .reps
        case .hold: .seconds
        case .card, .jump, .maxPush: .fixed
        }
    }

    public var usesLoad: Bool { mode == .estimate || mode == .byFeel }

    public var repRange: ClosedRange<Int>? {
        guard let repsLow, let repsHigh else { return nil }
        return repsLow...repsHigh
    }
}

extension GymPrescription {
    /// GYM.md §3.1, first two rows: main lifts 3–5 × 3–6 at RIR 1–3, 2–3 min; S1 uses 4 × 4 at RIR 1–2, 3 min.
    static let primary = GymPrescription(role: .primary, sets: 4, reps: 4, repsLow: 4, repsHigh: 6, rir: 1.5, rirLow: 1, rirHigh: 2,
                                         restSeconds: 180, tempo: .controlled, perSide: false)
    /// Supplementary compound lifts: 2–3 × 6–12, RIR 1–3, range 6–10 (§3.6).
    static let secondary = GymPrescription(role: .secondary, sets: 3, reps: 6, repsLow: 6, repsHigh: 10, rir: 2, rirLow: 1, rirHigh: 3,
                                           restSeconds: 120, tempo: .controlled, perSide: false)
    /// Isolation: 2–3 × 6–12 at RIR 1–3 with 60–90 s rest.
    static let accessory = GymPrescription(role: .accessory, sets: 3, reps: 8, repsLow: 6, repsHigh: 10, rir: 2, rirLow: 1, rirHigh: 3,
                                           restSeconds: 75, tempo: .controlled, perSide: false)
    /// Volume (hidden variant): 2–4 × 6–12 at RIR 1–3, 1–2 min; range 8–12 (§3.6).
    static let volume = GymPrescription(role: .secondary, sets: 3, reps: 10, repsLow: 8, repsHigh: 12, rir: 2, rirLow: 1, rirHigh: 3,
                                        restSeconds: 90, tempo: .controlled, perSide: false)
    /// Bodyweight reps (D): the beginner row of §3.1 (8–12 reps) with room below for push-ups and pull-ups.
    static let bodyweight = GymPrescription(role: .bodyweight, sets: 3, reps: 8, repsLow: 6, repsHigh: 12, rir: 2, rirLow: 1, rirHigh: 3,
                                            restSeconds: 90, tempo: .controlled, perSide: false)
    /// Jumps: 3–5 × 3–6, 1–2 min rest (S3 uses 4 per side for single-leg jumps).
    static let jump = GymPrescription(role: .jump, sets: 3, reps: 5, repsLow: nil, repsHigh: nil, rir: nil, rirLow: nil, rirHigh: nil,
                                      restSeconds: 90, tempo: .jump, perSide: false)
    /// Loaded power in a power set: 3–5 × 3–6, 2–3 min.
    static let loadedPower = GymPrescription(role: .loadedPower, sets: 3, reps: 5, repsLow: nil, repsHigh: nil, rir: nil, rirLow: nil,
                                             rirHigh: nil, restSeconds: 150, tempo: .explosive, perSide: false)
    /// Short maximal isometric: 3–5 × 3–5 s (30–90 s a muscle group), 60–120 s rest.
    static let maxPush = GymPrescription(role: .maxPush, sets: 4, reps: nil, repsLow: nil, repsHigh: nil, seconds: 5, rir: nil,
                                         rirLow: nil, rirHigh: nil, restSeconds: 90, tempo: .maxPush, perSide: false)
    /// Isometric hold: 2–4 × 15–45 s, 60–90 s rest.
    static let hold = GymPrescription(role: .hold, sets: 3, reps: nil, repsLow: nil, repsHigh: nil, seconds: 30, rir: nil,
                                      rirLow: nil, rirHigh: nil, restSeconds: 75, tempo: .hold, perSide: false)
    /// Carries: C2's 3 × 20 m per side.
    static let carry = GymPrescription(role: .carry, sets: 3, reps: nil, repsLow: nil, repsHigh: nil, meters: 20, rir: nil,
                                       rirLow: nil, rirHigh: nil, restSeconds: 75, tempo: .steady, perSide: true)

    /// The longest hold the seconds progression goes to (§3.1, 15–45 s) and the shortest it comes back to.
    public static let holdRange = 15...45
    /// Jump contacts in one session (S3, Ramirez-Campillo 2022 [G9]).
    public static let maxJumpContacts = 80

    /// The dose of one exercise in a set of `variant`; `primary` for the set's first heavy compound lift.
    /// Nordic and Copenhagen take their library card's dose at the player's level (`progress`).
    public static func make(_ info: GymExerciseInfo, variant: GymVariant, isPrimary: Bool, place: GymPlace,
                            progress: [WorkoutID: WorkoutProgress] = [:]) -> GymPrescription {
        var dose: GymPrescription
        if let card = cardDose(info.exercise, progress: progress) {
            dose = card
        } else {
            switch (info.effectiveLoad(at: place), variant) {
            case (.maxPush, _): dose = maxPush
            case (.hold, _): dose = hold
            case (.distance, _): dose = carry
            case (.external, .power): dose = loadedPower
            case (.bodyweight, .power): dose = jump
            case (.bodyweight, _): dose = bodyweight
            case (.external, .hypertrophy): dose = volume
            case (.external, _): dose = info.mechanics == .isolation ? accessory : isPrimary ? primary : secondary
            }
        }
        if dose.role == .jump && info.pattern != .jump { dose.tempo = .explosive }
        if dose.role == .jump && info.unilateral { dose.reps = 4 }
        if info.unilateral { dose.perSide = true }
        return dose
    }

    /// The Copenhagen exercise of the adduction slot at the player's level: side-lying on level 1, the short lever above
    /// (the gym catalogue has no long lever; levels 4 and 5 take the short lever's highest dose).
    static func copenhagenExercise(_ chosen: Exercise, progress: [WorkoutID: WorkoutProgress]) -> Exercise {
        let current = progress[.copenhagen] ?? .fresh
        let workout = WorkoutCatalog.workout(.copenhagen)
        let first = WorkoutProgression.mainSet(workout, progress: current).first?.exercise
        return first == .sideLyingAdduction ? .sideLyingAdduction : chosen
    }

    /// S4 and S5 at the player's level: Nordic sets × reps (maintenance 2 × 5), Copenhagen per side.
    static func cardDose(_ exercise: Exercise, progress: [WorkoutID: WorkoutProgress]) -> GymPrescription? {
        guard let id = GymCatalog.programme(of: exercise), exercise != .copenhagenHold else { return nil }
        let workout = WorkoutCatalog.workout(id)
        let current = progress[id] ?? .fresh
        let steps = current.phase == .maintenance && id == .nordic ? WorkoutCatalog.nordicMaintenance
            : WorkoutProgression.mainSet(workout, progress: current)
        // Not at the player's level (a swapped-in exercise): the nearest level below that has it, else the lowest above.
        let top = min(max(0, current.level), workout.levels.count - 1)
        let step = steps.first { $0.exercise == exercise }
            ?? workout.levels[...top].reversed().lazy.compactMap { $0.first { $0.exercise == exercise } }.first
            ?? workout.levels.lazy.compactMap { $0.first { $0.exercise == exercise } }.first
        guard let step else { return nil }
        return GymPrescription(role: .card, sets: step.sets?.lowerBound ?? 2, reps: step.reps?.lowerBound, repsLow: nil, repsHigh: nil,
                               rir: nil, rirLow: nil, rirHigh: nil, restSeconds: 75, tempo: .slowLowering, perSide: step.side != nil)
    }
}
