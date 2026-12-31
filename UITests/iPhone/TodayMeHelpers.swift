import XCTest

/// Helpers of the first-run, Today and Me tests.
extension PhoneTestCase {
    /// The switch of a toggle row. A tap in the middle of the row would only hit the title, so the switch itself is tapped.
    func tmSwitch(_ label: String) -> XCUIElement {
        app.switches.matching(NSPredicate(format: "label BEGINSWITH[c] %@", label)).firstMatch
    }

    func tmFlip(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let toggle = reveal(tmSwitch(label), "switch \"\(label)\"", file: file, line: line)
        let before = toggle.value as? String
        let thumb = toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5))
        thumb.tap()
        // A tap while the screen is still sliding in is lost.
        let flipped = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != %@", before ?? ""), object: toggle)
        if XCTWaiter().wait(for: [flipped], timeout: 5) != .completed, toggle.exists, toggle.value as? String == before { thumb.tap() }
    }

    func tmExpectSwitch(_ label: String, on: Bool, file: StaticString = #filePath, line: UInt = #line) {
        let toggle = reveal(tmSwitch(label), "switch \"\(label)\"", file: file, line: line)
        tmWait(toggle, NSPredicate(format: "value == %@", on ? "1" : "0"), "switch \"\(label)\" \(on ? "on" : "off")", file: file, line: line)
    }

    func tmWait(_ element: XCUIElement, _ predicate: NSPredicate, _ what: String,
                file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: AppTestCase.patience), .completed, "Not so: \(what)",
                       file: file, line: line)
    }

    /// The five questions of the morning check-in, which start empty.
    func tmAnswerCheckIn(_ value: Int = 3, file: StaticString = #filePath, line: UInt = #line) {
        for question in ["Fatigue", "Sleep quality", "Muscle soreness", "Tension, nervousness", "Mood"] {
            tapButton("\(question) \(value)", file: file, line: line)
            // The first tap can come while the sheet still rises, and is lost.
            let face = button("\(question) \(value)")
            if !face.isSelected { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5)) }
            if !face.isSelected { tapButton("\(question) \(value)", file: file, line: line) }
        }
    }

    func tmExpectSelected(_ element: XCUIElement, _ selected: Bool = true, file: StaticString = #filePath, line: UInt = #line) {
        expect(element, file: file, line: line)
        tmWait(element, NSPredicate(format: "isSelected == %@", NSNumber(value: selected)), "\(element) selected: \(selected)",
               file: file, line: line)
    }

    /// A row whose title and value are read as one button, e.g. a picker or a link with a value.
    func tmRow(_ title: String, _ value: String = "") -> XCUIElement {
        let start = NSPredicate(format: "label BEGINSWITH[c] %@", title)
        guard !value.isEmpty else { return app.buttons.matching(start).firstMatch }
        let shows = NSPredicate(format: "label CONTAINS[c] %@ OR value CONTAINS[c] %@", value, value)
        return app.buttons.matching(NSCompoundPredicate(andPredicateWithSubpredicates: [start, shows])).firstMatch
    }

    /// Chooses `option` in the menu picker of the row `title` and waits until the row shows it.
    func tmPick(_ title: String, _ option: String, file: StaticString = #filePath, line: UInt = #line) {
        tap(tmRow(title), "picker \"\(title)\"", file: file, line: line)
        tap(button(option), "option \"\(option)\"", file: file, line: line)
        expect(tmRow(title, option), "\(title) shows \(option)", file: file, line: line)
    }

    /// The first or second button of a stepper with an identifier.
    func tmStep(_ identifier: String, up: Bool = true, file: StaticString = #filePath, line: UInt = #line) {
        let end = up ? "Increment" : "Decrement"
        let buttons = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND (identifier ENDSWITH %@ OR label == %@)",
                                                       identifier, end, end))
        if let button = waitForFront(buttons, within: 5) {
            button.tap()
            return
        }
        let stepper = app.steppers.matching(identifier: identifier).firstMatch
        if stepper.exists {
            reveal(stepper.buttons.element(boundBy: up ? 1 : 0), "stepper \(identifier)", file: file, line: line).tap()
            return
        }
        reveal(any: buttons, "stepper \(identifier); on the screen: \(app.steppers.allElementsBoundByIndex.map { "\($0.identifier) \($0.label)" })",
               file: file, line: line)?.tap()
    }

    /// Empties a text field that has text, then types.
    func tmReplace(_ field: XCUIElement, with text: String, file: StaticString = #filePath, line: UInt = #line) {
        reveal(field, file: file, line: line)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        let old = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count) + text)
    }

    func tmExpectValue(_ element: XCUIElement, _ value: String, file: StaticString = #filePath, line: UInt = #line) {
        expect(element, file: file, line: line)
        tmWait(element, NSPredicate(format: "value == %@", value), "\(element) is \"\(value)\"", file: file, line: line)
    }

    /// Closes a confirmation dialog by a tap outside it: newer iOS shows no Cancel button there.
    func tmDismissDialog() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
    }

    /// A settings group, from any tab.
    func tmOpenGroup(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        open(.me, file: file, line: line)
        tapButton(title, partly: true, file: file, line: line)
        expect(app.navigationBars[title], "screen \(title)", file: file, line: line)
    }
}
