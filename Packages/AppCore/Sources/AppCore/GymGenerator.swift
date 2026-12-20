import Foundation

// The set generator and the swap list (docs/research/GYM.md §2.4 and §2.6). A set is a list of slots per body
// part and variant; each slot takes the first fitting exercise. Compound lifts come first, big muscles before
// small, heavier before lighter (ACSM 2009 [G22]); the slot lists themselves are the research's design (D). In a strength
// block the leg strength set gets a jump in front of them (`jumpFirst`).
// Pain never filters or orders anything here: a sore area blocks the whole set in GymRules (GYM.md §6.3).

public struct GymSetRequest: Codable, Sendable, Hashable {
    public var part: GymPart
    public var variant: GymVariant
    public var mechanics: GymMechanicsChoice
    public var place: GymPlace

    public init(part: GymPart, variant: GymVariant = .strength, mechanics: GymMechanicsChoice = .mix, place: GymPlace = .gym) {
        self.part = part
        self.variant = variant
        self.mechanics = mechanics
        self.place = place
    }

    /// Core exercises are all compound: the choice changes nothing there.
    public var usesMechanics: Bool { part != .core }
}

public struct GymPlannedExercise: Codable, Sendable, Hashable, Identifiable {
    public var exercise: Exercise
    /// The slot it fills; a swap keeps the slot.
    public var slot: Int
    /// The slot's variant: the Nordic in a power set is still done as strength.
    public var variant: GymVariant
    public var prescription: GymPrescription

    public init(exercise: Exercise, slot: Int, variant: GymVariant, prescription: GymPrescription) {
        self.exercise = exercise
        self.slot = slot
        self.variant = variant
        self.prescription = prescription
    }

    public var id: Exercise { exercise }
    public var info: GymExerciseInfo? { GymCatalog.info(exercise) }
}

public struct GymSetPlan: Codable, Sendable, Hashable {
    public var request: GymSetRequest
    public var exercises: [GymPlannedExercise]

    public init(request: GymSetRequest, exercises: [GymPlannedExercise]) {
        self.request = request
        self.exercises = exercises
    }

    public var isEmpty: Bool { exercises.isEmpty }

    /// The same plan with only these exercises, in their order.
    public func keeping(_ kept: Set<Exercise>) -> GymSetPlan {
        GymSetPlan(request: request, exercises: exercises.filter { kept.contains($0.exercise) })
    }
}

/// The swap screen's two groups (GYM.md §2.4): same movement first, then the same body part.
public struct GymSwapOptions: Sendable, Hashable {
    public var samePattern: [Exercise]
    public var samePart: [Exercise]
    /// Marked "don't suggest again": at the very bottom, greyed.
    public var disliked: [Exercise]
}

struct GymSlot: Sendable {
    var patterns: [MovementPattern]
    var variant: GymVariant
    var preferred: [Exercise]
    var primary = false
    /// Only this mechanics (chest fly is the isolation push).
    var mechanics: GymMechanics?
    /// Only exercises whose primary part is this one; `nil` takes any part (full body).
    var part: GymPart?

    init(_ patterns: [MovementPattern], _ variant: GymVariant, _ preferred: [Exercise], primary: Bool = false,
         mechanics: GymMechanics? = nil, part: GymPart? = nil) {
        self.patterns = patterns
        self.variant = variant
        self.preferred = preferred
        self.primary = primary
        self.mechanics = mechanics
        self.part = part
    }
}

public enum GymGenerator {
    /// The variants a part offers at a place: the ones the catalogue can fill with at least one exercise.
    public static func variants(for part: GymPart, place: GymPlace = .gym) -> [GymVariant] {
        GymVariant.offered.filter { !generate(GymSetRequest(part: part, variant: $0, mechanics: .mix, place: place)).isEmpty }
    }

    /// The set for a request. `recent` (exercise → last done) keeps the player's usual exercises in their slots,
    /// so the load engine can build on them; `progress` gives the Nordic and Copenhagen card doses.
    public static func generate(_ request: GymSetRequest, disliked: Set<Exercise> = [], recent: [Exercise: Date] = [:],
                                progress: [WorkoutID: WorkoutProgress] = [:], jumpFirst: Bool = false) -> GymSetPlan {
        var chosen: [GymPlannedExercise] = []
        var usedPrimary = false
        for (index, slot) in slots(request).enumerated() {
            let taken = Set(chosen.map(\.exercise))
            guard var exercise = candidates(slot, request: request, excluding: taken, disliked: disliked, recent: recent).first
            else { continue }
            if slot.preferred.contains(.copenhagenShort) {
                let atLevel = GymPrescription.copenhagenExercise(exercise, progress: progress)
                if !taken.contains(atLevel), !disliked.contains(atLevel), GymCatalog.info(atLevel)?.available(at: request.place) == true { exercise = atLevel }
            }
            guard let info = GymCatalog.info(exercise) else { continue }
            let isPrimary = slot.primary && !usedPrimary && info.mechanics == .compound
            usedPrimary = usedPrimary || isPrimary
            chosen.append(GymPlannedExercise(exercise: exercise, slot: index, variant: slot.variant,
                                             prescription: GymPrescription.make(info, variant: slot.variant, isPrimary: isPrimary,
                                                                               place: request.place, progress: progress)))
        }
        if jumpFirst, request.part == .legs, request.variant == .strength {
            chosen.insert(contentsOf: leadingJump(request, excluding: Set(chosen.map(\.exercise)), disliked: disliked, recent: recent,
                                                  progress: progress), at: 0)
        }
        return GymSetPlan(request: request, exercises: capJumpContacts(chosen))
    }

    /// The jump that opens a strength set for the legs while the player is fresh (research note 09, Dec 2026, decision C13).
    /// It fills no slot (`slot` -1), so a swap keeps it a jump and the other slots keep their places.
    static let jumpSlotIndex = -1
    static func leadingJump(_ request: GymSetRequest, excluding taken: Set<Exercise>, disliked: Set<Exercise>, recent: [Exercise: Date],
                            progress: [WorkoutID: WorkoutProgress]) -> [GymPlannedExercise] {
        let slot = GymSlot([.jump], .power, [.countermovementJump, .squatJump, .boxJump])
        guard let exercise = candidates(slot, request: request, excluding: taken, disliked: disliked, recent: recent).first,
              let info = GymCatalog.info(exercise) else { return [] }
        return [GymPlannedExercise(exercise: exercise, slot: jumpSlotIndex, variant: .power,
                                   prescription: GymPrescription.make(info, variant: .power, isPrimary: false, place: request.place,
                                                                     progress: progress))]
    }

    /// Replaces one exercise, keeping its slot and recalculating its dose.
    public static func swap(_ plan: GymSetPlan, replacing old: Exercise, with new: Exercise,
                            progress: [WorkoutID: WorkoutProgress] = [:]) -> GymSetPlan {
        guard let index = plan.exercises.firstIndex(where: { $0.exercise == old }), let info = GymCatalog.info(new),
              !plan.exercises.contains(where: { $0.exercise == new }) else { return plan }
        var copy = plan
        let current = plan.exercises[index]
        // The slot decides, so a main lift swapped to an isolation exercise and back gets its main dose again.
        let planSlots = Self.slots(plan.request)
        let primarySlot = planSlots.indices.contains(current.slot) && planSlots[current.slot].primary
        let otherPrimary = plan.exercises.indices.contains { $0 != index && plan.exercises[$0].prescription.role == .primary }
        let isPrimary = (current.prescription.role == .primary || primarySlot && !otherPrimary) && info.mechanics == .compound
        copy.exercises[index] = GymPlannedExercise(exercise: new, slot: current.slot, variant: current.variant,
                                                   prescription: GymPrescription.make(info, variant: current.variant, isPrimary: isPrimary,
                                                                                     place: plan.request.place, progress: progress))
        copy.exercises = capJumpContacts(copy.exercises)
        return copy
    }

    public static func remove(_ plan: GymSetPlan, _ exercise: Exercise) -> GymSetPlan {
        var copy = plan
        copy.exercises.removeAll { $0.exercise == exercise }
        return copy
    }

    /// GYM.md §2.4: group 1 keeps the pattern, group 2 the primary body part; place, the slot's variant and
    /// the set's own exercises filter; the score orders (pattern +3, part +2, variant +2, mechanics +1, tool +1,
    /// each step of difficulty above −1, and +1 for the same family, D), ties go to the less often done.
    /// Pain is not an input.
    public static func swaps(for exercise: Exercise, in plan: GymSetPlan, disliked: Set<Exercise> = [],
                             timesDone: [Exercise: Int] = [:]) -> GymSwapOptions {
        guard let current = GymCatalog.info(exercise) else { return GymSwapOptions(samePattern: [], samePart: [], disliked: []) }
        let variant = plan.exercises.first { $0.exercise == exercise }?.variant ?? plan.request.variant
        let inSet = Set(plan.exercises.map(\.exercise))
        let pool = GymCatalog.all.filter { info in
            info.exercise != exercise && !inSet.contains(info.exercise) && info.available(at: plan.request.place)
                && info.supports(variant)
        }
        func score(_ info: GymExerciseInfo) -> Int {
            var points = 0
            if info.pattern == current.pattern { points += 3 }
            if info.primaryPart == current.primaryPart { points += 2 }
            if info.supports(variant) { points += 2 }
            if info.mechanics == current.mechanics { points += 1 }
            if info.tool == current.tool { points += 1 }
            if info.family == current.family { points += 1 }
            return points - max(0, info.difficulty - current.difficulty)
        }
        let order = Dictionary(uniqueKeysWithValues: GymCatalog.all.enumerated().map { ($1.exercise, $0) })
        func ranked(_ infos: [GymExerciseInfo]) -> [Exercise] {
            infos.sorted { a, b in
                let (sa, sb) = (score(a), score(b))
                if sa != sb { return sa > sb }
                let (ta, tb) = (timesDone[a.exercise] ?? 0, timesDone[b.exercise] ?? 0)
                if ta != tb { return ta < tb }
                return (order[a.exercise] ?? 0) < (order[b.exercise] ?? 0)
            }.map(\.exercise)
        }
        let samePattern = pool.filter { $0.pattern == current.pattern }
        let samePart = pool.filter { $0.pattern != current.pattern && $0.parts.contains(current.primaryPart) }
        return GymSwapOptions(samePattern: ranked(samePattern.filter { !disliked.contains($0.exercise) }),
                              samePart: ranked(samePart.filter { !disliked.contains($0.exercise) }),
                              disliked: ranked((samePattern + samePart).filter { disliked.contains($0.exercise) }))
    }

    // MARK: Slots (GYM.md §2.6)

    static func slots(_ request: GymSetRequest) -> [GymSlot] {
        let mix = mixSlots(request.part, request.variant)
        guard request.usesMechanics else { return mix }
        switch request.mechanics {
        case .mix: return mix
        case .compound: return mix + extraSlots(request.part, request.variant, .compound)
        case .isolation: return mix + extraSlots(request.part, request.variant, .isolation)
        }
    }

    // swiftlint:disable:next function_body_length cyclomatic_complexity
    static func mixSlots(_ part: GymPart, _ variant: GymVariant) -> [GymSlot] {
        let lifting = variant == .hypertrophy ? GymVariant.hypertrophy : .strength
        switch (part, variant) {
        case (.legs, .strength), (.legs, .hypertrophy):
            return [GymSlot([.squat, .hinge], lifting, [.trapBarDeadlift, .backSquat, .gobletSquat, .legPress, .romanianDeadlift],
                            primary: true),
                    GymSlot([.singleLeg], lifting, [.splitSquatRearFoot, .reverseLunge, .splitSquat, .stepUp, .forwardLunge]),
                    GymSlot([.kneeFlexion], .strength, [.nordic, .lyingLegCurl]),
                    GymSlot([.adduction], .strength, [.copenhagenShort, .sideLyingAdduction]),
                    GymSlot([.calf], lifting, [.standingCalfRaise, .singleLegCalfRaise])]
        case (.legs, .power):
            return [GymSlot([.jump], .power, [.countermovementJump, .squatJump, .boxJump]),
                    GymSlot([.jump], .power, [.broadJump, .lateralBound]),
                    GymSlot([.hinge, .jump], .power, [.kettlebellSwing, .trapBarJump]),
                    GymSlot([.jump], .power, [.singleLegHop, .splitSquatJump, .lateralBound]),
                    GymSlot([.kneeFlexion], .strength, [.nordic])]
        case (.legs, .isometric):
            return [GymSlot([.squat], .isometric, [.isoSquatPins, .wallSit]),
                    GymSlot([.hinge], .isometric, [.isoMidThighPull]),
                    GymSlot([.singleLeg], .isometric, [.splitSquatHold]),
                    GymSlot([.adduction], .isometric, [.copenhagenHold]),
                    GymSlot([.calf], .isometric, [.calfRaiseHold])]
        case (.core, .power):
            return [GymSlot([.throw], .power, [.rotationalThrow], part: .core),
                    GymSlot([.rotation], .power, [.cableWoodchop]),
                    GymSlot([.throw], .power, [.medBallSlam], part: .core)]
        case (.core, .isometric):
            return [GymSlot([.antiExtension], .isometric, [.frontPlank, .hollowHold]),
                    GymSlot([.antiRotation], .isometric, [.pallofHold]),
                    GymSlot([.antiLateralFlexion], .isometric, [.sidePlank]),
                    GymSlot([.antiExtension], .isometric, [.hollowHold])]
        case (.core, _):
            return [GymSlot([.antiExtension], lifting, [.deadBug, .rollout, .birdDog]),
                    GymSlot([.antiRotation], lifting, [.pallofPress]),
                    GymSlot([.carry, .antiLateralFlexion], lifting, [.suitcaseCarry]),
                    GymSlot([.rotation], lifting, [.cableWoodchop])]
        case (.chest, .power):
            return [GymSlot([.horizontalPush], .power, [.plyoPushUp]), GymSlot([.throw], .power, [.medBallChestPass], part: .chest)]
        case (.chest, .isometric):
            return [GymSlot([.horizontalPush], .isometric, [.pushUpHold])]
        case (.chest, _):
            return [GymSlot([.horizontalPush], lifting, [.barbellBenchPress, .dumbbellBenchPress, .pushUp], primary: true,
                            mechanics: .compound),
                    GymSlot([.horizontalPush], lifting, [.inclineDumbbellPress, .dumbbellBenchPress, .pushUp], mechanics: .compound),
                    GymSlot([.verticalPush], lifting, [.dips], part: .chest),
                    GymSlot([.horizontalPush], lifting, [.chestFly], mechanics: .isolation)]
        case (.back, .power):
            return []
        case (.back, .isometric):
            return [GymSlot([.verticalPull], .isometric, [.chinUpHold])]
        case (.back, _):
            return [GymSlot([.verticalPull], lifting, [.pullUp, .latPulldown], primary: true),
                    GymSlot([.horizontalPull], lifting, [.barbellRow, .seatedCableRow, .dumbbellRow, .invertedRow]),
                    GymSlot([.horizontalPull], lifting, [.dumbbellRow, .seatedCableRow, .invertedRow]),
                    GymSlot([.shoulderIsolation], lifting, [.facePull, .bandPullApart])]
        case (.shoulders, .power):
            return [GymSlot([.verticalPush], .power, [.pushPress]), GymSlot([.throw], .power, [.medBallSlam], part: .fullBody)]
        case (.shoulders, .isometric):
            return [GymSlot([.horizontalPush], .isometric, [.pushUpHold], part: .chest)]
        case (.shoulders, _):
            return [GymSlot([.verticalPush], lifting, [.overheadPress, .dumbbellShoulderPress], primary: true),
                    GymSlot([.shoulderIsolation], lifting, [.lateralRaise]),
                    GymSlot([.shoulderIsolation], lifting, [.facePull, .bandPullApart]),
                    GymSlot([.horizontalPull], lifting, [.seatedCableRow, .dumbbellRow, .invertedRow], part: .back)]
        case (.fullBody, .power):
            return [GymSlot([.jump], .power, [.countermovementJump, .squatJump, .boxJump]),
                    GymSlot([.hinge], .power, [.kettlebellSwing]),
                    GymSlot([.horizontalPush, .throw], .power, [.plyoPushUp, .medBallChestPass]),
                    GymSlot([.verticalPush], .power, [.pushPress]),
                    GymSlot([.throw], .power, [.rotationalThrow, .medBallSlam], part: .core)]
        case (.fullBody, .isometric):
            return [GymSlot([.squat], .isometric, [.isoSquatPins, .wallSit]),
                    GymSlot([.hinge], .isometric, [.isoMidThighPull]),
                    GymSlot([.horizontalPush], .isometric, [.pushUpHold]),
                    GymSlot([.verticalPull], .isometric, [.chinUpHold]),
                    GymSlot([.antiExtension], .isometric, [.frontPlank])]
        case (.fullBody, _):
            return [GymSlot([.squat, .hinge], lifting, [.trapBarDeadlift, .backSquat, .gobletSquat, .legPress], primary: true),
                    GymSlot([.singleLeg], lifting, [.splitSquatRearFoot, .reverseLunge, .splitSquat, .stepUp]),
                    GymSlot([.horizontalPush], lifting, [.dumbbellBenchPress, .barbellBenchPress, .pushUp], mechanics: .compound),
                    GymSlot([.horizontalPull], lifting, [.seatedCableRow, .dumbbellRow, .invertedRow, .barbellRow]),
                    GymSlot([.verticalPush, .verticalPull], lifting, [.dumbbellShoulderPress, .latPulldown, .pullUp, .overheadPress]),
                    GymSlot([.antiExtension, .antiRotation], lifting, [.pallofPress, .deadBug, .rollout])]
        }
    }

    /// "Compound only" and "isolation only" keep the fitting mix slots and add a few more, so the set does not
    /// shrink to two exercises (D). For leg strength, isolation keeps the Nordic and the Copenhagen (GYM.md §2.6).
    static func extraSlots(_ part: GymPart, _ variant: GymVariant, _ mechanics: GymMechanics) -> [GymSlot] {
        let lifting = variant == .hypertrophy ? GymVariant.hypertrophy : .strength
        switch (part, variant, mechanics) {
        case (.legs, .strength, .compound), (.legs, .hypertrophy, .compound), (.fullBody, .strength, .compound):
            return [GymSlot([.hinge, .squat], lifting, [.romanianDeadlift, .gobletSquat, .legPress]),
                    GymSlot([.hinge], lifting, [.hipThrust, .singleLegDeadlift, .gluteBridge])]
        case (.legs, .strength, .isolation), (.legs, .hypertrophy, .isolation):
            return [GymSlot([.kneeExtension], lifting, [.legExtension]),
                    GymSlot([.kneeFlexion], lifting, [.lyingLegCurl])]
        case (.legs, .power, .isolation):
            return [GymSlot([.jump], .power, [.pogoHops])]
        case (.chest, .strength, .compound), (.chest, .hypertrophy, .compound):
            return [GymSlot([.horizontalPush], lifting, [.pushUp], mechanics: .compound)]
        case (.back, .strength, .compound), (.back, .hypertrophy, .compound):
            return [GymSlot([.verticalPull], lifting, [.latPulldown, .pullUp])]
        case (.back, .strength, .isolation), (.back, .hypertrophy, .isolation),
             (.shoulders, .strength, .isolation), (.shoulders, .hypertrophy, .isolation):
            return [GymSlot([.shoulderIsolation], lifting, [.bandPullApart, .facePull, .lateralRaise])]
        default:
            return []
        }
    }

    static func candidates(_ slot: GymSlot, request: GymSetRequest, excluding taken: Set<Exercise>, disliked: Set<Exercise>,
                           recent: [Exercise: Date]) -> [Exercise] {
        let fitting = GymCatalog.all.filter { info in
            slot.patterns.contains(info.pattern) && info.supports(slot.variant) && !taken.contains(info.exercise)
                && !disliked.contains(info.exercise) && info.available(at: request.place)
                && (slot.mechanics.map { $0 == info.mechanics } ?? true)
                && (!request.usesMechanics || request.mechanics.allows(info.mechanics))
                && (slot.part.map { info.parts.contains($0) } ?? (request.part == .fullBody || info.parts.contains(request.part)))
        }
        let preferredRank = Dictionary(uniqueKeysWithValues: slot.preferred.enumerated().map { ($1, $0) })
        return fitting.sorted { a, b in
            let (ra, rb) = (recent[a.exercise], recent[b.exercise])
            if ra != rb { return (ra ?? .distantPast) > (rb ?? .distantPast) }
            let (pa, pb) = (preferredRank[a.exercise] ?? Int.max, preferredRank[b.exercise] ?? Int.max)
            if pa != pb { return pa < pb }
            return a.difficulty < b.difficulty
        }.map(\.exercise)
    }

    /// S3's ceiling of foot contacts: later jump exercises lose sets (not below 2) until the total fits.
    static func capJumpContacts(_ exercises: [GymPlannedExercise]) -> [GymPlannedExercise] {
        var result = exercises
        func contacts(_ item: GymPlannedExercise) -> Int {
            guard item.info?.pattern == .jump, let reps = item.prescription.reps else { return 0 }
            return item.prescription.sets * reps * (item.prescription.perSide ? 2 : 1)
        }
        var total = result.reduce(0) { $0 + contacts($1) }
        for index in result.indices.reversed() where total > GymPrescription.maxJumpContacts {
            while total > GymPrescription.maxJumpContacts && contacts(result[index]) > 0 && result[index].prescription.sets > 2 {
                total -= contacts(result[index])
                result[index].prescription.sets -= 1
                total += contacts(result[index])
            }
        }
        return result
    }

    /// How many contacts a set has (for the power set's line).
    public static func jumpContacts(_ plan: GymSetPlan) -> Int {
        plan.exercises.reduce(0) { total, item in
            guard item.info?.pattern == .jump, let reps = item.prescription.reps else { return total }
            return total + item.prescription.sets * reps * (item.prescription.perSide ? 2 : 1)
        }
    }
}
