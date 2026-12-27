@testable import AppCore
import Foundation
import Testing

/// Gym phase 1 (docs/research/GYM.md, GYM_IMPLEMENTED.md): catalogue, set generator, swap list, prescription,
/// autoregulation (the research's worked example in §3.5 is a test case), progression and the rules.
struct GymTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    /// Tuesday 2026-12-01 plus `offset` days, at `hour` UTC.
    func day(_ offset: Int, hour: Int = 0) -> Date {
        let tuesday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1))!
        return calendar.date(byAdding: .hour, value: 24 * offset + hour, to: tuesday)!
    }

    func info(_ exercise: Exercise) -> GymExerciseInfo { GymCatalog.info(exercise)! }

    func plan(_ part: GymPart, _ variant: GymVariant = .strength, _ mechanics: GymMechanicsChoice = .mix,
              place: GymPlace = .gym, disliked: Set<Exercise> = [], recent: [Exercise: Date] = [:]) -> GymSetPlan {
        GymGenerator.generate(GymSetRequest(part: part, variant: variant, mechanics: mechanics, place: place), disliked: disliked,
                              recent: recent)
    }

    func planner(matches: [Int], schedule: WeeklySchedule = WeeklySchedule(sessions: []), log: [ActivityLogEntry] = [],
                 pain: [BodyRegion: Int] = [:], hardDayStreak: Int = 0) -> WorkoutPlanner {
        WorkoutPlanner(today: day(0, hour: 9), calendar: calendar, matchDays: Set(matches.map { day($0) }), schedule: schedule,
                       readiness: .green, hardDayStreak: hardDayStreak, pain: pain, log: log)
    }

    // MARK: Catalogue

    @Test func theCatalogueCoversEveryPartAndIsConsistent() {
        let all = GymCatalog.all
        #expect(all.count == 76)
        #expect(Set(all.map(\.exercise)).count == all.count)
        #expect(Set(all.map(\.animationID)).count == all.count)
        for row in all {
            #expect(!row.parts.isEmpty && (1...3).contains(row.difficulty), "\(row.exercise)")
            #expect(!row.variants.isEmpty, "\(row.exercise)")
            #expect(row.animationID == "gym.\(row.exercise.rawValue)")
            for language in AppLanguage.allCases {
                #expect(!row.exercise.title(in: language).isEmpty)
            }
        }
        for part in GymPart.allCases {
            #expect(all.contains { $0.parts.contains(part) }, "\(part)")
        }
        let shoulderFree = all.filter { $0.parts.contains { $0.isUpperBody } }.allSatisfy { $0.regions.contains(.other) }
        #expect(shoulderFree, "upper-body exercises load `other` (no shoulder region, decision 6)")
    }

    @Test func theDefaultsAreTheResearchRecommendations() {
        #expect(!GymDefaults.showsHypertrophy)
        #expect(GymVariant.offered == [.strength, .power, .isometric])
        // G2 (decided 4 Dec 2026): leg isometrics are light legs.
        #expect(GymDefaults.isometricLegsAsLowLeg)
        #expect(!GymDefaults.asksRepsLeftAfterEasy)
        #expect(!GymDefaults.offersOlympicLifts)
        // Advice, not a lock (23 Dec 2026).
        #expect(!GymDefaults.customSetsFollowLimits)
        #expect(GymDefaults.programmesCountInsideSets)
    }

    // MARK: Arms, several parts and the time (22 Dec 2026)

    @Test func armsHaveTheirOwnSet() {
        let gym = plan(.arms).exercises.map(\.exercise)
        #expect(gym == [.underhandChinUp, .closeGripPushUp, .bicepsCurl, .tricepsPushdown])
        let home = plan(.arms, place: .homeDumbbells).exercises.map(\.exercise)
        #expect(!home.contains(.underhandChinUp) && home.contains(.bicepsCurl) && home.contains(.tricepsPushdown))
        #expect(plan(.arms, .strength, .isolation).exercises.allSatisfy { $0.info?.mechanics == .isolation })
        #expect(GymGenerator.variants(for: .arms) == [.strength, .isometric])
    }

    @Test func severalPartsWithTimeGetTheirOwnExercises() throws {
        let request = GymSetRequest(part: .legs, moreParts: [.core, .arms], minutes: 90)
        let set = GymGenerator.generate(request)
        #expect(!set.combined)
        #expect(GymRules.estimatedMinutes(set) <= 90)
        let primaries = set.exercises.compactMap(\.info?.primaryPart)
        for part in [GymPart.legs, .core] {
            #expect(primaries.filter { $0 == part }.count >= 2, "\(part)")
        }
        #expect(set.exercises.contains { $0.info?.parts.contains(.arms) == true })
        // Grouped by part, the first part first; one main lift only.
        let legs = try #require(primaries.lastIndex(of: .legs))
        let core = try #require(primaries.firstIndex(of: .core))
        #expect(legs < core)
        #expect(set.exercises.filter { $0.prescription.role == .primary }.count == 1)
        #expect(GymFormat.cover(set, language: .en) == "Each part gets its own exercises.")
    }

    @Test func severalPartsInLittleTimeAreCoveredByCompoundLifts() throws {
        let request = GymSetRequest(part: .legs, moreParts: [.core, .arms], minutes: 40)
        let set = GymGenerator.generate(request)
        #expect(set.combined)
        let worked = set.exercises.compactMap(\.info).reduce(into: Set<GymPart>()) { $0.formUnion($1.works) }
        #expect(worked.isSuperset(of: [.legs, .core, .arms]))
        let first = try #require(set.exercises.first?.info)
        #expect(first.mechanics == .compound)
        #expect(GymRules.estimatedMinutes(set) <= 40)
        #expect(!set.alsoWorks.isEmpty && Set(set.alsoWorks).isDisjoint(with: [.legs, .core, .arms]))
        #expect(GymFormat.cover(set, language: .cs) == "Na 40 min: složené cviky, které pokryjí všechny vybrané partie.")
        let line = try #require(GymFormat.alsoWorks(set, language: .cs))
        #expect(line.hasPrefix("Zapojí se i: "))
        // Without a time every part gets its full set.
        let full = GymGenerator.generate(GymSetRequest(part: .legs, moreParts: [.core, .arms]))
        #expect(!full.combined && full.exercises.count > set.exercises.count)
    }

    @Test func onePartFitsTheTime() throws {
        let full = plan(.legs)
        let short = GymGenerator.generate(GymSetRequest(part: .legs, minutes: 30))
        #expect(short.exercises.count < full.exercises.count)
        #expect(GymRules.estimatedMinutes(short) <= 30 || short.exercises.count == 1)
        let first = try #require(short.exercises.first)
        #expect(first.exercise == full.exercises.first?.exercise && first.prescription.role == .primary)
        #expect(GymGenerator.generate(GymSetRequest(part: .legs, minutes: 90)).exercises == full.exercises)
    }

    @Test func severalPartsShareTheirVariants() {
        #expect(GymGenerator.variants(for: [.legs, .back]) == [.strength, .isometric])
        #expect(GymGenerator.variants(for: [.legs]) == GymGenerator.variants(for: .legs))
        #expect(GymSetRequest(part: .legs, moreParts: [.core, .legs]).parts == [.legs, .core])
        #expect(GymSetRequest(part: .chest, moreParts: [.arms]).partsTitle(in: .en) == "Chest + Arms")
        var request = GymSetRequest(part: .legs)
        request.toggle(.core)
        request.toggle(.arms)
        #expect(request.parts == [.legs, .core, .arms])
        request.toggle(.legs)
        #expect(request.parts == [.core, .arms] && request.part == .core)
        request.toggle(.fullBody)
        #expect(request.parts == [.fullBody])
        request.toggle(.chest)
        #expect(request.parts == [.chest])
        request.toggle(.chest)
        #expect(request.parts == [.chest])
    }

    @Test func requestsAndSetsFromBeforeSeveralPartsStillLoad() throws {
        let old = #"{"part":"legs","variant":"strength","mechanics":"mix","place":"gym"}"#
        let request = try JSONDecoder().decode(GymSetRequest.self, from: Data(old.utf8))
        #expect(request == GymSetRequest(part: .legs))
        let oldPlan = #"{"request":\#(old),"exercises":[]}"#
        let plan = try JSONDecoder().decode(GymSetPlan.self, from: Data(oldPlan.utf8))
        #expect(!plan.combined && plan.request.parts == [.legs])
        let new = GymGenerator.generate(GymSetRequest(part: .chest, moreParts: [.arms], minutes: 30))
        #expect(try JSONDecoder().decode(GymSetPlan.self, from: JSONEncoder().encode(new)) == new)
    }

    // MARK: Generator (GYM.md §2.6)

    @Test func legStrengthFollowsTheResearchSlots() throws {
        let set = plan(.legs)
        let patterns = set.exercises.compactMap { $0.info?.pattern }
        #expect(patterns == [.hinge, .singleLeg, .kneeFlexion, .adduction, .calf])
        #expect(set.exercises.map(\.exercise) == [.trapBarDeadlift, .splitSquatRearFoot, .nordic, .sideLyingAdduction, .standingCalfRaise])
        let first = try #require(set.exercises.first)
        #expect(first.prescription.role == .primary)
        #expect(set.exercises.filter { $0.prescription.role == .primary }.count == 1)
        // Compound first, then isolation (ACSM ordering).
        let mechanics = set.exercises.compactMap { $0.info?.mechanics }
        #expect(mechanics == [.compound, .compound, .isolation, .isolation, .isolation])
    }

    @Test func compoundAndIsolationChoicesFilterAndKeepTheFootballExercises() {
        let compound = plan(.legs, .strength, .compound)
        #expect(compound.exercises.count >= 3)
        #expect(compound.exercises.allSatisfy { $0.info?.mechanics == .compound })
        let isolation = plan(.legs, .strength, .isolation)
        #expect(isolation.exercises.allSatisfy { $0.info?.mechanics == .isolation })
        #expect(isolation.exercises.contains { $0.exercise == .nordic })
        // A new player starts on the card's level 1: side-lying adduction, as in the library.
        #expect(isolation.exercises.contains { $0.exercise == .sideLyingAdduction })
        #expect(isolation.exercises.contains { $0.exercise == .legExtension })
        // Core is all compound: the choice changes nothing.
        #expect(plan(.core, .strength, .isolation) == GymSetPlan(request: GymSetRequest(part: .core, mechanics: .isolation),
                                                                exercises: plan(.core).exercises))
    }

    @Test func powerAndIsometricSetsUseTheirOwnExercises() {
        let power = plan(.legs, .power)
        #expect(power.exercises.filter { $0.variant == .power }.allSatisfy { $0.info?.variants.contains(.power) == true })
        #expect(power.exercises.contains { $0.info?.pattern == .jump })
        #expect(GymGenerator.jumpContacts(power) <= GymPrescription.maxJumpContacts)
        let iso = plan(.legs, .isometric)
        #expect(iso.exercises.map(\.exercise) == [.isoSquatPins, .isoMidThighPull, .splitSquatHold, .copenhagenHold, .calfRaiseHold])
        #expect(iso.exercises.allSatisfy { [.hold, .maxPush].contains($0.prescription.role) })
    }

    @Test func everyPartOffersWhatTheCatalogueCanFill() {
        for part in GymPart.allCases {
            let variants = GymGenerator.variants(for: part)
            #expect(variants.contains(.strength), "\(part)")
            for variant in variants { #expect(!plan(part, variant).isEmpty, "\(part) \(variant)") }
        }
        #expect(!GymGenerator.variants(for: .back).contains(.power))
        #expect(GymGenerator.variants(for: .legs) == [.strength, .power, .isometric])
    }

    @Test func thePlaceFiltersEquipmentAndTurnsMissingWeightsIntoReps() {
        let home = plan(.legs, .strength, .mix, place: .noEquipment)
        #expect(!home.isEmpty)
        for item in home.exercises {
            let row = info(item.exercise)
            #expect(row.available(at: .noEquipment), "\(item.exercise)")
            #expect(row.effectiveLoad(at: .noEquipment) != .external, "\(item.exercise)")
            #expect(!item.prescription.usesLoad, "\(item.exercise)")
        }
        let dumbbells = plan(.legs, .strength, .mix, place: .homeDumbbells)
        #expect(dumbbells.exercises.allSatisfy { [GymTool.dumbbell, .band, .bodyweight].contains(info($0.exercise).tool)
            || info($0.exercise).bodyweightOK })
    }

    @Test func dislikedExercisesStayOutAndUsualOnesKeepTheirSlot() {
        let usual = plan(.legs, recent: [.backSquat: day(-7), .reverseLunge: day(-7)])
        #expect(usual.exercises.prefix(2).map(\.exercise) == [.backSquat, .reverseLunge])
        let without = plan(.legs, disliked: [.trapBarDeadlift, .splitSquatRearFoot])
        #expect(!without.exercises.contains { $0.exercise == .trapBarDeadlift || $0.exercise == .splitSquatRearFoot })
        #expect(without.exercises.count == 5)
    }

    // MARK: Swap (GYM.md §2.4)

    @Test func lungesSwapToTheSameMovementFirstThenTheSamePart() {
        var set = plan(.legs)
        set = GymGenerator.swap(set, replacing: .splitSquatRearFoot, with: .forwardLunge)
        let options = GymGenerator.swaps(for: .forwardLunge, in: set)
        let firstOption = options.samePattern.first
        #expect(firstOption == Exercise.reverseLunge)
        #expect(Set(options.samePattern).isSuperset(of: [.reverseLunge, .splitSquatRearFoot, .stepUp, .splitSquat]))
        #expect(options.samePattern.allSatisfy { info($0).pattern == .singleLeg && info($0).supports(.strength) })
        #expect(options.samePart.contains(.gobletSquat) && options.samePart.contains(.legPress))
        #expect(options.samePart.allSatisfy { info($0).pattern != .singleLeg && info($0).parts.contains(.legs) })
        // Nothing already in the set is offered, and power or isometric exercises are not offered in a strength set.
        let offered = options.samePattern + options.samePart
        #expect(!offered.contains { set.exercises.map(\.exercise).contains($0) })
        #expect(!offered.contains(.splitSquatHold) && !offered.contains(.boxJump))
    }

    @Test func aSwapKeepsTheSlotAndRecalculatesTheDose() throws {
        let set = plan(.legs)
        let swapped = GymGenerator.swap(set, replacing: .trapBarDeadlift, with: .backSquat)
        let first = try #require(swapped.exercises.first)
        #expect(first.exercise == .backSquat && first.slot == 0 && first.prescription.role == .primary)
        let curl = GymGenerator.swap(set, replacing: .nordic, with: .lyingLegCurl)
        let curlDose = try #require(curl.exercises.first { $0.exercise == .lyingLegCurl })
        #expect(curlDose.prescription.role == .accessory && curlDose.slot == 2)
    }

    @Test func aMainLiftSwappedAwayAndBackGetsItsMainDoseAgain() throws {
        let set = plan(.legs)
        let isolation = GymGenerator.swap(set, replacing: .trapBarDeadlift, with: .legExtension)
        #expect(isolation.exercises.first?.prescription.role == .accessory)
        let back = GymGenerator.swap(isolation, replacing: .legExtension, with: .backSquat)
        let first = try #require(back.exercises.first)
        #expect(first.exercise == .backSquat && first.prescription.role == .primary && first.prescription.sets == 4)
        // One main lift only: the single-leg slot stays a supplementary lift.
        let single = GymGenerator.swap(back, replacing: .splitSquatRearFoot, with: .gobletSquat)
        #expect(single.exercises.filter { $0.prescription.role == .primary }.map(\.exercise) == [.backSquat])
    }

    @Test func dislikedExercisesGoToTheBottomOfTheSwapList() {
        let set = plan(.legs)
        let options = GymGenerator.swaps(for: .splitSquatRearFoot, in: set, disliked: [.reverseLunge])
        #expect(!options.samePattern.contains(.reverseLunge))
        #expect(options.disliked == [.reverseLunge])
    }

    /// GYM.md §6.3 and the MDR line: a sore area blocks the whole set; the swap list is the same with or without pain.
    @Test func painBlocksTheSetButNeverShapesTheSwapList() {
        let set = plan(.legs)
        let calm = planner(matches: [6])
        let sore = planner(matches: [6], pain: [.knee: 2])
        let calmVerdict = GymRules.evaluate(set, planner: calm)
        let soreVerdict = GymRules.evaluate(set, planner: sore)
        #expect(calmVerdict.availability.isAllowed)
        #expect(soreVerdict.availability.block == .sore(.knee))
        #expect(soreVerdict.blocksStart)
        let options = GymGenerator.swaps(for: .splitSquatRearFoot, in: set)
        #expect(options.samePattern.contains { info($0).regions.contains(.knee) })
        let regenerated = GymGenerator.generate(set.request)
        #expect(regenerated == set)
    }

    // MARK: Prescription (GYM.md §3.1)

    @Test func dosesFollowTheResearchTable() throws {
        let legs = plan(.legs)
        let main = try #require(legs.exercises.first?.prescription)
        let mainOK = main.sets == 4 && main.reps == 4 && main.repRange == 4...6 && main.restSeconds == 180 && main.rir == 1.5
        #expect(mainOK && main.tempo == .controlled)
        let single = try #require(legs.exercises.first { $0.exercise == .splitSquatRearFoot }?.prescription)
        let singleOK = single.role == .secondary && single.sets == 3 && single.reps == 6 && single.perSide && single.restSeconds == 120
        #expect(singleOK)
        let calf = try #require(legs.exercises.first { $0.exercise == .standingCalfRaise }?.prescription)
        let calfOK = calf.role == .accessory && calf.reps == 8 && calf.restSeconds == 75
        #expect(calfOK)
        let nordic = try #require(legs.exercises.first { $0.exercise == .nordic }?.prescription)
        let nordicOK = nordic.role == .card && nordic.sets == 2 && nordic.reps == 4 && nordic.tempo == .slowLowering
        #expect(nordicOK)

        let power = plan(.legs, .power)
        let jump = try #require(power.exercises.first?.prescription)
        let jumpOK = jump.role == .jump && jump.sets == 3 && jump.reps == 5 && jump.restSeconds == 90
        #expect(jumpOK)
        let swing = try #require(power.exercises.first { $0.exercise == .kettlebellSwing }?.prescription)
        #expect(swing.role == .loadedPower && swing.restSeconds == 150 && swing.mode == .byFeel)
        let hop = try #require(power.exercises.first { $0.exercise == .singleLegHop }?.prescription)
        let hopOK = hop.reps == 4 && hop.perSide
        #expect(hopOK)

        let iso = plan(.legs, .isometric)
        let push = try #require(iso.exercises.first?.prescription)
        let pushOK = push.role == .maxPush && push.sets == 4 && push.seconds == 5
        #expect(pushOK)
        let hold = try #require(iso.exercises.first { $0.exercise == .splitSquatHold }?.prescription)
        let holdOK = hold.role == .hold && hold.sets == 3 && hold.seconds == 30 && hold.perSide
        #expect(holdOK)
    }

    @Test func theNordicTakesTheCardDoseAtThePlayersLevel() throws {
        let maintenance = WorkoutProgress(level: 3, levels: 4, exposures: 12, lastDone: nil, step: .top, phase: .maintenance,
                                          deloadWeek: false)
        let advanced = GymGenerator.generate(GymSetRequest(part: .legs), progress: [.nordic: maintenance])
        let nordic = try #require(advanced.exercises.first { $0.exercise == .nordic }?.prescription)
        let maintenanceOK = nordic.sets == 2 && nordic.reps == 5
        #expect(maintenanceOK)
        let third = WorkoutProgress(level: 2, levels: 4, exposures: 5, lastDone: nil, step: .advance, phase: .buildUp, deloadWeek: false)
        let middle = GymGenerator.generate(GymSetRequest(part: .legs), progress: [.nordic: third])
        let dose = try #require(middle.exercises.first { $0.exercise == .nordic }?.prescription)
        let levelOK = dose.sets == 3 && dose.reps == 5
        #expect(levelOK)
    }

    // MARK: Autoregulation (GYM.md §3.5, the research's worked example)

    /// Squat, target 5 reps at RIR 2; suggested 50 kg, Martin does 70 kg × 5.
    let target5 = GymPrescription(role: .primary, sets: 4, reps: 5, repsLow: 4, repsHigh: 6, rir: 2, rirLow: 1, rirHigh: 3,
                                  restSeconds: 180, tempo: .controlled, perSide: false)

    @Test func martinsSeventyKilosWorkLikeTheResearchExample() throws {
        let squat = info(.backSquat)
        let right = GymSetLog(load: 70, reps: 5, rating: .right, suggested: 50, target: 5)
        let estimate = try #require(GymLoadEngine.estimatedMax(right))
        #expect(abs(estimate - 86.33) < 0.01)
        let same = GymLoadEngine.nextSet(after: right, prescription: target5, info: squat, calibration: false)
        let sameLoad = try #require(same.load)
        #expect(sameLoad == 70)
        let hard = GymLoadEngine.nextSet(after: GymSetLog(load: 70, reps: 3, rating: .hard, suggested: 50, target: 5),
                                         prescription: target5, info: squat, calibration: false)
        let hardLoad = try #require(hard.load)
        #expect(hardLoad == 60)
        let easy = GymLoadEngine.nextSet(after: GymSetLog(load: 70, reps: 5, rating: .easy, suggested: 50, target: 5),
                                         prescription: target5, info: squat, calibration: false)
        let easyLoad = try #require(easy.load)
        #expect(easyLoad == 72.5)
        let easyChange = easy.change == 2.5
        #expect(easy.reason == .afterSet(.easy) && easyChange)

        // Next session, 4 × 4 at RIR 1–2: 86.3 / (1 + 5.5/30) = 72.9 → 72.5 kg, built on 70, not on 50.
        let next = GymLoadEngine.nextSession(squat, prescription: .primary, history: [GymLoadEngine.Past(date: day(-3), sets: [right])],
                                             today: day(0), calendar: calendar)
        let nextLoad = try #require(next.load)
        #expect(nextLoad == 72.5)
        #expect(next.reason == .fromEstimate)
    }

    @Test func aTypedWeightWinsOverEverythingBeforeIt() throws {
        let squat = info(.backSquat)
        // Heavy early sets, then the player drops to 60 by hand: the next session builds on 60.
        let sets = [GymSetLog(load: 80, reps: 4, rating: .right, suggested: 80, target: 4),
                    GymSetLog(load: 80, reps: 3, rating: .hard, suggested: 80, target: 4),
                    GymSetLog(load: 60, reps: 4, rating: .right, suggested: 75, target: 4),
                    GymSetLog(load: 60, reps: 4, rating: .right, suggested: 60, target: 4)]
        let past = GymLoadEngine.Past(date: day(-4), sets: sets)
        let working = past.workingLoad == 60
        #expect(working)
        let next = GymLoadEngine.nextSession(squat, prescription: .primary, history: [past], today: day(0), calendar: calendar)
        let load = try #require(next.load)
        #expect(load >= 60 && load <= 62.5)
    }

    @Test func easyAlwaysMovesUpAndCapsHoldWithinASession() throws {
        let squat = info(.backSquat)
        let light = GymLoadEngine.nextSet(after: GymSetLog(load: 20, reps: 4, rating: .easy, suggested: 20, target: 4),
                                          prescription: .primary, info: squat, calibration: false)
        let lightLoad = try #require(light.load)
        #expect(lightLoad == 22.5)
        // 50 kg × 12, easy, aiming at 4 reps: the estimate says 64.8 kg, the +20 % cap says 60.
        let capped = GymLoadEngine.nextSet(after: GymSetLog(load: 50, reps: 12, rating: .easy, suggested: 50, target: 4),
                                           prescription: .primary, info: squat, calibration: false)
        let cappedLoad = try #require(capped.load)
        #expect(cappedLoad == 60)
        // The first session lifts the cap: 20 kg x 15, easy, goes to 25 kg instead of 22.5 kg.
        let emptyBar = GymSetLog(load: 20, reps: 15, rating: .easy, suggested: 20, target: 4)
        let free = try #require(GymLoadEngine.nextSet(after: emptyBar, prescription: .primary, info: squat, calibration: true).load)
        let held = try #require(GymLoadEngine.nextSet(after: emptyBar, prescription: .primary, info: squat, calibration: false).load)
        #expect(free == 25 && held == 22.5)
        // First session: "hard" takes at least 10 % off (§3.4).
        let calibrationHard = GymLoadEngine.nextSet(after: GymSetLog(load: 40, reps: 4, rating: .hard, suggested: 40, target: 4),
                                                    prescription: .primary, info: squat, calibration: true)
        let hardLoad = try #require(calibrationHard.load)
        #expect(hardLoad <= 36)
        // "Right" in the first session keeps the weight: this is the working weight.
        let calibrationRight = GymLoadEngine.nextSet(after: GymSetLog(load: 40, reps: 4, rating: .right, suggested: 40, target: 4),
                                                     prescription: .primary, info: squat, calibration: true)
        let kept = calibrationRight.load == 40
        #expect(kept)
    }

    @Test func aTypedWeightTakesTenthsWithACommaOrADot() {
        let read = ["12.5", "12,5", " 7,3 ", "12.34", "20"].map(GymStrings.typedWeight)
        #expect(read == [12.5, 12.5, 7.3, 12.3, 20])
        for wrong in ["", ",", "0", "-5", "1.2.3", "501", "1e2", "abc"] { #expect(GymStrings.typedWeight(wrong) == nil, "\(wrong)") }
    }

    /// 12.5 kg dumbbells: the next weights are counted from them, not from whole steps of two kilograms.
    @Test func aWeightBetweenTheStepsIsKeptAndBuiltOn() throws {
        let press = info(.dumbbellBenchPress), steps = GymLoadEngine.steps(press)
        #expect(GymLoadEngine.heavier(12.5, steps) == 14.5 && GymLoadEngine.lighter(12.5, steps) == 10.5)
        #expect(GymLoadEngine.lighter(2.5, steps) == 2 && GymLoadEngine.lighter(1.5, steps) == 1.5)
        var next: [SetRating: Double] = [:]
        for rating in SetRating.allCases {
            let set = GymSetLog(load: 12.5, reps: 4, rating: rating, suggested: 12, target: 4)
            next[rating] = GymLoadEngine.nextSet(after: set, prescription: .primary, info: press, calibration: false).load
        }
        let right = next[.right] == 12.5, easy = next[.easy] == 14.5
        #expect(right && easy)
        #expect(try #require(next[.hard]) <= 12.5)
        let past = GymLoadEngine.Past(date: day(-4), sets: [GymSetLog(load: 12.5, reps: 4, rating: .right, suggested: 12, target: 4)])
        let later = GymLoadEngine.nextSession(press, prescription: .primary, history: [past], today: day(0), calendar: calendar)
        #expect(try #require(later.load) >= 12.5)
    }

    /// A 15 kg bar: the suggestion does not jump back to the usual 20 kg.
    @Test func aBarLighterThanUsualStaysTheStart() {
        let set = GymSetLog(load: 15, reps: 4, rating: .right, suggested: 20, target: 4)
        let next = GymLoadEngine.nextSet(after: set, prescription: .primary, info: info(.backSquat), calibration: false)
        let kept = next.load == 15
        #expect(kept)
    }

    /// No rep is a missed set whatever the button said: 15 % lighter, one step at least, and no estimate from it.
    @Test func aMissedSetIsHardAndFifteenPercentLighter() {
        let squat = info(.backSquat)
        for rating in SetRating.allCases {
            let missed = GymSetLog(load: 80, reps: 0, rating: rating, suggested: 80, target: 4)
            #expect(missed.isMissed && missed.effectiveRating == .hard)
            let next = GymLoadEngine.nextSet(after: missed, prescription: .primary, info: squat, calibration: false)
            let nextOK = next.load == 67.5 && next.change == -12.5
            #expect(nextOK && next.reason == .afterSet(.hard))
        }
        let bar = GymLoadEngine.nextSet(after: GymSetLog(load: 20, reps: 0, rating: .hard, suggested: 20, target: 4),
                                        prescription: .primary, info: squat, calibration: true)
        let barOK = bar.load == 20
        #expect(barOK)
        let past = GymLoadEngine.Past(date: day(-3), sets: [GymSetLog(load: 100, reps: 0, rating: .right, suggested: 100, target: 4),
                                                             GymSetLog(load: 60, reps: 4, rating: .right, suggested: 60, target: 4)])
        let estimateOK = past.estimateSet?.load == 60 && abs((past.estimatedMax ?? 0) - 72) < 0.01
        #expect(estimateOK)
    }

    @Test func noRatingMeansRightForTheFullCountAndHardForFewer() {
        #expect(GymSetLog(load: 50, reps: 5, target: 5).effectiveRating == .right)
        #expect(GymSetLog(load: 50, reps: 3, target: 5).effectiveRating == .hard)
        #expect(GymLoadEngine.repsInReserve(GymSetLog(load: 50, reps: 3, target: 5)) == 0)
        #expect(GymLoadEngine.repsInReserve(GymSetLog(load: 50, reps: 5, rating: .hard, target: 5)) == 0.5)
        #expect(GymLoadEngine.repsInReserve(GymSetLog(load: 50, reps: 5, rating: .easy, target: 5)) == 4)
    }

    @Test func theFirstSessionStartsLight() {
        let starts = [Exercise.backSquat, .gobletSquat, .dumbbellBenchPress, .kettlebellSwing, .pushUp].map { GymLoadEngine.startLoad(info($0)) }
        let expected: [Double?] = [20, 6, 4, 12, nil]
        #expect(starts == expected)
        let first = GymLoadEngine.nextSession(info(.backSquat), prescription: .primary, history: [], today: day(0), calendar: calendar)
        let startOK = first.load == 20
        #expect(first.reason == .calibration && startOK)
    }

    @Test func bigJumpsGetOneLineAndAreNeverRefused() {
        #expect(GymLoadEngine.isBigJump(70, best: 50))
        #expect(!GymLoadEngine.isBigJump(62.5, best: 50))
        #expect(!GymLoadEngine.isBigJump(70, best: nil))
    }

    @Test func theEstimateIsShownAsARange() throws {
        let range = try #require(GymLoadEngine.estimateRange(GymSetLog(load: 70, reps: 5, rating: .right, target: 5)))
        #expect(range.lowerBound < 86.33 && range.upperBound > 86.33)
        #expect(abs(range.upperBound - range.lowerBound - 70.0 * 2 / 30) < 0.01)
    }

    /// The range on the history screen comes from the set the estimate comes from: 60 × 12 (reps + RIR 14) is left out.
    @Test func theHistoryRangeComesFromTheEstimatingSet() throws {
        var log = GymLog()
        log.add(GymSessionLog(date: day(-2), request: GymSetRequest(part: .legs), exercises: [
            GymExerciseLog(exercise: .backSquat, prescription: .primary, sets: [
                GymSetLog(load: 60, reps: 12, rating: .right, suggested: 60, target: 4),
                GymSetLog(load: 70, reps: 4, rating: .hard, suggested: 70, target: 4),
            ]),
        ]))
        let point = try #require(log.history(.backSquat).last)
        let estimate = try #require(point.estimate)
        let range = try #require(point.estimateRange)
        #expect(abs(estimate - 80.5) < 0.01)
        #expect(range.contains(estimate))
    }

    // MARK: Progression between sessions (GYM.md §3.6)

    func past(_ offset: Int, _ load: Double, reps: Int, _ rating: SetRating, sets: Int = 4, target: Int = 4) -> GymLoadEngine.Past {
        GymLoadEngine.Past(date: day(offset), sets: Array(repeating: GymSetLog(load: load, reps: reps, rating: rating, suggested: load,
                                                                                target: target), count: sets))
    }

    @Test func theTopOfTheRangeStepsUpByTheEquipmentStep() throws {
        let squat = info(.backSquat)
        let early = GymLoadEngine.nextSession(squat, prescription: .primary, history: [past(-4, 60, reps: 6, .right)],
                                              today: day(0), calendar: calendar)
        let earlyLoad = try #require(early.load)
        #expect(earlyLoad == 65 && early.reason == .topOfRange)
        // After four weeks with the lift the barbell step is 2.5 kg, still capped at +10 %.
        let later = GymLoadEngine.nextSession(squat, prescription: .primary,
                                              history: [past(-40, 50, reps: 4, .right), past(-4, 60, reps: 6, .right)],
                                              today: day(0), calendar: calendar)
        let laterLoad = try #require(later.load)
        #expect(laterLoad >= 62.5 && laterLoad <= 66)
        // Isolation lifts move at most 5 %.
        let curl = GymLoadEngine.nextSession(info(.lyingLegCurl), prescription: .accessory,
                                             history: [past(-4, 40, reps: 12, .easy, sets: 3, target: 8)], today: day(0), calendar: calendar)
        let curlLoad = try #require(curl.load)
        #expect(curlLoad == 42.5)
    }

    @Test func twoHardSessionsEaseAndTwoWeeksOffRestart() throws {
        let squat = info(.backSquat)
        let eased = GymLoadEngine.nextSession(squat, prescription: .primary,
                                              history: [past(-8, 70, reps: 4, .hard), past(-4, 70, reps: 4, .hard)],
                                              today: day(0), calendar: calendar)
        let easedLoad = try #require(eased.load)
        #expect(easedLoad <= 66.5 && easedLoad >= 63 && eased.reason == .eased)
        let restart = GymLoadEngine.nextSession(squat, prescription: .primary, history: [past(-20, 70, reps: 5, .right)],
                                                today: day(0), calendar: calendar)
        let restartLoad = try #require(restart.load)
        // 0.9 × the 72.5 kg it would have been.
        #expect(restartLoad == 65 && restart.reason == .restart)
    }

    @Test func bodyweightAndHoldsProgressInRepsAndSeconds() {
        let pushUps = GymLoadEngine.nextSession(info(.pushUp), prescription: GymPrescription.bodyweight,
                                                history: [past(-3, 0, reps: 8, .right, sets: 3, target: 8)], today: day(0), calendar: calendar)
        let pushUpsOK = pushUps.reps == 9 && pushUps.load == nil
        #expect(pushUpsOK)
        let top = GymLoadEngine.nextSession(info(.pushUp), prescription: GymPrescription.bodyweight,
                                            history: [past(-3, 0, reps: 12, .right, sets: 3, target: 12)], today: day(0), calendar: calendar)
        let topOK = top.reps == 12
        #expect(topOK)
        let plank = GymLoadEngine.Past(date: day(-3), sets: Array(repeating: GymSetLog(seconds: 30, rating: .right, target: 30), count: 3))
        let hold = GymLoadEngine.nextSession(info(.frontPlank), prescription: GymPrescription.hold, history: [plank], today: day(0),
                                             calendar: calendar)
        let holdOK = hold.seconds == 35
        #expect(holdOK)
        let long = GymLoadEngine.Past(date: day(-3), sets: Array(repeating: GymSetLog(seconds: 45, rating: .easy, target: 45), count: 3))
        let capped = GymLoadEngine.nextSession(info(.frontPlank), prescription: GymPrescription.hold, history: [long], today: day(0),
                                               calendar: calendar)
        let cappedOK = capped.seconds == 45
        #expect(cappedOK)
    }

    @Test func powerLiftsMoveOneStepByFeel() {
        let swing = info(.kettlebellSwing)
        let up = GymLoadEngine.nextSet(after: GymSetLog(load: 16, reps: 5, rating: .easy, suggested: 16, target: 5),
                                       prescription: GymPrescription.loadedPower, info: swing, calibration: false)
        let upOK = up.load == 20
        #expect(upOK)
        let down = GymLoadEngine.nextSet(after: GymSetLog(load: 16, reps: 5, rating: .hard, suggested: 16, target: 5),
                                         prescription: GymPrescription.loadedPower, info: swing, calibration: false)
        let downOK = down.load == 12
        #expect(downOK)
    }

    /// Between sessions too (GYM_IMPLEMENTED.md §6): last time's last weight, a step up after "easy", down after "hard".
    @Test func powerLiftsStartFromLastTimesLastSetByFeel() {
        let swing = info(.kettlebellSwing)
        func next(_ sets: [GymSetLog], _ offset: Int = -3) -> GymSuggestion {
            GymLoadEngine.nextSession(swing, prescription: GymPrescription.loadedPower,
                                      history: [GymLoadEngine.Past(date: day(offset), sets: sets)], today: day(0), calendar: calendar)
        }
        func set(_ load: Double, _ rating: SetRating) -> GymSetLog { GymSetLog(load: load, reps: 5, rating: rating, suggested: load, target: 5) }
        let endedHard = next([set(16, .easy), set(20, .easy), set(24, .hard)])
        let hardOK = endedHard.load == 20 && endedHard.change == -4
        #expect(hardOK && endedHard.reason == .afterSet(.hard))
        let easy = next([set(24, .easy), set(24, .easy), set(24, .easy)])
        let easyOK = easy.load == 28
        #expect(easyOK && easy.reason == .afterSet(.easy))
        let right = next([set(20, .right), set(20, .right)])
        let rightOK = right.load == 20
        #expect(rightOK)
        let restart = next([set(20, .easy)], -20)
        let restartOK = restart.load == 16
        #expect(restartOK && restart.reason == .restart)
    }

    // MARK: Session state

    @Test func aSessionLogsSetsAndSuggestsFromTheHistory() throws {
        var log = GymLog()
        log.add(GymSessionLog(date: day(-3), request: GymSetRequest(part: .legs),
                              exercises: [GymExerciseLog(exercise: .trapBarDeadlift, prescription: .primary,
                                                         sets: [GymSetLog(load: 70, reps: 5, rating: .right, suggested: 50, target: 4)])]))
        var state = GymSessionState(plan: plan(.legs), started: day(0, hour: 18))
        let first = try #require(state.suggestion(0, log: log, calendar: calendar))
        let firstOK = first.load == 72.5
        #expect(firstOK && first.reason == .fromEstimate)
        for _ in 0..<4 {
            let set = GymSetLog(load: 72.5, reps: 4, rating: .right, suggested: 72.5, target: 4)
            state.log(set, at: 0)
        }
        #expect(state.isDone(0) && state.current == 1)
        let next = try #require(state.suggestion(1, log: log, calendar: calendar))
        let nextOK = next.load == 6
        #expect(next.reason == .calibration && nextOK)
        state.log(GymSetLog(load: 16, reps: 6, rating: .right, suggested: 6, target: 6), at: 1)
        #expect(GymLoadEngine.isBigJump(16, best: 6))
        let finished = state.finished(minutes: 50, effort: 7, at: day(0, hour: 19))
        #expect(finished.exercises.map(\.exercise) == [.trapBarDeadlift, .splitSquatRearFoot])
        #expect(finished.setCount == 5)
        log.add(finished)
        #expect(log.history(.trapBarDeadlift).count == 2)
        let times = log.timesDone[.trapBarDeadlift] ?? 0
        #expect(times == 2)
        #expect(log.past(.splitSquatRearFoot).count == 1)
    }

    /// The session goes exercise by exercise; taking a set back returns to its exercise.
    @Test func undoingASetReturnsToItsExercise() {
        var state = GymSessionState(plan: plan(.legs), started: day(0, hour: 18))
        let sets = state.logs[0].prescription.sets
        for _ in 0..<sets {
            state.log(GymSetLog(load: 60, reps: 4, rating: .right, suggested: 60, target: 4), at: 0)
        }
        #expect(state.current == 1)
        state.removeLastSet(at: 0)
        #expect(state.current == 0 && state.logs[0].sets.count == sets - 1)
        state.log(GymSetLog(load: 60, reps: 4, rating: .right, suggested: 60, target: 4), at: 0)
        #expect(state.current == 1)
    }

    /// The rating comes while resting: it changes the last set and the next weight.
    @Test func ratingTheLastSetWhileResting() throws {
        var state = GymSessionState(plan: plan(.legs), started: day(0, hour: 18))
        state.log(GymSetLog(load: 60, reps: 4, suggested: 60, target: 4), at: 0)
        let before = try #require(state.suggestion(0, log: GymLog(), calendar: calendar)?.load)
        let revision = state.revision
        state.rateLastSet(.easy, at: 0)
        #expect(state.logs[0].sets.last?.effectiveRating == .easy)
        #expect(state.revision == (revision ?? 0) + 1)
        let after = try #require(state.suggestion(0, log: GymLog(), calendar: calendar)?.load)
        #expect(after > before)
        // Nothing to rate: nothing changes.
        let untouched = state
        state.rateLastSet(.hard, at: 1)
        #expect(state == untouched)
    }

    @Test func swappingAnExerciseInsideASession() throws {
        var state = GymSessionState(plan: plan(.legs), started: day(0, hour: 18))
        state.log(GymSetLog(load: 60, reps: 4, suggested: 60, target: 4), at: 0)
        let options = GymGenerator.swaps(for: state.logs[1].exercise, in: state.plan)
        let new = try #require((options.samePattern + options.samePart).first)
        let others = state.logs.map(\.exercise)
        state.swap(at: 1, to: new)
        #expect(state.logs[1].exercise == new && state.plan.exercises[1].exercise == new)
        #expect(state.logs[1].prescription == state.plan.exercises[1].prescription)
        #expect(state.logs.map(\.exercise) == [others[0], new] + others.dropFirst(2))
        // An exercise with a logged set stays.
        let kept = state
        state.swap(at: 0, to: others[1])
        #expect(state == kept)
    }

    @Test func lastTimeIsTheHeaviestSetOfTheSessionBefore() {
        var log = GymLog()
        for (offset, load) in [(-6, 65.0), (-3, 70.0)] {
            log.add(GymSessionLog(date: day(offset), request: GymSetRequest(part: .legs),
                                  exercises: [GymExerciseLog(exercise: .backSquat, prescription: .primary,
                                                             sets: [GymSetLog(load: load - 5, reps: 5, rating: .easy),
                                                                    GymSetLog(load: load, reps: 4, rating: .right)])]))
        }
        #expect(GymFormat.lastTime(.backSquat, log: log, before: day(0), language: .en) == "Last time: 70 kg × 4 · Right")
        #expect(GymFormat.lastTime(.backSquat, log: log, before: day(-4), language: .en) == "Last time: 65 kg × 4 · Right")
        #expect(GymFormat.lastTime(.legPress, log: log, before: day(0), language: .en) == nil)
    }

    /// The app stores the session in progress; Finish tapped the next morning still dates it at the last set.
    @Test func aSessionInProgressIsStoredAndEndsAtItsLastSet() throws {
        let start = day(0, hour: 18)
        var state = GymSessionState(plan: plan(.legs), started: start)
        for minute in [10.0, 25, 40] {
            state.log(GymSetLog(load: 60, reps: 4, rating: .right, suggested: 60, target: 4, time: start.addingTimeInterval(minute * 60)), at: 0)
        }
        let stored = try JSONDecoder().decode(GymSessionState.self, from: JSONEncoder().encode(state))
        #expect(stored == state)
        let nextMorning = day(1, hour: 8)
        #expect(stored.minutesSoFar(now: nextMorning) == 40)
        let finished = stored.finished(minutes: 40, effort: 7, at: nextMorning)
        let dated = finished.date == start.addingTimeInterval(40 * 60)
        #expect(dated)
        // Without set times the minutes stay within what the finish sheet offers.
        let untimed = GymSessionState(plan: plan(.legs), started: day(-1))
        #expect(untimed.minutesSoFar(now: day(0)) == 180)
        #expect(untimed.minutesSoFar(now: day(-1).addingTimeInterval(60)) == 5)
        // Diaries written before sets had a time still read.
        let older = try JSONDecoder().decode(GymSetLog.self, from: Data(#"{"load":60,"reps":4,"rating":"right"}"#.utf8))
        #expect(older.time == nil && older.reps == 4)
    }

    /// A weighted exercise done with the body's weight at home keeps its gym weight and is not calibrated again.
    @Test func aBodyweightSessionElsewhereKeepsTheGymWeight() throws {
        let gymDose = GymPrescription.make(info(.splitSquat), variant: .strength, isPrimary: false, place: .gym)
        let homeDose = GymPrescription.make(info(.splitSquat), variant: .strength, isPrimary: false, place: .noEquipment)
        #expect(gymDose.mode == .estimate && homeDose.mode == .reps)
        var log = GymLog()
        log.add(GymSessionLog(date: day(-10), request: GymSetRequest(part: .legs), exercises: [
            GymExerciseLog(exercise: .splitSquat, prescription: gymDose,
                           sets: Array(repeating: GymSetLog(load: 20, reps: 6, rating: .right, suggested: 20, target: 6), count: 3)),
        ]))
        log.add(GymSessionLog(date: day(-5), request: GymSetRequest(part: .legs, place: .noEquipment), exercises: [
            GymExerciseLog(exercise: .splitSquat, prescription: homeDose,
                           sets: Array(repeating: GymSetLog(reps: 8, rating: .right, target: 8), count: 3)),
        ]))
        let planned = GymPlannedExercise(exercise: .splitSquat, slot: 1, variant: .strength, prescription: gymDose)
        let next = try #require(log.suggestion(planned, today: day(0), calendar: calendar))
        let nextOK = next.load == 20
        #expect(nextOK && next.reason == .fromEstimate)
        let past = log.past(.splitSquat, before: day(0))
        #expect(!GymLoadEngine.isCalibration(gymDose, history: past))
        #expect(GymLoadEngine.isCalibration(gymDose, history: Array(past.suffix(1))))
        #expect(!GymLoadEngine.isCalibration(homeDose, history: Array(past.suffix(1))))
    }

    // MARK: Rules (GYM.md §1.3, §6.3)

    @Test func theSetIsClassedFromItsContent() {
        let legs = GymRules.classify(plan(.legs))
        #expect(legs.kind == .heavyLegs && legs.workoutClass == .hardNeuromuscular && legs.category == .lowerStrength)
        #expect(legs.template == .heavyLegs && legs.window == MatchWindow(before: 3, after: 3) && legs.teamDay == .afterOrApart)
        #expect(legs.includes == [.copenhagen, .nordic] && legs.logKind == .gymStrength)
        let jumps = GymRules.classify(plan(.legs, .power))
        #expect(jumps.kind == .plyometrics && jumps.category == .plyometrics && jumps.teamDay == .after)
        let iso = GymRules.classify(plan(.legs, .isometric))
        #expect(iso.kind == .isometricLegs && iso.workoutClass == .lowLeg && iso.category == .bodyArea, "G2: light legs")
        #expect(iso.template == .calfStrength && iso.window == MatchWindow(before: 2, after: 2) && iso.teamDay == .yes)
        let chest = GymRules.classify(plan(.chest))
        #expect(chest.kind == .upperBody && chest.workoutClass == .lowLeg && chest.window == MatchWindow(before: 2, after: 1))
        #expect(chest.regions == [.other] && chest.logKind == .gymUpperCore)
        let core = GymRules.classify(plan(.core))
        #expect(core.kind == .core && core.category == .core && core.template == .loadedTrunk)
        let light = GymSetPlan(request: GymSetRequest(part: .legs), exercises: plan(.legs).exercises.filter {
            [.adduction, .calf].contains($0.info?.pattern)
        })
        let lightClass = GymRules.classify(light)
        #expect(lightClass.kind == .lightLegs && lightClass.workoutClass == .lowLeg)
        let full = GymRules.classify(plan(.fullBody))
        #expect(full.kind == .heavyLegs)
    }

    @Test func customSetsFollowTheMatchCalendarLikeTheLibrary() {
        let legs = plan(.legs), chest = plan(.chest)
        let mdMinus2 = planner(matches: [2])
        #expect(GymRules.evaluate(legs, planner: mdMinus2).availability.block == .beforeMatch(needed: 3))
        #expect(GymRules.evaluate(chest, planner: mdMinus2).availability.isAllowed)
        let mdMinus1 = planner(matches: [1])
        #expect(GymRules.evaluate(chest, planner: mdMinus1).availability.block == .matchTomorrow)
        let free = planner(matches: [6])
        #expect(GymRules.evaluate(legs, planner: free).availability.isAllowed)
        let next = GymRules.nextDay(legs, planner: mdMinus2)
        let expectedDay: Date? = day(5)
        #expect(next == expectedDay, "MD+3 after the match on day 2")
    }

    @Test func theHardDayStreakKeepsLegsOutButNotTheUpperBody() {
        let tired = planner(matches: [6], hardDayStreak: 3)
        #expect(GymRules.evaluate(plan(.legs), planner: tired).availability.block == .hardStreak(3))
        #expect(GymRules.evaluate(plan(.chest), planner: tired).availability.isAllowed)
    }

    /// The planned exercises (or only some of them) done with one set each.
    func doneSession(_ set: GymSetPlan, only: Set<Exercise>? = nil, date: Date) -> GymSessionLog {
        let exercises = set.exercises.filter { only?.contains($0.exercise) ?? true }.map { item in
            GymExerciseLog(exercise: item.exercise, prescription: item.prescription, sets: [GymSetLog(reps: 4, rating: .right, target: 4)])
        }
        return GymSessionLog(date: date, request: set.request, exercises: exercises, minutes: 50, effort: 7)
    }

    @Test func aLoggedSetCountsForLoadCapsAndTheNordicProgramme() throws {
        let set = plan(.legs)
        let session = doneSession(set, date: day(-1, hour: 18))
        let entry = GymRules.logEntry(session, plan: set)
        let tagged = entry.workout == nil && entry.gym?.session == session.id
        #expect(entry.kind == .gymStrength && tagged)
        #expect(WorkoutHistory.category(entry) == .lowerStrength && WorkoutHistory.isHard(entry))
        let loads = WorkoutLoad.sessionLoads([entry])
        let load = try #require(loads.first)
        #expect(load.load == 350)
        // Two team sessions a week: one leg-strength session; the second custom set is over the cap.
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        // A strength base from seven weeks ago: no block, one a week.
        let base = ActivityLogEntry(day: day(-49, hour: 18), kind: .gymStrength, done: true, workout: .heavyLegs, minutes: 45, effort: 7)
        let p = planner(matches: [6], schedule: schedule, log: [base, entry])
        #expect(GymRules.evaluate(set, planner: p).availability.block == .weeklyLimit(1))
        #expect(p.availability(.heavyLegs).block == .weeklyLimit(1))
        // The Nordic inside counts toward the Nordic programme: its exposures and its weekly count.
        #expect(p.history(0).count(WorkoutCategory.nordic) == 1)
        let nordic = p.progress(WorkoutCatalog.workout(.nordic))
        #expect(nordic.exposures == 1)
        #expect(WorkoutProgression.redMornings(after: [entry], readiness: ReadinessInput(now: day(0, hour: 9)), calendar: calendar).isEmpty)
    }

    /// Copenhagen in a leg set takes the library card's dose at the player's level (side-lying on level 1, the short lever's
    /// 2 × 8 above level 2, the catalogue has no long lever).
    @Test func copenhagenInTheLegSetFollowsTheCardLevel() throws {
        func progress(_ level: Int) -> [WorkoutID: WorkoutProgress] {
            [.copenhagen: WorkoutProgress(level: level, levels: 5, exposures: 3, lastDone: nil, step: .repeatLevel, phase: .buildUp,
                                          deloadWeek: false)]
        }
        let expected: [(Int, Exercise, Int, Int)] = [(0, .sideLyingAdduction, 2, 8), (1, .copenhagenShort, 1, 5),
                                                     (2, .copenhagenShort, 2, 8), (3, .copenhagenShort, 2, 8),
                                                     (4, .copenhagenShort, 2, 8)]
        for (level, exercise, sets, reps) in expected {
            let legs = GymGenerator.generate(GymSetRequest(part: .legs, variant: .strength, place: .gym),
                                             progress: progress(level))
            let item = try #require(legs.exercises.first { $0.slot == 3 })
            #expect(item.exercise == exercise, "level \(level + 1)")
            #expect(item.prescription.sets == sets && item.prescription.reps == reps && item.prescription.perSide, "level \(level + 1)")
        }
    }

    /// GYM.md §2.5 rows with two equipment items stay available at home with the dumbbells and the band.
    @Test func exercisesWithTwoEquipmentItemsAreAvailableAtHome() throws {
        for exercise in [Exercise.romanianDeadlift, .pallofPress, .pallofHold, .facePull, .cableWoodchop] {
            let info = try #require(GymCatalog.info(exercise))
            #expect(info.available(at: .homeDumbbells), "\(exercise)")
            #expect(!info.available(at: .noEquipment), "\(exercise)")
        }
        let band = try #require(GymCatalog.info(.pallofPress))
        #expect(band.effectiveLoad(at: .homeDumbbells) == .bodyweight)
        #expect(band.effectiveLoad(at: .gym) == .external)
        let rdl = try #require(GymCatalog.info(.romanianDeadlift))
        #expect(rdl.effectiveLoad(at: .homeDumbbells) == .external)
        let core = GymGenerator.generate(GymSetRequest(part: .core, variant: .strength, place: .homeDumbbells))
        #expect(core.exercises.contains { $0.info?.pattern == .antiRotation })
    }

    /// The whole set's effort (7 for heavy legs) is no gate for the Nordic inside it: two sets move it up a level.
    @Test func nordicInsideTheLegSetProgresses() {
        let set = plan(.legs)
        let entries = [-9, -1].map { GymRules.logEntry(doneSession(set, date: day($0, hour: 18)), plan: set) }
        #expect(entries.allSatisfy { $0.effort == 7 && $0.gym?.includes.contains(.nordic) == true })
        let p = planner(matches: [6], log: entries)
        let nordic = p.progress(WorkoutCatalog.workout(.nordic))
        #expect(nordic.level == 1)
        #expect(nordic.exposures == 2)
        #expect(nordic.step == .advance)
        // The sets still count toward the cap (decision G11).
        let once = planner(matches: [6], log: [entries[1]])
        #expect(once.history(0).count(WorkoutCategory.nordic) == 1)
    }

    /// Class and programmes come from what was done: a skipped Nordic is no Nordic session.
    @Test func onlyTheExercisesDoneCountInTheLog() {
        let set = plan(.legs)
        let deadliftOnly = GymRules.logEntry(doneSession(set, only: [.trapBarDeadlift], date: day(-1, hour: 18)), plan: set)
        #expect(deadliftOnly.gym?.includes == [] && deadliftOnly.gym?.category == .lowerStrength)
        #expect(deadliftOnly.gym?.part == .legs)
        let p = planner(matches: [6], log: [deadliftOnly])
        #expect(p.progress(WorkoutCatalog.workout(.nordic)).exposures == 0)
        #expect(p.history(0).count(WorkoutCategory.nordic) == 0)
        let calvesOnly = GymRules.logEntry(doneSession(set, only: [.standingCalfRaise], date: day(-1, hour: 18)), plan: set)
        #expect(calvesOnly.gym?.workoutClass == .lowLeg && calvesOnly.gym?.category == .bodyArea && calvesOnly.kind == .gymUpperCore)
        var state = GymSessionState(plan: set, started: day(0, hour: 18))
        state.log(GymSetLog(reps: 4, rating: .right, target: 4), at: 2)
        #expect(state.performedPlan.exercises.map(\.exercise) == [.nordic])
    }

    /// Phase 1 has one part per set: chest in the morning and back in the evening are not the same thing twice.
    @Test func differentUpperBodyPartsFitTheSameDay() {
        let chest = plan(.chest), back = plan(.back)
        let morning = GymRules.logEntry(doneSession(chest, date: day(0, hour: 7)), plan: chest)
        let p = planner(matches: [6], log: [morning])
        #expect(GymRules.evaluate(back, planner: p).availability.isAllowed)
        #expect(GymRules.evaluate(chest, planner: p).availability.block == .alreadyDone)
        // The library's upper-body workout trains every part; an entry logged before the part was kept counts the same.
        let library = ActivityLogEntry(day: day(0, hour: 7), kind: .gymUpperCore, done: true, workout: .upperBody, minutes: 40, effort: 6)
        #expect(GymRules.evaluate(back, planner: planner(matches: [6], log: [library])).availability.block == .alreadyDone)
        var untagged = morning
        untagged.gym?.part = nil
        #expect(GymRules.evaluate(back, planner: planner(matches: [6], log: [untagged])).availability.block == .alreadyDone)
    }

    @Test func theNordicInsideIsCheckedAsItsOwnProgramme() {
        let morning = ActivityLogEntry(day: day(0, hour: 7), kind: .gymStrength, done: true, workout: .nordic, minutes: 8, effort: 5)
        let p = planner(matches: [6], log: [morning])
        let verdict = GymRules.evaluate(plan(.legs), planner: p)
        #expect(verdict.availability.block == .alreadyDone)
        #expect(verdict.limitedBy == .nordic)
        let withoutNordic = GymGenerator.swap(plan(.legs), replacing: .nordic, with: .lyingLegCurl)
        #expect(GymRules.evaluate(withoutNordic, planner: p).availability.isAllowed)
    }

    @Test func minutesAreAPlausibleSessionLength() {
        let legs = GymRules.estimatedMinutes(plan(.legs))
        #expect((40...75).contains(legs))
        let core = GymRules.estimatedMinutes(plan(.core, .isometric))
        #expect((10...30).contains(core))
    }

    // MARK: Storage, demo and wording

    @Test func theDiaryTravelsInBackups() throws {
        var contents = BackupContents(createdAt: day(0), appVersion: "1.0")
        contents.gymLog = DemoData.gymLog(now: day(0), calendar: calendar)
        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(contents))
        #expect(restored.gymLog == contents.gymLog)
        let empty = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: day(0), appVersion: "1.0"))).contents
        #expect(empty.gymLog.isEmpty)
        let merged = GymLog.merged(phone: GymLog(disliked: [.dips]), other: contents.gymLog)
        #expect(merged.sessions.count == 3 && Set(merged.disliked) == [.dips, .forwardLunge])
    }

    /// Two gym sets of the same kind on one day stay two entries after a restore; the same session twice is one.
    @Test func aRestoreKeepsEveryGymSetOfADay() {
        let chest = plan(.chest), core = plan(.core)
        let first = GymRules.logEntry(doneSession(chest, date: day(-1, hour: 17)), plan: chest)
        let second = GymRules.logEntry(doneSession(core, date: day(-1, hour: 19)), plan: core)
        #expect(first.kind == second.kind)
        #expect(BackupMerge.mergeActivityLog(phone: [], other: [first, second], calendar: calendar).count == 2)
        #expect(BackupMerge.mergeActivityLog(phone: [first], other: [first, second], calendar: calendar).count == 2)
        let mark = ActivityLogEntry(day: day(-1, hour: 12), kind: .gymUpperCore, done: true)
        #expect(BackupMerge.mergeActivityLog(phone: [mark], other: [first], calendar: calendar).count == 2)
    }

    @Test func theDemoDiaryFeedsTheNextSuggestion() throws {
        let log = DemoData.gymLog(now: day(0), calendar: calendar)
        let set = GymGenerator.generate(GymSetRequest(part: .legs), disliked: log.dislikedSet, recent: log.lastDone)
        let firstExercise = set.exercises.first?.exercise
        #expect(firstExercise == Exercise.backSquat)
        let state = GymSessionState(plan: set, started: day(0, hour: 18))
        let first = try #require(state.suggestion(0, log: log, calendar: calendar))
        let load = try #require(first.load)
        #expect(load >= 75 && load <= 80)
        #expect(log.history(.backSquat).count == 2)
    }

    @Test func gymTextsMakeNoInjuryClaims() {
        for language in AppLanguage.allCases {
            let texts = LocalizationAuditTests.texts(LocalizationAuditTests.tables.first { $0.name == "GymStrings" }!, language)
            for (key, text) in texts {
                for phrase in forbiddenClaimPhrases[language] ?? [] {
                    #expect(!text.lowercased().contains(phrase), "\(language) \(key)")
                }
            }
        }
        #expect(GymStrings.weight(72.5, language: .cs) == "72,5" && GymStrings.weight(70, language: .en) == "70")
        #expect(GymStrings.signedWeight(-5, language: .en) == "−5" && GymStrings.signedWeight(2.5, language: .de) == "+2,5")
        #expect(L10n.gym(.en).rest(90) == "Rest 90 s" && L10n.gym(.en).rest(150) == "Rest 2 min 30 s")
    }
}
