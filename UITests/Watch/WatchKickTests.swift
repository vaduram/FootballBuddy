import XCTest

/// "Record kicks": the choice, the recording, the player's count, save and discard. The demo records nothing.
final class WatchKickTests: WatchTestCase {
    func testRecordStopSaveAndAgain() {
        launchDemo("kickwatch")
        tap(button("Shots", partly: true))
        tapButton("Stop")
        expectText("How many kicks?")
        tapButton("Save")
        expectText("Saved. It goes to your iPhone by itself.")
        tapButton("OK")
        expect(button("Short passes", partly: true))
        tapButton("Record kicks")
        expectStartScreen()
    }

    func testNoKicksHasNoCount() {
        launchDemo("kickwatch")
        tap(button("No kicks", partly: true))
        tapButton("Stop")
        expect(button("Save"))
        XCTAssertFalse(element("How many kicks?").exists)
        tapButton("Save")
        expectText("Saved. It goes to your iPhone")
    }

    func testCountWithTheCrownAndDiscard() {
        launchDemo("kickwatchcount")
        let count = byID("kick.count")
        let before = labelText(count)
        turnCrown()
        expectChange(count, "label", from: before)
        tapButton("Discard")
        expect(button("Long passes", partly: true))
    }

    func testStopALiveRecording() {
        launchDemo("kickwatchlive")
        expectText("Long passes")
        tapButton("Stop")
        expectText("How many kicks?")
    }
}
