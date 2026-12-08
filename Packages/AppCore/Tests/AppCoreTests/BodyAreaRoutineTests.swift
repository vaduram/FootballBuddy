@testable import AppCore
import Foundation
import Testing

/// G14 (decided 4 Dec 2026): the body-area routines B1–B4 rest 30 s between sets and bouts on the watch, and the card, the
/// catalogue and the docs state the plan's length.
struct BodyAreaRoutineTests {
    let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)

    func progress(_ id: WorkoutID, level: Int) -> WorkoutProgress {
        WorkoutProgress(level: level, levels: id.workout.levels.count, exposures: 4, lastDone: nil, step: .start, phase: .standard,
                        deloadWeek: false)
    }

    func plan(_ id: WorkoutID, level: Int) -> GuidedPlan {
        GuidedPlanner.plan(id.workout, progress: progress(id, level: level), permit: nil, anchors: anchors,
                           id: UUID(uuidString: "00000000-0000-0000-0000-000000000014")!, created: AdviceWorld.now)
    }

    static let routines: [WorkoutID] = [.ankleBalance, .calfStrength, .kneeStrength, .backTrunk]

    @Test func everyRestIsThirtySeconds() {
        #expect(GuidedPlanner.bodyAreaSetRest == 30)
        for id in Self.routines {
            #expect(id.workout.category == .bodyArea)
            for level in 0..<id.workout.levels.count {
                let rests = plan(id, level: level).blocks.filter { $0.kind == .rest }.compactMap(\.seconds)
                #expect(!rests.isEmpty && rests.allSatisfy { $0 == 30 }, "\(id.code) level \(level + 1): \(rests)")
            }
        }
        let copenhagen = plan(.copenhagen, level: 0).blocks.filter { $0.kind == .rest }.compactMap(\.seconds)
        #expect(copenhagen == [GuidedPlanner.strengthSetRest])
    }

    @Test func theLengthIsThePlansAtEveryLevel() {
        // Before G14 (60-s rests for B2–B4): 16–27, 14–19 and 11–13 min; B1 already rested 30 s.
        let expected: [WorkoutID: [Int]] = [.ankleBalance: [10, 15, 14], .calfStrength: [12, 21], .kneeStrength: [11, 15], .backTrunk: [9, 10]]
        let catalogue: [WorkoutID: ClosedRange<Int>] = [.ankleBalance: 10...15, .calfStrength: 12...21, .kneeStrength: 11...15, .backTrunk: 9...10]
        for id in Self.routines {
            let planned = (0..<id.workout.levels.count).map { plan(id, level: $0).plannedMinutes }
            #expect(planned == (expected[id] ?? []), "\(id.code)")
            #expect(id.workout.minutes == (catalogue[id] ?? 0...0), "\(id.code)")
            let first = expected[id]?.first ?? 0
            let card = WorkoutDuration.minutes(id.workout, progress: progress(id, level: 0), permit: WorkoutPermit(), anchors: anchors)
            #expect(card == first...first, "\(id.code)")
        }
    }
}
