import Foundation

// Mobility and yoga sets (docs/research/MOBILITY_YOGA.md, docs/MOBILITY.md): the exercise catalogue (§2), the
// body-area and whole sets (§3.2–3.3) with their length from the §3.1 formula, and the pain gate that only leaves
// exercises out (§5.3). Doses are the research's numbers; the tempo of the dynamic exercises, the 5-s side switch,
// the 15-s move and which areas an exercise touches besides its own section are app defaults (D).

/// The nine body areas of the "by body area" sets.
public enum MobilityArea: String, Codable, CaseIterable, Sendable, Identifiable {
    case hips, groin, hamstrings, calvesAnkles, quads, lowerBack, thoracic, shoulders, neck

    public var id: String { rawValue }

    /// Pain-log areas that keep this area out today (§5.3); empty: the pain log has no such area.
    public var painRegions: Set<BodyRegion> {
        switch self {
        case .hips: [.hip, .groin]
        case .groin: [.groin]
        case .hamstrings: [.hamstring]
        case .calvesAnkles: [.calf, .ankle]
        case .quads: [.knee]
        case .lowerBack: [.lowerBack]
        case .thoracic, .shoulders, .neck: []
        }
    }

    public func title(in language: AppLanguage = .current) -> String { L10n.mobility(language).area(self) }
}

public enum MobilityKind: String, Codable, Sendable, CaseIterable {
    case dynamic, staticHold, pnf, yoga, breathing, roller
}

/// One breath, seconds per phase.
public struct BreathPattern: Sendable, Hashable {
    public var inhale: Int
    public var holdIn: Int
    public var exhale: Int
    public var holdOut: Int

    public init(inhale: Int, holdIn: Int = 0, exhale: Int, holdOut: Int = 0) {
        self.inhale = inhale
        self.holdIn = holdIn
        self.exhale = exhale
        self.holdOut = holdOut
    }

    public var seconds: Int { inhale + holdIn + exhale + holdOut }

    /// BR1: 6 breaths a minute (Laborde 2019).
    public static let slow = BreathPattern(inhale: 4, exhale: 6)
    public static let longExhale = BreathPattern(inhale: 4, exhale: 8)
    public static let box = BreathPattern(inhale: 4, holdIn: 4, exhale: 4, holdOut: 4)
}

/// What one block of an exercise is (§2.0 "Dávka").
public enum MobilityWork: Sendable, Hashable {
    case hold(Int)
    /// Repetitions at the app's tempo, seconds each (D): the watch runs them as a timed block.
    case reps(Int, tempo: Double)
    /// Contract–relax: press, let go, stretch (P4).
    case pnf(contract: Int, relax: Int, stretch: Int)
    case breaths(Int, BreathPattern)

    /// w in §3.1: the length of one block in seconds.
    public var seconds: Int {
        switch self {
        case .hold(let seconds): seconds
        case .reps(let count, let tempo): Int((Double(count) * tempo).rounded())
        case .pnf(let contract, let relax, let stretch): contract + relax + stretch
        case .breaths(let count, let pattern): count * pattern.seconds
        }
    }

    /// Moving all the time, no static hold: what P1 allows before training and on MD-1.
    public var isDynamic: Bool {
        if case .reps = self { return true }
        return false
    }

    /// The same work with another hold or breath count (the evening holds of 45 s, a set's number of breaths).
    func with(seconds hold: Int?, breaths: Int?) -> MobilityWork {
        switch self {
        case .hold(let seconds): .hold(hold ?? seconds)
        case .breaths(let count, let pattern): .breaths(breaths ?? count, pattern)
        default: self
        }
    }
}

public enum MobilitySides: String, Codable, Sendable {
    /// No sides, or both at once.
    case single
    /// One block for each side, one after the other.
    case perSide
    /// The count covers both sides together: one block.
    case alternating

    /// k in §3.1.
    public var blocks: Int { self == .perSide ? 2 : 1 }
}

/// Exercise-specific cautions U2–U7 (§2.0). U1 and U8 hold for every exercise and are shown with every set.
public enum MobilityCaution: String, Codable, Sendable, CaseIterable {
    case kneePad, deepKnee, headDown, neckGently, breath, roller
}

public enum MobilityEquipment: String, Codable, Sendable, CaseIterable {
    case mat, band, roller, wall, wallOrChair, support, sofaOrWall, doorway
}

/// Every exercise of the catalogue (§2.1–2.11); `code` is the research's ID.
public enum MobilityExerciseID: String, Codable, Sendable, CaseIterable, Identifiable {
    // Hips
    case legSwings, hipOpener, hipSwitch9090, kneelingHipFlexor, figureFour, pigeon, worldsGreatestStretch, gluteBridge
    // Groin
    case sideLungeShift, rockingAdductor, butterfly, butterflyContractRelax, seatedStraddle, frog
    // Back of the thighs
    case inchworm, straightLegKicks, lyingHamstring, hamstringContractRelax, downwardDog, forwardFold
    // Calves and ankles
    case ankleCircles, kneeToWall, wallCalfStraight, wallCalfBent, downDogPedal, calfRoll
    // Front of the thighs
    case walkingQuadPull, standingQuad, couchStretch, lowLunge, quadRoll
    // Lower back
    case catCow, pelvicTilt, kneesToChest, lyingTwist, childsPose, sphinx
    // Upper back
    case openBook, threadTheNeedle, quadrupedRotation, thoracicRoll
    // Shoulders
    case armCircles, wallSlides, bandPassThrough, crossBodyShoulder, doorwayChest, puppyPose
    // Neck
    case chinTuck, headTurns, neckSideBend, shoulderRolls
    // Yoga
    case sunSalutation, warriorTwo, triangle, lizard, tree, happyBaby, legsUpTheWall, finalRelaxation
    // Breathing
    case slowBreathing, longExhale, boxBreathing, bodyScan

    public var id: String { rawValue }

    public var exercise: MobilityExercise { MobilityCatalog.exercise(self) }

    public var code: String {
        switch self {
        case .legSwings: "HP1"
        case .hipOpener: "HP2"
        case .hipSwitch9090: "HP3"
        case .kneelingHipFlexor: "HP4"
        case .figureFour: "HP5"
        case .pigeon: "HP6"
        case .worldsGreatestStretch: "HP7"
        case .gluteBridge: "HP8"
        case .sideLungeShift: "GR1"
        case .rockingAdductor: "GR2"
        case .butterfly: "GR3"
        case .butterflyContractRelax: "GR4"
        case .seatedStraddle: "GR5"
        case .frog: "GR6"
        case .inchworm: "HS1"
        case .straightLegKicks: "HS2"
        case .lyingHamstring: "HS3"
        case .hamstringContractRelax: "HS4"
        case .downwardDog: "HS5"
        case .forwardFold: "HS6"
        case .ankleCircles: "CA1"
        case .kneeToWall: "CA2"
        case .wallCalfStraight: "CA3"
        case .wallCalfBent: "CA4"
        case .downDogPedal: "CA5"
        case .calfRoll: "CA6"
        case .walkingQuadPull: "QD1"
        case .standingQuad: "QD2"
        case .couchStretch: "QD3"
        case .lowLunge: "QD4"
        case .quadRoll: "QD5"
        case .catCow: "LB1"
        case .pelvicTilt: "LB2"
        case .kneesToChest: "LB3"
        case .lyingTwist: "LB4"
        case .childsPose: "LB5"
        case .sphinx: "LB6"
        case .openBook: "TS1"
        case .threadTheNeedle: "TS2"
        case .quadrupedRotation: "TS3"
        case .thoracicRoll: "TS4"
        case .armCircles: "SH1"
        case .wallSlides: "SH2"
        case .bandPassThrough: "SH3"
        case .crossBodyShoulder: "SH4"
        case .doorwayChest: "SH5"
        case .puppyPose: "SH6"
        case .chinTuck: "NK1"
        case .headTurns: "NK2"
        case .neckSideBend: "NK3"
        case .shoulderRolls: "NK4"
        case .sunSalutation: "YF1"
        case .warriorTwo: "YF2"
        case .triangle: "YF3"
        case .lizard: "YF4"
        case .tree: "YF5"
        case .happyBaby: "YF6"
        case .legsUpTheWall: "YF8"
        case .finalRelaxation: "YF9"
        case .slowBreathing: "BR1"
        case .longExhale: "BR2"
        case .boxBreathing: "BR3"
        case .bodyScan: "BR4"
        }
    }

    public func title(in language: AppLanguage = .current) -> String { L10n.mobility(language).exercise(self).name }

    /// The exercises that are drawn moving; the rest show the part of the body they stretch.
    public var animation: ExerciseAnimationID? {
        switch self {
        case .kneelingHipFlexor: .hipFlexorStretch
        case .gluteBridge: .gluteBridge
        default: nil
        }
    }
}

public struct MobilityExercise: Sendable, Hashable, Identifiable {
    public var id: MobilityExerciseID
    /// Its own area first, then the areas it clearly works too (D); the pain gate reads all of them.
    public var areas: [MobilityArea]
    public var kind: MobilityKind
    /// The catalogue dose; a set can give a hold or a number of breaths of its own.
    public var work: MobilityWork
    public var sides: MobilitySides
    public var equipment: [MobilityEquipment]
    public var cautions: [MobilityCaution]

    /// Pain-log areas that leave this exercise out of a set: its areas' regions, and the knee for a deep knee bend.
    public var painRegions: Set<BodyRegion> {
        var regions = areas.reduce(into: Set<BodyRegion>()) { $0.formUnion($1.painRegions) }
        if cautions.contains(.deepKnee) { regions.insert(.knee) }
        return regions
    }
}

public enum MobilityCatalog {
    public static let all: [MobilityExercise] = MobilityExerciseID.allCases.map(make)

    public static func exercise(_ id: MobilityExerciseID) -> MobilityExercise {
        all.first { $0.id == id } ?? make(id)
    }

    // swiftlint:disable:next function_body_length cyclomatic_complexity
    static func make(_ id: MobilityExerciseID) -> MobilityExercise {
        func e(_ areas: [MobilityArea], _ kind: MobilityKind, _ work: MobilityWork, _ sides: MobilitySides = .single,
               _ equipment: [MobilityEquipment] = [], _ cautions: [MobilityCaution] = []) -> MobilityExercise {
            MobilityExercise(id: id, areas: areas, kind: kind, work: work, sides: sides, equipment: equipment,
                             cautions: cautions)
        }
        func reps(_ count: Int, _ tempo: Double) -> MobilityWork { .reps(count, tempo: tempo) }
        let pnf = MobilityWork.pnf(contract: 6, relax: 3, stretch: 20)
        switch id {
        case .legSwings: return e([.hips, .hamstrings], .dynamic, reps(10, 1.5), .perSide, [.wallOrChair])
        case .hipOpener: return e([.hips], .dynamic, reps(6, 3), .perSide)
        case .hipSwitch9090: return e([.hips], .dynamic, reps(8, 4), .alternating, [.mat], [.kneePad, .deepKnee])
        case .kneelingHipFlexor: return e([.hips], .staticHold, .hold(30), .perSide, [.mat], [.kneePad])
        case .figureFour: return e([.hips], .staticHold, .hold(30), .perSide, [.mat])
        case .pigeon: return e([.hips], .yoga, .hold(30), .perSide, [.mat], [.deepKnee])
        case .worldsGreatestStretch: return e([.hips, .hamstrings, .thoracic], .dynamic, reps(4, 8), .perSide)
        case .gluteBridge: return e([.hips, .lowerBack], .dynamic, reps(10, 3), .single, [.mat])
        case .sideLungeShift: return e([.groin], .dynamic, reps(6, 4), .perSide)
        case .rockingAdductor: return e([.groin], .dynamic, reps(8, 3), .perSide, [.mat], [.kneePad])
        case .butterfly: return e([.groin], .staticHold, .hold(30), .single, [.mat])
        case .butterflyContractRelax: return e([.groin], .pnf, pnf, .single, [.mat])
        case .seatedStraddle: return e([.groin, .hamstrings], .staticHold, .hold(30), .single, [.mat])
        case .frog: return e([.groin], .staticHold, .hold(30), .single, [.mat], [.kneePad])
        case .inchworm: return e([.hamstrings, .calvesAnkles], .dynamic, reps(5, 8), .single, [], [.headDown])
        case .straightLegKicks: return e([.hamstrings], .dynamic, reps(16, 2), .alternating)
        case .lyingHamstring: return e([.hamstrings], .staticHold, .hold(30), .perSide, [.band, .mat])
        case .hamstringContractRelax: return e([.hamstrings], .pnf, pnf, .perSide, [.band, .mat])
        case .downwardDog: return e([.hamstrings, .calvesAnkles, .shoulders], .yoga, .hold(30), .single, [.mat], [.headDown])
        case .forwardFold: return e([.hamstrings, .lowerBack], .yoga, .hold(30), .single, [], [.headDown])
        case .ankleCircles: return e([.calvesAnkles], .dynamic, reps(10, 1.5), .perSide, [.support])
        case .kneeToWall: return e([.calvesAnkles], .dynamic, reps(10, 2), .perSide, [.wall])
        case .wallCalfStraight: return e([.calvesAnkles], .staticHold, .hold(30), .perSide, [.wall])
        case .wallCalfBent: return e([.calvesAnkles], .staticHold, .hold(30), .perSide, [.wall])
        case .downDogPedal: return e([.calvesAnkles, .hamstrings], .yoga, reps(10, 2), .alternating, [.mat], [.headDown])
        case .calfRoll: return e([.calvesAnkles], .roller, .hold(45), .perSide, [.roller], [.roller])
        case .walkingQuadPull: return e([.quads], .dynamic, reps(12, 3), .alternating)
        case .standingQuad: return e([.quads], .staticHold, .hold(30), .perSide, [.support])
        case .couchStretch: return e([.quads, .hips], .staticHold, .hold(30), .perSide, [.mat, .sofaOrWall], [.kneePad, .deepKnee])
        case .lowLunge: return e([.quads, .hips], .yoga, .hold(30), .perSide, [.mat], [.kneePad])
        case .quadRoll: return e([.quads], .roller, .hold(45), .perSide, [.roller], [.roller])
        case .catCow: return e([.lowerBack, .thoracic], .yoga, reps(8, 5), .single, [.mat])
        case .pelvicTilt: return e([.lowerBack], .dynamic, reps(10, 3), .single, [.mat])
        case .kneesToChest: return e([.lowerBack], .staticHold, .hold(30), .single, [.mat])
        case .lyingTwist: return e([.lowerBack], .yoga, .hold(30), .perSide, [.mat])
        case .childsPose: return e([.lowerBack], .yoga, .hold(30), .single, [.mat], [.kneePad, .deepKnee])
        case .sphinx: return e([.lowerBack], .yoga, .hold(30), .single, [.mat])
        case .openBook: return e([.thoracic], .dynamic, reps(6, 5), .perSide, [.mat])
        case .threadTheNeedle: return e([.thoracic, .shoulders], .dynamic, reps(6, 4), .perSide, [.mat], [.kneePad])
        case .quadrupedRotation: return e([.thoracic], .dynamic, reps(8, 3), .perSide, [.mat])
        case .thoracicRoll: return e([.thoracic], .roller, .hold(45), .single, [.roller], [.neckGently, .roller])
        case .armCircles: return e([.shoulders], .dynamic, reps(20, 1.5))
        case .wallSlides: return e([.shoulders], .dynamic, reps(8, 4), .single, [.wall])
        case .bandPassThrough: return e([.shoulders], .dynamic, reps(10, 3), .single, [.band])
        case .crossBodyShoulder: return e([.shoulders], .staticHold, .hold(30), .perSide)
        case .doorwayChest: return e([.shoulders], .staticHold, .hold(30), .perSide, [.doorway])
        case .puppyPose: return e([.shoulders, .thoracic], .yoga, .hold(30), .single, [.mat], [.kneePad])
        case .chinTuck: return e([.neck], .dynamic, reps(8, 4))
        case .headTurns: return e([.neck], .dynamic, reps(10, 4), .alternating, [], [.neckGently])
        case .neckSideBend: return e([.neck], .staticHold, .hold(20), .perSide, [], [.neckGently])
        case .shoulderRolls: return e([.neck, .shoulders], .dynamic, reps(10, 2))
        case .sunSalutation: return e([.hamstrings, .lowerBack, .shoulders, .calvesAnkles], .yoga, .hold(60), .single, [.mat], [.headDown])
        case .warriorTwo: return e([.hips, .groin, .quads], .yoga, .hold(30), .perSide)
        case .triangle: return e([.hamstrings, .groin, .hips], .yoga, .hold(30), .perSide)
        case .lizard: return e([.hips, .groin, .quads], .yoga, .hold(30), .perSide, [.mat], [.kneePad])
        case .tree: return e([.calvesAnkles, .hips], .yoga, .hold(30), .perSide)
        case .happyBaby: return e([.hips, .groin, .lowerBack], .yoga, .hold(30), .single, [.mat])
        case .legsUpTheWall: return e([.hamstrings], .yoga, .hold(120), .single, [.wall, .mat], [.headDown])
        case .finalRelaxation: return e([], .yoga, .hold(120), .single, [.mat])
        case .slowBreathing: return e([], .breathing, .breaths(18, .slow), .single, [], [.breath])
        case .longExhale: return e([], .breathing, .breaths(10, .longExhale), .single, [], [.breath])
        case .boxBreathing: return e([], .breathing, .breaths(12, .box), .single, [], [.breath])
        case .bodyScan: return e([], .breathing, .hold(180), .single, [.mat])
        }
    }
}

// MARK: Sets

/// The sets of §3.2 (one per body area) and §3.3 (whole sets).
public enum MobilitySetID: String, Codable, CaseIterable, Sendable, Identifiable {
    case hips, groin, hamstrings, calvesAnkles, quads, lowerBack, thoracic, shoulders, neck
    case preTraining, recovery, morning, evening, yoga, breathing, roller

    public var id: String { rawValue }

    /// The body area of an area set; `nil` for a whole set.
    public var area: MobilityArea? { MobilityArea(rawValue: rawValue) }

    public static let areaSets: [MobilitySetID] = MobilityArea.allCases.compactMap { MobilitySetID(rawValue: $0.rawValue) }
    /// In the order the screen lists them.
    public static let wholeSets: [MobilitySetID] = [.preTraining, .recovery, .evening, .morning, .yoga, .breathing, .roller]

    public var lengths: [MobilityLength] { self == .breathing ? [.short, .long, .extended] : [.short, .long] }

    /// The research's code: "A-HP", "W-PRE".
    public var code: String {
        switch self {
        case .hips: "A-HP"
        case .groin: "A-GR"
        case .hamstrings: "A-HS"
        case .calvesAnkles: "A-CA"
        case .quads: "A-QD"
        case .lowerBack: "A-LB"
        case .thoracic: "A-TS"
        case .shoulders: "A-SH"
        case .neck: "A-NK"
        case .preTraining: "W-PRE"
        case .recovery: "W-POST"
        case .morning: "W-AM"
        case .evening: "W-PM"
        case .yoga: "W-YOGA"
        case .breathing: "W-BR"
        case .roller: "W-ROLL"
        }
    }

    /// Short citation of the "why", the same in every language (MOBILITY_YOGA.md §7).
    public var sources: String {
        switch self {
        case .preTraining: "Behm 2016; Kay 2012; Blazevich 2018; Warneke 2025"
        case .recovery: "Afonso 2021; Warneke 2025"
        case .morning: "Garber 2011 (ACSM); Polsgrove 2016"
        case .evening: "Laborde 2019; Laborde 2022; Afonso 2021"
        case .yoga: "Polsgrove 2016; Pereira 2023 (ECSS abstract); Cramer 2015"
        case .breathing: "Laborde 2022; Laborde 2019; Raidl 2026"
        case .roller: "Konrad 2022; Wiewelhove 2019; Wilke 2020"
        default: "Konrad 2024; Thomas 2018; Garber 2011 (ACSM); Warneke 2025"
        }
    }

    public func title(in language: AppLanguage = .current) -> String { L10n.mobility(language).setTitle(self) }
}

/// Short and long version of every set; breathing also has the 15-min dose of Laborde 2019.
public enum MobilityLength: String, Codable, CaseIterable, Sendable {
    case short, long, extended
}

public struct MobilitySetKey: Codable, Sendable, Hashable {
    public var set: MobilitySetID
    public var length: MobilityLength

    public init(_ set: MobilitySetID, _ length: MobilityLength) {
        self.set = set
        self.length = length
    }

    enum CodingKeys: String, CodingKey {
        case set = "s", length = "l"
    }
}

/// One exercise of a set: n rounds of k sides.
public struct MobilityItem: Sendable, Hashable {
    public var exercise: MobilityExerciseID
    public var rounds: Int
    public var work: MobilityWork
    public var sides: MobilitySides

    /// b in §3.1.
    public var blocks: Int { rounds * sides.blocks }
    /// b × w.
    public var workSeconds: Int { blocks * work.seconds }
}

public struct MobilitySet: Sendable, Hashable, Identifiable {
    /// c, p and m of §3.1: the watch's countdown, a side switch or the next round, the move to the next exercise.
    public static let countdownSeconds = Int(GuidedRun.countdownSeconds)
    public static let sideSwitchSeconds = 5
    public static let moveSeconds = GuidedPlan.transitionSeconds
    /// Sets up to this long and breathing stay out of the weekly limit of recovery extras (decision 4, D).
    public static let uncountedMinutes = 10

    public var key: MobilitySetKey
    public var items: [MobilityItem]
    /// Left out by the pain gate today.
    public var omitted: [MobilityExerciseID] = []
    /// The pain-log areas that left them out.
    public var omittedRegions: [BodyRegion] = []

    public var id: MobilitySetKey { key }

    public var workSeconds: Int { items.reduce(0) { $0 + $1.workSeconds } }
    public var sideSwitches: Int { items.reduce(0) { $0 + $1.blocks - 1 } }
    public var moves: Int { max(0, items.count - 1) }

    /// T = c + Σ bᵢwᵢ + Σ(bᵢ − 1)·p + (N − 1)·m (§3.1), the same as the watch's timeline.
    public var plannedSeconds: Int {
        guard !items.isEmpty else { return 0 }
        return Self.countdownSeconds + workSeconds + sideSwitches * Self.sideSwitchSeconds + moves * Self.moveSeconds
    }

    public var plannedMinutes: Int { max(1, Int((Double(plannedSeconds) / 60).rounded())) }

    /// Only exercises in constant motion: allowed before training and on MD-1 (P1).
    public var isDynamicOnly: Bool { !items.isEmpty && items.allSatisfy { $0.work.isDynamic } }

    public var isBreathing: Bool { key.set == .breathing }

    /// What a red morning or a recovery-only day leaves (§5.1): after the match, evening, breathing, short area sets.
    public var isGentle: Bool {
        [.recovery, .evening, .breathing].contains(key.set) || (key.set.area != nil && key.length == .short)
    }

    /// Counts against the weekly limit of recovery extras like the other recovery extras (decision 4, D).
    public var countsTowardWeeklyLimit: Bool {
        !isBreathing && MobilityCatalog.set(key.set, key.length).plannedMinutes > Self.uncountedMinutes
    }

    /// Session effort it is logged with (§5.1, D): 2, breathing 1.
    public var targetEffort: ClosedRange<Int> { isBreathing ? 1...1 : 2...2 }

    public var equipment: [MobilityEquipment] {
        var seen = Set<MobilityEquipment>()
        return items.flatMap { MobilityCatalog.exercise($0.exercise).equipment }.filter { seen.insert($0).inserted }
    }

    public var cautions: [MobilityCaution] {
        var seen = Set<MobilityCaution>()
        return items.flatMap { MobilityCatalog.exercise($0.exercise).cautions }.filter { seen.insert($0).inserted }
    }

    /// The pain gate (§5.3, P10): exercises that touch an area the pain log has are left out; the pain log never
    /// picks or adds anything.
    public func without(_ regions: Set<BodyRegion>) -> MobilitySet {
        guard !regions.isEmpty else { return self }
        var gated = self
        gated.items = items.filter { MobilityCatalog.exercise($0.exercise).painRegions.isDisjoint(with: regions) }
        let left = items.filter { item in !gated.items.contains(item) }
        gated.omitted = left.map(\.exercise)
        let touched = left.reduce(into: Set<BodyRegion>()) { $0.formUnion(MobilityCatalog.exercise($1.exercise).painRegions) }
        gated.omittedRegions = BodyRegion.allCases.filter { regions.contains($0) && touched.contains($0) }
        return gated
    }
}

extension MobilityCatalog {
    public static func set(_ key: MobilitySetKey) -> MobilitySet { set(key.set, key.length) }

    /// A length the set does not have falls back to its longest.
    public static func set(_ id: MobilitySetID, _ length: MobilityLength) -> MobilitySet {
        let fitting = id.lengths.contains(length) ? length : id.lengths.last ?? .long
        return MobilitySet(key: MobilitySetKey(id, fitting), items: items(id, fitting))
    }

    public static var allSets: [MobilitySet] {
        MobilitySetID.allCases.flatMap { id in id.lengths.map { set(id, $0) } }
    }

    // swiftlint:disable:next function_body_length cyclomatic_complexity
    static func items(_ id: MobilitySetID, _ length: MobilityLength) -> [MobilityItem] {
        func i(_ e: MobilityExerciseID, _ rounds: Int = 1, hold: Int? = nil, breaths: Int? = nil) -> MobilityItem {
            let catalogued = Self.exercise(e)
            return MobilityItem(exercise: e, rounds: rounds, work: catalogued.work.with(seconds: hold, breaths: breaths),
                                sides: catalogued.sides)
        }
        let long = length != .short
        switch id {
        case .hips:
            return long
                ? [i(.legSwings), i(.hipOpener), i(.worldsGreatestStretch), i(.kneelingHipFlexor, 2), i(.pigeon, 2),
                   i(.figureFour), i(.hipSwitch9090)]
                : [i(.legSwings), i(.kneelingHipFlexor), i(.figureFour), i(.hipSwitch9090)]
        case .groin:
            return long
                ? [i(.sideLungeShift), i(.lizard), i(.rockingAdductor), i(.butterflyContractRelax, 3), i(.seatedStraddle, 2), i(.frog)]
                : [i(.sideLungeShift), i(.rockingAdductor), i(.butterfly), i(.seatedStraddle)]
        case .hamstrings:
            return long
                ? [i(.straightLegKicks), i(.forwardFold), i(.inchworm), i(.downwardDog), i(.hamstringContractRelax, 3)]
                : [i(.straightLegKicks), i(.downwardDog), i(.lyingHamstring)]
        case .calvesAnkles:
            return long
                ? [i(.ankleCircles), i(.kneeToWall, 2), i(.wallCalfStraight, 2), i(.wallCalfBent, 2), i(.downDogPedal)]
                : [i(.ankleCircles), i(.kneeToWall), i(.wallCalfStraight), i(.wallCalfBent)]
        case .quads:
            return long
                ? [i(.walkingQuadPull), i(.standingQuad, 2), i(.lowLunge), i(.couchStretch, 2)]
                : [i(.walkingQuadPull), i(.standingQuad), i(.lowLunge)]
        case .lowerBack:
            return long
                ? [i(.catCow), i(.childsPose, hold: 45), i(.sphinx), i(.pelvicTilt), i(.gluteBridge), i(.kneesToChest), i(.lyingTwist, 2)]
                : [i(.catCow), i(.pelvicTilt), i(.kneesToChest), i(.lyingTwist)]
        case .thoracic:
            return long
                ? [i(.catCow), i(.quadrupedRotation, 2), i(.threadTheNeedle), i(.puppyPose), i(.openBook, 2)]
                : [i(.quadrupedRotation), i(.threadTheNeedle), i(.openBook)]
        case .shoulders:
            return long
                ? [i(.armCircles), i(.bandPassThrough), i(.wallSlides, 2), i(.crossBodyShoulder), i(.doorwayChest), i(.puppyPose)]
                : [i(.armCircles), i(.wallSlides), i(.crossBodyShoulder)]
        case .neck:
            return long
                ? [i(.shoulderRolls), i(.chinTuck, 2), i(.headTurns), i(.neckSideBend, 2), i(.slowBreathing, breaths: 10)]
                : [i(.shoulderRolls), i(.chinTuck), i(.headTurns), i(.neckSideBend)]
        case .preTraining:
            let base = [i(.legSwings), i(.hipOpener), i(.sideLungeShift), i(.straightLegKicks), i(.walkingQuadPull), i(.kneeToWall)]
            return long ? [i(.armCircles)] + base + [i(.worldsGreatestStretch), i(.inchworm)] : base
        case .recovery:
            return long
                ? [i(.standingQuad), i(.wallCalfStraight), i(.crossBodyShoulder), i(.kneelingHipFlexor), i(.childsPose, hold: 45),
                   i(.butterfly), i(.lyingHamstring), i(.figureFour), i(.lyingTwist), i(.legsUpTheWall), i(.slowBreathing, breaths: 30)]
                : [i(.standingQuad), i(.wallCalfStraight), i(.kneelingHipFlexor), i(.lyingHamstring), i(.lyingTwist),
                   i(.slowBreathing, breaths: 12)]
        case .morning:
            return long
                ? [i(.catCow), i(.quadrupedRotation), i(.downwardDog), i(.sunSalutation, 3), i(.lowLunge), i(.warriorTwo), i(.tree)]
                : [i(.catCow), i(.threadTheNeedle), i(.downwardDog), i(.lowLunge), i(.sunSalutation)]
        case .evening:
            return long
                ? [i(.catCow), i(.childsPose, hold: 60), i(.puppyPose), i(.butterfly, hold: 45), i(.figureFour, hold: 45),
                   i(.lyingHamstring, hold: 45), i(.lyingTwist, hold: 45), i(.legsUpTheWall), i(.slowBreathing, breaths: 30)]
                : [i(.childsPose, hold: 45), i(.figureFour), i(.lyingHamstring), i(.lyingTwist), i(.longExhale, breaths: 10)]
        case .yoga:
            return long
                ? [i(.slowBreathing, breaths: 6), i(.catCow), i(.sunSalutation, 5), i(.warriorTwo), i(.triangle), i(.tree),
                   i(.lowLunge), i(.lizard), i(.downwardDog), i(.threadTheNeedle), i(.pigeon, hold: 45), i(.sphinx),
                   i(.childsPose, hold: 45), i(.butterfly), i(.lyingHamstring), i(.lyingTwist), i(.figureFour), i(.happyBaby),
                   i(.legsUpTheWall), i(.finalRelaxation, hold: 150)]
                : [i(.slowBreathing, breaths: 6), i(.catCow), i(.sunSalutation, 3), i(.warriorTwo), i(.triangle), i(.tree),
                   i(.lowLunge), i(.downwardDog), i(.pigeon), i(.sphinx), i(.childsPose, hold: 45), i(.butterfly), i(.lyingTwist),
                   i(.happyBaby), i(.finalRelaxation, hold: 120)]
        case .roller:
            return long
                ? [i(.calfRoll, hold: 60), i(.quadRoll, hold: 60), i(.thoracicRoll, hold: 60)]
                : [i(.calfRoll), i(.quadRoll), i(.thoracicRoll)]
        case .breathing:
            switch length {
            case .short: return [i(.slowBreathing, breaths: 18)]
            case .long: return [i(.slowBreathing, breaths: 60)]
            case .extended: return [i(.slowBreathing, breaths: 90)]
            }
        }
    }
}

extension ActivityLogEntry {
    /// Counts against the in-season weekly limits: everything but the short mobility sets and breathing (decision 4, D).
    public var countsTowardWeeklyLimits: Bool {
        mobility.map { MobilityCatalog.set($0).countsTowardWeeklyLimit } ?? true
    }
}
