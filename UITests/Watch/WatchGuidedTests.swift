import XCTest

/// Guided workouts: the plan and its options, the run of a workout, ending it, effort and summary.
final class WatchGuidedTests: WatchTestCase {
    func testPlanCancelShowsTheListAndAnotherPlan() {
        launchDemo("guidedplan")
        expectText("4 × 4 min intervals")
        tapButton("Cancel")
        expectText("Guided workouts")
        tap(button("Heavy leg strength", partly: true))
        expectText("Heavy leg strength")
        tapButton("Cancel")
        tapButton("Cancel")
        expectStartScreen()
        expect(button("New from iPhone", partly: true), "the newest plan is on the start screen")
    }

    func testStartSkipPauseAndDiscard() {
        launchDemo("guidedplan")
        tapButton("Start")
        expect(element("Get ready"))
        tapButton("Skip")
        expectGone(element("Get ready"))
        tapButton("Pause")
        expect(element("Paused"))
        tapButton("Resume")
        expectGone(element("Paused"))
        tapButton("End")
        expectText("End the workout?")
        tapButton("Cancel")
        expect(button("Pause"), "the workout goes on")
        tapButton("End")
        tapButton("Discard")
        expectStartScreen()
    }

    func testEndAndSaveThenSkipEffort() {
        launchDemo("guidedwork")
        tapButton("End")
        tapButton("End and save")
        expect(effortQuestion)
        tapButton("Skip")
        expect(element("Workout saved"))
        // A skipped question is filled in with an estimate, so the workout still counts.
        expectText("On your iPhone it counts in load")
        tapButton("Done")
        expectStartScreen()
    }

    func testWholeMobilitySet() {
        launchDemo("guidedmobility")
        tapButton("Start")
        // Every block is skipped; the question ends the loop.
        for _ in 0..<60 {
            if effortQuestion.waitForExistence(timeout: 1) { break }
            tapButton("Skip")
        }
        expect(effortQuestion, "the effort question after the last block")
        tapButton("Save")
        expect(element("Workout saved"))
        tapButton("Done")
        expectStartScreen()
    }

    func testDoneOnASet() {
        launchDemo("guidedstrength")
        expectText("Tap Done when you finish.")
        tapButton("Done")
        // The rest has Skip only.
        expectGone(button("Done"))
        expect(button("Skip"))
    }

    func testCorrectCountedReps() {
        launchDemo("guidedrepconfirm")
        expect(valued("Reps", "16"))
        expectText("Counted: 15")
        turnCrown()
        expectGone(valued("Reps", "16"))
        tapButton("Save")
        expectGone(element("Counted: 15"))
        expect(button("Skip"), "the rest goes on")
    }

    func testRestSkip() {
        launchDemo("guidedrest")
        expect(element("Last rep: 73 m"))
        tapButton("Skip")
        expectGone(element("Last rep: 73 m"))
    }

    func testFreeRunAfterThePlan() {
        launchDemo("guidedfree")
        expectText("Plan done")
        expectText("7.86 km")
        tapButton("End")
        tapButton("End and save")
        tapButton("Save")
        expect(element("Workout saved"))
        tapButton("Done")
        expectStartScreen()
    }

    func testRunSummaryDone() {
        launchDemo("guidedsummary")
        expect(element("Workout saved"))
        expectText("8.32 km")
        tapButton("Done")
        expectStartScreen()
    }

    func testEffortAfterAWorkout() {
        launchDemo("guidedeffort")
        let before = valueText(effortQuestion)
        turnCrown()
        expectChange(effortQuestion, "value", from: before)
        tapButton("Save")
        expect(element("Workout saved"))
        expectText("/10")
    }

    func testAddAndRemoveAPart() {
        launchDemo("guidedaddpart")
        tap(button("Max-speed sprints", partly: true))
        expectText("4 × 4 min intervals + Max-speed sprints")
        tapButton("Remove added part")
        expectGone(button("Remove added part"))
        tapButton("Add part")
        expect(button("Max-speed sprints", partly: true))
    }

    func testPaceTargetAndTaps() {
        launchDemo("guidedrunplan")
        let pace = byID("plan.pace")
        reveal(pace)
        let before = valueText(pace)
        step("plan.pace", up: true)
        expectChange(pace, "value", from: before)
        tap(button("Pace taps", partly: true))
        expectText("Screen only")
        tap(button("Pace taps", partly: true))
        expectText("double tap = speed up")
    }

    func testHeartRateRestOption() {
        launchDemo("guidedsprintplan")
        let target = byID("plan.restTarget")
        reveal(target)
        let before = labelText(target)
        step("plan.restTarget", up: true)
        expectChange(target, "label", from: before)
        let toggle = app.switches.firstMatch
        tap(toggle, "Next rep by heart rate")
        expectGone(target)
    }

    func testWaitingForThePlan() {
        launchDemo("guidedwaiting")
        expectText("Getting the workout")
        tapButton("Workouts on this watch")
        expect(button("Heavy leg strength", partly: true))
        tapButton("Cancel")
        expectStartScreen()
    }

    func testPlanFromNewerPhoneAsksForUpdate() {
        launchDemo("guidedupdate")
        expectText("Update Football Buddy")
        tapButton("Cancel")
        expectStartScreen()
    }
}
