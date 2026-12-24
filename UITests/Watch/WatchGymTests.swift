import XCTest

/// The gym session on the watch: weight, set, reps, rating, rest, undo, end and effort.
final class WatchGymTests: WatchTestCase {
    func testSetRatingRestAndContinue() {
        launchDemo("gymwatch")
        expectText("Set 1 of")
        tapButton("Done")
        expectText("How was the set?")
        tapButton("Right")
        expectText("Set 2 of")
        tapButton("Continue")
        tapButton("Start")
        tapButton("Done")
        tapButton("Easy")
        expectText("Set 3 of")
    }

    func testRepsAndWeightWithTheCrown() {
        launchDemo("gymwatch")
        tapButton("Done")
        let reps = byID("gym.reps")
        let before = labelText(reps)
        turnCrown()
        expectChange(reps, "label", from: before)
        // After an easy set the next weight is above the empty bar, so the crown moves it either way.
        tapButton("Easy")
        tapButton("Continue")
        let weight = element("Working weight")
        reveal(weight)
        let kilos = valueText(weight)
        turnCrown()
        expectChange(weight, "value", from: kilos)
    }

    func testUndoTheLastSet() {
        launchDemo("gymwatchrest")
        expectText("Set 2 of")
        tapButton("Undo the last set")
        expectText("Set 1 of")
        expect(button("Start"))
    }

    func testCorrectACountedSet() {
        launchDemo("gymwatchrate")
        expectText("Turn the crown to correct")
        turnCrown()
        expectText("Counted:")
        tapButton("Right")
        expect(button("Continue"))
    }

    func testEndAndSaveFromRest() {
        launchDemo("gymwatchrest")
        tapButton("End")
        expectText("End the workout?")
        tapButton("Cancel")
        expect(button("Continue"), "the rest goes on")
        tapButton("End")
        tapButton("End and save")
        expect(effortQuestion)
        tapButton("Save")
        expect(element("Workout saved"))
        expectText("1 ×")
        tapButton("Done")
        expectStartScreen()
    }

    func testStartFromTheTileAndDiscard() {
        launchDemo("gymwatchstart")
        tap(button("Gym sessions", partly: true))
        expectText("Set 1 of")
        tapButton("End")
        expect(button("Discard"))
        XCTAssertFalse(button("End and save").exists, "Nothing to save before the first set")
        tapButton("Discard")
        expectStartScreen()
    }

    func testEffortSkip() {
        launchDemo("gymwatcheffort")
        tapButton("Skip")
        expect(element("Workout saved"))
        tapButton("Done")
        expectStartScreen()
    }
}
