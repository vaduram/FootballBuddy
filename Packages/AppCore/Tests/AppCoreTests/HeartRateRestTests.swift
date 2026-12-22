@testable import AppCore
import Foundation
import Testing

/// Rests that end on the heart rate, the watch's options for a guided plan and the pace target of a block
/// (WORKOUTS.md §5.4–5.5).
struct HeartRateRestTests {
    let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)

    func plan(_ id: WorkoutID, level: Int = 0, anchors: WorkoutAnchors? = nil) -> GuidedPlan {
        let progress = WorkoutProgress(level: level, levels: id.workout.levels.count, exposures: 3, lastDone: nil,
                                       step: .repeatLevel, phase: .standard, deloadWeek: false)
        return GuidedPlanner.plan(id.workout, progress: progress, permit: nil, anchors: anchors ?? self.anchors,
                                  created: Date(timeIntervalSince1970: 1_796_000_000))
    }

    /// The rests that end on the heart rate at 125 bpm: (planned, shortest, longest).
    func heartRests(_ id: WorkoutID, level: Int = 0) -> [(planned: Int, min: Int, max: Int)] {
        plan(id, level: level).blocks(restUntil: 125).compactMap { block in
            block.heartRateRest.map { ($0.plannedSeconds, $0.minSeconds, $0.maxSeconds) }
        }
    }

    // MARK: Which rests

    @Test func sprintRestsCanOnlyGetLonger() {
        // R6: 4 × 30 m flying sprints, 2:30 walk back and rest: never shorter than planned, at most 3:45.
        let maxSpeed = heartRests(.maxSpeed, level: 1)
        #expect(maxSpeed.count == 3)
        #expect(maxSpeed.allSatisfy { $0 == (150, 150, 225) })
        // R7: 6 hill sprints and 4 free ones, 75 s rests including the one between them.
        let acceleration = heartRests(.acceleration)
        #expect(acceleration.count == 9)
        #expect(acceleration.allSatisfy { $0 == (75, 75, 135) })
        // R9 (effort 10) and the bike sprints X4: 30-s all-out efforts.
        #expect(heartRests(.sprintIntervals).allSatisfy { $0 == (210, 210, 315) })
        #expect(heartRests(.sprintIntervals).count == 3)
        #expect(heartRests(.bikeSprints).allSatisfy { $0 == (240, 240, 360) })
    }

    @Test func seriesRestsAreNeverShorterThanPlannedAndTheShortRestsStayOnTheClock() {
        // 15/15: only the 3-min walk between the series; the 15-s rests are the training.
        let fifteen = plan(.fifteenFifteen).blocks(restUntil: 125)
        let rests = fifteen.filter { $0.kind == .rest && $0.part == .main }
        #expect(rests.filter { $0.heartRateRest != nil }.count == 1)
        #expect(rests.filter { $0.heartRateRest == nil }.allSatisfy { $0.seconds == 15 })
        #expect(heartRests(.fifteenFifteen).first.map { $0 == (180, 180, 270) } ?? false)
        #expect(heartRests(.thirtyThirty).count == 1)
        // The repeated-sprint set keeps its 20-s rests; only the walk between sets may wait for the heart rate.
        #expect(heartRests(.repeatedSprints).count == 1)
        #expect(heartRests(.repeatedSprints).first.map { $0 == (270, 270, 405) } ?? false)
    }

    @Test func protocolsWithAnActiveOrShortRestNeverEndOnTheHeartRate() {
        // 4×4 jog at ~70 %, its bike version, the small-sided game, the 1-min top-up, easy runs, strength, core.
        for id in [WorkoutID.fourByFour, .bikeFourByFour, .smallSidedGame, .topUp, .easyRun, .recoveryJog, .easySpin,
                   .heavyLegs, .coreCircuit, .homeLegs, .nordic] {
            let guided = plan(id)
            #expect(!guided.takesHeartRateRest, "\(id)")
            #expect(guided.blocks(restUntil: 125) == guided.blocks, "\(id)")
        }
        #expect(plan(.maxSpeed).takesHeartRateRest)
    }

    @Test func aHeartRateRestRunsToItsLongestUnlessTheHeartRateEndsIt() {
        let guided = plan(.maxSpeed, level: 1)
        let timeline = guided.blocks(restUntil: 125)
        let rest = timeline.first { $0.heartRateRest != nil }
        #expect((rest?.seconds ?? 0) == 225)
        // The planned length and the countdown still use the planned rests.
        #expect(guided.blocks.contains { $0.kind == .rest && $0.seconds == 150 })
        #expect(guided.blocks(restUntil: nil) == guided.blocks)
        let index = timeline.firstIndex { $0.heartRateRest != nil } ?? 0
        #expect(GuidedFormat.next(after: index - 1, in: timeline, plan: guided, language: .en) == "Next: Rest to 125 bpm")
        #expect(GuidedFormat.next(after: index - 1, in: timeline, plan: guided, language: .cs) == "Další: Pauza do 125 tepů/min")
    }

    // MARK: When a rest ends

    /// Ticks a rest every 0.2 s; returns the rest's new length and when it was decided.
    func decide(_ rest: HeartRateRest, bpm: (Double) -> Double?) -> (end: Double, at: Double)? {
        var monitor = HeartRateRestMonitor()
        for tick in 0...(rest.maxSeconds * 5) {
            let t = Double(tick) / 5
            if let end = monitor.check(bpm(t), rest: rest, elapsedInBlock: t) { return (end, t) }
        }
        return nil
    }

    @Test func aSprintRestIsNeverShortenedButALateHeartRateExtendsIt() {
        let rest = GuidedPlan.heartRateRest(planned: 150, targetBpm: 125)
        // Down to 120 after a minute: the rep still starts at 2:30, the countdown 5 s before.
        let early = decide(rest) { $0 < 60 ? 140 : 120 }
        #expect((early?.end ?? 0) == 150)
        #expect((early?.at ?? 0) == 145)
        // Down only at 3:00: the rep starts 5 s after it has stayed there 5 s.
        let late = decide(rest) { $0 < 180 ? 135 : 118 }
        #expect((late?.end ?? 0) == 190)
        // Never down: no decision, the rest runs to its longest (3:45).
        #expect(decide(rest) { _ in 140 } == nil)
    }

    @Test func aSeriesRestEndsOnTheHeartRateWithinItsLimits() {
        let rest = GuidedPlan.heartRateRest(planned: 180, targetBpm: 125)
        #expect(rest.minSeconds == 180)
        #expect(rest.maxSeconds == 270)
        // Down at 1:40, held 5 s: the rest still lasts the planned 3 min.
        let down = decide(rest) { $0 < 100 ? 150 : 118 }
        #expect((down?.end ?? 0) == 180)
        #expect((down?.at ?? 0) == 175)
        // Down only at 3:20: the rep starts 5 s after it has stayed there 5 s.
        let late = decide(rest) { $0 < 200 ? 150 : 118 }
        #expect((late?.end ?? 0) == 210)
        // Martin's 110 bpm: reachable as a target.
        let strict = GuidedPlan.heartRateRest(planned: 180, targetBpm: 110)
        let strictEnd = decide(strict) { $0 < 220 ? 130 : 109 }
        #expect((strictEnd?.end ?? 0) == 230)
    }

    @Test func aSingleLowReadingOrNoHeartRateDoesNotStartTheRep() {
        let rest = GuidedPlan.heartRateRest(planned: 180, targetBpm: 125)
        // One reading of 1 s below the target among high ones.
        #expect(decide(rest) { $0 >= 100 && $0 < 101 ? 120 : 140 } == nil)
        // No heart rate at all: the planned rest, as without the option.
        let blind = decide(rest) { _ in nil }
        #expect((blind?.end ?? 0) == 180)
        #expect((blind?.at ?? 0) == 175)
        // The rest decides once.
        var monitor = HeartRateRestMonitor()
        let first = monitor.check(110, rest: rest, elapsedInBlock: 170)
        let second = monitor.check(110, rest: rest, elapsedInBlock: 175)
        let third = monitor.check(110, rest: rest, elapsedInBlock: 176)
        #expect(first == nil)
        #expect((second ?? 0) == 180)
        #expect(third == nil)
        monitor.reset()
        let fresh = monitor.check(110, rest: rest, elapsedInBlock: 0)
        #expect(fresh == nil)
    }

    @Test func aHeartRateLostAfterThePlannedRestStillGetsTheCountdown() {
        // A sprint rest (planned 2:30, longest 3:45), the heart rate above the target until it is lost at 3:20.
        let rest = GuidedPlan.heartRateRest(planned: 150, targetBpm: 125)
        let bpm = { (t: Double) -> Double? in t < 200 ? 140 : nil }
        let lost = decide(rest, bpm: bpm)
        #expect((lost?.at ?? 0) == 200)
        #expect((lost?.end ?? 0) == 205)
        // The watch's loop: three clicks and Start, as after any rest that ends early, not Start at once.
        var run = GuidedRun(blocks: [GuidedBlock(kind: .rest, part: .main, step: 0, seconds: rest.maxSeconds),
                                     GuidedBlock(kind: .work, part: .main, step: 0, seconds: 15)])
        _ = run.tick(at: GuidedRun.countdownSeconds)
        let start = run.blockStart
        var monitor = HeartRateRestMonitor()
        var events: [GuidedEvent] = []
        for tick in 1...(210 * 5) {
            let now = start + Double(tick) / 5
            events += run.tick(at: now)
            guard run.index == 0 else { continue }
            let elapsed = run.elapsed(at: now)
            if let end = monitor.check(bpm(elapsed), rest: rest, elapsedInBlock: elapsed) {
                run.endEarly(at: run.blockStart + end, now: now)
            }
        }
        #expect(events == [.countdown(3), .countdown(2), .countdown(1), .started(.work)])
        #expect(run.blockStart == start + 205)
        // Lost too close to the longest rest: no decision, the rest runs out with its own countdown.
        #expect(decide(rest) { $0 < 222 ? 140 : nil } == nil)
    }

    @Test func endingARestEarlyGivesTheCountdownAndTheStart() {
        let rest = GuidedBlock(kind: .rest, part: .main, step: 0, seconds: 270)
        let work = GuidedBlock(kind: .work, part: .main, step: 0, seconds: 15)
        var run = GuidedRun(blocks: [rest, work])
        _ = run.tick(at: GuidedRun.countdownSeconds)
        let start = run.blockStart
        // Never longer than planned, never before now.
        run.endEarly(at: start + 400, now: start + 100)
        #expect((run.currentSeconds ?? 0) == 270)
        #expect(!run.endsEarly)
        run.endEarly(at: start + 110, now: start + 105)
        #expect((run.currentSeconds ?? 0) == 110)
        #expect((run.remaining(at: start + 107) ?? 0) == 3)
        var events: [GuidedEvent] = []
        for t in stride(from: start + 105.2, through: start + 111, by: 0.2) { events += run.tick(at: t) }
        #expect(events == [.countdown(3), .countdown(2), .countdown(1), .started(.work)])
        #expect(run.blockStart == start + 110)
        // The next block has its own length again.
        #expect((run.currentSeconds ?? 0) == 15)
        #expect(!run.endsEarly)
        // A moment already past ends the block on the next tick.
        var late = GuidedRun(blocks: [rest, work])
        _ = late.tick(at: GuidedRun.countdownSeconds)
        late.endEarly(at: late.blockStart + 50, now: late.blockStart + 200)
        #expect((late.currentSeconds ?? 0) == 200)
    }

    // MARK: Options

    @Test func theRestTargetComesFromTheMaxHeartRate() {
        // 65 % of max (Laursen 2002), on a 5-bpm step.
        #expect(GuidedOptions.defaultRestTarget(maxHeartRate: 190) == 125)
        #expect(GuidedOptions.defaultRestTarget(maxHeartRate: 170) == 110)
        #expect(GuidedOptions.defaultRestTarget(maxHeartRate: nil) == 125)
        #expect(GuidedOptions.clampedRestTarget(110) == 110)
        #expect(GuidedOptions.clampedRestTarget(112) == 110)
        #expect(GuidedOptions.clampedRestTarget(300) == 160)
        #expect(GuidedOptions.clampedRestTarget(40) == 90)
        var options = GuidedOptions(restByHeartRate: true)
        #expect((options.restUntil(plan(.maxSpeed)) ?? 0) == 125)
        #expect(options.restUntil(plan(.easyRun)) == nil)
        options.restTargetBpm = 110
        #expect((options.restUntil(plan(.maxSpeed)) ?? 0) == 110)
        options.restByHeartRate = false
        #expect(options.restUntil(plan(.maxSpeed)) == nil)
        // A plan from an older phone has no max heart rate: the watch's own, or the app's fallback.
        var old = plan(.maxSpeed)
        old.maxHeartRate = nil
        #expect((GuidedOptions(restByHeartRate: true).restUntil(old, fallbackMaxHeartRate: 170) ?? 0) == 110)
    }

    @Test func paceTargetsAreSteppedAndKeptPerWorkout() throws {
        var options = GuidedOptions()
        options.setPace(9.2, for: .easyRun)
        #expect((options.pace(for: .easyRun) ?? 0) == 9.0)
        options.setPace(9.3, for: .easyRun)
        #expect((options.pace(for: .easyRun) ?? 0) == 9.5)
        options.setPace(30, for: .fourByFour)
        #expect((options.pace(for: .fourByFour) ?? 0) == 16)
        options.setPace(nil, for: .fourByFour)
        #expect(options.pace(for: .fourByFour) == nil)
        options.paceHaptics = .off
        options.restByHeartRate = true
        options.restTargetBpm = 115
        let data = try #require(options.encoded())
        #expect(GuidedOptions.decode(data) == options)
        // Nothing saved, or something unreadable: the defaults, with the taps on (22 Dec 2026).
        #expect(GuidedOptions.decode(nil) == GuidedOptions())
        #expect(GuidedOptions.decode(Data("{".utf8)) == GuidedOptions())
        #expect(GuidedOptions().paceHaptics == .taps)
        // A style from a newer app falls back; the rest of the options stay.
        let newer = GuidedOptions.decode(Data(#"{"h3":"wave","r":true,"t":118}"#.utf8))
        #expect(newer.paceHaptics == .taps)
        #expect(newer.restByHeartRate)
        #expect((newer.restTargetBpm ?? 0) == 120)
    }

    /// H9: the picker starts at 6 km/h; a target kept from before reads as 6, a stored 1×/2× style as the default, on.
    @Test func paceTargetsStartAtSixKmh() throws {
        var options = GuidedOptions()
        options.setPace(5, for: .easyRun)
        options.setPace(5.5, for: .recoveryJog)
        options.setPace(6.2, for: .fourByFour)
        let six: Double? = 6
        #expect(options.pace(for: .easyRun) == six)
        #expect(options.pace(for: .recoveryJog) == six)
        #expect(options.pace(for: .fourByFour) == six)
        let stored = GuidedOptions.decode(Data(#"{"p":{"easyRun":5,"recoveryJog":5.5,"fourByFour":9.5},"h2":"count","r":true}"#.utf8))
        let nineAndAHalf: Double? = 9.5
        #expect(stored.pace(for: .easyRun) == six)
        #expect(stored.pace(for: .recoveryJog) == six)
        #expect(stored.pace(for: .fourByFour) == nineAndAHalf)
        #expect(stored.paceHaptics == .taps)
        #expect(stored.restByHeartRate)
    }

    @Test func steadyRunsTakeThePlayersPaceIntervalsKeepTheirOwn() throws {
        let easy = plan(.easyRun)
        #expect(easy.takesPaceTarget)
        let run = try #require(easy.blocks.first { $0.kind == .work && $0.part == .main })
        let warmUp = try #require(easy.blocks.first { $0.kind == .work && $0.part == .warmUp })
        let nine = 9.0...9.0
        #expect(easy.paceTarget(run, custom: 9) == nine)
        #expect(easy.paceTarget(warmUp, custom: 9) == nil)
        #expect(easy.paceTarget(run, custom: nil) == nil)
        #expect(plan(.recoveryJog).takesPaceTarget)
        #expect(plan(.fourByFour, level: 1).takesPaceTarget)
        // 15/15 has its pace from VIFT; sprints, bike and gym have none to set.
        let fifteen = plan(.fifteenFifteen)
        #expect(!fifteen.takesPaceTarget)
        let bout = try #require(fifteen.blocks.first { $0.kind == .work && $0.part == .main })
        #expect(fifteen.paceTarget(bout, custom: 9) == fifteen.steps[bout.step].paceKmh)
        for id in [WorkoutID.maxSpeed, .acceleration, .repeatedSprints, .easySpin, .bikeFourByFour, .heavyLegs, .smallSidedGame] {
            #expect(!plan(id).takesPaceTarget, "\(id)")
        }
    }

    @Test func plansCarryTheMaxHeartRateAndOldPlansStillDecode() throws {
        let guided = plan(.maxSpeed)
        #expect((guided.maxHeartRate ?? 0) == 190)
        let decoded = GuidedPlan.decode(try guided.encoded())
        #expect((decoded?.maxHeartRate ?? 0) == 190)
        #expect(decoded == guided)
        // A plan from a phone without this field.
        var object = try #require(try JSONSerialization.jsonObject(with: try guided.encoded()) as? [String: Any])
        #expect(object["mh"] != nil)
        object["mh"] = nil
        let old = GuidedPlan.decode(try JSONSerialization.data(withJSONObject: object))
        #expect(old != nil)
        #expect(old?.maxHeartRate == nil)
    }
}
