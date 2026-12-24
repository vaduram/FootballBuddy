import XCTest

/// Jump and sprint tests as far as a simulator goes: it has no camera.
final class VideoTestTests: PhoneTestCase {
    private func rows(_ identifier: String) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: identifier)
    }

    private func deleteOne(_ identifier: String) {
        let list = rows(identifier)
        reveal(list.firstMatch, "a result")
        let count = list.count
        XCTAssertGreaterThan(count, 0)
        let label = list.firstMatch.label
        list.firstMatch.press(forDuration: 1.2)
        tapButton("Delete test")
        expectGone(list.matching(NSPredicate(format: "label == %@", label)).firstMatch, "the deleted result")
    }

    func testJumpResultsAreListedAndDeleted() {
        launchDemo("jumptest")
        expect(app.navigationBars["Jump test"])
        deleteOne("video.jumpRow")
        expect(rows("video.jumpRow").firstMatch, "the other results")
    }

    func testSprintResultsAreListedAndDeleted() {
        launchDemo("sprinttest")
        expect(app.navigationBars["30 m sprint"])
        deleteOne("video.sprintRow")
        expect(rows("video.sprintRow").firstMatch, "the other results")
    }

    func testJumpWithoutACamera() {
        trainingLaunch()
        tapButton("Jump test", partly: true)
        expectText("No jump tests yet.")
        tapButton("Start jump test")
        expect(app.navigationBars["Jump 1 of 3"])
        expectText("The camera is not available here.")
        let record = button("Record")
        expect(record)
        XCTAssertFalse(record.isEnabled, "Record needs a camera")
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(app.navigationBars["Jump 1 of 3"])
        expectText("No jump tests yet.")
    }

    func testSprintSetupAndWithoutACamera() {
        trainingLaunch()
        tapButton("30 m sprint", partly: true)
        expectText("No sprint tests yet.")
        tapButton("Start sprint test")
        expect(button("Whole 30 m"))
        tapButton("Finish zone")
        reveal(element("Without the watch the finish zone gives only top speed.", partly: true), "watch note")
        trainingFlip("I'm wearing the watch")
        expectGone(element("Without the watch the finish zone", partly: true))
        tapButton("10 m")
        trainingExpectSelected(button("10 m"))
        // The steppers of the body mass and the height.
        trainingStep(0)
        expectText("76 kg")
        trainingStep(1)
        expectText("1.79 m")
        tapButton("Next")
        expectText("The camera is not available here.")
        app.navigationBars.buttons["Cancel"].tap()
        expectText("No sprint tests yet.")
    }

    func testChoosingAVideoOpensThePickerAndCancels() {
        trainingLaunch()
        tapButton("30 m sprint", partly: true)
        tapButton("Start sprint test")
        tapButton("Choose a video")
        // The picker covers the form and brings its own Cancel.
        let next = button("Next")
        trainingExpectValue(next, NSPredicate(format: "hittable == false"), "The photo picker should cover the form")
        // The picker is another process and its Cancel is not always found by name: it is at the top left of the sheet.
        // A tap while the sheet still slides in is lost.
        for _ in 0..<6 where !next.isHittable {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.095, dy: 0.126)).tap()
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 3))
        }
        trainingExpectValue(next, NSPredicate(format: "hittable == true"), "Cancelling returns to the form")
    }

    func testSprintMarkers() {
        launchDemo("sprintmarkers")
        expectText("Place the markers")
        let handles = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "sprint.handle."))
        let last = app.descendants(matching: .any)["sprint.handle.last"]
        expect(last, "the last marker")
        XCTAssertEqual(handles.count, 2)

        let before = last.value as? String ?? ""
        let start = last.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: -60, dy: 0)))
        trainingExpectValue(last, NSPredicate(format: "value != %@", before), "Dragging moves the marker")

        trainingFlip("Middle marker at 15 m")
        expect(app.descendants(matching: .any)["sprint.handle.middle"])
        XCTAssertEqual(handles.count, 3)
        trainingFlip("Middle marker at 15 m")
        expectGone(app.descendants(matching: .any)["sprint.handle.middle"])

        tapButton("Next")
        expectGone(element("Place the markers", partly: true))
    }
}
