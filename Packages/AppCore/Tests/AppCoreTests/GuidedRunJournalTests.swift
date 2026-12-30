@testable import AppCore
import Foundation
import Testing

/// A guided workout has to survive the app stopping in the middle of it.
struct GuidedRunJournalTests {
    let start = Date(timeIntervalSince1970: 1_795_608_000)

    func plan() -> GuidedPlan { MyRun.quick(.distance(meters: 5000)).plan(maxHeartRate: 190) }

    func state(savedAfter seconds: Double = 600, result: GuidedResult? = nil) -> GuidedRunState {
        let plan = plan()
        var run = GuidedRun(blocks: plan.blocks())
        run.measure(meters: 1200, kcal: 90)
        _ = run.tick(at: seconds)
        return GuidedRunState(savedAt: start.addingTimeInterval(seconds), plan: plan, run: run, runID: UUID(), sessionStart: start,
                              pausedTotal: 12, segmentStarts: [0: 5], result: result)
    }

    @Test func theStateComesBackAndTheRunGoesOnWhereItWas() throws {
        let saved = state()
        var back = try #require(GuidedRunState.decode(try saved.encoded()))
        #expect(back.plan == saved.plan)
        #expect(back.runID == saved.runID)
        #expect(back.segmentStarts == [0: 5])
        #expect(back.run.index == saved.run.index && back.run.blockMeters == saved.run.blockMeters)
        back.run.measure(meters: 5001, kcal: 300)
        #expect(back.run.tick(at: 1500) == [.finished])
    }

    @Test func everyKindOfPlanSurvivesTheRoundTrip() throws {
        for id in WorkoutID.allCases where id != .ownRun && id != .mobility {
            let workout = id.workout
            let progress = WorkoutProgress(level: 1, levels: workout.levels.count, exposures: 1, lastDone: nil, step: .repeatLevel,
                                           phase: .standard, deloadWeek: false)
            let plan = GuidedPlanner.plan(workout, progress: progress, permit: nil, anchors: WorkoutAnchors(maxHeartRate: 190),
                                          created: start)
            let run = GuidedRun(blocks: plan.blocks())
            let saved = GuidedRunState(savedAt: start, plan: plan, run: run, runID: UUID(), sessionStart: start)
            let back = try #require(GuidedRunState.decode(try saved.encoded()), "\(id)")
            #expect(back.run.blocks == run.blocks, "\(id)")
        }
    }

    @Test func aShortBreakGoesOnAndALongOneEnds() {
        let saved = state()
        let edge = InterruptedSession.resumeGapSeconds
        #expect(saved.recovery(now: saved.savedAt.addingTimeInterval(3)) == .carryOn)
        #expect(saved.recovery(now: saved.savedAt.addingTimeInterval(edge)) == .carryOn)
        #expect(saved.recovery(now: saved.savedAt.addingTimeInterval(edge + 1)) == .end)
        #expect(saved.recovery(now: saved.savedAt.addingTimeInterval(-60)) == .end, "the clock was moved back")
        let done = GuidedResult(planID: UUID(), workout: .ownRun, end: start, minutes: 10, effort: 5, completedWork: 1, totalWork: 1)
        #expect(state(result: done).recovery(now: start.addingTimeInterval(9_999)) == .send)
    }

    @Test func samplesAreJoinedAndATornLineLosesOnlyItself() throws {
        func part(_ time: Double) -> GuidedRunSamples {
            GuidedRunSamples(locations: [LocationSample(time: time, coordinate: GeoCoordinate(latitude: 49, longitude: 16))],
                             heartRates: [HeartRateSample(time: time, bpm: 150)])
        }
        let first = try part(1).line(), second = try part(2).line(), third = try part(3).line()
        #expect(GuidedRunSamples.replay(first + second + third).heartRates.map(\.time) == [1, 2, 3])
        #expect(GuidedRunSamples.replay(first + second.prefix(20)).locations.map(\.time) == [1], "a power cut in the last line")
        #expect(GuidedRunSamples.replay(first + second.prefix(20) + Data([0x0A]) + third).locations.map(\.time) == [1, 3])
        #expect(GuidedRunSamples.replay(Data()).isEmpty)
    }

    @Test func whatCameAfterTheStateIsLeftOut() {
        let block = GuidedBlock(kind: .work, part: .main, step: 0)
        let marks = [GuidedBlockMark(block: block, step: plan().steps[0], pace: nil, start: 5, end: 60),
                     GuidedBlockMark(block: block, step: plan().steps[0], pace: nil, start: 60, end: 90)]
        let all = GuidedRunSamples(locations: [], heartRates: [60, 80, 81].map { HeartRateSample(time: $0, bpm: 150) }, blocks: marks)
        #expect(all.upTo(80).heartRates.map(\.time) == [60, 80])
        #expect(all.upTo(80).blocks.map(\.end) == [60])
    }

    @Test func unreadableStateIsNoState() {
        #expect(GuidedRunState.decode(nil) == nil)
        #expect(GuidedRunState.decode(Data("{}".utf8)) == nil)
    }
}
