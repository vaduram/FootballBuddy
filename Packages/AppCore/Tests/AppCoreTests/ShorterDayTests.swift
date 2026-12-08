@testable import AppCore
import Foundation
import Testing

/// L14 (decided 4 Dec 2026): on a shorter day (minutes × 0.8 after light fatigue, × 0.9 with the week well above usual)
/// strength and interval workouts lose one set per exercise, or one bout when an exercise has a single set; recovery and
/// easy workouts keep their sets.
struct ShorterDayTests {
    let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)

    var shorter: WorkoutPermit {
        var permit = WorkoutPermit()
        permit.minutesScale = WorkoutRules.lightFatigueScale
        return permit
    }

    func progress(_ id: WorkoutID, level: Int = 0) -> WorkoutProgress {
        WorkoutProgress(level: level, levels: id.workout.levels.count, exposures: 4, lastDone: nil, step: .start, phase: .standard,
                        deloadWeek: false)
    }

    func plan(_ id: WorkoutID, permit: WorkoutPermit?, level: Int = 0) -> GuidedPlan {
        GuidedPlanner.plan(id.workout, progress: progress(id, level: level), permit: permit, anchors: anchors,
                           id: UUID(uuidString: "00000000-0000-0000-0000-000000000114")!, created: AdviceWorld.now)
    }

    /// Sets and bouts of each main step.
    func dose(_ id: WorkoutID, permit: WorkoutPermit?, level: Int = 0) -> [[Int]] {
        plan(id, permit: permit, level: level).steps.filter { $0.part == .main }.map { [$0.sets, $0.bouts] }
    }

    @Test func strengthLosesOneSetPerExercise() {
        let legsFull: [[Int]] = [[4, 1], [3, 1], [2, 1], [3, 1]], legsShort: [[Int]] = [[3, 1], [2, 1], [1, 1], [2, 1]]
        #expect(dose(.heavyLegs, permit: nil) == legsFull)
        #expect(dose(.heavyLegs, permit: shorter) == legsShort)
        let upperFull: [[Int]] = [[3, 1], [3, 1], [3, 1], [2, 1], [1, 1]], upperShort: [[Int]] = [[2, 1], [2, 1], [2, 1], [1, 1], [1, 1]]
        #expect(dose(.upperBody, permit: nil) == upperFull)
        #expect(dose(.upperBody, permit: shorter) == upperShort)
        let calfFull: [[Int]] = [[3, 1], [3, 1], [3, 1]], calfShort: [[Int]] = [[2, 1], [2, 1], [2, 1]]
        #expect(dose(.calfStrength, permit: nil) == calfFull)
        #expect(dose(.calfStrength, permit: shorter) == calfShort)
        let copFull: [[Int]] = [[2, 1]], copShort: [[Int]] = [[1, 1]], copOne: [[Int]] = [[1, 1]]
        #expect(dose(.copenhagen, permit: nil) == copFull)
        #expect(dose(.copenhagen, permit: shorter) == copShort)
        #expect(dose(.copenhagen, permit: nil, level: 1) == copOne)
        #expect(dose(.copenhagen, permit: shorter, level: 1) == copOne)
        let reps = plan(.copenhagen, permit: shorter, level: 1).steps.first { $0.part == .main }?.reps == 5...5
        #expect(reps)
    }

    @Test func intervalsLoseOneBout() {
        let fourFull: [[Int]] = [[1, 3]], fourShort: [[Int]] = [[1, 2]]
        #expect(dose(.fourByFour, permit: nil) == fourFull)
        #expect(dose(.fourByFour, permit: shorter) == fourShort)
        let fifteenFull: [[Int]] = [[2, 12]], fifteenShort: [[Int]] = [[1, 12]]
        #expect(dose(.fifteenFifteen, permit: nil) == fifteenFull)
        #expect(dose(.fifteenFifteen, permit: shorter) == fifteenShort)
        let accFull: [[Int]] = [[1, 6], [1, 3]], accShort: [[Int]] = [[1, 5], [1, 2]]
        #expect(dose(.acceleration, permit: nil) == accFull)
        #expect(dose(.acceleration, permit: shorter) == accShort)
        let rsFull: [[Int]] = [[2, 6]], rsShort: [[Int]] = [[1, 6]]
        #expect(dose(.repeatedSprints, permit: nil) == rsFull)
        #expect(dose(.repeatedSprints, permit: shorter) == rsShort)
        let topFull: [[Int]] = [[1, 8], [1, 4]], topShort: [[Int]] = [[1, 7], [1, 3]]
        #expect(dose(.topUp, permit: nil) == topFull)
        #expect(dose(.topUp, permit: shorter) == topShort)
    }

    @Test func recoveryAndEasyKeepTheirSets() {
        for id in [WorkoutID.mobility, .ankleBalance, .backTrunk, .easyRun, .recoveryJog, .easySpin] {
            #expect(!shorter.trimsSets(id.workout), "\(id.code)")
            #expect(dose(id, permit: shorter) == dose(id, permit: WorkoutPermit()), "\(id.code)")
        }
        #expect(shorter.trimsSets(WorkoutID.heavyLegs.workout))
        #expect(!WorkoutPermit().trimsSets(WorkoutID.heavyLegs.workout))
        var highLoad = WorkoutPermit()
        highLoad.minutesScale = WorkoutRules.highLoadScale
        #expect(highLoad.trimsSets(WorkoutID.heavyLegs.workout))
    }

    @Test func thePageAndTheWatchSayTheShorterLength() {
        func page(_ id: WorkoutID) -> WorkoutDetail {
            WorkoutFormat.detail(id.workout, permit: shorter, progress: progress(id), anchors: anchors, language: .en)
        }
        // Heavy legs level 1 on a shorter day: 2143 s; 4 x 4 level 1: 2165 s; upper body: 1827 s.
        let legs = page(.heavyLegs)
        #expect(legs.minutes == "36 min")
        #expect(legs.today.contains("Today 36 min."))
        let legsDose = legs.main.first?.dose == "3 × 4"
        #expect(legsDose)
        #expect(plan(.heavyLegs, permit: shorter).plannedMinutes == 36)
        #expect(plan(.heavyLegs, permit: nil).plannedMinutes == 46)
        let upper = page(.upperBody)
        #expect(upper.minutes == "30 min")
        #expect(upper.today.contains("Today 30 min."))
        #expect(plan(.upperBody, permit: shorter).plannedMinutes == 30)
        #expect(plan(.upperBody, permit: nil).plannedMinutes == 41)
        let four = page(.fourByFour)
        #expect(four.minutes == "36 min")
        #expect(four.today.contains("Today 36 min."))
        let fourDose = four.main.first?.dose == "2 × 4 min"
        #expect(fourDose)
        #expect(plan(.fourByFour, permit: shorter).plannedMinutes == 36)
        #expect(plan(.fourByFour, permit: nil).plannedMinutes == 43)
    }

    @Test func theRulesShortenOnAShorterDay() throws {
        let light = WorkoutDayContext(day: AdviceWorld.now, daysToMatch: 5, daysSinceMatch: 4, restCeiling: .light)
        let permit = try #require(WorkoutRules.evaluate(WorkoutID.upperBody.workout, on: light).permit)
        #expect(permit.minutesScale == WorkoutRules.lightFatigueScale)
        let upperSets: [Int] = [2, 2, 2, 1, 1]
        #expect(plan(.upperBody, permit: permit).steps.filter { $0.part == .main }.map(\.sets) == upperSets)
        let heavyOut = WorkoutRules.evaluate(WorkoutID.heavyLegs.workout, on: light).block == .restDay(.light)
        #expect(heavyOut)
        let loaded = WorkoutDayContext(day: AdviceWorld.now, daysToMatch: 5, daysSinceMatch: 4, loadRatio: 1.6)
        let strength = try #require(WorkoutRules.evaluate(WorkoutID.heavyLegs.workout, on: loaded, progress: progress(.heavyLegs)).permit)
        #expect(strength.minutesScale == WorkoutRules.highLoadScale)
        let legSets: [Int] = [3, 2, 1, 2]
        #expect(plan(.heavyLegs, permit: strength).steps.filter { $0.part == .main }.map(\.sets) == legSets)
    }
}
