import Foundation

// The extra-workout library (docs/research/algorithms/WORKOUTS.md §4; the body-area programmes from
// PAIN.md §3). Doses are the cited studies' numbers or marked as app defaults in the research; the
// rules that decide what is allowed today live in WorkoutRules.swift.

/// What the player wants to do on top of the team's week.
public enum WorkoutActivity: String, Codable, Sendable, CaseIterable, Identifiable {
    case running, gym, core, swimming, cycling, mobility

    public var id: String { rawValue }

    public func title(in language: AppLanguage = .current) -> String {
        L10n.workouts(language).activity(self)
    }

    /// WORKOUTS.md §3.4: what the player can improve with this activity, in menu order.
    public var goals: [WorkoutGoal] {
        WorkoutGoal.allCases.filter { $0.activity == self }
    }
}

/// "What do you want to improve?" (WORKOUTS.md §3.4).
public enum WorkoutGoal: String, Codable, Sendable, CaseIterable, Identifiable {
    case aerobicBase, vo2max, topSpeed, acceleration, repeatedSprints, runRecovery
    case legStrength, power, hamstrings, groin, singleLeg, homeLegs, upperBody
    case trunkControl
    case swimRecovery, swimFitness
    case bikeRecovery, bikeIntervals, bikeShortHard, bikeTopUp
    case mobility

    public var id: String { rawValue }

    public var activity: WorkoutActivity {
        switch self {
        case .aerobicBase, .vo2max, .topSpeed, .acceleration, .repeatedSprints, .runRecovery: .running
        case .legStrength, .power, .hamstrings, .groin, .singleLeg, .homeLegs, .upperBody: .gym
        case .trunkControl: .core
        case .swimRecovery, .swimFitness: .swimming
        case .bikeRecovery, .bikeIntervals, .bikeShortHard, .bikeTopUp: .cycling
        case .mobility: .mobility
        }
    }

    /// Candidate workouts in order of preference; the rules filter them.
    public var workouts: [WorkoutID] {
        switch self {
        case .aerobicBase: [.easyRun, .fourByFour, .smallSidedGame]
        case .vo2max: [.fourByFour, .fifteenFifteen, .thirtyThirty, .sprintIntervals]
        case .topSpeed: [.maxSpeed]
        case .acceleration: [.acceleration]
        case .repeatedSprints: [.repeatedSprints, .sprintEndurance]
        case .runRecovery: [.recoveryJog]
        case .legStrength: [.heavyLegs, .minimalLegs]
        case .power: [.plyometrics, .heavyLegs]
        case .hamstrings: [.nordic, .maxSpeed]
        case .groin: [.copenhagen]
        case .singleLeg: [.singleLeg]
        case .homeLegs: [.homeLegs]
        case .upperBody: [.upperBody]
        case .trunkControl: [.coreCircuit, .loadedTrunk, .copenhagen]
        case .swimRecovery: [.easySwim]
        case .swimFitness: [.swimIntervals]
        case .bikeRecovery: [.easySpin]
        case .bikeIntervals: [.bikeFourByFour]
        case .bikeShortHard: [.bikeSprints]
        case .bikeTopUp: [.topUp]
        case .mobility: [.mobility]
        }
    }

    public func title(in language: AppLanguage = .current) -> String {
        L10n.workouts(language).goal(self)
    }

    public func detail(in language: AppLanguage = .current) -> String {
        L10n.workouts(language).goalDetail(self)
    }
}

/// Intensity classes (WORKOUTS.md §3.1); `topUp` is the one moderate extra, for substitutes.
public enum WorkoutClass: String, Codable, Sendable, CaseIterable {
    case recovery, easy, lowLeg, hardMetabolic, hardNeuromuscular, topUp

    public var isHard: Bool { self == .hardMetabolic || self == .hardNeuromuscular }
}

/// A = meta-analysis or RCT, B = controlled or observational study, C = review or expert practice,
/// D = inferred, an app default (WORKOUTS.md conventions).
public enum EvidenceLevel: String, Codable, Sendable, CaseIterable {
    case a, b, c, d
}

/// Who the main study was done on, when not amateur adult footballers (WORKOUTS.md §6).
public enum StudyPopulation: String, Codable, Sendable, CaseIterable {
    case pro, semiPro, youth, nonFootball
}

/// What the player needs for a workout; the screens say it, nothing is filtered by it.
public enum WorkoutEquipment: String, Codable, Sendable, CaseIterable {
    case gym, bike, pool, partnerOrAnchor, hillOrSled, bench, group
}

/// Every exercise named in a protocol step.
public enum Exercise: String, Codable, Sendable, CaseIterable {
    // Warm-up and cool-down
    case easyJogOrBike, dynamicDrills, progressiveRuns, buildUps, warmUpSets, submaxJumps, armShoulderWarmUp
    case easyCoolDown, walk, easySpin, easySwim, waterWalking
    // Running
    case easyRun, recoveryJog, hardRun, run15, shuttle30, flyingSprint, hillSprint, freeSprint, flatAcceleration
    case repeatedSprint, uphillRun, smallSidedGame, strides, allOutRun
    // Strength and power
    case squat, splitSquatRearFoot, nordic, standingCalfRaise, splitSquat, countermovementJump, broadJump
    case lateralBound, pogoHops, singleLegHop, sideLyingAdduction, copenhagenShort, copenhagenLong
    case singleLegDeadlift, stepUp, singleLegCalfRaise, singleLegBridge, squatJump
    case benchPress, row, chinUp, overheadPress, coreCircuit
    // Core
    case frontPlank, sidePlank, birdDog, deadBug, singleLegBalance, pallofPress, suitcaseCarry, rollout, rotationalThrow
    // Swimming and cycling
    case hardSwim, hardBike, bikeSprint, hardMinute
    // Mobility and body areas
    case hipStretches, thoracicRotation, ankleMobility, gluteBridge, legSwings
    case oneLegStance, oneLegStanceEyesClosed, oneLegStanceCushion, calfRaise, smallHops
    case stepCalfRaise, slowLowering, seatedCalfRaise, reboundCalfRaise, wallSit, stepDown, catCamel
    // Gym catalogue (docs/research/GYM.md §2.5; GymCatalog.swift holds what each one is)
    case backSquat, gobletSquat, legPress, isoSquatPins, legExtension, boxJump, trapBarJump, trapBarDeadlift
    case romanianDeadlift, hipThrust, kettlebellSwing, isoMidThighPull, reverseLunge, forwardLunge, splitSquatHold
    case splitSquatJump, lyingLegCurl, copenhagenHold, calfRaiseHold, hollowHold, pallofHold, cableWoodchop, medBallSlam
    case barbellBenchPress, dumbbellBenchPress, inclineDumbbellPress, pushUp, plyoPushUp, medBallChestPass, pushUpHold
    case chestFly, dips, pullUp, latPulldown, chinUpHold, barbellRow, dumbbellRow, seatedCableRow, invertedRow
    case dumbbellShoulderPress, pushPress, lateralRaise, facePull, bandPullApart
    case underhandChinUp, closeGripPushUp, bicepsCurl, hammerCurl, tricepsPushdown, overheadTricepsExtension
    // Home strength by area (docs/research/HOME_STRENGTH.md)
    case ankleEversionPress, ankleEversionBand, adductorSqueeze, bandAdduction, sideLyingAbduction, bandSideWalk
    case bridgeWalkout, slidingLegCurl, bandLegCurl

    public func title(in language: AppLanguage = .current) -> String {
        L10n.workouts(language).exercise(self)
    }
}

public enum StepSide: String, Codable, Sendable {
    case perSide, perLeg
}

/// What one repetition or the whole step is.
public enum StepWork: Sendable, Hashable {
    case minutes(ClosedRange<Int>)
    case seconds(ClosedRange<Int>)
    case meters(ClosedRange<Int>)
}

/// How hard, as the research prescribes it (WORKOUTS.md §5). Percentages are whole numbers.
public enum IntensityAnchor: Sendable, Hashable {
    /// Percent of maximal heart rate.
    case heartRate(ClosedRange<Int>)
    case heartRateBelow(Int)
    /// Percent of VIFT from the 30-15 IFT, for runs of `seconds`; shuttles over 40 m with turns.
    case vift(ClosedRange<Int>, seconds: Int, shuttle: Bool)
    /// Session or set effort on the 0–10 scale (CR-10).
    case effort(ClosedRange<Int>)
    case repsInReserve(ClosedRange<Int>)
    /// Percent of the player's own maximal effort, for build-up sprints.
    case percentEffort(ClosedRange<Int>)
    case maxIntent
    case talkTest
    case lowering(seconds: Int)
    case hold(seconds: Int)
    case cadence(ClosedRange<Int>)
}

public enum RestKind: String, Sendable, Hashable {
    case passive, walk, walkBack, easyJog, easySpin
}

public struct StepRest: Sendable, Hashable {
    public var seconds: ClosedRange<Int>
    public var kind: RestKind
    public var anchors: [IntensityAnchor]

    public init(_ seconds: ClosedRange<Int>, _ kind: RestKind = .passive, _ anchors: [IntensityAnchor] = []) {
        self.seconds = seconds
        self.kind = kind
        self.anchors = anchors
    }
}

/// One line of a protocol: "4 × 4 min at 90–95 % of max HR, 3 min easy jog between".
public struct WorkoutStep: Sendable, Hashable {
    public var exercise: Exercise
    public var sets: ClosedRange<Int>?
    public var reps: ClosedRange<Int>?
    public var work: StepWork?
    public var side: StepSide?
    public var anchors: [IntensityAnchor]
    /// Between repetitions (or bouts).
    public var rest: StepRest?
    /// Between sets or series.
    public var setRest: StepRest?

    public init(_ exercise: Exercise, sets: ClosedRange<Int>? = nil, reps: ClosedRange<Int>? = nil, _ work: StepWork? = nil,
                side: StepSide? = nil, _ anchors: [IntensityAnchor] = [], rest: StepRest? = nil, setRest: StepRest? = nil) {
        self.exercise = exercise
        self.sets = sets
        self.reps = reps
        self.work = work
        self.side = side
        self.anchors = anchors
        self.rest = rest
        self.setRest = setRest
    }

    /// A step counted in sets and reps only.
    public init(_ exercise: Exercise, sets: ClosedRange<Int>? = nil, reps: ClosedRange<Int>? = nil, side: StepSide? = nil,
                _ anchors: [IntensityAnchor], rest: StepRest? = nil, setRest: StepRest? = nil) {
        self.init(exercise, sets: sets, reps: reps, nil, side: side, anchors, rest: rest, setRest: setRest)
    }

    /// Foot contacts of a jump step, for the plyometric total.
    var contacts: Int {
        let count = (sets?.lowerBound ?? 1) * (reps?.lowerBound ?? 0)
        return side == nil ? count : count * 2
    }
}

/// When a workout may sit around matches (WORKOUTS.md §4.1); days *to* the next and *since* the last.
public struct MatchWindow: Sendable, Hashable {
    public var before: Int
    public var after: Int

    public init(before: Int, after: Int) {
        self.before = before
        self.after = after
    }
}

/// Whether a workout fits a team-training day (WORKOUTS.md §4.1, "Team day?").
public enum TeamDayRule: String, Sendable, Hashable {
    /// Not on team days.
    case no
    /// After the team session, or at least 6 hours apart (strength).
    case afterOrApart
    /// After the team session.
    case after
    /// After the team session, only when it had no sprints (R6, R7).
    case afterWithoutTeamSprints
    /// Hard intervals: only for players with at most one team session a week (product decision).
    case afterIfSingleTeamWeek
    /// Any time.
    case yes
}

/// How a workout counts against the in-season weekly caps (WORKOUTS.md §3.2 D).
public enum WorkoutCategory: String, Codable, Sendable, Hashable, CaseIterable {
    case lowerStrength, hardMetabolic, plyometrics, sprints, nordic, copenhagen, upperBody, core, easy, recovery
    case topUp, bodyArea
}

public enum WorkoutID: String, Codable, Sendable, CaseIterable, Identifiable {
    case easyRun, recoveryJog, fourByFour, fifteenFifteen, thirtyThirty, maxSpeed, acceleration, repeatedSprints
    case sprintIntervals, smallSidedGame, sprintEndurance
    case heavyLegs, minimalLegs, plyometrics, nordic, copenhagen, singleLeg, homeLegs, upperBody
    case coreCircuit, loadedTrunk
    case easySwim, easySpin, bikeFourByFour, bikeSprints, topUp, swimIntervals
    case mobility
    case ankleBalance, calfStrength, kneeStrength, backTrunk
    /// A run the player composed or a quick goal (MyRun.swift): not a library workout, never offered or limited.
    case ownRun
    /// A home strength session by area (HomeStrength.swift): built from the player's picks, not a library workout.
    case homeRoutine

    public var id: String { rawValue }

    /// The research's card code: "R3", "S5", "B1" for the body-area programmes.
    public var code: String {
        switch self {
        case .easyRun: "R1"
        case .recoveryJog: "R2"
        case .fourByFour: "R3"
        case .fifteenFifteen: "R4"
        case .thirtyThirty: "R5"
        case .maxSpeed: "R6"
        case .acceleration: "R7"
        case .repeatedSprints: "R8"
        case .sprintIntervals: "R9"
        case .smallSidedGame: "R10"
        case .sprintEndurance: "R11"
        case .heavyLegs: "S1"
        case .minimalLegs: "S2"
        case .plyometrics: "S3"
        case .nordic: "S4"
        case .copenhagen: "S5"
        case .singleLeg: "S6"
        case .homeLegs: "S7"
        case .upperBody: "S8"
        case .coreCircuit: "C1"
        case .loadedTrunk: "C2"
        case .easySwim: "X1"
        case .easySpin: "X2"
        case .bikeFourByFour: "X3"
        case .bikeSprints: "X4"
        case .topUp: "X5"
        case .swimIntervals: "X6"
        case .mobility: "M1"
        case .ankleBalance: "B1"
        case .calfStrength: "B2"
        case .kneeStrength: "B3"
        case .backTrunk: "B4"
        case .ownRun, .homeRoutine: ""
        }
    }

    public var workout: Workout { WorkoutCatalog.workout(self) }

    public func title(in language: AppLanguage = .current) -> String {
        L10n.workouts(language).workout(self).title
    }
}

/// A ready-made extra session.
public struct Workout: Sendable, Identifiable {
    public var id: WorkoutID
    public var activity: WorkoutActivity
    public var workoutClass: WorkoutClass
    public var category: WorkoutCategory
    /// Total minutes including warm-up.
    public var minutes: ClosedRange<Int>
    public var warmUp: [WorkoutStep]
    /// Main set per progression level, easiest first.
    public var levels: [[WorkoutStep]]
    public var coolDown: [WorkoutStep]
    /// Session effort the player should end up at; the progression gate compares the logged effort with it.
    public var targetEffort: ClosedRange<Int>
    public var weeklyMax: Int
    public var window: MatchWindow
    public var teamDay: TeamDayRule
    /// Regions this workout loads hard: a sore one keeps it out (WORKOUTS.md §3.3).
    public var regions: Set<BodyRegion>
    public var equipment: Set<WorkoutEquipment>
    /// Short citation, the same in every language.
    public var sources: String
    public var populations: [StudyPopulation]
    public var evidence: EvidenceLevel
    /// The existing activity kind the log and the weekly suggester count it as.
    public var logKind: ActivityKind
    /// NHE, Copenhagen, plyometrics and heavy strength: the first two sessions at the lowest level and
    /// only with ≥ 4 days to the match; after 14 days off, back to level 1 (WORKOUTS.md §3.5–3.6).
    public var isNovelEccentric: Bool
    /// Back to the first level (not one lower) after 14 days off.
    public var restartsAtFirstLevel: Bool
    /// Listed in the "Body areas" section: general strength and balance programmes for everyone.
    public var isBodyArea: Bool

    public var title: String { id.title() }

    /// Distances come from the 30-15 IFT result when there is one.
    public var usesVIFT: Bool {
        levels.joined().contains { step in step.anchors.contains { if case .vift = $0 { true } else { false } } }
    }

    public var usesHeartRate: Bool {
        (warmUp + levels.joined() + coolDown).contains { step in
            (step.anchors + (step.rest?.anchors ?? [])).contains {
                switch $0 {
                case .heartRate, .heartRateBelow: true
                default: false
                }
            }
        }
    }
}

public enum WorkoutCatalog {
    public static let all: [Workout] = WorkoutID.allCases.filter { $0 != .ownRun && $0 != .homeRoutine }.map(make)

    public static func workout(_ id: WorkoutID) -> Workout {
        all.first { $0.id == id } ?? make(id)
    }

    /// The general strength and balance programmes of the "Body areas" section (PAIN.md §4.4).
    public static let bodyAreas: [WorkoutID] = [.ankleBalance, .copenhagen, .nordic, .calfStrength, .kneeStrength, .backTrunk]

    /// R7-lite: up to six short flat accelerations, full rest (WORKOUTS.md R7; MD-2 by product decision).
    public static let speedLite: [WorkoutStep] = [
        WorkoutStep(.flatAcceleration, reps: 4...6, .meters(10...20), [.maxIntent], rest: StepRest(90...120, .walkBack)),
    ]

    /// R6-lite: two or three flying runs, a 20 m build-up and then 10 to 20 m flat out, full rest (WORKOUTS.md R6; MD-2 by
    /// product decision P17, Dec 2026). Elite clubs are seen doing one short top-speed exposure this close to a match
    /// (Buchheit 2023, observational); the dose is the app's choice. After R6's own warm-up with its build-ups, and only
    /// for a player past R6's first level (`WorkoutRules.flyingLiteMinLevel`).
    public static let flyingLite: [WorkoutStep] = [
        WorkoutStep(.flyingSprint, reps: 2...3, .meters(10...20), [.maxIntent], rest: StepRest(180...180, .walkBack)),
    ]

    /// Nordic maintenance once the build-up is done: 2 × 5, once a week (WORKOUTS.md S4).
    public static let nordicMaintenance: [WorkoutStep] = [
        WorkoutStep(.nordic, sets: 2...2, reps: 5...5, [.lowering(seconds: 3)], setRest: StepRest(60...90)),
    ]

    // Shared warm-up W (WORKOUTS.md §4).
    static let warmUp = [
        WorkoutStep(.easyJogOrBike, .minutes(8...10), [.effort(2...3)]),
        WorkoutStep(.dynamicDrills, .minutes(5...5)),
    ]
    static let warmUpShort = [
        WorkoutStep(.easyJogOrBike, .minutes(5...5), [.effort(2...3)]),
        WorkoutStep(.dynamicDrills, .minutes(3...3)),
    ]
    static let warmUpRuns = warmUp + [
        WorkoutStep(.progressiveRuns, reps: 3...3, .meters(60...60)),
    ]
    static let coolDown = [WorkoutStep(.easyCoolDown, .minutes(5...10), [.effort(1...2)])]
    static let walkDown = [WorkoutStep(.walk, .minutes(5...5))]
    static let spinDown = [WorkoutStep(.easySpin, .minutes(5...5), [.effort(1...2)])]

    static func make(_ id: WorkoutID) -> Workout {
        func w(_ activity: WorkoutActivity, _ cls: WorkoutClass, _ category: WorkoutCategory, _ minutes: ClosedRange<Int>,
               warmUp: [WorkoutStep] = [], _ levels: [[WorkoutStep]], coolDown: [WorkoutStep] = [],
               effort: ClosedRange<Int>, weekly: Int, window: MatchWindow, team: TeamDayRule,
               regions: Set<BodyRegion>, equipment: Set<WorkoutEquipment> = [], sources: String,
               populations: [StudyPopulation] = [], evidence: EvidenceLevel, log: ActivityKind,
               novel: Bool = false, restart: Bool = false, bodyArea: Bool = false) -> Workout {
            Workout(id: id, activity: activity, workoutClass: cls, category: category, minutes: minutes, warmUp: warmUp,
                    levels: levels, coolDown: coolDown, targetEffort: effort, weeklyMax: weekly, window: window,
                    teamDay: team, regions: regions, equipment: equipment, sources: sources, populations: populations,
                    evidence: evidence, logKind: log, isNovelEccentric: novel, restartsAtFirstLevel: restart,
                    isBodyArea: bodyArea)
        }
        let hard = MatchWindow(before: 3, after: 3)
        let legs: Set<BodyRegion> = [.ankle, .calf, .knee, .hamstring, .groin, .hip]
        let jog70 = StepRest(180...180, .easyJog, [.heartRate(70...70)])
        switch id {
        case .ownRun:
            // Only what the log, the load and the sessions list need of a workout: the content is the player's.
            return w(.running, .easy, .easy, 0...0, [[]], effort: 3...6, weekly: 0, window: MatchWindow(before: 0, after: 0),
                     team: .no, regions: [], sources: "", evidence: .d, log: .easyRun)
        case .homeRoutine:
            // As `ownRun`: the steps come from `HomeRoutine`, the rules from `HomeStrengthPlanning`.
            return w(.gym, .lowLeg, .bodyArea, 15...20, [[]], effort: HomeStrength.targetEffort, weekly: HomeStrength.weeklySessions,
                     window: MatchWindow(before: 2, after: 2), team: .after, regions: [], sources: "", evidence: .d,
                     log: .gymUpperCore)
        // MARK: Running
        case .easyRun:
            return w(.running, .easy, .easy, 39...59, warmUp: warmUpShort,
                     (0...4).map { [WorkoutStep(.easyRun, .minutes((25 + 5 * $0)...(25 + 5 * $0)), [.heartRate(60...75), .effort(3...4), .talkTest])] },
                     coolDown: walkDown, effort: 3...4, weekly: 2, window: MatchWindow(before: 2, after: 2), team: .no,
                     regions: [.ankle, .calf], sources: "Helgerud 2007", populations: [.nonFootball], evidence: .c, log: .easyRun)
        case .recoveryJog:
            return w(.running, .recovery, .recovery, 20...30,
                     [[WorkoutStep(.recoveryJog, .minutes(15...25), [.heartRateBelow(65), .effort(2...3)]),
                       WorkoutStep(.hipStretches, .minutes(5...5))]],
                     effort: 2...3, weekly: 2, window: MatchWindow(before: 2, after: 1), team: .no,
                     regions: legs, sources: "Van Hooren & Peake 2018", evidence: .c, log: .easyRun)
        case .fourByFour:
            return w(.running, .hardMetabolic, .hardMetabolic, 43...50, warmUp: warmUpRuns,
                     [3, 4].map { [WorkoutStep(.hardRun, sets: $0...$0, .minutes(4...4), [.heartRate(90...95), .effort(8...8)], rest: jog70)] },
                     coolDown: coolDown, effort: 7...8, weekly: 1, window: hard, team: .afterIfSingleTeamWeek,
                     regions: [.hamstring, .calf, .ankle], sources: "Helgerud 2001; Helgerud 2007",
                     populations: [.youth, .nonFootball], evidence: .a, log: .intervals)
        case .fifteenFifteen:
            let plan: [(Int, Int, Int)] = [(2, 6, 95), (2, 8, 95), (3, 8, 95), (3, 10, 95), (3, 10, 100)]
            return w(.running, .hardMetabolic, .hardMetabolic, 40...60, warmUp: warmUpRuns,
                     plan.map { series, minutes, percent in
                         [WorkoutStep(.run15, sets: series...series, .minutes(minutes...minutes),
                                      [.vift(percent...percent, seconds: 15, shuttle: false), .effort(8...9)],
                                      setRest: StepRest(180...180, .walk))]
                     },
                     coolDown: coolDown, effort: 8...9, weekly: 1, window: hard, team: .afterIfSingleTeamWeek,
                     regions: [.hamstring, .calf, .ankle], sources: "Dupont 2004; Buchheit 2008",
                     populations: [.pro, .youth], evidence: .b, log: .intervals)
        case .thirtyThirty:
            return w(.running, .hardMetabolic, .hardMetabolic, 43...51, warmUp: warmUpRuns,
                     [8, 10, 12].map { [WorkoutStep(.shuttle30, sets: 2...2, .minutes($0...$0),
                                                    [.vift(90...93, seconds: 30, shuttle: true), .effort(8...8)],
                                                    setRest: StepRest(180...180, .walk))] },
                     coolDown: coolDown, effort: 8...8, weekly: 1, window: hard, team: .afterIfSingleTeamWeek,
                     regions: [.groin, .hamstring, .knee, .ankle, .calf, .hip], sources: "Buchheit (30-15 IFT guidance)",
                     evidence: .c, log: .intervals)
        case .maxSpeed:
            let levels: [[WorkoutStep]] = [
                [WorkoutStep(.flyingSprint, reps: 3...3, .meters(30...30), [.percentEffort(90...95)], rest: StepRest(120...180, .walkBack))],
                [WorkoutStep(.flyingSprint, reps: 4...4, .meters(30...30), [.maxIntent], rest: StepRest(120...180, .walkBack))],
                [WorkoutStep(.flyingSprint, reps: 5...5, .meters(40...40), [.maxIntent], rest: StepRest(120...180, .walkBack))],
            ]
            return w(.running, .hardNeuromuscular, .sprints, 35...41,
                     warmUp: warmUpRuns + [WorkoutStep(.buildUps, reps: 4...4, .meters(20...20), [.percentEffort(70...85)])],
                     levels, coolDown: coolDown, effort: 5...7, weekly: 1, window: hard, team: .afterWithoutTeamSprints,
                     regions: [.hamstring, .calf, .ankle, .knee, .hip], sources: "Rumpf 2016; Mendiguchia 2020",
                     evidence: .b, log: .intervals)
        case .acceleration:
            // 10, 10 and 12 sprints in all (protocol: 10–12).
            let levels: [[WorkoutStep]] = [(6, 4, 10), (7, 3, 15), (8, 4, 20)].map { hills, free, metres in
                [WorkoutStep(.hillSprint, reps: hills...hills, .meters(metres...metres), [.maxIntent], rest: StepRest(60...90, .walkBack)),
                 WorkoutStep(.freeSprint, reps: free...free, .meters(metres...metres), [.maxIntent], rest: StepRest(60...90, .walkBack))]
            }
            return w(.running, .hardNeuromuscular, .sprints, 34...39, warmUp: warmUp, levels, coolDown: coolDown,
                     effort: 5...7, weekly: 1, window: hard, team: .afterWithoutTeamSprints,
                     regions: [.hamstring, .groin, .calf, .ankle, .knee, .hip], equipment: [.hillOrSled],
                     sources: "Nicholson 2021", evidence: .a, log: .intervals)
        case .repeatedSprints:
            let levels: [[WorkoutStep]] = [(2, 20), (3, 20), (3, 30)].map { sets, metres in
                [WorkoutStep(.repeatedSprint, sets: sets...sets, reps: 6...6, .meters(metres...metres), [.maxIntent, .effort(9...9)],
                             rest: StepRest(15...20), setRest: StepRest(240...300, .walk))]
            }
            return w(.running, .hardMetabolic, .hardMetabolic, 34...41, warmUp: warmUpRuns, levels, coolDown: coolDown,
                     effort: 8...9, weekly: 1, window: hard, team: .afterIfSingleTeamWeek,
                     regions: [.hamstring, .calf, .ankle, .knee, .hip], sources: "Taylor 2015; Bishop 2011",
                     evidence: .a, log: .intervals)
        case .sprintIntervals:
            return w(.running, .hardMetabolic, .hardMetabolic, 34...42, warmUp: warmUp,
                     [4, 5, 6].map { [WorkoutStep(.uphillRun, reps: $0...$0, .seconds(30...30), [.effort(9...10)],
                                                  rest: StepRest(180...240, .walk))] },
                     coolDown: coolDown, effort: 9...10, weekly: 1, window: hard, team: .afterIfSingleTeamWeek,
                     regions: legs, equipment: [.hillOrSled], sources: "Gist 2014", populations: [.nonFootball],
                     evidence: .a, log: .intervals)
        case .sprintEndurance:
            // R11 (decided 19 Dec 2026, P18): 6 to 8 runs of 20 s all out with 2 min rest, from the short end up. The dose is
            // Iaia 2015 (13 young professionals, three sessions a week for three weeks); Mohr & Krustrup 2016 ran 30-s
            // bouts with 150 s rest in 18 university players. Only in a preparation plan and never with a sore hamstring;
            // once a week is the app's cap (D, `WorkoutRules.evaluate`).
            return w(.running, .hardMetabolic, .hardMetabolic, 34...42, warmUp: warmUpRuns,
                     [6, 7, 8].map { [WorkoutStep(.allOutRun, reps: $0...$0, .seconds(20...20), [.maxIntent, .effort(10...10)],
                                                  rest: StepRest(120...120, .walk))] },
                     coolDown: coolDown, effort: 9...10, weekly: 1, window: hard, team: .afterIfSingleTeamWeek,
                     regions: [.hamstring, .calf, .ankle, .knee, .hip, .groin], sources: "Iaia 2015; Mohr & Krustrup 2016",
                     populations: [.pro], evidence: .b, log: .intervals)
        case .smallSidedGame:
            return w(.running, .hardMetabolic, .hardMetabolic, 35...60, warmUp: warmUp,
                     [[WorkoutStep(.smallSidedGame, sets: 4...4, .minutes(4...4), [.heartRate(90...95), .effort(7...8)],
                                   rest: StepRest(180...180, .easyJog))]],
                     coolDown: coolDown, effort: 7...8, weekly: 1, window: hard, team: .no,
                     regions: legs, equipment: [.group], sources: "Impellizzeri 2006; Moran 2019",
                     populations: [.youth], evidence: .a, log: .intervals)

        // MARK: Strength and gym
        case .heavyLegs:
            let levels: [[WorkoutStep]] = [3...3, 1...2].map { rir in
                [WorkoutStep(.squat, sets: 4...4, reps: 4...4, [.repsInReserve(rir)], setRest: StepRest(180...180)),
                 WorkoutStep(.splitSquatRearFoot, sets: 3...3, reps: 6...6, side: .perLeg, [.repsInReserve(rir)], setRest: StepRest(120...120)),
                 WorkoutStep(.nordic, sets: 2...2, reps: 4...6, [.lowering(seconds: 3)]),
                 WorkoutStep(.standingCalfRaise, sets: 3...3, reps: 8...10, [.repsInReserve(rir)])]
            }
            return w(.gym, .hardNeuromuscular, .lowerStrength, 45...50,
                     warmUp: warmUp + [WorkoutStep(.warmUpSets, sets: 2...2)], levels,
                     effort: 7...8, weekly: 2, window: hard, team: .afterOrApart,
                     regions: [.lowerBack, .knee, .hamstring, .calf, .hip], equipment: [.gym],
                     sources: "Helgerud 2011; Wisløff 2004", populations: [.pro], evidence: .b, log: .gymStrength, novel: true)
        case .minimalLegs:
            return w(.gym, .hardNeuromuscular, .lowerStrength, 20...25,
                     warmUp: warmUpShort + [WorkoutStep(.warmUpSets, sets: 2...2)],
                     [[WorkoutStep(.squat, sets: 2...2, reps: 3...5, [.repsInReserve(2...2)], setRest: StepRest(180...180)),
                       WorkoutStep(.splitSquat, sets: 1...2, reps: 6...6, side: .perLeg, [.repsInReserve(2...2)]),
                       WorkoutStep(.nordic, sets: 1...2, reps: 5...5, [.lowering(seconds: 3)])]],
                     effort: 6...7, weekly: 1, window: hard, team: .afterOrApart,
                     regions: [.lowerBack, .knee, .hamstring, .hip], equipment: [.gym],
                     sources: "Rønnestad 2011; Spiering 2021", populations: [.pro], evidence: .b, log: .gymStrength, novel: true)
        case .plyometrics:
            let betweenSets = StepRest(30...60)
            // About +10 % foot contacts a level (S3): 49, 53, 58, 63, 71, 79, 87; single-leg hops come last.
            let doses: [(broad: Int, lateral: Int, pogo: (sets: Int, reps: Int), singleLeg: Int)] = [
                (2, 2, (1, 10), 0), (3, 2, (1, 10), 0), (3, 2, (1, 15), 0), (3, 2, (2, 10), 0),
                (3, 3, (2, 10), 0), (3, 3, (2, 10), 1), (3, 3, (2, 10), 2),
            ]
            let levels: [[WorkoutStep]] = doses.map { dose in
                [WorkoutStep(.countermovementJump, sets: 3...3, reps: 5...5, [.maxIntent], setRest: betweenSets),
                 WorkoutStep(.broadJump, sets: dose.broad...dose.broad, reps: 4...4, [.maxIntent], setRest: betweenSets),
                 WorkoutStep(.lateralBound, sets: dose.lateral...dose.lateral, reps: 4...4, side: .perSide, [.maxIntent],
                             setRest: betweenSets),
                 WorkoutStep(.pogoHops, sets: dose.pogo.sets...dose.pogo.sets, reps: dose.pogo.reps...dose.pogo.reps,
                             setRest: betweenSets)]
                    + (dose.singleLeg == 0 ? [] : [WorkoutStep(.singleLegHop, sets: dose.singleLeg...dose.singleLeg, reps: 4...4,
                                                               side: .perLeg, [.maxIntent], setRest: betweenSets)])
            }
            return w(.gym, .hardNeuromuscular, .plyometrics, 26...32,
                     warmUp: warmUp + [WorkoutStep(.submaxJumps, sets: 2...2, reps: 5...5)], levels,
                     effort: 5...7, weekly: 2, window: hard, team: .after,
                     regions: [.knee, .ankle, .calf, .hamstring, .hip], sources: "van de Hoef 2020; Ramirez-Campillo 2022",
                     evidence: .a, log: .gymStrength, novel: true, restart: true)
        case .nordic:
            let levels: [[WorkoutStep]] = [(2, 4), (2, 5), (3, 5), (3, 6)].map { sets, reps in
                [WorkoutStep(.nordic, sets: sets...sets, reps: reps...reps, [.lowering(seconds: 3)], setRest: StepRest(60...90))]
            }
            return w(.gym, .hardNeuromuscular, .nordic, 11...13, warmUp: warmUpShort, levels,
                     effort: 4...6, weekly: 2, window: hard, team: .after,
                     regions: [.hamstring, .knee], equipment: [.partnerOrAnchor],
                     sources: "van der Horst 2015; Cuthbert 2020; Impellizzeri 2021", evidence: .a, log: .gymStrength,
                     novel: true, restart: true, bodyArea: true)
        case .copenhagen:
            let levels: [[WorkoutStep]] = [
                [WorkoutStep(.sideLyingAdduction, sets: 2...2, reps: 8...8, side: .perSide, [.lowering(seconds: 3)])],
                [WorkoutStep(.copenhagenShort, sets: 1...1, reps: 5...5, side: .perSide, [.lowering(seconds: 3)])],
                [WorkoutStep(.copenhagenShort, sets: 2...2, reps: 8...10, side: .perSide, [.lowering(seconds: 3)])],
                [WorkoutStep(.copenhagenLong, sets: 1...1, reps: 5...5, side: .perSide, [.lowering(seconds: 3)])],
                [WorkoutStep(.copenhagenLong, sets: 2...2, reps: 8...10, side: .perSide, [.lowering(seconds: 3)])],
            ]
            return w(.gym, .lowLeg, .copenhagen, 1...5, levels, effort: 3...5, weekly: 1,
                     window: MatchWindow(before: 2, after: 2), team: .yes, regions: [.groin, .hip], equipment: [.bench],
                     sources: "Harøy 2019; Ishøi 2016", populations: [.semiPro, .youth], evidence: .a, log: .gymUpperCore,
                     novel: true, restart: true, bodyArea: true)
        case .singleLeg:
            let levels: [[WorkoutStep]] = [3...3, 1...2].map { rir in
                [WorkoutStep(.splitSquatRearFoot, sets: 3...3, reps: 6...8, side: .perLeg, [.repsInReserve(rir)], setRest: StepRest(90...90)),
                 WorkoutStep(.singleLegDeadlift, sets: 3...3, reps: 8...8, side: .perLeg, [.repsInReserve(rir)], setRest: StepRest(90...90)),
                 WorkoutStep(.stepUp, sets: 2...2, reps: 8...8, side: .perLeg, setRest: StepRest(90...90)),
                 WorkoutStep(.singleLegCalfRaise, sets: 2...2, reps: 12...12, side: .perLeg, setRest: StepRest(90...90))]
            }
            return w(.gym, .hardNeuromuscular, .lowerStrength, 35...40, warmUp: warmUp, levels,
                     effort: 7...7, weekly: 2, window: hard, team: .afterOrApart,
                     regions: [.knee, .ankle, .calf, .hamstring, .hip], sources: "Speirs 2016",
                     populations: [.youth, .nonFootball], evidence: .a, log: .gymStrength, novel: true)
        case .homeLegs:
            let levels: [[WorkoutStep]] = [2...2, 3...3].map { rounds in
                [WorkoutStep(.splitSquat, sets: rounds, reps: 10...15, side: .perLeg, [.lowering(seconds: 3)]),
                 WorkoutStep(.singleLegBridge, sets: rounds, reps: 10...12, side: .perLeg),
                 WorkoutStep(.nordic, sets: rounds, reps: 4...5, [.lowering(seconds: 3)]),
                 WorkoutStep(.sideLyingAdduction, sets: rounds, reps: 8...10, side: .perSide),
                 WorkoutStep(.singleLegCalfRaise, sets: rounds, reps: 15...15, side: .perLeg),
                 WorkoutStep(.squatJump, sets: rounds, reps: 5...5, [.maxIntent], setRest: StepRest(60...90))]
            }
            return w(.gym, .hardNeuromuscular, .lowerStrength, 34...44, warmUp: warmUp, levels,
                     effort: 5...7, weekly: 2, window: hard, team: .afterOrApart,
                     regions: [.knee, .hamstring, .groin, .calf, .ankle, .hip],
                     sources: "Lauersen 2014; Lauersen 2018; Thorborg 2017", evidence: .a, log: .gymStrength)
        case .upperBody:
            return w(.gym, .lowLeg, .upperBody, 41...41,
                     warmUp: [WorkoutStep(.armShoulderWarmUp, .minutes(5...5))],
                     [[WorkoutStep(.benchPress, sets: 3...3, reps: 6...10, [.repsInReserve(1...3)], setRest: StepRest(90...120)),
                       WorkoutStep(.row, sets: 3...3, reps: 8...10, [.repsInReserve(1...3)], setRest: StepRest(90...120)),
                       WorkoutStep(.chinUp, sets: 3...3, reps: 5...8, [.repsInReserve(1...3)], setRest: StepRest(90...120)),
                       WorkoutStep(.overheadPress, sets: 2...2, reps: 8...8, [.repsInReserve(1...3)], setRest: StepRest(90...120)),
                       WorkoutStep(.coreCircuit, .minutes(10...10))]],
                     effort: 6...7, weekly: 2, window: MatchWindow(before: 2, after: 1), team: .yes,
                     regions: [.other], sources: "Bull 2020 (WHO); Wong 2010", populations: [.pro], evidence: .c, log: .gymUpperCore)

        // MARK: Core
        case .coreCircuit:
            let levels: [[WorkoutStep]] = [(2, 30, 20), (3, 30, 30), (3, 45, 30)].map { rounds, plank, side in
                [WorkoutStep(.frontPlank, sets: rounds...rounds, .seconds(plank...plank)),
                 WorkoutStep(.sidePlank, sets: rounds...rounds, .seconds(side...side), side: .perSide),
                 WorkoutStep(.birdDog, sets: rounds...rounds, reps: 6...8, side: .perSide, [.hold(seconds: 3)]),
                 WorkoutStep(.deadBug, sets: rounds...rounds, reps: 8...8, side: .perSide),
                 WorkoutStep(.singleLegBalance, sets: rounds...rounds, .seconds(30...30), side: .perLeg, rest: StepRest(30...30))]
            }
            return w(.core, .lowLeg, .core, 15...24, levels, effort: 4...5, weekly: 3,
                     window: MatchWindow(before: 2, after: 1), team: .yes, regions: [],
                     sources: "Reed 2012; Luo 2022; Lauersen 2014", evidence: .c, log: .gymUpperCore)
        case .loadedTrunk:
            return w(.core, .lowLeg, .core, 18...18,
                     [[WorkoutStep(.pallofPress, sets: 3...3, reps: 8...8, side: .perSide),
                       WorkoutStep(.suitcaseCarry, sets: 3...3, .meters(20...20), side: .perSide),
                       WorkoutStep(.rollout, sets: 3...3, reps: 6...8),
                       WorkoutStep(.rotationalThrow, sets: 3...3, reps: 5...5, side: .perSide)]],
                     effort: 6...7, weekly: 1, window: MatchWindow(before: 2, after: 1), team: .yes,
                     regions: [.lowerBack], equipment: [.gym], sources: "Hibbs 2008; Prieske 2016",
                     populations: [.youth], evidence: .c, log: .gymUpperCore)

        // MARK: Swimming and cycling
        case .easySwim:
            return w(.swimming, .recovery, .recovery, 25...35,
                     [[WorkoutStep(.easySwim, .minutes(20...30), [.effort(2...3)]),
                       WorkoutStep(.waterWalking, .minutes(5...5))]],
                     effort: 2...3, weekly: 2, window: MatchWindow(before: 2, after: 1), team: .no,
                     regions: [.other], equipment: [.pool], sources: "Van Hooren & Peake 2018", evidence: .d, log: .swimming)
        case .swimIntervals:
            return w(.swimming, .hardMetabolic, .hardMetabolic, 30...35,
                     warmUp: [WorkoutStep(.easySwim, .meters(300...300), [.effort(2...3)])],
                     [8, 10, 12].map { [WorkoutStep(.hardSwim, reps: $0...$0, .meters(50...50), [.effort(7...8)], rest: StepRest(30...30))] },
                     coolDown: [WorkoutStep(.easySwim, .meters(200...200), [.effort(1...2)])],
                     effort: 7...8, weekly: 1, window: hard, team: .no,
                     regions: [.other], equipment: [.pool], sources: "Magel 1975; Tanaka 1994",
                     populations: [.nonFootball], evidence: .b, log: .swimming)
        case .easySpin:
            return w(.cycling, .recovery, .recovery, 20...40,
                     [[WorkoutStep(.easySpin, .minutes(20...40), [.heartRateBelow(70), .effort(2...3), .cadence(80...95)])]],
                     effort: 2...3, weekly: 3, window: MatchWindow(before: 2, after: 1), team: .no,
                     regions: [.knee], equipment: [.bike], sources: "Wilson 2012; Van Hooren & Peake 2018",
                     populations: [.nonFootball], evidence: .c, log: .cycling)
        case .bikeFourByFour:
            return w(.cycling, .hardMetabolic, .hardMetabolic, 34...41,
                     warmUp: [WorkoutStep(.easySpin, .minutes(10...10), [.effort(2...3)])],
                     [3, 4].map { [WorkoutStep(.hardBike, sets: $0...$0, .minutes(4...4), [.heartRate(90...95), .effort(8...8)],
                                               rest: StepRest(180...180, .easySpin))] },
                     coolDown: spinDown, effort: 7...8, weekly: 1, window: hard, team: .afterIfSingleTeamWeek,
                     regions: [.knee], equipment: [.bike], sources: "Helgerud 2001; Helgerud 2007; Wilson 2012",
                     populations: [.youth, .nonFootball], evidence: .a, log: .cycling)
        case .bikeSprints:
            return w(.cycling, .hardMetabolic, .hardMetabolic, 23...37,
                     warmUp: [WorkoutStep(.easySpin, .minutes(8...8), [.effort(2...3)])],
                     [3, 4, 5, 6].map { [WorkoutStep(.bikeSprint, reps: $0...$0, .seconds(30...30), [.maxIntent, .effort(9...10)],
                                                     rest: StepRest(240...240, .easySpin))] },
                     coolDown: spinDown, effort: 8...9, weekly: 1, window: hard, team: .afterIfSingleTeamWeek,
                     regions: [.knee], equipment: [.bike], sources: "Gist 2014", populations: [.nonFootball],
                     evidence: .a, log: .cycling)
        case .topUp:
            return w(.cycling, .topUp, .topUp, 42...42, warmUp: warmUp,
                     [[WorkoutStep(.hardMinute, reps: 6...8, .minutes(1...1), [.effort(7...7), .heartRate(85...90)],
                                   rest: StepRest(60...60, .easySpin)),
                       WorkoutStep(.strides, reps: 4...4, .meters(20...20), [.percentEffort(80...90)])]],
                     coolDown: coolDown, effort: 6...7, weekly: 1, window: MatchWindow(before: 4, after: 1), team: .no,
                     regions: Set(BodyRegion.allCases), equipment: [.bike], sources: "Martín-García 2018",
                     populations: [.pro], evidence: .b, log: .cycling)

        // MARK: Mobility
        case .mobility:
            return w(.mobility, .recovery, .recovery, 10...20,
                     [[WorkoutStep(.hipStretches, .minutes(3...5)),
                       WorkoutStep(.thoracicRotation, reps: 8...8, side: .perSide),
                       WorkoutStep(.ankleMobility, reps: 10...10, side: .perLeg),
                       WorkoutStep(.gluteBridge, sets: 2...2, reps: 10...12),
                       WorkoutStep(.legSwings, reps: 10...10, side: .perLeg)]],
                     effort: 1...2, weekly: 3, window: MatchWindow(before: 1, after: 1), team: .yes,
                     regions: [], sources: "Lauersen 2014", evidence: .d, log: .mobility)

        // MARK: Body areas (PAIN.md §3), general strength and balance
        // Lengths are the watch plan's with 30-s rests between sets (G14, `GuidedPlanner.bodyAreaSetRest`).
        case .ankleBalance:
            let levels: [[WorkoutStep]] = [
                [WorkoutStep(.oneLegStance, sets: 2...2, .seconds(30...60), side: .perLeg),
                 WorkoutStep(.oneLegStanceEyesClosed, sets: 2...2, .seconds(30...30), side: .perLeg),
                 WorkoutStep(.calfRaise, sets: 2...2, reps: 15...15)],
                [WorkoutStep(.oneLegStance, sets: 2...2, .seconds(30...60), side: .perLeg),
                 WorkoutStep(.oneLegStanceEyesClosed, sets: 2...2, .seconds(30...30), side: .perLeg),
                 WorkoutStep(.oneLegStanceCushion, sets: 2...2, .seconds(30...60), side: .perLeg),
                 WorkoutStep(.singleLegCalfRaise, sets: 2...2, reps: 10...10, side: .perLeg)],
                [WorkoutStep(.oneLegStanceEyesClosed, sets: 2...2, .seconds(30...30), side: .perLeg),
                 WorkoutStep(.oneLegStanceCushion, sets: 2...2, .seconds(30...60), side: .perLeg),
                 WorkoutStep(.singleLegCalfRaise, sets: 2...2, reps: 10...10, side: .perLeg),
                 WorkoutStep(.smallHops, sets: 2...2, reps: 10...10, side: .perLeg)],
            ]
            return w(.mobility, .recovery, .bodyArea, 10...15, levels, effort: 2...3, weekly: 3,
                     window: MatchWindow(before: 2, after: 1), team: .yes, regions: [.ankle],
                     sources: "Hupperets 2009; Doherty 2017", evidence: .b, log: .mobility, bodyArea: true)
        case .calfStrength:
            let levels: [[WorkoutStep]] = [
                [WorkoutStep(.calfRaise, sets: 3...3, reps: 10...15),
                 WorkoutStep(.singleLegCalfRaise, sets: 3...3, reps: 10...10, side: .perLeg),
                 WorkoutStep(.seatedCalfRaise, sets: 3...3, reps: 10...10)],
                [WorkoutStep(.stepCalfRaise, sets: 3...3, reps: 15...15, side: .perLeg),
                 WorkoutStep(.slowLowering, sets: 3...3, reps: 15...15, [.lowering(seconds: 3)]),
                 WorkoutStep(.seatedCalfRaise, sets: 3...3, reps: 15...15),
                 WorkoutStep(.reboundCalfRaise, sets: 3...3, reps: 20...20)],
            ]
            return w(.gym, .lowLeg, .bodyArea, 12...21, levels, effort: 3...5, weekly: 3,
                     window: MatchWindow(before: 2, after: 2), team: .yes, regions: [.calf, .ankle],
                     sources: "Silbernagel 2007; Beyer 2015", evidence: .c, log: .gymUpperCore, bodyArea: true)
        case .kneeStrength:
            let levels: [[WorkoutStep]] = [(30, 2, 8), (45, 3, 10)].map { hold, sets, reps in
                [WorkoutStep(.wallSit, sets: 4...4, .seconds(hold...hold)),
                 WorkoutStep(.splitSquat, sets: sets...sets, reps: reps...reps, side: .perLeg, [.lowering(seconds: 3)]),
                 WorkoutStep(.stepDown, sets: 2...2, reps: reps...reps, side: .perLeg)]
            }
            return w(.gym, .lowLeg, .bodyArea, 11...15, levels, effort: 4...6, weekly: 2,
                     window: hard, team: .afterOrApart, regions: [.knee],
                     sources: "Breda 2021; Thorborg 2017", evidence: .d, log: .gymUpperCore, bodyArea: true)
        case .backTrunk:
            let levels: [[WorkoutStep]] = [(12, 8, 20), (15, 10, 30)].map { bridge, birdDog, plank in
                [WorkoutStep(.catCamel, reps: 10...10),
                 WorkoutStep(.gluteBridge, sets: 2...2, reps: bridge...bridge),
                 WorkoutStep(.birdDog, sets: 2...2, reps: birdDog...birdDog, side: .perSide),
                 WorkoutStep(.sidePlank, sets: 2...2, .seconds(plank...plank), side: .perSide)]
            }
            return w(.core, .recovery, .bodyArea, 9...10, levels, effort: 2...4, weekly: 3,
                     window: MatchWindow(before: 2, after: 1), team: .yes, regions: [.lowerBack],
                     sources: "Saragiotto 2016; NICE NG59", evidence: .d, log: .mobility, bodyArea: true)
        }
    }
}
