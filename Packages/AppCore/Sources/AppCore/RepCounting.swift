import Foundation

/// Whether the wrist sees the movement well enough to count it (GYM.md §2.5, column "Hodinky").
public enum RepCountability: String, Sendable, Hashable {
    /// "Yes": the hand moves with the weight or the body on every rep.
    case countable
    /// "Maybe": a weak or ambiguous wrist movement; stays off until recordings show ±1 in ≥ 90 % of sets.
    case notYet
}

/// Which exercises of today's library the watch counts, and how. The gym catalogue replaces this table with its
/// own `countProfile` per exercise (raw values of `RepProfileID`); the rule stays: count only exercises rated
/// countable whose movement class passed the benchmark, and only with the "estimate" label.
public enum RepCountingCatalog {
    public struct Entry: Sendable, Hashable {
        public var profile: RepProfileID
        public var countability: RepCountability
    }

    /// Movement classes that count ±1 in ≥ 90 % of the synthetic benchmark sets (RepCounterBenchmarkTests checks
    /// it). Synthetic sets are a floor, not a validation: real recordings decide (GYM.md §4.7). Hops (fast and
    /// small, near 90 %) and pushes along the main axis (about half) are not there yet.
    public static let validated: Set<RepProfileID> = [.lowerBodyDown, .lowerBodyUp, .armsUp, .jump]

    public static func entry(_ exercise: Exercise) -> Entry? {
        switch exercise {
        case .splitSquat, .splitSquatRearFoot: Entry(profile: .lowerBodyDown, countability: .countable)
        case .stepUp: Entry(profile: .lowerBodyUp, countability: .countable)
        case .overheadPress: Entry(profile: .armsUp, countability: .countable)
        // The library's row is a dumbbell, cable or inverted row: only the dumbbell row moves the wrist up and down.
        case .row: Entry(profile: .armsUp, countability: .notYet)
        case .countermovementJump, .squatJump, .broadJump, .lateralBound, .singleLegHop: Entry(profile: .jump, countability: .countable)
        case .pogoHops: Entry(profile: .hops, countability: .countable)
        case .pallofPress, .rollout: Entry(profile: .push, countability: .countable)
        // A barbell squat moves the wrist with the bar, but the library's step also allows a trap-bar deadlift,
        // which starts at the bottom; the barbell lifts are "maybe" in GYM.md (Oberhofer 2021: RMSE 2.5 reps).
        case .squat, .singleLegDeadlift: Entry(profile: .lowerBodyDown, countability: .notYet)
        // Bench press or push-ups: in a push-up the hand stays on the floor.
        case .benchPress: Entry(profile: .armsDown, countability: .notYet)
        case .standingCalfRaise, .singleLegCalfRaise, .calfRaise: Entry(profile: .calfRaise, countability: .notYet)
        // Chin-ups and Nordics keep the hands still; a rotational throw is a throw and a catch.
        default: nil
        }
    }

    /// The profile to count with, when this exercise is counted at all.
    public static func profile(for exercise: Exercise) -> RepProfile? {
        guard let entry = entry(exercise), entry.countability == .countable, validated.contains(entry.profile) else { return nil }
        return .profile(entry.profile)
    }

    /// A strength set of a counted exercise that waits for Done; not warm-ups, timed holds or runs.
    public static func counts(_ step: GuidedStep, in plan: GuidedPlan) -> Bool {
        guard plan.activity == .gym || plan.activity == .core, step.part == .main, step.reps != nil, step.seconds == nil,
              step.meters == nil, !step.grouped else { return false }
        return profile(for: step.exercise) != nil
    }

    /// The reps the set asks for, both sides of a one-sided set together (the watch counts the whole block).
    public static func target(_ step: GuidedStep) -> Int? {
        step.reps.map { $0.upperBound * (step.side == nil ? 1 : 2) }
    }
}

/// Turns counting off for an exercise the counter keeps getting wrong for this player: a correction of 2 or more
/// in 3 of the last 5 counted sets (GYM.md §4.5, D). Keyed by the profile version, so a retuned counter gets a
/// fresh start.
public struct RepCountTrust: Codable, Sendable, Equatable {
    public static let window = 5
    public static let missBy = 2
    public static let strikes = 3
    public static let storageKey = "repCountTrust"

    /// Absolute corrections of the last counted sets, oldest first.
    public private(set) var corrections: [String: [Int]] = [:]

    public init() {}

    static func key(_ exercise: Exercise, _ profile: RepProfile) -> String { "\(exercise.rawValue)@\(profile.id.rawValue).\(profile.version)" }

    public func allows(_ exercise: Exercise, profile: RepProfile) -> Bool {
        let recent = corrections[Self.key(exercise, profile)] ?? []
        return recent.filter { $0 >= Self.missBy }.count < Self.strikes
    }

    public mutating func record(_ exercise: Exercise, profile: RepProfile, counted: Int, confirmed: Int) {
        let key = Self.key(exercise, profile)
        corrections[key] = Array(((corrections[key] ?? []) + [abs(confirmed - counted)]).suffix(Self.window))
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(self) }

    public static func decode(_ data: Data?) -> RepCountTrust {
        data.flatMap { try? JSONDecoder().decode(RepCountTrust.self, from: $0) } ?? RepCountTrust()
    }
}
