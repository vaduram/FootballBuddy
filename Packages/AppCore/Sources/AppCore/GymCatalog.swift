import Foundation

// The gym catalogue (docs/research/GYM.md §2): what each exercise is, so the set generator, the swap list,
// the load engine and the rules work from one table. Rows follow GYM.md §2.5; phase 1 carries the 70 rows (76 with the arms of 22 Dec 2026)
// listed in docs/research/algorithms/GYM_IMPLEMENTED.md. Equipment, difficulty, regions and the watch column
// are the research's own classification (evidence D) except where GYM.md cites a study.

/// Movement pattern (GYM.md §2.2): the first thing the swap list keeps.
public enum MovementPattern: String, Codable, Sendable, CaseIterable {
    case squat, kneeExtension, hinge, singleLeg, kneeFlexion, adduction, abduction, calf, jump
    case horizontalPush, verticalPush, horizontalPull, verticalPull, shoulderIsolation, elbow
    case antiExtension, antiRotation, antiLateralFlexion, rotation, `throw`, carry, hipFlexion, fullBody

    /// The patterns that make a strength or power set hard on the legs (GYM.md §6.3).
    public var isHardOnLegs: Bool {
        switch self {
        case .squat, .hinge, .singleLeg, .kneeFlexion, .jump, .fullBody: true
        default: false
        }
    }
}

/// "What do I train today" (GYM.md §6.2, screen 2); one or more of them (22 Dec 2026). Arms came forward from phase 5
/// on Martin's request (22 Dec 2026).
public enum GymPart: String, Codable, Sendable, CaseIterable, Identifiable {
    case legs, core, chest, back, shoulders, arms, fullBody

    public var id: String { rawValue }

    public var isUpperBody: Bool { self == .chest || self == .back || self == .shoulders || self == .arms }

    public func title(in language: AppLanguage = .current) -> String { L10n.gym(language).part(self) }
}

/// GYM.md §2.3. `hypertrophy` is the optional volume variant, hidden by default (§6.6 decision 3).
public enum GymVariant: String, Codable, Sendable, CaseIterable, Identifiable {
    case strength, power, isometric, hypertrophy

    public var id: String { rawValue }

    public static var offered: [GymVariant] {
        GymDefaults.showsHypertrophy ? allCases : [.strength, .power, .isometric]
    }

    public func title(in language: AppLanguage = .current) -> String { L10n.gym(language).variant(self) }
}

public enum GymMechanics: String, Codable, Sendable, CaseIterable {
    case compound, isolation
}

/// The player's choice: compound only, isolation only, or both with compound first (the default).
public enum GymMechanicsChoice: String, Codable, Sendable, CaseIterable, Identifiable {
    case mix, compound, isolation

    public var id: String { rawValue }

    func allows(_ mechanics: GymMechanics) -> Bool {
        switch self {
        case .mix: true
        case .compound: mechanics == .compound
        case .isolation: mechanics == .isolation
        }
    }
}

/// What sets the load, and so the weight steps (GYM.md §3.6).
public enum GymTool: String, Codable, Sendable, CaseIterable {
    case barbell, trapBar, dumbbell, kettlebell, machine, cable, band, medicineBall, bodyweight
}

/// Fixed equipment an exercise needs besides the tool. At home a chair, a step and a sofa count.
public enum GymFixture: String, Codable, Sendable, CaseIterable {
    case rack, bench, box, pullUpBar, dipBars, anchor, wheel
}

/// Whether the watch could count the reps (GYM.md §4.3); counting comes in phase 4.
public enum RepCounting: String, Codable, Sendable {
    case yes, maybe, no, timer
}

/// How the work is measured.
public enum GymLoadKind: String, Codable, Sendable {
    /// Weight and reps: the load engine suggests kilograms.
    case external
    /// Reps with the body's weight.
    case bodyweight
    /// A hold of 15–45 s.
    case hold
    /// A short maximal push against something that does not move, 3–5 s.
    case maxPush
    /// A carry: weight over metres.
    case distance
}

/// Where the set happens; the generator and the swap list only offer what is there (GYM.md §2.4, filter 3).
public enum GymPlace: String, Codable, Sendable, CaseIterable, Identifiable {
    case gym, homeDumbbells, noEquipment

    public var id: String { rawValue }

    public var tools: Set<GymTool> {
        switch self {
        case .gym: Set(GymTool.allCases)
        case .homeDumbbells: [.dumbbell, .band, .bodyweight]
        case .noEquipment: [.bodyweight]
        }
    }

    public var fixtures: Set<GymFixture> {
        switch self {
        case .gym: Set(GymFixture.allCases)
        case .homeDumbbells, .noEquipment: [.bench, .box, .anchor]
        }
    }

    public func title(in language: AppLanguage = .current) -> String { L10n.gym(language).place(self) }
}

/// One row of GYM.md §2.5.
public struct GymExerciseInfo: Sendable, Hashable {
    public var exercise: Exercise
    /// Variations of one exercise ("squat": back squat, goblet squat).
    public var family: String
    public var pattern: MovementPattern
    /// The first part is the primary one.
    public var parts: [GymPart]
    public var mechanics: GymMechanics
    public var variants: Set<GymVariant>
    public var tool: GymTool
    /// The second equipment of the GYM.md §2.5 row (RDL: barbell or dumbbells; Pallof, face pull, woodchop: cable or band).
    public var alternateTool: GymTool? = nil
    public var fixtures: Set<GymFixture>
    /// Can be done without the tool; it is then counted in reps.
    public var bodyweightOK: Bool
    /// 1 beginner, 2 intermediate, 3 advanced.
    public var difficulty: Int
    /// For the existing sore-region gate only, never for choosing exercises (GYM.md §6.3).
    public var regions: Set<BodyRegion>
    /// Done one side at a time: the dose is per side.
    public var unilateral: Bool
    public var load: GymLoadKind
    public var counting: RepCounting

    public var primaryPart: GymPart { parts[0] }

    /// Parts the exercise works beyond its own (`GymCatalog.alsoWorks`).
    public var alsoWorks: Set<GymPart> { (GymCatalog.alsoWorks[exercise] ?? []).subtracting(parts) }

    /// Its own parts and the ones it also works: what a short set for several parts counts as covered.
    public var works: Set<GymPart> { Set(parts).union(alsoWorks) }

    /// The key the exercise animation will be looked up by (GYM.md §5, built separately); stable, never shown.
    public var animationID: String { "gym." + exercise.rawValue }

    /// Every strength exercise can also be done as volume (GYM.md §2.5 abbreviations).
    public func supports(_ variant: GymVariant) -> Bool {
        variants.contains(variant) || (variant == .hypertrophy && variants.contains(.strength))
    }

    public func available(at place: GymPlace) -> Bool {
        fixtures.isSubset(of: place.fixtures) && (hasTool(at: place) || bodyweightOK)
    }

    /// The tool or its alternate is at the place.
    func hasTool(at place: GymPlace) -> Bool {
        place.tools.contains(tool) || alternateTool.map { place.tools.contains($0) } == true
    }

    /// External load turns into bodyweight reps where the tool is missing (split squat at home).
    public func effectiveLoad(at place: GymPlace) -> GymLoadKind {
        guard load == .external else { return load }
        if place.tools.contains(tool) { return load }
        // A band has no weight to log: the reps count, as without the tool.
        return alternateTool.map { $0 != .band && place.tools.contains($0) } == true ? load : .bodyweight
    }

    public var title: String { exercise.title() }
}

extension Exercise: Identifiable {
    public var id: String { rawValue }
}

public enum GymCatalog {
    /// GYM.md §2.5 order: legs, core, chest, back, shoulders.
    public static let all: [GymExerciseInfo] = rows.map { row in
        GymExerciseInfo(exercise: row.0, family: row.1, pattern: row.2, parts: row.3, mechanics: row.4, variants: row.5,
                        tool: row.6, alternateTool: alternateTools[row.0], fixtures: row.7, bodyweightOK: row.8, difficulty: row.9,
                        regions: row.10, unilateral: row.11, load: row.12, counting: row.13)
    }

    /// GYM.md §2.5 rows with two equipment items, so they stay available with the dumbbells and the band at home.
    private static let alternateTools: [Exercise: GymTool] = [
        .romanianDeadlift: .dumbbell, .pallofPress: .band, .pallofHold: .band, .facePull: .band, .cableWoodchop: .band,
        .tricepsPushdown: .band,
    ]

    /// The other parts a compound exercise works, as the technique references name its synergists (presses: the front
    /// of the shoulder and the triceps; pulls and rows: the biceps; squats and hinges: the trunk; GYM_IMPLEMENTED.md,
    /// "Several parts"). The note under a set and the cover of a short set for several parts read it; nothing else does.
    static let alsoWorks: [Exercise: Set<GymPart>] = [
        .backSquat: [.core], .gobletSquat: [.core], .trapBarDeadlift: [.back, .core], .romanianDeadlift: [.back],
        .kettlebellSwing: [.back, .core],
        .barbellBenchPress: [.shoulders, .arms], .dumbbellBenchPress: [.shoulders, .arms], .inclineDumbbellPress: [.arms],
        .pushUp: [.shoulders, .arms, .core], .closeGripPushUp: [.shoulders, .core], .dips: [.shoulders, .arms],
        .pullUp: [.arms], .latPulldown: [.arms],
        .barbellRow: [.arms, .shoulders], .dumbbellRow: [.arms, .shoulders], .seatedCableRow: [.arms, .shoulders],
        .invertedRow: [.arms, .shoulders, .core],
        .overheadPress: [.arms, .core], .dumbbellShoulderPress: [.arms],
        .suitcaseCarry: [.arms],
    ]

    private static let byExercise: [Exercise: GymExerciseInfo] = Dictionary(uniqueKeysWithValues: all.map { ($0.exercise, $0) })

    public static func info(_ exercise: Exercise) -> GymExerciseInfo? { byExercise[exercise] }

    public static func contains(_ exercise: Exercise) -> Bool { byExercise[exercise] != nil }

    /// The Nordic and Copenhagen exercises: inside a set they also count as those programmes (§6.6 decision 11).
    public static func programme(of exercise: Exercise) -> WorkoutID? {
        switch exercise {
        case .nordic: .nordic
        case .copenhagenShort, .copenhagenLong, .copenhagenHold, .sideLyingAdduction: .copenhagen
        default: nil
        }
    }

    private typealias Row = (Exercise, String, MovementPattern, [GymPart], GymMechanics, Set<GymVariant>, GymTool, Set<GymFixture>,
                             Bool, Int, Set<BodyRegion>, Bool, GymLoadKind, RepCounting)

    // swiftlint:disable line_length
    private static let rows: [Row] = [
        // Legs: squat and knee
        (.backSquat, "squat", .squat, [.legs], .compound, [.strength], .barbell, [.rack], false, 3, [.knee, .hip, .lowerBack], false, .external, .maybe),
        (.gobletSquat, "squat", .squat, [.legs], .compound, [.strength], .dumbbell, [], false, 1, [.knee, .hip], false, .external, .yes),
        (.legPress, "squat", .squat, [.legs], .compound, [.strength], .machine, [], false, 1, [.knee, .hip], false, .external, .no),
        (.wallSit, "squat", .squat, [.legs], .compound, [.isometric], .bodyweight, [], true, 1, [.knee], false, .hold, .timer),
        (.isoSquatPins, "squat", .squat, [.legs], .compound, [.isometric], .barbell, [.rack], false, 3, [.knee, .hip, .lowerBack], false, .maxPush, .timer),
        (.legExtension, "kneeExtension", .kneeExtension, [.legs], .isolation, [.strength], .machine, [], false, 1, [.knee], false, .external, .no),
        // Legs: jumps
        (.squatJump, "jump", .jump, [.legs], .compound, [.power], .bodyweight, [], true, 1, [.knee, .ankle, .calf], false, .bodyweight, .yes),
        (.countermovementJump, "jump", .jump, [.legs], .compound, [.power], .bodyweight, [], true, 1, [.knee, .ankle, .calf], false, .bodyweight, .yes),
        (.boxJump, "jump", .jump, [.legs], .compound, [.power], .bodyweight, [.box], true, 2, [.knee, .ankle, .calf], false, .bodyweight, .yes),
        (.trapBarJump, "jump", .jump, [.legs], .compound, [.power], .trapBar, [], false, 2, [.knee, .ankle, .lowerBack], false, .external, .yes),
        // Legs: hinge
        (.trapBarDeadlift, "deadlift", .hinge, [.legs], .compound, [.strength], .trapBar, [], false, 2, [.lowerBack, .hamstring, .knee, .hip], false, .external, .maybe),
        (.romanianDeadlift, "deadlift", .hinge, [.legs], .compound, [.strength], .barbell, [], false, 2, [.hamstring, .lowerBack], false, .external, .yes),
        (.singleLegDeadlift, "deadlift", .hinge, [.legs], .compound, [.strength], .dumbbell, [], true, 2, [.hamstring, .ankle], true, .external, .maybe),
        (.hipThrust, "bridge", .hinge, [.legs], .compound, [.strength], .barbell, [.bench], false, 2, [.hip, .lowerBack], false, .external, .maybe),
        (.gluteBridge, "bridge", .hinge, [.legs], .compound, [.strength], .bodyweight, [], true, 1, [.hip], false, .bodyweight, .no),
        (.kettlebellSwing, "swing", .hinge, [.legs], .compound, [.power], .kettlebell, [], false, 2, [.lowerBack, .hamstring], false, .external, .yes),
        (.isoMidThighPull, "deadlift", .hinge, [.legs], .compound, [.isometric], .barbell, [.rack], false, 3, [.lowerBack, .hamstring, .knee], false, .maxPush, .timer),
        (.broadJump, "jump", .jump, [.legs], .compound, [.power], .bodyweight, [], true, 1, [.knee, .ankle, .hamstring], false, .bodyweight, .yes),
        // Legs: single leg
        (.splitSquatRearFoot, "splitSquat", .singleLeg, [.legs], .compound, [.strength], .dumbbell, [.bench], true, 2, [.knee, .hip], true, .external, .yes),
        (.splitSquat, "splitSquat", .singleLeg, [.legs], .compound, [.strength], .dumbbell, [], true, 1, [.knee, .hip], true, .external, .yes),
        (.reverseLunge, "lunge", .singleLeg, [.legs], .compound, [.strength], .dumbbell, [], true, 1, [.knee, .hip], true, .external, .yes),
        (.forwardLunge, "lunge", .singleLeg, [.legs], .compound, [.strength], .dumbbell, [], true, 2, [.knee, .hip], true, .external, .yes),
        (.stepUp, "stepUp", .singleLeg, [.legs], .compound, [.strength], .dumbbell, [.box], true, 1, [.knee], true, .external, .yes),
        (.splitSquatHold, "splitSquat", .singleLeg, [.legs], .compound, [.isometric], .bodyweight, [], true, 1, [.knee], true, .hold, .timer),
        (.splitSquatJump, "jump", .jump, [.legs], .compound, [.power], .bodyweight, [], true, 2, [.knee, .ankle], false, .bodyweight, .yes),
        (.lateralBound, "jump", .jump, [.legs], .compound, [.power], .bodyweight, [], true, 2, [.groin, .knee, .ankle], true, .bodyweight, .yes),
        (.singleLegHop, "jump", .jump, [.legs], .compound, [.power], .bodyweight, [], true, 2, [.knee, .ankle, .calf], true, .bodyweight, .yes),
        // Legs: back of the thigh, groin, calves
        (.nordic, "nordic", .kneeFlexion, [.legs], .isolation, [.strength], .bodyweight, [.anchor], true, 2, [.hamstring, .knee], false, .bodyweight, .maybe),
        (.lyingLegCurl, "legCurl", .kneeFlexion, [.legs], .isolation, [.strength], .machine, [], false, 1, [.hamstring], false, .external, .no),
        (.copenhagenShort, "copenhagen", .adduction, [.legs], .isolation, [.strength], .bodyweight, [.bench], true, 2, [.groin, .hip], true, .bodyweight, .maybe),
        (.copenhagenHold, "copenhagen", .adduction, [.legs], .isolation, [.isometric], .bodyweight, [.bench], true, 2, [.groin, .hip], true, .hold, .timer),
        (.sideLyingAdduction, "adduction", .adduction, [.legs], .isolation, [.strength], .bodyweight, [], true, 1, [.groin], true, .bodyweight, .no),
        (.standingCalfRaise, "calfRaise", .calf, [.legs], .isolation, [.strength], .machine, [], true, 1, [.calf, .ankle], false, .external, .maybe),
        (.singleLegCalfRaise, "calfRaise", .calf, [.legs], .isolation, [.strength], .dumbbell, [], true, 1, [.calf, .ankle], true, .external, .maybe),
        (.calfRaiseHold, "calfRaise", .calf, [.legs], .isolation, [.isometric], .bodyweight, [], true, 1, [.calf, .ankle], false, .hold, .timer),
        (.pogoHops, "jump", .jump, [.legs], .isolation, [.power], .bodyweight, [], true, 1, [.calf, .ankle], false, .bodyweight, .yes),
        // Core
        (.frontPlank, "plank", .antiExtension, [.core], .compound, [.isometric], .bodyweight, [], true, 1, [.lowerBack], false, .hold, .timer),
        (.sidePlank, "plank", .antiLateralFlexion, [.core], .compound, [.isometric], .bodyweight, [], true, 1, [.lowerBack], true, .hold, .timer),
        (.hollowHold, "hollow", .antiExtension, [.core], .compound, [.isometric], .bodyweight, [], true, 2, [.lowerBack], false, .hold, .timer),
        (.deadBug, "deadBug", .antiExtension, [.core], .compound, [.strength], .bodyweight, [], true, 1, [], true, .bodyweight, .maybe),
        (.birdDog, "birdDog", .antiExtension, [.core], .compound, [.strength], .bodyweight, [], true, 1, [.lowerBack], true, .bodyweight, .maybe),
        (.rollout, "rollout", .antiExtension, [.core], .compound, [.strength], .bodyweight, [.wheel], true, 2, [.lowerBack], false, .bodyweight, .yes),
        (.pallofPress, "pallof", .antiRotation, [.core], .compound, [.strength], .cable, [], false, 1, [], true, .external, .yes),
        (.pallofHold, "pallof", .antiRotation, [.core], .compound, [.isometric], .cable, [], false, 1, [], true, .hold, .timer),
        (.suitcaseCarry, "carry", .carry, [.core], .compound, [.strength], .dumbbell, [], false, 1, [.lowerBack], true, .distance, .no),
        (.cableWoodchop, "woodchop", .rotation, [.core], .compound, [.strength, .power], .cable, [], false, 1, [.lowerBack], true, .external, .yes),
        (.rotationalThrow, "throw", .throw, [.core], .compound, [.power], .medicineBall, [], false, 1, [.lowerBack, .hip], true, .external, .yes),
        (.medBallSlam, "throw", .throw, [.core, .fullBody], .compound, [.power], .medicineBall, [], false, 1, [.lowerBack], false, .external, .yes),
        // Chest
        (.barbellBenchPress, "benchPress", .horizontalPush, [.chest], .compound, [.strength], .barbell, [.bench, .rack], false, 2, [.other], false, .external, .yes),
        (.dumbbellBenchPress, "benchPress", .horizontalPush, [.chest], .compound, [.strength], .dumbbell, [.bench], false, 1, [.other], false, .external, .yes),
        (.inclineDumbbellPress, "benchPress", .horizontalPush, [.chest, .shoulders], .compound, [.strength], .dumbbell, [.bench], false, 1, [.other], false, .external, .yes),
        (.pushUp, "pushUp", .horizontalPush, [.chest], .compound, [.strength], .bodyweight, [], true, 1, [.other], false, .bodyweight, .yes),
        (.plyoPushUp, "pushUp", .horizontalPush, [.chest], .compound, [.power], .bodyweight, [], true, 2, [.other], false, .bodyweight, .yes),
        (.medBallChestPass, "throw", .throw, [.chest], .compound, [.power], .medicineBall, [], false, 1, [.other], false, .external, .yes),
        (.pushUpHold, "pushUp", .horizontalPush, [.chest], .compound, [.isometric], .bodyweight, [], true, 1, [.other], false, .hold, .timer),
        (.chestFly, "fly", .horizontalPush, [.chest], .isolation, [.strength], .dumbbell, [.bench], false, 1, [.other], false, .external, .yes),
        (.dips, "dips", .verticalPush, [.chest], .compound, [.strength], .bodyweight, [.dipBars], true, 2, [.other], false, .bodyweight, .maybe),
        // Back
        (.pullUp, "pullUp", .verticalPull, [.back], .compound, [.strength], .bodyweight, [.pullUpBar], true, 3, [.other], false, .bodyweight, .yes),
        (.latPulldown, "pullUp", .verticalPull, [.back], .compound, [.strength], .cable, [], false, 1, [.other], false, .external, .yes),
        (.chinUpHold, "pullUp", .verticalPull, [.back], .compound, [.isometric], .bodyweight, [.pullUpBar], true, 2, [.other], false, .hold, .timer),
        (.barbellRow, "row", .horizontalPull, [.back], .compound, [.strength], .barbell, [], false, 2, [.lowerBack, .other], false, .external, .yes),
        (.dumbbellRow, "row", .horizontalPull, [.back], .compound, [.strength], .dumbbell, [.bench], false, 1, [.other], true, .external, .yes),
        (.seatedCableRow, "row", .horizontalPull, [.back], .compound, [.strength], .cable, [], false, 1, [.other], false, .external, .yes),
        (.invertedRow, "row", .horizontalPull, [.back], .compound, [.strength], .bodyweight, [.pullUpBar], true, 1, [.other], false, .bodyweight, .yes),
        // Shoulders
        (.overheadPress, "overheadPress", .verticalPush, [.shoulders], .compound, [.strength], .barbell, [], false, 2, [.other, .lowerBack], false, .external, .yes),
        (.dumbbellShoulderPress, "overheadPress", .verticalPush, [.shoulders], .compound, [.strength], .dumbbell, [], false, 1, [.other], false, .external, .yes),
        (.pushPress, "overheadPress", .verticalPush, [.shoulders, .fullBody], .compound, [.power], .barbell, [], false, 3, [.other, .knee, .lowerBack], false, .external, .yes),
        (.lateralRaise, "raise", .shoulderIsolation, [.shoulders], .isolation, [.strength], .dumbbell, [], false, 1, [.other], false, .external, .yes),
        (.facePull, "facePull", .shoulderIsolation, [.shoulders, .back], .isolation, [.strength], .cable, [], false, 1, [.other], false, .external, .yes),
        (.bandPullApart, "facePull", .shoulderIsolation, [.back, .shoulders], .isolation, [.strength], .band, [], false, 1, [.other], false, .bodyweight, .yes),
        // Arms (22 Dec 2026): two compound lifts that lead with the arms, then curls and triceps extensions
        (.underhandChinUp, "pullUp", .verticalPull, [.back, .arms], .compound, [.strength], .bodyweight, [.pullUpBar], true, 2, [.other], false, .bodyweight, .yes),
        (.closeGripPushUp, "pushUp", .horizontalPush, [.chest, .arms], .compound, [.strength], .bodyweight, [], true, 1, [.other], false, .bodyweight, .yes),
        (.bicepsCurl, "curl", .elbow, [.arms], .isolation, [.strength], .dumbbell, [], false, 1, [.other], false, .external, .maybe),
        (.hammerCurl, "curl", .elbow, [.arms], .isolation, [.strength], .dumbbell, [], false, 1, [.other], false, .external, .maybe),
        (.tricepsPushdown, "tricepsExtension", .elbow, [.arms], .isolation, [.strength], .cable, [], false, 1, [.other], false, .external, .maybe),
        (.overheadTricepsExtension, "tricepsExtension", .elbow, [.arms], .isolation, [.strength], .dumbbell, [], false, 1, [.other], false, .external, .maybe),
    ]
    // swiftlint:enable line_length
}

/// GYM.md §6.6: the product owner's open decisions, each one switch with the research's recommended default.
/// The rest of the list (animation style, recording mode, open data, pain in the swap list, units) has no
/// switch: phase 1 builds only the recommended option; docs/research/algorithms/GYM_IMPLEMENTED.md lists all twelve.
public enum GymDefaults {
    /// 2. Isometric-only leg sets (holds, low volume) are light legs: low leg cost, MD-2 / MD+2, evaluated as B2
    /// (decided 4 Dec 2026, G2). Every other leg set stays hard on the legs (MD-3 / MD+3).
    public static let isometricLegsAsLowLeg = true
    /// 3. The volume (hypertrophy) variant stays hidden; football studies favour high intensity [G4].
    public static let showsHypertrophy = false
    /// 4. Three rating buttons only; the "how many more?" follow-up after "easy" is off. Reps are always logged.
    public static let asksRepsLeftAfterEasy = false
    /// 5. Olympic lifts (hang power clean) are not offered: the catalogue has none in phase 1.
    public static let offersOlympicLifts = false
    /// 7. The library's rules warn about a custom set, they do not block it (changed 23 Dec 2026, as in the library); a sore
    /// area, pain and illness still do.
    public static let customSetsFollowLimits = false
    /// 11. Nordic and Copenhagen inside a custom set count toward their own weekly limit and progression.
    public static let programmesCountInsideSets = true
}
