import XCTest

/// Helpers of the Sessions, session screen and Form tab tests. All names start with `sa`.
extension PhoneTestCase {
    /// A session in the Sessions list: the row is one element, its label the name and its value the spoken line.
    func saRows(_ label: String) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label == %@ AND value CONTAINS %@", label, "sprints"))
    }

    var saMatchRows: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@ AND value CONTAINS %@", ", Match", "sprints"))
    }

    func saMatching(_ query: XCUIElementQuery, _ format: String, _ arguments: String...) -> XCUIElement {
        query.matching(NSPredicate(format: format, argumentArray: arguments)).firstMatch
    }

    /// The + of the Sessions tab, then one of its items.
    func saAddMenu(_ item: String, file: StaticString = #filePath, line: UInt = #line) {
        tap(app.navigationBars.buttons["Add"], "the + button", file: file, line: line)
        tap(app.buttons[item], "menu item \(item)", file: file, line: line)
    }

    /// "Session without the watch" with its defaults (90 minutes ending now, effort 5), saved.
    func saAddSession(_ kind: String, file: StaticString = #filePath, line: UInt = #line) {
        open(.sessions, file: file, line: line)
        saAddMenu("Session without the watch", file: file, line: line)
        tap(app.segmentedControls.buttons[kind], "kind \(kind)", file: file, line: line)
        tap(app.navigationBars.buttons["Save"], "Save", file: file, line: line)
        expectGone(app.navigationBars["Session without the watch"], file: file, line: line)
    }

    /// A text field by its placeholder or label, one line or several.
    func saField(_ name: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(
            format: "(elementType == %ld OR elementType == %ld) AND (placeholderValue == %@ OR label == %@)",
            Int(XCUIElement.ElementType.textField.rawValue), Int(XCUIElement.ElementType.textView.rawValue), name, name
        )).firstMatch
    }

    /// A text field or view that holds `text`; once filled it no longer has its placeholder.
    func saFilled(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(
            format: "(elementType == %ld OR elementType == %ld) AND value == %@",
            Int(XCUIElement.ElementType.textField.rawValue), Int(XCUIElement.ElementType.textView.rawValue), text
        )).firstMatch
    }

    /// A chip above the Sessions list; the row of chips scrolls sideways.
    func saFilter(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let chip = app.buttons["sessions.filter.\(name)"]
        expect(chip, "filter \(name)", file: file, line: line)
        for left in [true, true, false, false, false] where !chip.isHittable {
            let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "sessions.filter."))
            guard let shown = waitForFront(row, last: left, within: 5) else { break }
            if left { shown.swipeLeft() } else { shown.swipeRight() }
        }
        tap(chip, "filter \(name)", file: file, line: line)
    }

    /// Deletes what the field holds and types `text`; the cursor is put behind the last letter first.
    func saReplace(_ field: XCUIElement, with text: String, file: StaticString = #filePath, line: UInt = #line) {
        reveal(field, file: file, line: line)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        let old = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count) + text)
    }

    /// The + of the `index`-th stepper on the screen, from the top.
    func saPlus(_ index: Int, times: Int = 1, file: StaticString = #filePath, line: UInt = #line) {
        saStepper("Increment", index, times: times, file: file, line: line)
    }

    func saMinus(_ index: Int, times: Int = 1, file: StaticString = #filePath, line: UInt = #line) {
        saStepper("Decrement", index, times: times, file: file, line: line)
    }

    private func saStepper(_ end: String, _ index: Int, times: Int, file: StaticString, line: UInt) {
        let button = app.buttons.matching(NSPredicate(format: "identifier ENDSWITH %@ OR label ENDSWITH %@", end, end))
            .element(boundBy: index)
        reveal(button, "\(end) of stepper \(index)", file: file, line: line)
        for _ in 0..<times { button.tap() }
    }

    /// The switch itself: a tap in the middle of a SwiftUI `Toggle` row does not flip it.
    func saFlip(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let row = app.switches[name]
        reveal(row, "switch \(name)", file: file, line: line)
        let before = row.value as? String
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        let flipped = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != %@", before ?? ""), object: row)
        XCTAssertEqual(XCTWaiter().wait(for: [flipped], timeout: 5), .completed, "\(name) did not change", file: file, line: line)
    }

    /// Leaves a confirmation dialog without its action: by "Cancel", or by a tap beside it where iOS shows a popover without one.
    func saDismissDialog(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        expect(element(title), "dialog \(title)", file: file, line: line)
        let cancel = app.buttons["Cancel"]
        if cancel.exists {
            cancel.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
        }
        expectGone(element(title), "dialog \(title)", file: file, line: line)
    }
}
