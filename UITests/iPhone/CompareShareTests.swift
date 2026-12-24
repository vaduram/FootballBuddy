import XCTest

/// Sprints, compare and the share card of a session.
final class CompareShareTests: PhoneTestCase {
    func testSprintsListAndOnThePitch() {
        launchDemo("summary")
        tap(button("Sprints", partly: true))
        expect(app.navigationBars["Sprints"])
        expectText("runs over")
        expect(saMatching(app.descendants(matching: .any), "label BEGINSWITH %@", "Minute "), "a sprint")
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
        let before = distance.value as? String
        tap(button("Change"))
        let others = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", " · "))
        expect(others.firstMatch, "other sessions")
        others.element(boundBy: others.count - 1).tap()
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
        expect(element("Maximum heart rate"), "heart rate on the card")
        saFlip("Include heart rate")
        expectGone(element("Maximum heart rate"), "heart rate on the card")
        saFlip("Include heart rate")
        expect(element("Maximum heart rate"))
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
