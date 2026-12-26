import XCTest

/// The workout library by activity and goal, the workout page, marking done, the watch in the demo and combining runs.
final class LibraryTests: PhoneTestCase {
    private func openGoal(_ goal: String) {
        trainingStart("Running")
        tapButton(goal, partly: true)
    }

    private func openEasyRun() {
        openGoal("Aerobic base")
        tapButton("Easy run", partly: true)
        expect(app.navigationBars["Easy run"])
    }

    func testLibraryByActivityAndBodyArea() {
        trainingLaunch()
        trainingOpenLibrary()
        expect(button("Running", partly: true), "running row")
        reveal(element("Strength in the back of the thigh.", partly: true), "hamstring purpose")
        tapButton("Nordic hamstring", partly: true)
        expect(app.navigationBars["Nordic hamstring"])
        tapButton("How to do it")
        expect(app.navigationBars.buttons["Done"], "technique sheet")
        app.navigationBars.buttons["Done"].tap()
        expectGone(app.navigationBars.buttons["Done"], "technique sheet")
    }

    func testGoalsListTheirWorkouts() {
        trainingLaunch()
        trainingStart("Running")
        expect(button("Hard intervals that raise your aerobic ceiling.", partly: true))
        expect(button("Fitness to last the game.", partly: true))
        tapButton("VO2max (your engine)", partly: true)
        expectText("VO2max and match running capacity.")
        tapButton("4 × 4 min intervals", partly: true)
        expectText("How it should feel")
        back()
        back()
        tapButton("Repeated sprints", partly: true)
        expectText("Not today")
        expectText("Only in a preparation plan")
        back()
        tapButton("Top speed", partly: true)
        tapButton("Measure it: 30 m sprint test", partly: true)
        expectText("No sprint tests yet.")
    }

    func testMarkDoneThenStartAnywayAndUndo() {
        trainingLaunch()
        openEasyRun()
        tapButton("Done")
        expect(app.navigationBars["How did it go?"])
        tapButton("Cancel")
        expectGone(app.navigationBars["How did it go?"])
        expect(button("Done"), "Done after a cancelled sheet")

        tapButton("Done")
        expect(app.navigationBars["How did it go?"])
        trainingStep(0)
        trainingEffort(5)
        tapButton("Save")
        expectText("Logged as an extra: it counts in your load and fatigue.")
        expectGone(button("Done"), "Done after logging")

        back()
        tapButton("Easy run", partly: true)
        expectText("Already done today.")
        expectText("Only advice: you can still do it today.")
        tapButton("Start anyway on watch")
        expectText("open on your watch")
        expect(button("Start again on watch"))

        back()
        back()
        back()
        tapButton("This week", partly: true)
        expect(app.navigationBars["Week plan"])
        tapButton("Undo")
        expectGone(button("Undo"), "Undo")
        back()
        tapButton("All trainings", partly: true)
        tapButton("Running", partly: true)
        tapButton("Aerobic base", partly: true)
        tapButton("Easy run", partly: true)
        expectText("Fits today")
    }

    func testDoneWorkoutIsKeptAfterRelaunch() {
        trainingLaunch()
        openEasyRun()
        trainingMarkDone()
        relaunch()
        open(.training)
        tapButton("This week", partly: true)
        expect(app.navigationBars["Week plan"])
        reveal(button("Undo"), "the logged run after a relaunch")
    }

    func testStartAnywayWhenAdvisedForAnotherDay() {
        launchDemo("workoutanyway")
        expectText("Only advice: you can still do it today.")
        tapButton("Start anyway on watch")
        expectText("open on your watch")
        expect(button("Start again on watch"))
    }

    func testRetryOfAPartialWorkout() {
        launchDemo("workoutretry")
        tapButton("Start again on watch")
        expectText("open on your watch")
    }

    func testStartOnWatch() {
        trainingLaunch()
        openEasyRun()
        tapButton("Start on watch")
        expectText("open on your watch")
        expect(button("Start again on watch"))
        expect(button("Done"), "Done stays after sending")
    }

    func testStartOnWatchIsTheMainButton() {
        trainingLaunch()
        openEasyRun()
        reveal(button("Start on watch"))
        shot("main-button")
    }

    func testCombineWorkouts() {
        trainingLaunch()
        openEasyRun()
        tapButton("Add part")
        expect(app.navigationBars["Combine runs"])
        // The page under the sheet has its own button: none that can be tapped with one part.
        let starts = app.buttons.matching(NSPredicate(format: "label ==[c] %@", "Start on watch"))
        XCTAssertFalse(starts.allElementsBoundByIndex.contains { $0.isHittable }, "Start with one part")
        tapButton("Acceleration: hill sprints")
        expectText("About")
        expect(button("Remove added part"))

        let easy = app.staticTexts.matching(identifier: "Easy run").allElementsBoundByIndex.last
        let hills = app.staticTexts.matching(identifier: "Acceleration: hill sprints").firstMatch
        expect(hills)
        tapButton("Speed first")
        expectGone(button("Speed first"))
        XCTAssertLessThan(hills.frame.minY, easy?.frame.minY ?? 0, "The speed part should be first")

        let down = app.buttons.matching(identifier: "Move down").firstMatch
        tap(down, "Move down")
        expect(button("Speed first"), "offer to put speed first again")
        trainingTapLast("Start on watch")
        expectText("open on your watch")
        tapButton("Remove added part")
        expectGone(button("Remove added part"))
        app.navigationBars.buttons["Done"].tap()
        expectGone(app.navigationBars["Combine runs"])
    }
}
