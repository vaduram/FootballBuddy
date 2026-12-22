@testable import AppCore
import Foundation
import Testing

/// Guided extras on the watch: the plan the phone sends, its timeline, the guidance and the result.
struct GuidedWorkoutTests {
    let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)
    let created = Date(timeIntervalSince1970: 1_796_000_000)

    func progress(_ id: WorkoutID, level: Int, deload: Bool = false) -> WorkoutProgress {
        WorkoutProgress(level: level, levels: id.workout.levels.count, exposures: 3, lastDone: nil, step: .repeatLevel,
                        phase: .standard, deloadWeek: deload)
    }

    func plan(_ id: WorkoutID, level: Int = 0, anchors: WorkoutAnchors? = nil, permit: WorkoutPermit? = nil,
              deload: Bool = false) -> GuidedPlan {
        GuidedPlanner.plan(id.workout, progress: progress(id, level: level, deload: deload), permit: permit,
                           anchors: anchors ?? self.anchors, created: created)
    }

    func main(_ plan: GuidedPlan) -> [GuidedStep] { plan.steps.filter { $0.part == .main } }

    func mainBlocks(_ plan: GuidedPlan) -> [GuidedBlock] { plan.blocks.filter { $0.part == .main } }

    // MARK: Plan per workout family

    @Test func fourByFourHoldsTheHeartRateBandWithAJogBetween() throws {
        let plan = plan(.fourByFour, level: 1)
        let step = try #require(main(plan).first)
        let expected = 171...181
        let jog = 124...143
        #expect(step.sets == 1)
        #expect(step.bouts == 4)
        #expect(step.seconds == 240)
        #expect(step.heartRate == expected)
        #expect(step.rest == 180)
        #expect(step.restKind == .easyJog)
        #expect(step.restHeartRate == jog)
        let blocks = mainBlocks(plan)
        #expect(blocks.map(\.kind) == [.work, .rest, .work, .rest, .work, .rest, .work])
        #expect(blocks.allSatisfy { $0.seconds == ($0.kind == .work ? 240 : 180) })
        #expect(blocks.filter { $0.kind == .rest }.allSatisfy { $0.restHeartRate == jog })
        #expect(GuidedFormat.counter(blocks[2], language: .en) == "Rep 2 of 4")
        #expect(GuidedFormat.dose(step, language: .en) == "4 × 4 min")
        #expect(plan.level == 2)
        #expect(plan.usesGPS)
        // Warm-up: 9 min jog, 5 min drills, then the progressive runs on one Done.
        let warmUp = plan.blocks.filter { $0.part == .warmUp }
        #expect(warmUp.map(\.seconds) == [540, 300, nil])
        #expect(plan.blocks.last?.part == .coolDown)
        #expect(plan.blocks.last?.seconds == 420)
    }

    @Test func fifteenFifteenDistancesComeFromVIFT() throws {
        let plan = plan(.fifteenFifteen, level: 0)
        let step = try #require(main(plan).first)
        let meters = 75...75
        #expect(step.sets == 2)
        #expect(step.bouts == 12)
        #expect(step.seconds == 15)
        #expect(step.rest == 15)
        #expect(step.setRest == 180)
        #expect(step.setRestKind == .walk)
        #expect(step.meters == meters)
        let pace = try #require(step.paceKmh)
        #expect(abs(pace.lowerBound - 18.05) < 0.06)
        let blocks = mainBlocks(plan)
        #expect(blocks.filter { $0.kind == .work }.count == 24)
        #expect(blocks.filter { $0.kind == .rest && $0.seconds == 180 }.count == 1)
        #expect(blocks.filter { $0.kind == .rest && $0.seconds == 15 }.count == 22)
        let first = try #require(blocks.first)
        #expect(GuidedFormat.name(first, in: plan, language: .en) == "Run")
        #expect(GuidedFormat.counter(first, language: .en) == "Set 1 of 2 · Rep 1 of 12")
        #expect(GuidedFormat.intensity(step, language: .en).contains("75 m in 15 s"))
    }

    @Test func fifteenFifteenWithoutATestRunsOnFeel() throws {
        let plan = plan(.fifteenFifteen, anchors: WorkoutAnchors(maxHeartRate: 190))
        let step = try #require(main(plan).first)
        #expect(step.meters == nil)
        #expect(step.paceKmh == nil)
        #expect(step.cues.contains(.fastNotSprint))
        let effort = 8...9
        #expect(step.effort == effort)
    }

    @Test func thirtyThirtyShuttlesGetDistanceButNoPace() throws {
        let plan = plan(.thirtyThirty, level: 1)
        let step = try #require(main(plan).first)
        #expect(step.seconds == 30)
        #expect(step.bouts == 10)
        #expect(step.paceKmh == nil)
        #expect(step.cues.contains(.shuttle))
        let low = WorkoutFormat.meters(percent: 90, viftKmh: 19, seconds: 30, shuttle: true)
        let high = WorkoutFormat.meters(percent: 93, viftKmh: 19, seconds: 30, shuttle: true)
        #expect(step.meters == low...high)
    }

    @Test func sprintsWaitForDoneAndRestFully() throws {
        let plan = plan(.maxSpeed, level: 1)
        let step = try #require(main(plan).first)
        let thirty = 30...30
        #expect(step.seconds == nil)
        #expect(step.meters == thirty)
        #expect(step.bouts == 4)
        #expect(step.rest == 150)
        #expect(step.restKind == .walkBack)
        let blocks = mainBlocks(plan)
        #expect(blocks.map(\.kind) == [.work, .rest, .work, .rest, .work, .rest, .work])
        #expect(blocks.filter { $0.kind == .work }.allSatisfy { $0.isManual })
        #expect(GuidedFormat.manualDose(blocks[0], in: plan, language: .en) == "30 m")
        // Hill sprints then free sprints: a full rest between the two exercises too.
        let acceleration = mainBlocks(self.plan(.acceleration))
        #expect(acceleration.filter { $0.kind == .work }.count == 10)
        #expect(acceleration.filter { $0.kind == .rest }.count == 9)
    }

    @Test func repeatedSprintsRunOnTheClock() throws {
        let plan = plan(.repeatedSprints, level: 1)
        let step = try #require(main(plan).first)
        #expect(step.sets == 3)
        #expect(step.bouts == 6)
        #expect(step.seconds == 4)
        #expect(step.rest == 20)
        #expect(step.setRest == 270)
        let blocks = mainBlocks(plan)
        #expect(blocks.filter { $0.kind == .work }.count == 18)
        #expect(blocks.allSatisfy { !$0.isManual })
        #expect(GuidedFormat.dose(step, language: .en) == "3 × 6 × 20 m")
    }

    @Test func strengthSetsWaitForDoneWithTheRestBetween() throws {
        let plan = plan(.heavyLegs, level: 1)
        let steps = main(plan)
        #expect(steps.map(\.exercise) == [.squat, .splitSquatRearFoot, .nordic, .standingCalfRaise])
        #expect(steps.map(\.sets) == [4, 3, 2, 3])
        #expect(steps.map(\.setRest) == [180, 120, 60, 60])
        let squatReps = 4...4
        #expect(steps[0].reps == squatReps)
        #expect(steps[0].cues == [.repsInReserve(1...2)])
        let blocks = mainBlocks(plan)
        #expect(blocks.filter { $0.kind == .work }.count == 12)
        #expect(blocks.filter { $0.kind == .work }.allSatisfy { $0.isManual })
        // Squat sets 1–4 with three rests, then the rest before the split squat.
        #expect(blocks.prefix(8).map(\.kind) == [.work, .rest, .work, .rest, .work, .rest, .work, .rest])
        #expect(blocks[7].seconds == 180)
        #expect(blocks[8].step == blocks[0].step + 1)
        #expect(GuidedFormat.manualDose(blocks[0], in: plan, language: .en) == "4")
        #expect(GuidedFormat.counter(blocks[2], language: .en) == "Set 2 of 4")
        #expect(GuidedFormat.next(after: 0, in: plan.blocks.filter { $0.part == .main }, plan: plan, language: .en) == "Next: Rest 3 min")
        #expect(GuidedFormat.next(after: 1, in: plan.blocks.filter { $0.part == .main }, plan: plan, language: .en)
                == "Next: Squat · Set 2 of 4")
        let warmUpSets = try #require(plan.steps.first { $0.exercise == .warmUpSets })
        #expect(GuidedFormat.dose(warmUpSets, language: .en) == "2 ×")
        #expect(plan.activity == .gym)
        #expect(!plan.usesGPS)
    }

    @Test func timedHoldsWithoutAStatedRestGetTheDefault() throws {
        let knee = plan(.kneeStrength)
        let wallSit = try #require(main(knee).first)
        #expect(wallSit.bouts == 4)
        // G14: the body-area routines rest 30 s.
        #expect(wallSit.rest == GuidedPlanner.bodyAreaSetRest)
        let balance = plan(.ankleBalance)
        let stance = try #require(main(balance).first)
        #expect(stance.rest == GuidedPlanner.mobilitySetRest)
        #expect(mainBlocks(balance).prefix(3).map { $0.side } == [1, 2, nil])
    }

    @Test func circuitsGoRoundByRound() throws {
        let home = plan(.homeLegs)
        #expect(home.rounds == 2)
        #expect(home.exerciseRest == nil)
        #expect(home.roundRest == 75)
        let blocks = mainBlocks(home)
        #expect(blocks.filter { $0.kind == .work }.count == 12)
        #expect(blocks.filter { $0.kind == .rest }.map(\.seconds) == [75])
        #expect(blocks[6].kind == .rest)
        #expect(blocks[7].round == 2)
        #expect(home.steps[blocks[7].step].exercise == .splitSquat)

        let core = plan(.coreCircuit)
        let coreBlocks = mainBlocks(core)
        // Side plank and single-leg balance are timed once per side.
        let sides = coreBlocks.filter { $0.kind == .work && $0.side != nil }
        #expect(sides.count == 2 * 2 * 2)
        #expect(coreBlocks.filter { $0.kind == .rest }.allSatisfy { $0.seconds == 30 })
        #expect(GuidedFormat.counter(sides[0], language: .en) == "Round 1 of 2 · Side 1 of 2")
    }

    @Test func cyclingIntervalsAndEasySpinFitTodaysLimit() throws {
        let bike = plan(.bikeFourByFour, level: 1)
        #expect(main(bike).first?.restKind == .easySpin)
        #expect(!bike.usesGPS)
        var permit = WorkoutPermit()
        permit.minutesCap = 25
        let spin = plan(.easySpin, permit: permit)
        #expect(main(spin).first?.seconds == 25 * 60)
        #expect(spin.plannedMinutes <= 25)
        let free = plan(.easySpin)
        #expect(main(free).first?.seconds == 30 * 60)
    }

    /// Without a cap or a shorter day the watch runs the level the phone shows (R1 progresses to 45 min).
    @Test func aDayWithoutALimitKeepsTheLevelsLength() {
        let run = plan(.easyRun, level: 4, permit: WorkoutPermit())
        #expect(main(run).first?.seconds == 45 * 60)
        var shorter = WorkoutPermit()
        shorter.minutesScale = 0.8
        let scaled = plan(.easyRun, level: 4, permit: shorter)
        // 0.8 of the card's 59 min: the run is cut so the whole plan fits 47 min.
        #expect(scaled.plannedMinutes == 47)
        #expect(run.plannedMinutes == 59)
    }

    /// A shorter day takes its share of today's plan at the player's level, not of the card's largest length.
    @Test func shorterDayScalesTheLevelsPlanNotTheCardMaximum() {
        for (id, level, scale) in [(WorkoutID.easyRun, 0, 0.8), (.easyRun, 1, 0.9), (.easySpin, 0, 0.8), (.easySpin, 0, 0.9)] {
            let full = plan(id, level: level)
            var permit = WorkoutPermit()
            permit.minutesScale = scale
            let shorter = plan(id, level: level, permit: permit)
            let target = Int((Double(full.plannedMinutes) * scale).rounded())
            #expect(shorter.plannedMinutes < full.plannedMinutes)
            #expect(shorter.plannedMinutes <= target)
        }
    }

    /// Last night's findings: R4's top levels took about 58 min against a 30–40 min card, Copenhagen 1 × 5 per side
    /// about a minute against 5 min. The plan's timeline now sets the minutes everywhere.
    @Test func lengthComesFromThePlansTimeline() throws {
        let top = plan(.fifteenFifteen, level: 4)
        #expect(top.plannedMinutes == 60)
        #expect(WorkoutID.fifteenFifteen.workout.minutes == 40...60)
        let copenhagen = plan(.copenhagen, level: 1)
        #expect(copenhagen.plannedMinutes == 1)
        // 4 × 4: 9 min jog, 5 min drills, 3 runs, 4 bouts with 3 jogs, 7 min cool-down, 4 moves of 15 s, the countdown.
        let fourByFour = plan(.fourByFour, level: 1)
        #expect(fourByFour.plannedSeconds == 5 + 540 + 300 + 180 + 4 * 240 + 3 * 180 + 420 + 4 * GuidedPlan.transitionSeconds)
        // A strength set: 10 s to set up and 3 s a rep, or the lowering plus 2 s, both legs for a per-leg set.
        let legs = plan(.heavyLegs, level: 1)
        let blocks = legs.blocks.filter { $0.part == .main && $0.kind == .work }
        #expect(legs.estimatedSeconds(blocks[0]) == 10 + 4 * 3)
        let split = try #require(blocks.first { legs.steps[$0.step].exercise == .splitSquatRearFoot })
        #expect(legs.estimatedSeconds(split) == 10 + 6 * 3 * 2)
        let nordic = try #require(blocks.first { legs.steps[$0.step].exercise == .nordic })
        #expect(legs.estimatedSeconds(nordic) == 10 + 6 * 5)
    }

    /// "Today N min." when today's limit shortened the plan: a cap or a shorter day cuts the continuous parts, and a shorter day takes a set off set-based strength (L14); recovery sets keep their length.
    @Test func todaysLineAppearsOnlyWhenThePlanIsShorter() {
        var capped = WorkoutPermit()
        capped.minutesCap = 25
        let progress = WorkoutProgress.fresh
        let spin = WorkoutFormat.detail(WorkoutID.easySpin.workout, permit: capped, progress: progress, anchors: anchors, language: .en)
        #expect(spin.today.contains("Today 25 min."))
        #expect(spin.minutes == "25 min")
        var shorter = WorkoutPermit()
        shorter.minutesScale = 0.8
        let legs = WorkoutFormat.detail(WorkoutID.heavyLegs.workout, permit: shorter, progress: progress, anchors: anchors, language: .en)
        #expect(legs.today.contains("Today 36 min."))
        #expect(legs.minutes == "36 min")
        let mobility = WorkoutFormat.detail(WorkoutID.mobility.workout, permit: shorter, progress: progress, anchors: anchors, language: .en)
        #expect(!mobility.today.contains { $0.hasPrefix("Today") })
    }

    @Test func speedLiteUsesTheShortSprintSetAndNoLevel() throws {
        var permit = WorkoutPermit()
        permit.variant = .speedLite
        let lite = plan(.acceleration, permit: permit)
        #expect(lite.variant == .speedLite)
        #expect(lite.level == nil)
        #expect(main(lite).map(\.exercise) == [.flatAcceleration])
        #expect(main(lite).first?.bouts == 6)
    }

    @Test func deloadWeekCutsSets() throws {
        let normal = plan(.heavyLegs, level: 0)
        let light = plan(.heavyLegs, level: 0, deload: true)
        #expect(light.deload)
        #expect(main(light).map(\.sets) == [3, 2, 1, 2])
        #expect(light.workBlockCount < normal.workBlockCount)
    }

    @Test func swimmingIsNotGuided() {
        #expect(!GuidedPlan.supports(WorkoutID.easySwim.workout))
        #expect(!GuidedPlan.supports(WorkoutID.swimIntervals.workout))
        #expect(GuidedPlan.supports(WorkoutID.fourByFour.workout))
    }

    @Test func everyGuidedWorkoutExpandsAtEveryLevelWithTextInEveryLanguage() {
        for workout in WorkoutCatalog.all where GuidedPlan.supports(workout) {
            for level in workout.levels.indices {
                let plan = plan(workout.id, level: level)
                let blocks = plan.blocks
                #expect(!blocks.isEmpty, "\(workout.id.code)")
                #expect(blocks.contains { $0.part == .main && $0.kind == .work }, "\(workout.id.code)")
                #expect(blocks.first?.kind == .work, "\(workout.id.code)")
                #expect(blocks.last?.kind == .work, "\(workout.id.code)")
                for block in blocks where block.kind == .rest {
                    #expect((block.seconds ?? 0) > 0, "\(workout.id.code)")
                }
                for (a, b) in zip(blocks, blocks.dropFirst()) {
                    #expect(!(a.kind == .rest && b.kind == .rest), "\(workout.id.code): two rests in a row")
                }
                #expect(plan.plannedMinutes > 0)
                for language in AppLanguage.allCases {
                    #expect(!GuidedFormat.lines(plan, language: language).contains { $0.title.isEmpty || $0.dose.isEmpty },
                            "\(workout.id.code) \(language)")
                    for index in blocks.indices {
                        #expect(!GuidedFormat.name(blocks[index], in: plan, language: language).isEmpty)
                        #expect(!GuidedFormat.next(after: index, in: blocks, plan: plan, language: language).isEmpty)
                    }
                }
            }
        }
    }

    /// The watch names every exercise in one line of a 41 mm screen; the phone keeps the library's full name.
    @Test func theWatchUsesShortNamesThePhoneTheFullOnes() throws {
        for language in AppLanguage.allCases {
            let g = L10n.guided(language), w = L10n.workouts(language)
            for exercise in Exercise.allCases {
                let short = g.shortExercise(exercise)
                #expect(!short.isEmpty && short.count <= 20, "\(exercise) \(language): \(short)")
                #expect(short.count <= w.exercise(exercise).count, "\(exercise) \(language): longer than the full name")
            }
        }
        let legs = plan(.heavyLegs, level: 1)
        let first = try #require(mainBlocks(legs).first)
        #expect(GuidedFormat.name(first, in: legs, language: .en) == "Squat")
        let line = try #require(GuidedFormat.lines(legs, language: .en).first { $0.part == .main })
        #expect(line.title == "Squat")
        let card = WorkoutFormat.detail(WorkoutID.heavyLegs.workout, permit: nil, progress: progress(.heavyLegs, level: 1), anchors: anchors,
                                        language: .en)
        let phone = try #require(card.main.first)
        #expect(phone.exercise == "Half or back squat, or trap-bar deadlift")
    }

    /// The demo screen "guidedwaiting": under the title, the button says where it goes instead of repeating the title.
    @Test func theWaitingScreenButtonDoesNotRepeatTheTitle() {
        for language in AppLanguage.allCases {
            let g = L10n.guided(language)
            #expect(g.plansOnWatch.lowercased() != g.title.lowercased(), "\(language): \(g.plansOnWatch)")
        }
    }

    /// The demo screen "guidedwork" shows the second 4-min bout of 4 × 4: counted as reps, not sets (an old
    /// screenshot showed "Set 2 of 4").
    @Test func fourByFourCountsRepsOnTheWatch() throws {
        let plan = plan(.fourByFour, level: 1)
        let bouts = plan.blocks.filter { $0.part == .main && $0.kind == .work }
        #expect(GuidedFormat.counter(bouts[1], language: .en) == "Rep 2 of 4")
        #expect(GuidedFormat.counter(bouts[1], language: .cs) == "Úsek 2 z 4")
        #expect(GuidedFormat.name(bouts[1], in: plan, language: .en) == "Hard run")
    }

    // MARK: Transfer

    @Test func everyPlanFitsInEightKilobytesAndSurvivesTheTrip() throws {
        var largest = 0
        for workout in WorkoutCatalog.all where GuidedPlan.supports(workout) {
            for level in workout.levels.indices {
                for deload in [false, true] {
                    let plan = plan(workout.id, level: level, deload: deload)
                    let data = try plan.encoded()
                    largest = max(largest, data.count)
                    #expect(data.count <= 8 * 1024, "\(workout.id.code) level \(level): \(data.count) bytes")
                    let info = try plan.userInfo()
                    let back = GuidedPlan(userInfo: info)
                    #expect(back == plan, "\(workout.id.code)")
                }
            }
        }
        #expect(largest > 0)
        #expect(largest <= 2 * 1024, "the largest plan is \(largest) bytes")
    }

    @Test func unknownCuesFromANewerPhoneAreDropped() throws {
        let json = #"{"p":"m","e":"squat","s":3,"c":["ri1-2","zz9","lw3"]}"#
        let step = try JSONDecoder().decode(GuidedStep.self, from: Data(json.utf8))
        #expect(step.cues == [.repsInReserve(1...2), .lowering(3)])
        #expect(step.sets == 3)
        for cue: GuidedCue in [.maxIntent, .talkTest, .fastNotSprint, .shuttle, .lowering(3), .hold(5), .repsInReserve(1...3),
                               .percentEffort(90...95), .cadence(80...95)] {
            #expect(GuidedCue(code: cue.code) == cue)
        }
    }

    @Test func theWatchKeepsTheLastFivePlansAndTheNewestOfEachWorkout() {
        var plans: [GuidedPlan] = []
        let ids: [WorkoutID] = [.fourByFour, .fifteenFifteen, .maxSpeed, .heavyLegs, .nordic, .coreCircuit, .easySpin]
        for (n, id) in ids.enumerated() {
            var plan = plan(id)
            plan.created = created.addingTimeInterval(Double(n) * 60)
            plans = GuidedPlanInbox.adding(plan, to: plans)
        }
        #expect(plans.count == GuidedPlanInbox.capacity)
        #expect(plans.map(\.workout) == [.easySpin, .coreCircuit, .nordic, .heavyLegs, .maxSpeed])
        var again = plan(.nordic, level: 1)
        again.created = created.addingTimeInterval(3600)
        plans = GuidedPlanInbox.adding(again, to: plans)
        #expect(plans.count == 5)
        #expect(plans.first?.id == again.id)
        #expect(plans.filter { $0.workout == .nordic }.count == 1)
        let stored = GuidedPlanInbox.decode(GuidedPlanInbox.encode(plans))
        #expect(stored == plans)
        #expect(GuidedPlanInbox.decode(Data("garbage".utf8)).isEmpty)
    }

    // MARK: Timeline

    /// Ticks every 0.25 s (exact in binary) from `from` to `to`, collecting the cues.
    func run(_ run: inout GuidedRun, from: Double, to: Double) -> [GuidedEvent] {
        var events: [GuidedEvent] = []
        var i = 0
        while from + Double(i) * 0.25 <= to {
            events += run.tick(at: from + Double(i) * 0.25)
            i += 1
        }
        return events
    }

    @Test func theCountdownClicksThenWorkStarts() {
        var guided = GuidedRun(blocks: plan(.fourByFour).blocks)
        let events = run(&guided, from: 0, to: 5.1)
        #expect(events == [.countdown(3), .countdown(2), .countdown(1), .started(.work)])
        #expect(guided.index == 0)
        #expect(!guided.isCountingDown(at: 5.1))
    }

    @Test func blocksAdvanceOnTheirClockAndWaitForDone() throws {
        let plan = plan(.fourByFour, level: 1)
        var guided = GuidedRun(blocks: plan.blocks)
        _ = run(&guided, from: 0, to: 5)
        // 9 min jog, 5 min drills, then the progressive runs wait for Done.
        _ = run(&guided, from: 5.25, to: 5 + 540 + 300 + 60)
        #expect(guided.index == 2)
        #expect(guided.current?.isManual == true)
        #expect(guided.remaining(at: 905) == nil)
        #expect(guided.complete(at: 905) == [.started(.work)])
        // First 4-min bout, then a 3-min jog with clicks before the next bout.
        _ = run(&guided, from: 905.25, to: 905 + 240 + 1)
        #expect(guided.current?.kind == .rest)
        let restRemaining = try #require(guided.remaining(at: 905 + 300))
        #expect(abs(restRemaining - 120) < 0.01)
        let events = run(&guided, from: 905 + 241.25, to: 905 + 420)
        #expect(events == [.countdown(3), .countdown(2), .countdown(1), .started(.work)])
        #expect(guided.current?.kind == .work)
        #expect(guided.completedWork == 4)
        // The rest of the plan: three more bouts with their rests and the cool-down.
        let end = 905 + 420 + 3 * 240 + 2 * 180 + 420
        let rest = run(&guided, from: 905 + 420.25, to: Double(end) + 1)
        #expect(rest.last == .finished)
        #expect(guided.isFinished)
        #expect(guided.completedWork == guided.totalWork)
    }

    @Test func skippingCountsSeparatelyAndASuspendedWatchCatchesUp() {
        var guided = GuidedRun(blocks: plan(.fourByFour).blocks)
        #expect(guided.skip(at: 1) == [.started(.work)])
        #expect(guided.tick(at: 1.2).isEmpty)
        _ = guided.skip(at: 2)
        #expect(guided.skippedWork == 1)
        #expect(guided.index == 1)
        // Woken up long after: every timed block that ran out is passed at once.
        let events = guided.tick(at: 2 + 300 + 1)
        #expect(events == [.started(.work)])
        #expect(guided.completedWork == 1)
    }

    // MARK: Guidance

    @Test func heartRateIsJudgedAfterItHadTimeToRise() {
        let band = 171...181
        #expect(GuidedGuide.heart(176, target: band) == .inRange)
        #expect(GuidedGuide.heart(160, target: band) == .below)
        #expect(GuidedGuide.heart(185, target: band) == .above)
        #expect(GuidedGuide.heart(nil, target: band) == .noSignal)
        #expect(GuidedGuide.heart(90, target: 0...124) == .inRange)
        let settle = GuidedGuide.settleSeconds(blockSeconds: 1800)
        let longRun: Double? = 180
        #expect(settle == longRun)
        let bout: Double? = 120
        #expect(GuidedGuide.settleSeconds(blockSeconds: 240) == bout)
        #expect(GuidedGuide.settleSeconds(blockSeconds: 179) == nil)
        // A bout of 3-10 min is judged in its last 2 min, whatever its length.
        let sixMinutes: Double? = 240
        #expect(GuidedGuide.settleSeconds(blockSeconds: 360) == sixMinutes)
        let threeMinutes: Double? = 60
        #expect(GuidedGuide.settleSeconds(blockSeconds: 180) == threeMinutes)
        let justUnderTen: Double? = 479
        #expect(GuidedGuide.settleSeconds(blockSeconds: 599) == justUnderTen)
        let tenMinutes: Double? = 180
        #expect(GuidedGuide.settleSeconds(blockSeconds: 600) == tenMinutes)
    }

    @Test func paceAndDistanceFromTheTrack() throws {
        let target = 18.0...18.0
        #expect(GuidedGuide.pace(18.5, target: target) == .onPace)
        #expect(GuidedGuide.pace(16.5, target: target) == .tooSlow)
        #expect(GuidedGuide.pace(19.5, target: target) == .tooFast)
        #expect(GuidedGuide.pace(nil, target: target) == .noSignal)
        #expect(GuidedGuide.paceWindow(blockSeconds: 15) == 7.5)
        // 5 m/s due north for 20 s.
        let samples = (0...20).map { t in
            LocationSample(time: Double(t), coordinate: GeoCoordinate(latitude: 50 + Double(t) * 5 / 111_195, longitude: 14),
                           horizontalAccuracy: 5)
        }
        let meters = try #require(GuidedGuide.meters(samples, from: 5, to: 20))
        #expect(abs(meters - 75) < 2)
    }

    // MARK: Result

    @Test func theResultIsLoggedLikeDoneOnThePhone() throws {
        let end = Date(timeIntervalSince1970: 1_796_010_000)
        let result = GuidedResult(planID: UUID(), workout: .fourByFour, end: end, minutes: GuidedResult.minutes(activeSeconds: 2290),
                                  effort: 8, completedWork: 4, totalWork: 4)
        #expect(result.minutes == 38)
        let log = result.adding(to: [])
        let expected = ActivityLogEntry(day: end, kind: .intervals, done: true, workout: .fourByFour, minutes: 38, effort: 8,
                                       fromWatch: true)
        #expect(log == [expected])
        #expect(result.adding(to: log) == log)
        let loads = WorkoutLoad.sessionLoads(log)
        #expect(loads.count == 1)
        let load = try #require(loads.first).load
        #expect(load == 304)
        let progress = WorkoutProgression.progress(WorkoutID.fourByFour.workout, log: log, on: end, calendar: Calendar(identifier: .gregorian))
        #expect(progress.exposures == 1)
        let info = try result.userInfo()
        let back = GuidedResult(userInfo: info)
        #expect(back == result)
        // Effort is kept on the 1–10 scale of the effort screen.
        let clamped = GuidedResult(planID: UUID(), workout: .nordic, end: end, minutes: 6, effort: 14, completedWork: 2, totalWork: 2)
        #expect(clamped.effort == 10)
    }

    /// "Done" on the phone, then the watch's result for the same workout that day: it is logged once.
    @Test func aResultAfterDoneOnThePhoneIsNotLoggedTwice() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let end = Date(timeIntervalSince1970: 1_796_040_000)
        let result = GuidedResult(planID: UUID(), workout: .fourByFour, end: end, minutes: 38, effort: 8, completedWork: 4, totalWork: 4)
        let done = ActivityLogEntry(day: end.addingTimeInterval(-5400), kind: .intervals, done: true, workout: .fourByFour,
                                    minutes: 35, effort: 7)
        #expect(result.adding(to: [done], calendar: calendar) == [done])

        let other = ActivityLogEntry(day: end.addingTimeInterval(-5400), kind: .gymStrength, done: true, workout: .nordic,
                                     minutes: 8, effort: 5)
        let yesterday = ActivityLogEntry(day: end.addingTimeInterval(-86_400), kind: .intervals, done: true, workout: .fourByFour,
                                         minutes: 35, effort: 7)
        let skipped = ActivityLogEntry(day: end.addingTimeInterval(-5400), kind: .intervals, done: false, workout: .fourByFour)
        #expect(result.adding(to: [other, yesterday, skipped], calendar: calendar).count == 4)
    }

    /// The watch's result came in while the phone's Done sheet was open: Save keeps one entry for the day, and gives an
    /// unrated result the effort from the sheet, so the workout counts in the load once.
    @Test func doneOnThePhoneAfterTheWatchsResultIsNotLoggedTwice() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let end = Date(timeIntervalSince1970: 1_796_040_000)
        let done = ActivityLogEntry(day: end.addingTimeInterval(600), kind: .intervals, done: true, workout: .fourByFour,
                                    minutes: 35, effort: 6)
        let rated = GuidedResult(planID: UUID(), workout: .fourByFour, end: end, minutes: 38, effort: 8, completedWork: 4,
                                 totalWork: 4).adding(to: [], calendar: calendar)
        #expect(done.addingDone(to: rated, calendar: calendar) == rated)

        let unrated = GuidedResult(planID: UUID(), workout: .fourByFour, end: end, minutes: 38, effort: nil, completedWork: 3,
                                   totalWork: 4).adding(to: [], calendar: calendar)
        let filled = done.addingDone(to: unrated, calendar: calendar)
        #expect(filled.count == 1)
        let entry = try #require(filled.first)
        #expect(entry.effort == 6)
        #expect(entry.minutes == 38)
        #expect(entry.partial == true)
        #expect(WorkoutLoad.sessionLoads(filled).count == 1)

        // Another workout, another day or a dismissed suggestion: Done is logged as before.
        let other = ActivityLogEntry(day: end, kind: .gymStrength, done: true, workout: .nordic, minutes: 8, effort: 5)
        let yesterday = ActivityLogEntry(day: end.addingTimeInterval(-86_400), kind: .intervals, done: true, workout: .fourByFour,
                                         minutes: 35, effort: 7)
        let skipped = ActivityLogEntry(day: end, kind: .intervals, done: false, workout: .fourByFour)
        #expect(done.addingDone(to: [other, yesterday, skipped], calendar: calendar) == [other, yesterday, skipped, done])
    }

    /// The watch's summary says whether the phone counts the workout in the load: not without an effort (Skip, the
    /// wrist going down on the question, a dead battery, a crash), always for a mobility set with its fixed effort.
    @Test func theSummarySaysCountsInLoadOnlyWhenThePhoneCountsIt() {
        let end = Date(timeIntervalSince1970: 1_796_010_000)
        func result(_ workout: WorkoutID, effort: Int?, mobility: MobilitySetKey? = nil) -> GuidedResult {
            GuidedResult(planID: UUID(), workout: workout, end: end, minutes: 30, effort: effort, completedWork: 3, totalWork: 4,
                         mobility: mobility)
        }
        let rated = result(.fourByFour, effort: 7)
        let skipped = result(.fourByFour, effort: nil)
        let lowBattery = GuidedCheckpoint(planID: UUID(), workout: .heavyLegs, activeSeconds: 900, completedWork: 2, totalWork: 6,
                                          savedAt: end).result
        let mobility = result(.mobility, effort: nil, mobility: MobilitySetKey(.hips, .short))
        for result in [rated, skipped, lowBattery, mobility] {
            #expect(result.countsInLoad == !WorkoutLoad.sessionLoads(result.adding(to: [])).isEmpty)
        }
        #expect(rated.countsInLoad)
        #expect(!skipped.countsInLoad)
        #expect(!lowBattery.countsInLoad)
        #expect(mobility.countsInLoad)
        for language in AppLanguage.allCases {
            let s = L10n.guided(language)
            #expect(s.notInLoad != s.countsInLoad)
        }
    }

    @Test func aCheckpointLogsWhatWasDoneWithoutEffort() {
        let checkpoint = GuidedCheckpoint(planID: UUID(), workout: .heavyLegs, activeSeconds: 1500, completedWork: 7,
                                          totalWork: 12, savedAt: created)
        let entry = checkpoint.result.logEntry
        #expect(entry.minutes == 25)
        #expect(entry.effort == nil)
        #expect(entry.kind == .gymStrength)
        #expect(WorkoutLoad.sessionLoads([entry]).isEmpty)
    }

    @Test func aWorkoutEndedEarlyCountsInLoadButDoesNotMoveTheLevelUp() throws {
        let calendar = Calendar(identifier: .gregorian)
        let first = Date(timeIntervalSince1970: 1_796_010_000)
        let second = first.addingTimeInterval(4 * 86_400)
        func result(_ end: Date, done: Int) -> GuidedResult {
            GuidedResult(planID: UUID(), workout: .fourByFour, end: end, minutes: 20, effort: 7, completedWork: done, totalWork: 4)
        }
        let partial = result(first, done: 1).adding(to: result(second, done: 2).adding(to: []))
        let flag = try #require(partial.first?.partial)
        #expect(flag)
        #expect(WorkoutLoad.sessionLoads(partial).count == 2)
        let held = WorkoutProgression.progress(WorkoutID.fourByFour.workout, log: partial, on: second, calendar: calendar)
        #expect(held.level == 0)
        #expect(held.exposures == 2)

        let full = result(first, done: 4).adding(to: result(second, done: 4).adding(to: []))
        #expect(full.allSatisfy { $0.partial == nil })
        let advanced = WorkoutProgression.progress(WorkoutID.fourByFour.workout, log: full, on: second, calendar: calendar)
        #expect(advanced.level == 1)
    }
}
