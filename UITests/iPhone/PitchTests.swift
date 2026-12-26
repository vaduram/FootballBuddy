import XCTest

/// The pitch of a session: heatmap and sprints, zones, the direction of play and the outline on the map.
final class PitchTests: PhoneTestCase {
    private var sizeBadge: XCUIElement {
        saMatching(app.descendants(matching: .any), "label MATCHES %@", ".*[0-9]+ × [0-9]+ m.*")
    }

    func testViewsZonesAndDirection() {
        launchDemo("pitch")
        expect(app.navigationBars["Pitch"])
        expect(element("Heatmap of time spent on the pitch"))
        tap(app.segmentedControls.buttons["Sprints"])
        expect(element("The longest sprints drawn on the pitch"))
        expectText("longest of")
        tap(app.segmentedControls.buttons["Heatmap"])
        expect(element("Heatmap of time spent on the pitch"))

        let cell = saMatching(app.descendants(matching: .any), "label MATCHES %@", ".+, .+: [0-9]+ %")
        reveal(cell, "a zone")
        let byTime = cell.label
        tap(app.segmentedControls.buttons["Distance"])
        XCTAssertTrue(app.segmentedControls.buttons["Distance"].isSelected)
        tap(app.segmentedControls.buttons["2nd half"])
        XCTAssertTrue(app.segmentedControls.buttons["2nd half"].isSelected)
        XCTAssertNotEqual(expect(cell).label, byTime, "the zone did not change")

        tapButton("Swap attacking direction")
        revealText("Swapped for this session. Tap again to go back.")
        tapButton("Swap attacking direction")
        expectGone(element("Swapped for this session. Tap again to go back."))
    }

    func testTheReplayPlaysAndJumpsBetweenMoments() {
        launchDemo("pitch")
        tap(app.segmentedControls.buttons["Replay"])
        let pitch = element("Your movement on the pitch")
        expect(pitch)
        tapButton("Next moment")
        expectText("Sprint ")
        shot("replay-moment")
        let before = pitch.value as? String
        tapButton("Play")
        expect(button("Pause"))
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 3))
        tapButton("Pause")
        XCTAssertNotEqual(pitch.value as? String, before, "the time did not move")
        shot("replay-played")
    }

    func testEditorOpensAndCancels() {
        launchDemo("pitch")
        tap(button("Adjust pitch for this match", partly: true))
        expect(app.navigationBars["Pitch for this match"])
        tap(app.navigationBars.buttons["Cancel"])
        expectGone(app.navigationBars["Pitch for this match"])
        expect(app.navigationBars["Pitch"])
    }

    func testDraggedCornerAndNameAreSaved() {
        launchDemo("pitchedit")
        expect(app.navigationBars["Pitch for this match"])
        let corner = element("Corner A")
        expect(corner)
        let before = expect(sizeBadge, "the size").label
        let start = corner.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.3, thenDragTo: start.withOffset(CGVector(dx: -40, dy: -40)))
        XCTAssertNotEqual(expect(sizeBadge).label, before, "the size did not change")
        tapButton("Square up")
        saReplace(saField("Pitch name"), with: "Riverside")
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Pitch for this match"])
        expect(button("Riverside", partly: true), "the saved pitch on the session")
        expectText("Pitch outline placed by hand on the map")
    }

    func testFindAutomaticallySaysWhatItFound() {
        launchDemo("pitchedit")
        tapButton("Find automatically")
        expect(saMatching(app.descendants(matching: .any), "label CONTAINS %@ OR label CONTAINS %@",
                          "OpenStreetMap was not searched", "so this is the outline estimated"), "what was found")
    }

    func testOutlineForThisSessionOnly() {
        launchDemo("pitchedit")
        expect(saField("Pitch name"))
        saFlip("Don't remember this pitch")
        expectText("Only this session uses this outline.")
        expectGone(saField("Pitch name"))
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Pitch for this match"])
        // The corners were not moved.
        expectText("Pitch outline from four corners marked on the watch")
    }
}
