import XCTest

/// Helpers of the Training tab tests.
extension PhoneTestCase {
    /// A new player's app on the Training tab.
    func trainingLaunch() {
        launchEmpty()
        open(.training)
    }

    /// The plus or minus button of the `index`-th stepper on the screen.
    func trainingStep(_ index: Int = 0, up: Bool = true, times: Int = 1, file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "label ENDSWITH[c] %@", up ? "Increment" : "Decrement")
        let stepper = app.buttons.matching(predicate).element(boundBy: index)
        reveal(stepper, "stepper \(index)", file: file, line: line)
        for _ in 0..<times { stepper.tap() }
    }

    /// Picks `effort` (0 to 10) on the scale of a "How did it go?" sheet by a tap on its bar.
    func trainingEffort(_ effort: Int, file: StaticString = #filePath, line: UInt = #line) {
        let scale = app.descendants(matching: .any).matching(identifier: "effort.scale").firstMatch
        reveal(scale, "effort scale", file: file, line: line)
        scale.coordinate(withNormalizedOffset: CGVector(dx: (Double(effort) + 0.5) / 11, dy: 0.6)).tap()
        let picked = NSPredicate(format: "value == %@ OR value BEGINSWITH %@", "\(effort)", "\(effort) ")
        let shown = XCTNSPredicateExpectation(predicate: picked, object: scale)
        XCTAssertEqual(XCTWaiter().wait(for: [shown], timeout: AppTestCase.patience), .completed, "Effort is not \(effort)",
                       file: file, line: line)
    }

    /// Flips a switch by its knob: a tap in the middle of a form row does not flip it.
    func trainingFlip(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let item = app.switches.matching(NSPredicate(format: "label BEGINSWITH[c] %@", label)).firstMatch
        reveal(item, "switch \(label)", file: file, line: line)
        let before = item.value as? String
        item.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != %@", before ?? ""), object: item)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: AppTestCase.patience), .completed, "Switch \(label) did not flip",
                       file: file, line: line)
    }

    /// An item of an open menu. The menu's own anchor can carry the same label but is only 44 points wide.
    func trainingMenuItem(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let items = app.buttons.matching(NSPredicate(format: "label ==[c] %@", label))
        expect(items.firstMatch, "menu item \(label)", file: file, line: line)
        guard let item = items.allElementsBoundByIndex.last(where: { $0.frame.width > 100 && $0.isHittable }) else {
            XCTFail("No menu item \(label)", file: file, line: line)
            return
        }
        item.tap()
    }

    /// Cancels a confirmation dialog, which may show without a Cancel button (a popover).
    func trainingCancelDialog(_ question: String, file: StaticString = #filePath, line: UInt = #line) {
        expectText(question, file: file, line: line)
        let cancel = app.buttons["Cancel"]
        if cancel.exists, cancel.isHittable {
            cancel.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        }
        expectGone(element(question, partly: true), "dialog \(question)", file: file, line: line)
    }

    /// The last button with exactly this label: a dialog's button comes after the one that opened it.
    func trainingTapLast(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let items = app.buttons.matching(NSPredicate(format: "label ==[c] %@", label))
        guard let item = waitForFront(items, last: true, within: 5) ?? reveal(any: items, "button \(label)", file: file, line: line) else {
            return
        }
        item.tap()
    }

    func trainingExpectValue(_ element: XCUIElement, _ predicate: NSPredicate, _ what: String,
                             file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: AppTestCase.patience), .completed, what, file: file, line: line)
    }

    func trainingExpectSelected(_ element: XCUIElement, _ selected: Bool = true, file: StaticString = #filePath, line: UInt = #line) {
        trainingExpectValue(element, NSPredicate(format: "selected == %@", NSNumber(value: selected)),
                            "Selected should be \(selected): \(element)", file: file, line: line)
    }

    /// The `Done` button of a workout page, then its sheet, saved.
    func trainingMarkDone(file: StaticString = #filePath, line: UInt = #line) {
        tapButton("Done", file: file, line: line)
        expect(app.navigationBars["How did it go?"], "log sheet", file: file, line: line)
        tapButton("Save", file: file, line: line)
        expectGone(app.navigationBars["How did it go?"], "log sheet", file: file, line: line)
    }

    /// Training → Team training. The week card above names today's team training too.
    func trainingOpenSchedule() {
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Team training")).firstMatch, "the Team training row")
    }

    /// Training → All trainings.
    func trainingOpenLibrary() {
        tapButton("All trainings", partly: true)
        expect(app.navigationBars["Add a training"])
    }

    /// Training → Start training → one of the tiles.
    func trainingStart(_ tile: String) {
        tapButton("Start training", partly: true)
        expect(app.navigationBars["Start training"])
        tapButton(tile)
    }
}
