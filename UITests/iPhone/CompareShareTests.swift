import XCTest

/// Sprints, compare and the share card of a session.
final class CompareShareTests: PhoneTestCase {
    func testAMatchStartsWithItsResultAndPitch() {
        launchDemo("summary")
        let pitch = element("Heatmap of time spent on the pitch")
        XCTAssertTrue(isInFront(expect(pitch)), "the pitch is on the first screen")
        expect(saMatching(app.descendants(matching: .any), "label CONTAINS %@", "scored, "), "the result")
        shot("match-first")
        tap(pitch)
        expect(app.navigationBars["Pitch"])
    }

    func testSprintTilesShowTheUsualRange() {
        launchDemo("sprints")
        expect(app.navigationBars["Sprints"])
        expectText("Your usual range")
        shot("sprint-tiles")
    }

    func testSprintsListAndOnThePitch() {
        launchDemo("summary")
        tap(button("Sprints", partly: true))
        expect(app.navigationBars["Sprints"])
        expectText("runs over")
        let sprint = saMatching(app.descendants(matching: .any), "label BEGINSWITH %@", "Minute ")
        expectText("Tap a sprint for its length")
        tap(sprint, "a sprint")
        expect(app.staticTexts["sprints.selected"], "the sprint's numbers")
        shot("sprint-axis")
        tap(app.navigationBars.buttons["On pitch"])
        expect(app.navigationBars["Pitch"])
    }

    func testCompareWithAnotherSession() {
        launchDemo("summary")
        tapButton("Compare")
        expect(app.navigationBars["Compare"])
        let distance = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Distance", "This session")).firstMatch
        expect(distance, "the distance row")
        shot("compare-difference")
        let before = distance.value as? String
        tapButton("Change", partly: true)
        let others = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", " · "))
        guard let other = waitForFront(others, last: true) else { return XCTFail("No other sessions to choose") }
        other.tap()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != %@", before ?? ""), object: distance)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 10), .completed, "The comparison did not change")
    }

    func testCompareWithOneSessionSaysWhatIsMissing() {
        launchEmpty()
        saAddSession("Training")
        tap(saRows("Training").firstMatch)
        tapButton("Compare")
        expectText("Record one more session to compare.")
    }

    private func openShareCard() {
        tap(app.navigationBars.buttons["Export"])
        tap(app.buttons["Share card"])
        expect(app.navigationBars["Share card"])
    }

    func testShareCardOptions() {
        launchDemo("summary")
        openShareCard()
        tap(app.segmentedControls.buttons["Square"])
        XCTAssertTrue(app.segmentedControls.buttons["Square"].isSelected)
        expectGone(element("Maximum heart rate"), "heart rate on the card before it is chosen")
        saFlip("Include heart rate")
        expect(element("Maximum heart rate"), "heart rate on the card")
        saFlip("Include heart rate")
        expectGone(element("Maximum heart rate"), "heart rate on the card")
        tap(app.navigationBars.buttons["Close"])
        expectGone(app.navigationBars["Share card"])
    }

    func testSystemShareSheetOpensAndCloses() {
        launchDemo("summary")
        openShareCard()
        tapButton("Share")
        let sheet = app.otherElements["ActivityListView"]
        expect(sheet, "the system share sheet")
        let header = app.buttons["header.closeButton"]
        if header.waitForExistence(timeout: 2) {
            header.tap()
        } else {
            let close = app.buttons.matching(NSPredicate(format: "label == %@", "Close"))
            close.element(boundBy: close.count - 1).tap()
        }
        expectGone(sheet, "the system share sheet")
        expect(app.navigationBars["Share card"])
    }
}
