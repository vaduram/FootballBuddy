import XCTest

extension WatchTestCase {
    /// Turns the Digital Crown. The tests only assert that a value changed, so the direction does not matter.
    func turnCrown(_ revolutions: CGFloat = 1) {
        XCUIDevice.shared.rotateDigitalCrown(delta: revolutions)
    }

    /// The first element with this identifier.
    func byID(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// The element with this label and this value.
    func valued(_ label: String, _ value: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND value == %@", label, value)).firstMatch
    }

    func valueText(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) -> String {
        expect(element, file: file, line: line)
        return element.value as? String ?? ""
    }

    func labelText(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) -> String {
        expect(element, file: file, line: line)
        return element.label
    }

    /// Waits until `key` ("value" or "label") of the element is no longer `old`.
    func expectChange(_ element: XCUIElement, _ key: String, from old: String, file: StaticString = #filePath, line: UInt = #line) {
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "%K != %@", key, old), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: AppTestCase.patience), .completed,
                       "The \(key) stayed \"\(old)\"", file: file, line: line)
    }

    /// Waits until the element is on the visible part of the screen (the pages of a session all stay in the tree).
    func expectOnScreen(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [visible], timeout: AppTestCase.patience), .completed,
                       "Not visible: \(element)", file: file, line: line)
    }

    /// A watch stepper has minus on the left edge and plus on the right one.
    func step(_ identifier: String, up: Bool, file: StaticString = #filePath, line: UInt = #line) {
        let stepper = byID(identifier)
        reveal(stepper, identifier, file: file, line: line)
        stepper.coordinate(withNormalizedOffset: CGVector(dx: up ? 0.92 : 0.08, dy: 0.5)).tap()
    }

    /// The start screen, told by an entry only it has.
    func expectStartScreen(file: StaticString = #filePath, line: UInt = #line) {
        expect(button("Fitness test"), "the start screen", file: file, line: line)
    }

    /// Of several buttons with one label, the one on top: the control page under a sheet has the same ones.
    func tapShownButton(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let query = app.buttons.matching(NSPredicate(format: "label ==[c] %@", label))
        expect(query.firstMatch, "button \"\(label)\"", file: file, line: line)
        guard let shown = query.allElementsBoundByIndex.first(where: { $0.isHittable }) else {
            return XCTFail("Covered: button \"\(label)\"", file: file, line: line)
        }
        shown.tap()
    }

    /// Leaves a confirmation dialog by the cross in its corner, which has no text of its own.
    func closeDialog() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.155, dy: 0.143)).tap()
    }

    var effortQuestion: XCUIElement { element("How hard was it?") }
}
