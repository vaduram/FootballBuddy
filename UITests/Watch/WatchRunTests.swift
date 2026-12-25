import XCTest

/// Own runs: quick goals, the pacer, My runs, the live screen, saving and running again.
final class WatchRunTests: WatchTestCase {
    func testOpenGoalRunsAndDiscards() {
        launchDemo("start")
        tap(button("My runs", partly: true))
        tap(button("Open goal", partly: true))
        expect(button("Pause"), "the run")
        XCTAssertFalse(button("Skip").exists, "One open step has nothing to skip to")
        tapButton("Pause")
        expect(element("Paused"))
        tapButton("End")
        tapButton("Discard")
        expectStartScreen()
    }

    func testOpenGoalSaveToMyRunsAndRunAgain() {
        launchDemo("rungoals")
        tap(button("Open goal", partly: true))
        tapButton("End")
        tapButton("End and save")
        tapButton("Skip")
        expect(element("Workout saved"))
        tapButton("Save to My runs")
        expect(element("In My runs"))
        tapButton("Run again")
        expect(button("Start"), "the run again, before Start")
    }

    func testTimeGoalSetWithTheCrown() {
        launchDemo("rungoals")
        tap(button("Time", partly: true))
        let value = byID("run.goalValue")
        let before = labelText(value)
        turnCrown()
        expectChange(value, "label", from: before)
        tapButton("Cancel")
        expectText("Pace goal")
        tap(button("Time", partly: true))
        tapButton("Start")
        expect(button("Pause"), "the run")
    }

    func testDistanceAndCaloriesGoals() {
        launchDemo("rungoals")
        for goal in ["Distance", "Calories"] {
            tap(button(goal, partly: true))
            let value = byID("run.goalValue")
            let before = labelText(value)
            turnCrown()
            expectChange(value, "label", from: before)
            tapButton("Cancel")
        }
        expectText("My runs")
    }

    func testPacerHasTwoValues() {
        launchDemo("rungoals")
        tap(button("Pace goal", partly: true))
        let distance = byID("run.pacerDistance"), time = byID("run.pacerTime")
        let meters = labelText(distance), seconds = labelText(time)
        turnCrown()
        expectChange(distance, "label", from: meters)
        XCTAssertEqual(time.label, seconds, "The crown turns only the chosen value")
        let chosen = distance.label
        time.tap()
        turnCrown()
        expectChange(time, "label", from: seconds)
        XCTAssertEqual(distance.label, chosen)
        tapButton("Start")
        expect(button("Pause"), "the run")
    }

    func testMyRunShowsItsStepsAndStarts() {
        launchDemo("rungoals")
        tap(button("6 × 400 m", partly: true))
        expectText("6 × 400 m")
        tapButton("Cancel")
        expectText("Pace goal")
        tap(button("6 × 400 m", partly: true))
        tapButton("Start")
        tapButton("Skip")
        tapButton("End")
        tapButton("End and save")
        tapButton("Skip")
        // It is one of My runs already.
        expect(element("In My runs"))
        tapButton("Done")
        expectStartScreen()
    }

    func testLiveRunPauseAndEnd() {
        launchDemo("runlive")
        expect(element("to go"), "what is left of the rep")
        expect(element("Pace now"))
        let calories = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND value CONTAINS %@", "Calories", "212")).firstMatch
        expect(calories, "the calories further down")
        tapButton("Pause")
        expect(element("Paused"))
        tapButton("Resume")
        tapButton("End")
        tapButton("End and save")
        expect(effortQuestion)
    }

    func testSummarySaveRunAndRunAgain() {
        launchDemo("runsummary")
        expect(element("Workout saved"))
        tapButton("Save to My runs")
        expect(element("In My runs"))
        tapButton("Run again")
        expect(button("Start"))
    }
}
