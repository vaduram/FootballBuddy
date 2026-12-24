import XCTest

/// "Edit recording" and the stretches card of a match. The demo sessions are the only ones with a recording, and the demo keeps
/// nothing after a restart.
final class RecordingEditTests: PhoneTestCase {
    private var offRows: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Off the pitch ·"))
    }

    private var pitchLine: XCUIElement {
        saMatching(app.descendants(matching: .any), "label BEGINSWITH %@", "On the pitch ")
    }

    private func expectCount(_ query: XCUIElementQuery, _ format: String, _ count: Int,
                             file: StaticString = #filePath, line: UInt = #line) {
        let done = XCTNSPredicateExpectation(predicate: NSPredicate(format: format, count), object: query)
        XCTAssertEqual(XCTWaiter().wait(for: [done], timeout: 10), .completed, "\(query.count) rows, \(format) \(count)",
                       file: file, line: line)
    }

    func testTrimHintCutsTheEnd() {
        launchDemo("editrecording")
        expect(app.navigationBars["Edit recording"])
        tap(app.navigationBars.buttons["Save"])
        expectText("Nothing has changed yet.")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        tap(app.buttons["Trim"], "the trim hint")
        expectGone(app.buttons["Trim"], "the applied hint")
        expect(reveal(element("On the pitch:", partly: true)), "before and after")
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Edit recording"])
        tap(button("Edit recording"))
        expect(reveal(element("No changes yet.")), "the saved cut")
        expectGone(app.buttons["Trim"], "the hint that was applied and saved")
    }

    func testTimeOffThePitchIsAddedRemovedAndRestored() {
        launchDemo("matchstretches")
        expect(pitchLine, "the stretches card")
        let before = pitchLine.label
        tap(button("Edit recording"))
        expect(app.navigationBars["Edit recording"])
        expect(element("Half 1"))
        expect(reveal(element("Half 2")), "the second half")
        let start = offRows.count
        XCTAssertGreaterThan(start, 0)

        tapButton("Add time off the pitch")
        expect(app.navigationBars["Time off the pitch"])
        tap(app.navigationBars.buttons["Add"])
        expectCount(offRows, "count > %ld", start)
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Edit recording"])
        XCTAssertNotEqual(expect(pitchLine).label, before, "the line did not change")

        tap(button("Edit recording"))
        let added = offRows.count
        let row = offRows.firstMatch
        reveal(row)
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()  // "Remove" at its end
        expectCount(offRows, "count < %ld", added)

        tapButton("Back to the recording from the watch")
        expectCount(offRows, "count == %ld", 0)
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Edit recording"])
        expectGone(element("Edited"), "the mark after going back to the watch")
    }

    func testRestoreOnTheSummaryAsksFirst() {
        launchDemo("matchstretches")
        let restore = app.buttons["session.restoreRecording"]
        tap(restore)
        saDismissDialog("Go back to the recording from the watch?")
        expect(element("Edited"))
        tap(restore)
        tap(app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@",
                                             "Back to the recording from the watch", "session.restoreRecording")).firstMatch)
        expectGone(restore)
        expectGone(element("Edited"))
    }

    func testStartOfAStretchIsSetByHand() {
        launchDemo("matchstretches")
        tap(button("Edit recording"))
        tap(app.datePickers.firstMatch, "the first start time")
        let minutes = app.pickerWheels.element(boundBy: 1)
        expect(minutes, "the minute wheel")
        minutes.adjust(toPickerWheelValue: "12")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        expect(reveal(element("On the pitch:", partly: true)), "before and after")
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Edit recording"])
    }
}
