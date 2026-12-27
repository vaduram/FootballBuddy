import XCTest

/// The gym: builder, a session set by set, finish, summary and history.
final class GymTests: PhoneTestCase {
    private func openBuilder() {
        trainingStart("Gym")
        expectText("Body part")
    }

    private func startSession() {
        openBuilder()
        tapButton("Start")
        expectText("Set 1 of")
    }

    /// Logs one set, says how it felt and leaves the rest screen.
    private func logSet() {
        tapButton("Done")
        tapButton("A couple left", partly: true)
        tapButton("Continue")
    }

    private var rows: XCUIElementQuery { app.descendants(matching: .any).matching(identifier: "gym.exercise") }

    private func firstExercise() -> String {
        let row = rows.firstMatch
        reveal(row, "first exercise")
        return row.label
    }

    func testPartsTimeTypeAndPlace() {
        trainingLaunch()
        openBuilder()
        let legs = button("Legs")
        let chest = button("Chest")
        expect(legs)
        trainingExpectSelected(legs)
        tap(chest)
        trainingExpectSelected(chest)
        tap(legs)
        trainingExpectSelected(legs, false)
        // The last part stays.
        tap(chest)
        trainingExpectSelected(chest)

        let short = button("20 min")
        tap(short)
        trainingExpectSelected(short)
        trainingExpectSelected(button("No limit"), false)

        tapButton("Power")
        expectText("As fast as possible")
        tapButton("Where", partly: true)
        trainingMenuItem("No equipment")
        expectText("At home, a chair, a step and a sofa")
    }

    func testSwapRemoveAndDislike() {
        trainingLaunch()
        openBuilder()
        let before = firstExercise()
        tap(app.buttons.matching(identifier: "Swap").firstMatch, "Swap")
        expectText("Instead of")
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(element("Instead of", partly: true))
        XCTAssertEqual(firstExercise(), before)

        tap(app.buttons.matching(identifier: "Swap").firstMatch, "Swap")
        let option = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Difficulty")).firstMatch
        tap(option, "another exercise")
        expectGone(element("Instead of", partly: true))
        let swapped = firstExercise()
        XCTAssertNotEqual(swapped, before)

        tap(app.buttons.matching(identifier: "Swap").firstMatch, "Swap")
        tapButton("Don't suggest this exercise again")
        expectGone(element("Instead of", partly: true))
        XCTAssertNotEqual(firstExercise(), swapped)
        tap(app.buttons.matching(identifier: "Swap").firstMatch, "Swap")
        reveal(element("Not suggested any more", partly: true), "disliked list")
        tapButton("Suggest again")
        expectGone(button("Suggest again"))
        app.navigationBars.buttons["Cancel"].tap()

        let row = firstExercise()
        rows.firstMatch.swipeLeft()
        tapButton("Remove")
        expectGone(rows.matching(NSPredicate(format: "label == %@", row)).firstMatch, "the removed exercise")
    }

    func testWholeSessionToSummaryAndHistory() {
        trainingLaunch()
        openBuilder()
        // Legs start with jumps, which have no weight to change.
        tapButton("Chest")
        tapButton("Legs")
        trainingExpectSelected(button("Legs"), false)
        tapButton("Start")
        expectText("Set 1 of")
        expectText("Exercise 1 of")
        tapButton("Finish")
        expectText("Log at least one set first.")
        // The hint covers the screen until a tap beside it.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).tap()
        expectGone(element("Log at least one set first."))

        let weight = app.buttons["Working weight"]
        expect(weight, "working weight")
        let start = weight.value as? String ?? ""
        tapButton("Heavier")
        trainingExpectValue(weight, NSPredicate(format: "value != %@", start), "Heavier changes the weight")
        tapButton("Lighter")
        trainingExpectValue(weight, NSPredicate(format: "value == %@", start), "Lighter changes it back")
        tap(weight, "the weight")
        let field = app.alerts.textFields.firstMatch
        expect(field, "the weight field")
        field.typeText("27.3")
        shot("gym-type-weight")
        app.alerts.buttons["Save"].tap()
        trainingExpectValue(weight, NSPredicate(format: "value CONTAINS %@", "27.3"), "a typed weight to a tenth")
        trainingStep(0)
        shot("gym-exercise-card")

        tapButton("Done")
        expect(button("Continue"), "rest")
        shot("gym-rest")
        expectText("Next")
        tapButton("Undo the last set")
        expectText("Set 1 of")

        tap(weight, "the weight")
        expect(field, "the weight field")
        field.typeText("27.3")
        app.alerts.buttons["Save"].tap()
        logSet()
        expectText("Set 2 of")
        reveal(element("27.3 kg", partly: true), "the typed weight in the logged set")
        reveal(element("· Right", partly: true), "the logged set")
        tapButton("Undo the last set")
        expectGone(element("· Right", partly: true))
        // Finish from the rest screen: no stepper under the finish sheet.
        tapButton("Done")
        tapButton("A couple left", partly: true)
        expect(button("Continue"), "rest")

        tapButton("Finish")
        expect(app.navigationBars["How did it go?"])
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(app.navigationBars["How did it go?"])
        tapButton("Finish")
        expect(app.navigationBars["How did it go?"])
        trainingStep(0)
        shot("gym-finish-sheet")
        trainingEffort(10)
        tapButton("Save")
        expect(app.navigationBars["Session done"])
        expectText("Effort (0–10) 10")
        reveal(element("· Right", partly: true), "the set in the summary")
        shot("gym-summary")
        tapButton("Gym history")
        expectText("1 session")

        relaunch()
        open(.training)
        trainingOpenLibrary()
        tapButton("Gym history", partly: true)
        expectText("1 session")
    }

    func testSwapInsideASession() {
        trainingLaunch()
        startSession()
        tapButton("Swap")
        expectText("Instead of")
        let option = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Difficulty")).firstMatch
        expect(option)
        tap(option, "another exercise")
        expectGone(element("Instead of", partly: true))
        expectText("Set 1 of")
        logSet()
        // An exercise with a logged set stays.
        expectGone(button("Swap"))
    }

    func testDiscardASession() {
        trainingLaunch()
        startSession()
        logSet()
        tapButton("Discard the session")
        trainingCancelDialog("Discard this session?")
        expectText("Set 2 of")
        tapButton("Discard the session")
        expectText("Discard this session? The sets you logged are not saved.")
        trainingTapLast("Discard")
        expect(button("Start"), "the builder")
        tapButton("Start")
        expectText("Set 1 of")
    }

    func testRunningSessionSurvivesLeavingAndRelaunch() {
        trainingLaunch()
        startSession()
        logSet()
        back()
        tapButton("Start")
        expectText("Set 2 of")
        relaunch()
        open(.training)
        startSessionAgain()
        expectText("Set 2 of")
    }

    private func startSessionAgain() {
        openBuilder()
        tapButton("Start")
    }

    func testExerciseHistoryAndPastSession() {
        launchDemo("gymhistory")
        expectText("Back squat")
        reveal(element("72.5 kg × 4 · Right", partly: true), "the last sets")
        back()
        expectText("3 sessions")
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Chest · Strength")).firstMatch, "a past session")
        expect(app.navigationBars["Session done"])
        reveal(element("Next time:", partly: true), "next time")
    }

    func testEmptyHistory() {
        trainingLaunch()
        trainingOpenLibrary()
        tapButton("Gym history", partly: true)
        expectText("No gym sessions logged yet.")
    }
}
