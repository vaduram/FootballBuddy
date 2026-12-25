import Foundation

// "Home strength by area" (docs/research/HOME_STRENGTH.md): general strength and balance for the areas the player picks,
// with own weight, a band or things at home. The pain log never picks an area, it can only block one
// (HomeStrengthPlanning.swift). Doses, slots and the two-area rule are sections 2.1 and 3 of the research.

/// What the player has besides own weight, which is always there.
public enum HomeEquipment: String, Codable, Sendable, CaseIterable, Identifiable {
    case longBand, miniBand, household

    public var id: String { rawValue }
}

/// What is added to a step's exercise.
public enum StepLoad: String, Codable, Sendable, CaseIterable {
    case ownWeight, band, backpack, heelsOnChair
}

/// The three columns of the slot table; a swap picks one for a slot.
public enum HomeTrack: String, Codable, Sendable, CaseIterable {
    case ownWeight, band, household
}

/// One movement of an area's routine, in routine order.
public enum HomeSlot: String, Codable, Sendable, CaseIterable, Identifiable {
    case ankleBalance, anklePress, ankleCalf, ankleControl
    case kneeHold, kneeSquat, kneeStep, kneeBridge
    case groinAdduction, groinSqueeze, groinOuterHip, groinTrunk
    case hamstringBridge, hamstringCurl, hamstringHinge, hamstringTrunk
    case calfStraight, calfSecond, calfLowering, calfSpring
    case hipSide, hipBridge, hipSingleLeg, hipTrunk
    case trunkSide, trunkRotation, trunkFront, trunkBridge

    public var id: String { rawValue }

    public var area: BodyRegion {
        switch self {
        case .ankleBalance, .anklePress, .ankleCalf, .ankleControl: .ankle
        case .kneeHold, .kneeSquat, .kneeStep, .kneeBridge: .knee
        case .groinAdduction, .groinSqueeze, .groinOuterHip, .groinTrunk: .groin
        case .hamstringBridge, .hamstringCurl, .hamstringHinge, .hamstringTrunk: .hamstring
        case .calfStraight, .calfSecond, .calfLowering, .calfSpring: .calf
        case .hipSide, .hipBridge, .hipSingleLeg, .hipTrunk: .hip
        case .trunkSide, .trunkRotation, .trunkFront, .trunkBridge: .lowerBack
        }
    }
}

/// An exercise with its sets and reps or hold, as a slot has it at one level.
public struct HomeDose: Sendable, Hashable {
    public var exercise: Exercise
    public var load: StepLoad
    public var sets: Int
    public var reps: Int?
    public var seconds: Int?
    public var side: StepSide?
    public var cue: GuidedCue?

    /// The dose as one step of a guided plan.
    var step: GuidedStep {
        var step = GuidedStep(part: .main, exercise: exercise)
        step.sets = sets
        step.reps = reps.map { $0...$0 }
        step.seconds = seconds
        step.side = side
        step.cues = cue.map { [$0] } ?? []
        step.load = load == .ownWeight ? nil : load
        step.setRest = HomeStrength.restSeconds
        return step
    }
}

/// A choice of the player's equipment for a slot.
public struct HomeAlternative: Sendable, Hashable, Identifiable {
    public var track: HomeTrack
    public var dose: HomeDose

    public var id: HomeTrack { track }
}

public struct HomeItem: Sendable, Hashable, Identifiable {
    public var slot: HomeSlot
    public var track: HomeTrack
    public var dose: HomeDose
    /// What the player can swap to with their equipment; empty when the slot has nothing else.
    public var alternatives: [HomeAlternative]

    public var id: HomeSlot { slot }
    public var hasAlternative: Bool { !alternatives.isEmpty }
}

/// What today's placement takes out of a routine.
public struct HomeLimits: Sendable, Hashable {
    public var noHops = false
    public var noCalfBackpack = false
    public var noCopenhagen = false
    /// A lighter day (L14): one set fewer per exercise.
    public var shorterDay = false

    public init(noHops: Bool = false, noCalfBackpack: Bool = false, noCopenhagen: Bool = false, shorterDay: Bool = false) {
        self.noHops = noHops
        self.noCalfBackpack = noCalfBackpack
        self.noCopenhagen = noCopenhagen
        self.shorterDay = shorterDay
    }

    public static let none = HomeLimits()
}

/// Which areas a session trained and at what level: on the watch plan and on the log entry.
public struct HomeStrengthTag: Codable, Sendable, Hashable {
    public var areas: [BodyRegion]
    /// 1...3, in the order of `areas`.
    public var levels: [Int]
    public var copenhagen: Bool

    public init(areas: [BodyRegion], levels: [Int], copenhagen: Bool = false) {
        self.areas = areas
        self.levels = levels
        self.copenhagen = copenhagen
    }

    public func level(of area: BodyRegion) -> Int? {
        areas.firstIndex(of: area).flatMap { $0 < levels.count ? levels[$0] : nil }
    }
}

/// The player's choices; nothing is on until an area is picked.
public struct HomeStrengthSettings: Codable, Sendable, Hashable {
    /// In the order the player picked them.
    public var areas: [BodyRegion] = []
    public var equipment: Set<HomeEquipment> = []
    /// By `HomeSlot.rawValue`.
    public var swaps: [String: HomeTrack] = [:]
    public var reminder = false
    /// The reminder's time of day, in minutes from midnight.
    public var reminderMinutes = HomeStrengthSettings.defaultReminderMinutes

    public static let defaultReminderMinutes = 18 * 60

    public var isOn: Bool { !areas.isEmpty }

    public init(areas: [BodyRegion] = [], equipment: Set<HomeEquipment> = [], swaps: [String: HomeTrack] = [:], reminder: Bool = false,
                reminderMinutes: Int = HomeStrengthSettings.defaultReminderMinutes) {
        self.areas = areas
        self.equipment = equipment
        self.swaps = swaps
        self.reminder = reminder
        self.reminderMinutes = reminderMinutes
    }

    /// An area, equipment or track this version does not know is left out, the rest stays.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        areas = ((try? c.decodeIfPresent([String].self, forKey: .areas)) ?? []).compactMap(BodyRegion.init(rawValue:))
        equipment = Set(((try? c.decodeIfPresent([String].self, forKey: .equipment)) ?? []).compactMap(HomeEquipment.init(rawValue:)))
        swaps = ((try? c.decodeIfPresent([String: String].self, forKey: .swaps)) ?? [:]).compactMapValues(HomeTrack.init(rawValue:))
        reminder = (try? c.decodeIfPresent(Bool.self, forKey: .reminder)) ?? false
        let minutes = (try? c.decodeIfPresent(Int.self, forKey: .reminderMinutes)) ?? Self.defaultReminderMinutes
        reminderMinutes = (0..<24 * 60).contains(minutes) ? minutes : Self.defaultReminderMinutes
    }

    public mutating func swap(_ slot: HomeSlot, to track: HomeTrack) {
        swaps[slot.rawValue] = track
    }
}

/// One session: one or two areas, built from the slot table.
public struct HomeRoutine: Sendable, Hashable {
    public var areas: [BodyRegion]
    /// 1...3, in the order of `areas`.
    public var levels: [Int]
    public var items: [HomeItem]

    public var tag: HomeStrengthTag {
        HomeStrengthTag(areas: areas, levels: levels, copenhagen: items.contains { $0.dose.exercise == .copenhagenShort })
    }

    /// Body regions its exercises load: a sore one keeps the routine out.
    public var loads: Set<BodyRegion> { items.reduce(into: []) { $0.formUnion(HomeStrength.loads($1.dose.exercise)) } }

    public func guidedPlan(id: UUID = UUID(), created: Date = Date(), maxHeartRate: Double? = nil) -> GuidedPlan {
        var warmUp = GuidedStep(part: .warmUp, exercise: .walk)
        warmUp.seconds = HomeStrength.warmUpSeconds
        let main = items.map(\.dose.step)
        var plan = GuidedPlan(id: id, workout: .homeRoutine, created: created, level: areas.count == 1 ? levels.first : nil,
                              levels: HomeStrength.levelCount, steps: [warmUp] + main, maxHeartRate: maxHeartRate)
        plan.home = tag
        return plan
    }

    public var plannedSeconds: Int { guidedPlan(created: .distantPast).plannedSeconds }
    public var plannedMinutes: Int { guidedPlan(created: .distantPast).plannedMinutes }
}

public enum HomeStrength {
    /// `BodyRegion.other` is not an area to train.
    public static let areas: [BodyRegion] = [.ankle, .knee, .groin, .hamstring, .calf, .hip, .lowerBack]
    public static let levelCount = 3
    public static let areasPerSession = 2
    static let warmUpSeconds = 120
    static let restSeconds = 30
    static let minimumSeconds = 15 * 60
    static let maximumSeconds = 20 * 60

    public static let newExercises: [Exercise] = [
        .ankleEversionPress, .ankleEversionBand, .adductorSqueeze, .bandAdduction, .sideLyingAbduction, .bandSideWalk,
        .bridgeWalkout, .slidingLegCurl, .bandLegCurl,
    ]

    public static func slots(_ area: BodyRegion) -> [HomeSlot] { HomeSlot.allCases.filter { $0.area == area } }

    /// What an exercise of the table loads (research §2.2).
    public static func loads(_ exercise: Exercise) -> Set<BodyRegion> {
        switch exercise {
        case .oneLegStance, .oneLegStanceEyesClosed, .oneLegStanceCushion, .ankleEversionPress, .ankleEversionBand: [.ankle]
        case .calfRaise, .singleLegCalfRaise, .stepCalfRaise, .slowLowering, .calfRaiseHold, .reboundCalfRaise, .smallHops: [.calf, .ankle]
        case .seatedCalfRaise: [.calf]
        case .splitSquatHold, .wallSit, .stepDown: [.knee]
        case .splitSquat, .splitSquatRearFoot, .reverseLunge, .stepUp: [.knee, .hip]
        case .gluteBridge, .sideLyingAbduction, .bandSideWalk: [.hip]
        case .singleLegBridge: [.hip, .hamstring]
        case .bridgeWalkout, .slidingLegCurl, .bandLegCurl: [.hamstring]
        case .singleLegDeadlift: [.hamstring, .ankle]
        case .sideLyingAdduction, .adductorSqueeze, .bandAdduction: [.groin]
        case .copenhagenShort: [.groin, .hip]
        case .sidePlank, .frontPlank, .birdDog: [.lowerBack]
        default: []
        }
    }

    /// One area, or two in one session (more are left out: they rotate over the week, `HomeStrengthPlanning`). Levels are
    /// 1...3, 1 when missing. A swap for equipment the player no longer has falls back to the default.
    public static func routine(_ areas: [BodyRegion], equipment: Set<HomeEquipment> = [], levels: [BodyRegion: Int] = [:],
                               swaps: [String: HomeTrack] = [:], limits: HomeLimits = .none) -> HomeRoutine? {
        var seen = Set<BodyRegion>()
        let chosen = Array(areas.filter { Self.areas.contains($0) && seen.insert($0).inserted }.prefix(areasPerSession))
        guard !chosen.isEmpty else { return nil }
        let used = chosen.map { min(levelCount, max(1, levels[$0] ?? 1)) }
        func item(_ slot: HomeSlot, maxSets: Int = .max) -> HomeItem {
            let level = used[chosen.firstIndex(of: slot.area) ?? 0]
            return Self.item(slot, level: level, equipment: equipment, swaps: swaps, limits: limits, maxSets: maxSets)
        }
        var routine = HomeRoutine(areas: chosen, levels: used, items: [])
        if chosen.count == 1 {
            routine.items = slots(chosen[0]).map { item($0) }
        } else {
            func isNew(_ candidate: HomeItem) -> Bool { !routine.items.contains { $0.dose.exercise == candidate.dose.exercise } }
            for area in chosen {
                for slot in slots(area).prefix(2) {
                    let candidate = item(slot, maxSets: 2)
                    if isNew(candidate) { routine.items.append(candidate) }
                }
            }
            for index in 2..<4 {
                for area in chosen where routine.plannedSeconds < minimumSeconds {
                    let candidate = item(slots(area)[index], maxSets: 2)
                    var longer = routine
                    longer.items.append(candidate)
                    if isNew(candidate) && longer.plannedSeconds <= maximumSeconds { routine = longer }
                }
            }
        }
        // Trimmed last, so a lighter day keeps the exercises and only drops sets.
        if limits.shorterDay {
            for i in routine.items.indices { routine.items[i].dose.sets = max(1, routine.items[i].dose.sets - 1) }
        }
        return routine
    }

    static func item(_ slot: HomeSlot, level: Int, equipment: Set<HomeEquipment>, swaps: [String: HomeTrack], limits: HomeLimits,
                     maxSets: Int) -> HomeItem {
        let usable: [HomeAlternative] = options(slot).compactMap { option in
            guard option.need.met(by: equipment), var dose = option.doses[level - 1] else { return nil }
            if limits.noHops && dose.exercise == .smallHops, let still = option.doses[1] { dose = still }
            if limits.noCalfBackpack && slot.area == .calf && dose.load == .backpack { dose.load = .ownWeight }
            if limits.noCopenhagen && dose.exercise == .copenhagenShort { return nil }
            dose.sets = min(dose.sets, maxSets)
            return HomeAlternative(track: option.track, dose: dose)
        }
        func track(_ track: HomeTrack) -> HomeAlternative? { usable.first { $0.track == track } }
        // Every slot has an own-weight track at every level (Copenhagen is only ever in the household one).
        let fallback = track(.band) ?? (equipment.contains(.household) ? track(.household) : nil) ?? track(.ownWeight) ?? usable[0]
        let current = swaps[slot.rawValue].flatMap(track) ?? fallback
        var moves: Set<[String]> = [[current.dose.exercise.rawValue, current.dose.load.rawValue]]
        let alternatives = usable.filter { moves.insert([$0.dose.exercise.rawValue, $0.dose.load.rawValue]).inserted }
        return HomeItem(slot: slot, track: current.track, dose: current.dose, alternatives: alternatives)
    }
}

// MARK: The slot table

private enum HomeNeed {
    case nothing, anyBand, longBand, household

    /// A long loop folds into a mini one, not the other way round.
    func met(by equipment: Set<HomeEquipment>) -> Bool {
        switch self {
        case .nothing: true
        case .anyBand: equipment.contains(.longBand) || equipment.contains(.miniBand)
        case .longBand: equipment.contains(.longBand)
        case .household: equipment.contains(.household)
        }
    }
}

private struct HomeOption {
    var track: HomeTrack
    var need: HomeNeed
    /// Levels 1...3; `nil` where the column has nothing of its own.
    var doses: [HomeDose?]
}

private func reps(_ exercise: Exercise, _ sets: Int, _ reps: Int, _ side: StepSide? = nil, load: StepLoad = .ownWeight,
                  _ cue: GuidedCue? = nil) -> HomeDose {
    HomeDose(exercise: exercise, load: load, sets: sets, reps: reps, seconds: nil, side: side, cue: cue)
}

private func slow(_ exercise: Exercise, _ sets: Int, _ count: Int, _ side: StepSide? = nil, load: StepLoad = .ownWeight) -> HomeDose {
    reps(exercise, sets, count, side, load: load, .lowering(3))
}

private func hold(_ exercise: Exercise, _ sets: Int, _ seconds: Int, _ side: StepSide? = nil) -> HomeDose {
    HomeDose(exercise: exercise, load: .ownWeight, sets: sets, reps: nil, seconds: seconds, side: side, cue: nil)
}

extension HomeStrength {
    private static func options(_ slot: HomeSlot) -> [HomeOption] {
        func own(_ doses: HomeDose?...) -> HomeOption { HomeOption(track: .ownWeight, need: .nothing, doses: doses) }
        func band(_ need: HomeNeed, _ doses: HomeDose?...) -> HomeOption { HomeOption(track: .band, need: need, doses: doses) }
        func home(_ need: HomeNeed = .household, _ doses: HomeDose?...) -> HomeOption {
            HomeOption(track: .household, need: need, doses: doses)
        }
        let plank2 = [hold(.sidePlank, 2, 25, .perSide), hold(.sidePlank, 2, 25, .perSide), hold(.sidePlank, 2, 25, .perSide)]
        switch slot {
        case .ankleBalance:
            return [own(hold(.oneLegStance, 2, 30, .perLeg), hold(.oneLegStanceEyesClosed, 3, 30, .perLeg),
                        hold(.oneLegStanceEyesClosed, 3, 30, .perLeg)),
                    home(.household, hold(.oneLegStance, 2, 30, .perLeg), hold(.oneLegStanceCushion, 3, 30, .perLeg),
                         hold(.oneLegStanceCushion, 3, 30, .perLeg))]
        case .anklePress:
            return [own(hold(.ankleEversionPress, 2, 20, .perLeg), hold(.ankleEversionPress, 3, 20, .perLeg),
                        hold(.ankleEversionPress, 3, 30, .perLeg)),
                    band(.anyBand, reps(.ankleEversionBand, 2, 10, .perLeg), reps(.ankleEversionBand, 3, 10, .perLeg),
                         reps(.ankleEversionBand, 3, 12, .perLeg))]
        case .ankleCalf:
            return [own(reps(.calfRaise, 3, 15), reps(.singleLegCalfRaise, 2, 10, .perLeg), reps(.singleLegCalfRaise, 2, 12, .perLeg)),
                    home(.household, reps(.calfRaise, 3, 15), reps(.stepCalfRaise, 2, 10, .perLeg), reps(.stepCalfRaise, 2, 12, .perLeg))]
        case .ankleControl:
            return [own(reps(.singleLegDeadlift, 2, 8, .perLeg), reps(.singleLegDeadlift, 2, 8, .perLeg), reps(.smallHops, 2, 10, .perLeg))]
        case .kneeHold:
            return [own(hold(.splitSquatHold, 2, 20, .perLeg), hold(.splitSquatHold, 3, 20, .perLeg), hold(.splitSquatHold, 3, 25, .perLeg)),
                    home(.household, hold(.wallSit, 3, 30), hold(.wallSit, 4, 30), hold(.wallSit, 4, 40))]
        case .kneeSquat:
            return [own(slow(.splitSquat, 2, 8, .perLeg), slow(.splitSquat, 3, 8, .perLeg), slow(.splitSquat, 3, 10, .perLeg)),
                    band(.longBand, slow(.splitSquat, 2, 8, .perLeg, load: .band), slow(.splitSquat, 3, 8, .perLeg, load: .band),
                         slow(.splitSquat, 3, 10, .perLeg, load: .band)),
                    home(.household, slow(.splitSquat, 2, 8, .perLeg), slow(.splitSquat, 3, 8, .perLeg, load: .backpack),
                         slow(.splitSquatRearFoot, 3, 10, .perLeg))]
        case .kneeStep:
            return [own(reps(.reverseLunge, 2, 8, .perLeg), reps(.reverseLunge, 2, 10, .perLeg), reps(.reverseLunge, 2, 10, .perLeg)),
                    band(.longBand, reps(.reverseLunge, 2, 8, .perLeg, load: .band), reps(.reverseLunge, 2, 10, .perLeg, load: .band),
                         reps(.reverseLunge, 2, 10, .perLeg, load: .band)),
                    home(.household, reps(.stepDown, 2, 8, .perLeg), reps(.stepDown, 2, 10, .perLeg), reps(.stepDown, 2, 10, .perLeg))]
        case .kneeBridge:
            return [own(reps(.gluteBridge, 3, 12), reps(.singleLegBridge, 2, 8, .perLeg), reps(.singleLegBridge, 2, 8, .perLeg))]
        case .groinAdduction:
            return [own(slow(.sideLyingAdduction, 2, 8, .perLeg), slow(.sideLyingAdduction, 3, 8, .perLeg),
                        slow(.sideLyingAdduction, 3, 10, .perLeg)),
                    band(.longBand, slow(.bandAdduction, 2, 10, .perLeg), slow(.bandAdduction, 3, 8, .perLeg),
                         slow(.bandAdduction, 3, 10, .perLeg)),
                    home(.household, slow(.sideLyingAdduction, 2, 8, .perLeg), slow(.sideLyingAdduction, 3, 8, .perLeg),
                         slow(.copenhagenShort, 2, 8, .perLeg))]
        case .groinSqueeze:
            return [own(hold(.adductorSqueeze, 4, 20), hold(.adductorSqueeze, 4, 30), hold(.adductorSqueeze, 4, 30))]
        case .groinOuterHip:
            return [own(reps(.sideLyingAbduction, 2, 10, .perLeg), reps(.sideLyingAbduction, 2, 10, .perLeg),
                        reps(.sideLyingAbduction, 2, 10, .perLeg)),
                    band(.anyBand, reps(.bandSideWalk, 2, 10, .perSide), reps(.bandSideWalk, 2, 10, .perSide),
                         reps(.bandSideWalk, 2, 10, .perSide))]
        case .groinTrunk:
            return [own(hold(.sidePlank, 2, 20, .perSide), hold(.sidePlank, 2, 30, .perSide), hold(.sidePlank, 2, 30, .perSide))]
        case .hamstringBridge:
            return [own(reps(.gluteBridge, 3, 12), reps(.singleLegBridge, 3, 8, .perLeg), reps(.singleLegBridge, 3, 10, .perLeg)),
                    band(.anyBand, reps(.gluteBridge, 3, 12, load: .band), nil, nil),
                    home(.household, reps(.gluteBridge, 3, 12, load: .heelsOnChair),
                         reps(.singleLegBridge, 3, 8, .perLeg, load: .heelsOnChair),
                         reps(.singleLegBridge, 3, 10, .perLeg, load: .heelsOnChair))]
        case .hamstringCurl:
            return [own(reps(.bridgeWalkout, 3, 5, nil, .tempo(6)), reps(.bridgeWalkout, 3, 6, nil, .tempo(6)), reps(.bridgeWalkout, 3, 8, nil, .tempo(6))),
                    band(.anyBand, reps(.bandLegCurl, 2, 10, .perLeg), reps(.bandLegCurl, 3, 8, .perLeg), reps(.bandLegCurl, 3, 10, .perLeg)),
                    home(.household, slow(.slidingLegCurl, 3, 6), slow(.slidingLegCurl, 3, 8), slow(.slidingLegCurl, 3, 10))]
        case .hamstringHinge:
            return [own(reps(.singleLegDeadlift, 2, 8, .perLeg), reps(.singleLegDeadlift, 3, 8, .perLeg),
                        reps(.singleLegDeadlift, 3, 8, .perLeg)),
                    band(.longBand, reps(.singleLegDeadlift, 2, 8, .perLeg, load: .band),
                         reps(.singleLegDeadlift, 3, 8, .perLeg, load: .band), reps(.singleLegDeadlift, 3, 8, .perLeg, load: .band)),
                    home(.household, reps(.singleLegDeadlift, 2, 8, .perLeg), reps(.singleLegDeadlift, 3, 8, .perLeg, load: .backpack),
                         reps(.singleLegDeadlift, 3, 8, .perLeg, load: .backpack))]
        case .hamstringTrunk, .hipTrunk:
            return [HomeOption(track: .ownWeight, need: .nothing, doses: plank2)]
        case .calfStraight:
            return [own(reps(.calfRaise, 3, 15), reps(.singleLegCalfRaise, 3, 10, .perLeg), reps(.singleLegCalfRaise, 3, 12, .perLeg)),
                    home(.household, reps(.calfRaise, 3, 15), reps(.stepCalfRaise, 3, 10, .perLeg),
                         reps(.stepCalfRaise, 3, 12, .perLeg, load: .backpack))]
        case .calfSecond:
            return [own(hold(.calfRaiseHold, 3, 30), hold(.calfRaiseHold, 4, 30), hold(.calfRaiseHold, 4, 40)),
                    home(.household, reps(.seatedCalfRaise, 3, 12), reps(.seatedCalfRaise, 3, 15), reps(.seatedCalfRaise, 3, 15))]
        case .calfLowering:
            return [own(reps(.singleLegCalfRaise, 2, 8, .perLeg), slow(.slowLowering, 2, 12), slow(.slowLowering, 2, 15))]
        case .calfSpring:
            return [own(hold(.oneLegStance, 2, 30, .perLeg), reps(.reboundCalfRaise, 3, 20), reps(.reboundCalfRaise, 2, 20))]
        case .hipSide:
            return [own(reps(.sideLyingAbduction, 2, 10, .perLeg), reps(.sideLyingAbduction, 3, 10, .perLeg),
                        reps(.sideLyingAbduction, 3, 12, .perLeg)),
                    band(.anyBand, reps(.bandSideWalk, 2, 10, .perSide), reps(.bandSideWalk, 3, 10, .perSide),
                         reps(.bandSideWalk, 3, 12, .perSide))]
        case .hipBridge:
            return [own(reps(.gluteBridge, 3, 12), reps(.singleLegBridge, 3, 8, .perLeg), reps(.singleLegBridge, 3, 10, .perLeg)),
                    band(.anyBand, reps(.gluteBridge, 3, 12, load: .band), nil, nil),
                    home(.household, reps(.gluteBridge, 3, 12, load: .backpack),
                         reps(.singleLegBridge, 3, 8, .perLeg, load: .heelsOnChair),
                         reps(.singleLegBridge, 3, 10, .perLeg, load: .heelsOnChair))]
        case .hipSingleLeg:
            return [own(reps(.reverseLunge, 2, 8, .perLeg), reps(.reverseLunge, 2, 10, .perLeg), reps(.singleLegDeadlift, 2, 10, .perLeg)),
                    band(.longBand, reps(.reverseLunge, 2, 8, .perLeg, load: .band), reps(.reverseLunge, 2, 10, .perLeg, load: .band),
                         reps(.singleLegDeadlift, 2, 10, .perLeg, load: .band)),
                    home(.household, reps(.stepUp, 2, 8, .perLeg), reps(.stepUp, 2, 10, .perLeg, load: .backpack),
                         reps(.singleLegDeadlift, 2, 10, .perLeg, load: .backpack))]
        case .trunkSide:
            return [own(hold(.sidePlank, 3, 20, .perSide), hold(.sidePlank, 3, 25, .perSide), hold(.sidePlank, 3, 30, .perSide))]
        case .trunkRotation:
            return [own(reps(.birdDog, 2, 8, .perSide), reps(.birdDog, 2, 10, .perSide), reps(.birdDog, 3, 10, .perSide)),
                    band(.longBand, reps(.pallofPress, 2, 8, .perSide), reps(.pallofPress, 2, 10, .perSide),
                         reps(.pallofPress, 3, 10, .perSide))]
        case .trunkFront:
            return [own(reps(.deadBug, 2, 8, .perSide), reps(.deadBug, 2, 8, .perSide), reps(.deadBug, 2, 8, .perSide)),
                    home(.nothing, hold(.frontPlank, 3, 20), hold(.frontPlank, 3, 30), hold(.frontPlank, 3, 40))]
        case .trunkBridge:
            return [own(reps(.gluteBridge, 3, 12), reps(.gluteBridge, 3, 15), reps(.singleLegBridge, 2, 8, .perLeg)),
                    band(.anyBand, reps(.gluteBridge, 3, 12, load: .band), reps(.gluteBridge, 3, 15, load: .band), nil),
                    home(.household, reps(.gluteBridge, 3, 12, load: .backpack), reps(.gluteBridge, 3, 15, load: .backpack),
                         reps(.singleLegBridge, 2, 8, .perLeg, load: .heelsOnChair))]
        }
    }
}
