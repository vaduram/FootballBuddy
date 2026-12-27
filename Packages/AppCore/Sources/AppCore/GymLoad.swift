import Foundation

// Suggested weights and their autoregulation (docs/research/GYM.md §3.2–3.6). After each set the player says
// easy / right / hard; the rating stands for reps in reserve, Epley turns weight × (reps + RIR) into an
// estimated maximum (e1RM), and the next set and the next session are worked back from it. A weight the player
// types in wins over the suggestion and is what the next numbers build on. Mapping, caps, start weights and
// equipment steps are app defaults (evidence D) inside the ACSM 2009 progression rules [G22].

/// The three buttons after a set (GYM.md §3.2).
public enum SetRating: String, Codable, Sendable, CaseIterable, Identifiable {
    case easy, right, hard

    public var id: String { rawValue }

    public func title(in language: AppLanguage = .current) -> String { L10n.gym(language).rating(self) }
}

/// The weight steps of a piece of equipment (GYM.md §3.6, defaults the player's gym may differ from).
public struct GymLoadSteps: Sendable, Hashable {
    /// The usual change between two weights of the tool; suggestions move by it, counted from the player's last weight.
    public var increment: Double
    /// The step up between sessions once the top of the rep range is reached.
    public var step: Double
    /// The lightest the tool goes (the empty bar).
    public var minimum: Double
}

/// One set as logged; also what the engine reads.
public struct GymSetLog: Codable, Sendable, Hashable {
    public var load: Double?
    public var reps: Int?
    public var seconds: Int?
    public var rating: SetRating?
    /// What the app suggested; a different `load` is the player's own choice, which wins from then on.
    public var suggested: Double?
    /// The reps the set aimed at.
    public var target: Int?
    /// When it was logged; a session is dated at its last set. `nil` in diaries from before it was kept.
    public var time: Date?

    public init(load: Double? = nil, reps: Int? = nil, seconds: Int? = nil, rating: SetRating? = nil, suggested: Double? = nil,
                target: Int? = nil, time: Date? = nil) {
        self.load = load
        self.reps = reps
        self.seconds = seconds
        self.rating = rating
        self.suggested = suggested
        self.target = target
        self.time = time
    }

    /// The player changed the suggested weight.
    public var isManual: Bool {
        guard let load, let suggested else { return false }
        return abs(load - suggested) > 0.01
    }

    /// Reps were the measure and not one was done: a missed set, whatever the button said.
    public var isMissed: Bool { reps == 0 && (target ?? 1) > 0 }

    /// No rating: the full count is "right", fewer reps is "hard" (GYM.md §3.2). A missed set is always "hard".
    public var effectiveRating: SetRating {
        if isMissed { return .hard }
        if let rating { return rating }
        guard let reps, let target else { return .right }
        return reps >= target ? .right : .hard
    }
}

/// Why the next weight is what it is; the screen turns it into one line.
public enum GymLoadReason: Codable, Sendable, Hashable {
    /// First time: a light start, rated set by set (GYM.md §3.4).
    case calibration
    /// From the last set's rating.
    case afterSet(SetRating)
    /// From last session's estimated maximum.
    case fromEstimate
    /// Every set at the top of the range and none hard: one step up.
    case topOfRange
    /// Hard twice in a row or below the range: 5 % lighter.
    case eased
    /// 14 days or more without it: 10 % lighter.
    case restart
    /// Reps, seconds or a fixed dose: no weight to suggest.
    case noLoad
}

/// The next set or the first set of the next session.
public struct GymSuggestion: Codable, Sendable, Hashable {
    public var load: Double?
    public var reps: Int?
    public var seconds: Int?
    public var reason: GymLoadReason
    /// The change from the reference weight (the last set, or last session's working weight), for "+2.5 kg".
    public var change: Double?
    /// Last session's estimated maximum, for "built on last time".
    public var estimate: Double?
}

public enum GymLoadEngine {
    /// Reps in reserve per button (GYM.md §3.2): easy 4, right 2, hard 0.5, and 0 when reps were missed.
    public static let easyRIR = 4.0
    public static let rightRIR = 2.0
    public static let hardRIR = 0.5
    /// Only sets with reps + RIR up to 12 go into the estimate between sessions (§3.3, Reynolds 2006 [G32]).
    public static let estimateRepCap = 12.0
    /// Within a session the next set moves at most +20 % or −15 % (§3.5), except during the first session.
    public static let setRaiseCap = 0.20
    public static let setDropCap = 0.15
    /// "Hard" during the first session: 10 % lighter (§3.4).
    public static let calibrationHardDrop = 0.10
    /// Between sessions: at most +10 % for compound lifts, +5 % for isolation (§3.6).
    public static let compoundSessionCap = 0.10
    public static let isolationSessionCap = 0.05
    /// Hard twice in a row or below the range: 5 % lighter; never more than 10 % below last time (§3.6).
    public static let easedDrop = 0.05
    public static let sessionFloor = 0.10
    /// After 14 days without the exercise the estimate drops 10 % (§3.5; `WorkoutProgression.restartGapDays`).
    public static let restartFactor = 0.9
    /// A typed weight this far above the best so far gets one line about safety pins (§3.5).
    public static let bigJumpShare = 0.30
    /// Barbell leg lifts step 5 kg for their first four weeks, then 2.5 kg (§3.6).
    public static let coarseStepDays = 28
    /// The first-session target (GYM.md §3.8: RIR 3 while learning the lift).
    public static let calibrationRIR = 3.0

    public static func repsInReserve(_ set: GymSetLog) -> Double {
        switch set.effectiveRating {
        case .easy: easyRIR
        case .right: rightRIR
        case .hard: (set.reps ?? 0) < (set.target ?? 0) ? 0 : hardRIR
        }
    }

    /// Epley with the reps the player could have done: w × (1 + (r + RIR) / 30).
    public static func estimatedMax(load: Double, reps: Int, rir: Double) -> Double {
        load * (1 + (Double(reps) + rir) / 30)
    }

    public static func estimatedMax(_ set: GymSetLog) -> Double? {
        guard let load = set.load, let reps = set.reps, reps > 0 else { return nil }
        return estimatedMax(load: load, reps: reps, rir: repsInReserve(set))
    }

    /// The weight for `reps` with `rir` left: e1RM / (1 + (r + RIR) / 30).
    public static func load(estimatedMax: Double, reps: Int, rir: Double) -> Double {
        estimatedMax / (1 + (Double(reps) + rir) / 30)
    }

    /// The weights the player can type, to a tenth of a kilogram.
    public static let typedRange = 0.1...500.0
    /// One click of the watch crown.
    public static let crownStep = 0.5

    /// The steps are counted from `anchor`, the player's own weight: after 12.5 kg come 10.5 and 14.5, not 12 and 14.
    public static func roundDown(_ value: Double, to increment: Double, from anchor: Double) -> Double {
        moved(anchor, by: ((value - anchor) / increment + 1e-6).rounded(.down) * increment)
    }

    public static func roundUp(_ value: Double, to increment: Double, from anchor: Double) -> Double {
        moved(anchor, by: ((value - anchor) / increment - 1e-6).rounded(.up) * increment)
    }

    private static func moved(_ anchor: Double, by change: Double) -> Double {
        change == 0 ? anchor : ((anchor + change) * 10).rounded() / 10
    }

    /// One step lighter or heavier. A weight typed below the tool's usual minimum (a lighter bar) stays the lightest.
    public static func lighter(_ load: Double, _ steps: GymLoadSteps) -> Double {
        max(min(steps.minimum, load), moved(load, by: -steps.increment))
    }

    public static func heavier(_ load: Double, _ steps: GymLoadSteps) -> Double {
        moved(load, by: steps.increment)
    }

    /// GYM.md §3.6 table. `daysSinceFirst` is how long the player has done this exercise.
    public static func steps(_ info: GymExerciseInfo, daysSinceFirst: Int = 0) -> GymLoadSteps {
        switch info.tool {
        case .barbell, .trapBar:
            let legs = info.primaryPart == .legs
            return GymLoadSteps(increment: 2.5, step: legs && daysSinceFirst < coarseStepDays ? 5 : 2.5, minimum: 20)
        case .dumbbell: return GymLoadSteps(increment: 2, step: 2, minimum: 2)
        case .kettlebell: return GymLoadSteps(increment: 4, step: 4, minimum: 8)
        case .machine, .cable: return GymLoadSteps(increment: 2.5, step: 2.5, minimum: 2.5)
        case .medicineBall: return GymLoadSteps(increment: 1, step: 1, minimum: 1)
        case .band, .bodyweight: return GymLoadSteps(increment: 1, step: 1, minimum: 0)
        }
    }

    /// The light first-session start (GYM.md §3.4): empty bar, dumbbells 6 kg for legs and 4 kg for the upper body
    /// (the bottom of 6–10 and 4–8 kg), kettlebell 12 kg, the lowest machine plate plus one. Medicine ball 3 kg is D.
    public static func startLoad(_ info: GymExerciseInfo) -> Double? {
        switch info.tool {
        case .barbell, .trapBar: 20
        case .dumbbell: info.primaryPart == .legs || info.primaryPart == .core ? 6 : 4
        case .kettlebell: 12
        case .machine, .cable: 5
        case .medicineBall: 3
        case .band, .bodyweight: nil
        }
    }

    // MARK: Within the session (§3.5)

    /// The next set after `last`. `calibration` is the exercise's first session: no +20 % cap, "hard" takes 10 % off.
    public static func nextSet(after last: GymSetLog, prescription: GymPrescription, info: GymExerciseInfo,
                               calibration: Bool) -> GymSuggestion {
        let steps = Self.steps(info)
        switch prescription.mode {
        case .estimate:
            if let load = last.load, last.isMissed {
                // No rep says nothing about the maximum: the largest drop a set allows, at least one step.
                let next = max(min(steps.minimum, load),
                               min(load - steps.increment, roundDown(load * (1 - setDropCap), to: steps.increment, from: load)))
                return GymSuggestion(load: next, reps: prescription.reps, reason: .afterSet(.hard), change: next - load)
            }
            guard let load = last.load, let estimate = estimatedMax(last), let reps = prescription.reps else {
                return GymSuggestion(load: last.load, reps: prescription.reps, reason: .noLoad)
            }
            let rir = calibration ? calibrationRIR : prescription.rir ?? rightRIR
            var next = roundDown(Self.load(estimatedMax: estimate, reps: reps, rir: rir), to: steps.increment, from: load)
            let rating = last.effectiveRating
            if !calibration {
                next = min(next, roundDown(load * (1 + setRaiseCap), to: steps.increment, from: load))
                next = max(next, roundUp(load * (1 - setDropCap), to: steps.increment, from: load))
            } else if rating == .hard {
                next = min(next, roundDown(load * (1 - calibrationHardDrop), to: steps.increment, from: load))
            }
            if rating == .easy && next <= load { next = heavier(load, steps) }
            if rating == .right && next < load && (last.reps ?? 0) >= reps { next = load }
            next = max(next, min(steps.minimum, load))
            return GymSuggestion(load: next, reps: reps, reason: .afterSet(rating), change: next - load)
        case .byFeel:
            guard let load = last.load else { return GymSuggestion(load: nil, reps: prescription.reps, reason: .noLoad) }
            let rating = last.effectiveRating
            let next = rating == .easy ? heavier(load, steps) : rating == .hard ? lighter(load, steps) : load
            return GymSuggestion(load: next, reps: prescription.reps, seconds: nil, reason: .afterSet(rating), change: next - load)
        case .seconds:
            return GymSuggestion(seconds: last.target ?? prescription.seconds, reason: .noLoad)
        case .reps, .fixed:
            return GymSuggestion(load: last.load, reps: prescription.reps == nil ? nil : last.target ?? prescription.reps,
                                 seconds: prescription.seconds, reason: .noLoad)
        }
    }

    // MARK: Between sessions (§3.5–3.6)

    /// One earlier session of this exercise.
    public struct Past: Sendable, Hashable {
        public var date: Date
        public var sets: [GymSetLog]

        public init(date: Date, sets: [GymSetLog]) {
            self.date = date
            self.sets = sets
        }

        /// From the last typed weight on, if any: the player's choice wins over what came before (§3.5).
        var deciding: [GymSetLog] {
            guard let manual = sets.lastIndex(where: \.isManual) else { return sets }
            return Array(sets[manual...])
        }

        /// The heaviest weight of the deciding sets.
        public var workingLoad: Double? { deciding.compactMap(\.load).max() }

        /// The set the estimate comes from: the best of the deciding sets with reps + RIR ≤ 12 (later sets are
        /// tired, so the best one counts). A missed set has no estimate.
        public var estimateSet: GymSetLog? {
            deciding.compactMap { set -> (GymSetLog, Double)? in
                guard let reps = set.reps, Double(reps) + GymLoadEngine.repsInReserve(set) <= GymLoadEngine.estimateRepCap,
                      let estimate = GymLoadEngine.estimatedMax(set) else { return nil }
                return (set, estimate)
            }.max { $0.1 < $1.1 }?.0
        }

        public var estimatedMax: Double? { estimateSet.flatMap(GymLoadEngine.estimatedMax) }

        /// More than half of the sets were hard.
        var feltHard: Bool { sets.filter { $0.effectiveRating == .hard }.count * 2 > sets.count }
    }

    /// The exercise's first session with a weight (GYM.md §3.4): no earlier session of it carried one. A weighted
    /// exercise done with the body's weight at another place is still to calibrate.
    public static func isCalibration(_ prescription: GymPrescription, history: [Past]) -> Bool {
        prescription.usesLoad ? !history.contains { $0.workingLoad != nil } : history.isEmpty
    }

    /// The first set of the next session: from the last session's estimate, capped against its working weight,
    /// one step up at the top of the range, eased after two hard sessions, 10 % lighter after two weeks off.
    public static func nextSession(_ info: GymExerciseInfo, prescription: GymPrescription, history: [Past], today: Date,
                                   calendar: Calendar = .current) -> GymSuggestion {
        let sorted = history.filter { !$0.sets.isEmpty }.sorted { $0.date < $1.date }
        switch prescription.mode {
        case .estimate, .byFeel:
            // Only sessions with a weight count: split squats with the body's weight at home say nothing about the dumbbells.
            let weighted = sorted.filter { $0.workingLoad != nil }
            guard let last = weighted.last, let working = last.workingLoad else {
                return GymSuggestion(load: startLoad(info), reps: prescription.reps, reason: .calibration)
            }
            let first = weighted.first?.date ?? last.date
            let steps = Self.steps(info, daysSinceFirst: days(first, today, calendar))
            let restart = days(last.date, today, calendar) >= WorkoutProgression.restartGapDays
            if prescription.mode == .byFeel {
                // Last session's last weight, one step up after "easy" and down after "hard" (GYM_IMPLEMENTED.md §6).
                let final = last.deciding.last(where: { $0.load != nil })
                let load = final?.load ?? working
                let rating = final?.effectiveRating ?? .right
                if restart {
                    let base = max(min(steps.minimum, load), roundDown(load * restartFactor, to: steps.increment, from: load))
                    return GymSuggestion(load: base, reps: prescription.reps, reason: .restart, change: base - load)
                }
                let next = rating == .easy ? heavier(load, steps) : rating == .hard ? lighter(load, steps) : load
                return GymSuggestion(load: next, reps: prescription.reps, reason: .afterSet(rating), change: next - load)
            }
            guard let reps = prescription.reps else {
                return GymSuggestion(load: working, reps: nil, reason: .fromEstimate, change: 0)
            }
            // Without a set of reps + RIR <= 12 there is no estimate: last time's weight is the start.
            let estimate = last.estimatedMax.map { restart ? $0 * restartFactor : $0 }
            var next = estimate.map {
                roundDown(Self.load(estimatedMax: $0, reps: reps, rir: prescription.rir ?? rightRIR), to: steps.increment, from: working)
            }
                ?? (restart ? roundDown(working * restartFactor, to: steps.increment, from: working) : working)
            var reason = GymLoadReason.fromEstimate
            let range = prescription.repRange ?? reps...reps
            let topOfRange = last.deciding.allSatisfy { ($0.reps ?? 0) >= range.upperBound && $0.effectiveRating != .hard }
            if topOfRange && !restart && working + steps.step > next {
                next = working + steps.step
                reason = .topOfRange
            }
            let cap = info.mechanics == .compound ? compoundSessionCap : isolationSessionCap
            next = min(next, max(working + steps.increment, roundDown(working * (1 + cap), to: steps.increment, from: working)))
            let hardTwice = weighted.suffix(2).count == 2 && weighted.suffix(2).allSatisfy(\.feltHard)
            let below = (last.deciding.compactMap(\.reps).max() ?? 0) < range.lowerBound
            if (hardTwice || below) && !restart {
                next = min(next, roundDown(working * (1 - easedDrop), to: steps.increment, from: working))
                reason = .eased
            }
            if restart {
                reason = .restart
            } else {
                next = max(next, roundUp(working * (1 - sessionFloor), to: steps.increment, from: working))
            }
            next = max(next, min(steps.minimum, working))
            return GymSuggestion(load: next, reps: reps, reason: reason, change: next - working, estimate: estimate)
        case .reps:
            let target = prescription.reps ?? 8
            guard let last = sorted.last else { return GymSuggestion(reps: target, reason: .noLoad) }
            let lastTarget = last.sets.first?.target ?? target
            let range = prescription.repRange ?? lastTarget...lastTarget
            let hit = last.sets.allSatisfy { ($0.reps ?? 0) >= lastTarget && $0.effectiveRating != .hard }
            let next = hit ? min(range.upperBound, lastTarget + 1) : last.feltHard ? max(range.lowerBound, lastTarget - 1) : lastTarget
            return GymSuggestion(reps: next, reason: .noLoad)
        case .seconds:
            let target = prescription.seconds ?? 30
            guard let last = sorted.last else { return GymSuggestion(seconds: target, reason: .noLoad) }
            let lastTarget = last.sets.first?.target ?? target
            let hit = last.sets.allSatisfy { ($0.seconds ?? 0) >= lastTarget && $0.effectiveRating != .hard }
            let limits = GymPrescription.holdRange
            let next = hit ? min(limits.upperBound, lastTarget + 5) : last.feltHard ? max(limits.lowerBound, lastTarget - 5) : lastTarget
            return GymSuggestion(seconds: next, reason: .noLoad)
        case .fixed:
            return GymSuggestion(reps: prescription.reps, seconds: prescription.seconds, reason: .noLoad)
        }
    }

    /// "Big jump. If it's a squat or a deadlift, are the safety pins set?" when a typed weight is more than 30 %
    /// above the best weight so far. Nothing is forbidden.
    public static func isBigJump(_ load: Double, best: Double?) -> Bool {
        guard let best, best > 0 else { return false }
        return load > best * (1 + bigJumpShare)
    }

    /// The estimate shown to the player: a range, since a RIR guess is off by about one rep (Halperin 2022 [G27]).
    public static func estimateRange(_ set: GymSetLog) -> ClosedRange<Double>? {
        guard let load = set.load, let reps = set.reps, reps > 0 else { return nil }
        let rir = repsInReserve(set)
        return estimatedMax(load: load, reps: reps, rir: max(0, rir - 1))...estimatedMax(load: load, reps: reps, rir: rir + 1)
    }

    static func days(_ a: Date, _ b: Date, _ calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
    }
}
