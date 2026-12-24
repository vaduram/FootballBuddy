import XCTest

/// Launches the app in its demo mode and finds things by the English text on the screen (docs/UI_TESTS.md).
@MainActor
class AppTestCase: XCTestCase {
    private(set) lazy var app = XCUIApplication()
    /// CI simulators are slow; a passing test never waits this long.
    nonisolated static let patience: TimeInterval = 20

    override func setUp() async throws {
        try await super.setUp()
        continueAfterFailure = false
    }

    /// The end of a failed test on a picture; `ui-tests.sh` puts it beside the message in the report.
    override func tearDown() async throws {
        if (testRun?.failureCount ?? 0) > 0 { shot("failure") }
        app.terminate()
        try await super.tearDown()
    }

    /// The app filled with demo data, on one of the screens of `UITests/DemoScreens-*.txt`. Nothing is kept after the test.
    func launchDemo(_ screen: String? = nil, language: String = "en", region: String = "en_GB", extra: [String] = []) {
        start(["-demo"] + (screen.map { ["-screen", $0] } ?? []) + extra, language: language, region: region)
    }

    func start(_ arguments: [String], language: String = "en", region: String = "en_GB") {
        app.launchArguments = arguments + ["-AppleLanguages", "(\(language))", "-AppleLocale", region]
        app.launch()
    }

    // MARK: Finding

    /// Any element whose label is `text`, or contains it with `partly`.
    func element(_ text: String, partly: Bool = false) -> XCUIElement {
        first(app.descendants(matching: .any), text, partly: partly)
    }

    func button(_ text: String, partly: Bool = false) -> XCUIElement {
        first(app.buttons, text, partly: partly)
    }

    private func first(_ query: XCUIElementQuery, _ text: String, partly: Bool) -> XCUIElement {
        matching(query, text, partly: partly).firstMatch
    }

    private func matching(_ query: XCUIElementQuery, _ text: String, partly: Bool) -> XCUIElementQuery {
        query.matching(NSPredicate(format: partly ? "label CONTAINS[c] %@" : "label ==[c] %@", text))
    }

    /// Whether a tap would reach it. The tab bar lets a row behind it look tappable.
    func isInFront(_ element: XCUIElement) -> Bool {
        guard element.exists, element.isHittable else { return false }
        #if os(iOS)
        let bar = app.tabBars.firstMatch
        if bar.exists, bar.frame.minY > app.frame.midY, element.frame.midY > bar.frame.minY,
           bar.buttons.firstMatch.isHittable { return false }
        // Nor does the keyboard with its row of suggestions hide what is behind it.
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, element.frame.midY > keyboard.frame.minY - 45 { return false }
        // The strip of the home indicator takes taps for itself.
        if element.frame.midY > app.frame.maxY - 30 { return false }
        if element.frame.midY < 200, isUnderNavigationBar(element) { return false }
        #endif
        return true
    }

    #if os(iOS)
    /// The page scrolls on under the bar, and what is there still counts as hittable. A bar behind a sheet covers nothing.
    private func isUnderNavigationBar(_ element: XCUIElement) -> Bool {
        let frame = element.frame, label = element.label
        return app.navigationBars.allElementsBoundByIndex.contains { bar in
            guard bar.frame.contains(CGPoint(x: frame.midX, y: frame.midY)), bar.buttons.firstMatch.exists,
                  bar.buttons.firstMatch.isHittable else { return false }
            return !bar.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label))
                .allElementsBoundByIndex.contains { $0.frame == frame }
        }
    }
    #endif

    /// The first (or last) match a tap would reach: a screen under a sheet keeps its elements in the tree.
    func front(_ query: XCUIElementQuery, last: Bool = false) -> XCUIElement? {
        let all = query.allElementsBoundByIndex
        return last ? all.last(where: isInFront) : all.first(where: isInFront)
    }

    /// As `front`, for something that is still on its way.
    func waitForFront(_ query: XCUIElementQuery, last: Bool = false, within seconds: TimeInterval = AppTestCase.patience) -> XCUIElement? {
        let end = Date(timeIntervalSinceNow: seconds)
        repeat {
            if let found = front(query, last: last) { return found }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        } while Date() < end
        return nil
    }

    // MARK: Expecting

    @discardableResult
    func expect(_ element: XCUIElement, _ what: String? = nil, within seconds: TimeInterval = AppTestCase.patience,
                file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        XCTAssertTrue(element.waitForExistence(timeout: seconds), "Not on the screen: \(what ?? "\(element)")", file: file, line: line)
        return element
    }

    func expectText(_ text: String, within seconds: TimeInterval = AppTestCase.patience, file: StaticString = #filePath, line: UInt = #line) {
        expect(element(text, partly: true), "\"\(text)\"", within: seconds, file: file, line: line)
    }

    func expectGone(_ element: XCUIElement, _ what: String? = nil, within seconds: TimeInterval = AppTestCase.patience,
                    file: StaticString = #filePath, line: UInt = #line) {
        let end = Date(timeIntervalSinceNow: seconds)
        while element.exists {
            // On a slow Mac one look can take longer than the wait: it ends only after a look that began past the end.
            if Date() > end {
                if element.exists { XCTFail("Still on the screen: \(what ?? "\(element)")", file: file, line: line) }
                return
            }
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        }
    }

    // MARK: Acting

    /// Scrolls down until the element can be tapped, then taps it.
    func tap(_ element: XCUIElement, _ what: String? = nil, file: StaticString = #filePath, line: UInt = #line) {
        reveal(element, what, file: file, line: line)
        element.tap()
    }

    func tapButton(_ text: String, partly: Bool = false, file: StaticString = #filePath, line: UInt = #line) {
        reveal(any: matching(app.buttons, text, partly: partly), "button \"\(text)\"", file: file, line: line)?.tap()
    }

    /// Scrolls until the text is in view, whichever of the elements that contain it.
    func revealText(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        reveal(any: matching(app.descendants(matching: .any), text, partly: true), "\"\(text)\"", file: file, line: line)
    }

    @discardableResult
    func reveal(_ element: XCUIElement, _ what: String? = nil, swipes: Int = 12, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        if element.waitForExistence(timeout: 5), isInFront(element) { return element }
        if scroll(swipes, until: { isInFront(element) }) { return element }
        XCTFail("Not on the screen, or covered: \(what ?? "\(element)")", file: file, line: line)
        return element
    }

    /// The first match in front, after scrolling to it when needed.
    @discardableResult
    func reveal(any query: XCUIElementQuery, _ what: String, swipes: Int = 12, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement? {
        var found = waitForFront(query, within: 5)
        if found == nil {
            _ = scroll(swipes) {
                found = front(query)
                return found != nil
            }
        }
        if found == nil { XCTFail("Not on the screen, or covered: \(what)", file: file, line: line) }
        return found
    }

    /// Down the page, then back up: a test may start in the middle.
    private func scroll(_ swipes: Int, until done: () -> Bool) -> Bool {
        for step in 0..<(2 * swipes) {
            swipe(up: step < swipes)
            // A tap while the page still glides only stops it.
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.4))
            if done() { return true }
        }
        return false
    }

    /// Above the keyboard while it is up: a swipe that starts on its keys scrolls nothing.
    private func swipe(up: Bool) {
        #if os(iOS)
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, keyboard.frame.minY < app.frame.maxY {
            let low = (keyboard.frame.minY - 70) / app.frame.height, high = 0.25
            func point(_ y: CGFloat) -> XCUICoordinate { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y)) }
            point(up ? low : high).press(forDuration: 0.05, thenDragTo: point(up ? high : low))
            return
        }
        #elseif os(watchOS)
        // A swipe glides over a whole screen of the watch and past what the test looks for; a drag that rests at its end does not.
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.75 : 0.35))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.35 : 0.75))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
        #endif
        #if !os(watchOS)
        if up { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
        #endif
    }

    /// A picture kept in the report, also when the test passes.
    func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Opens every demo screen of a list and checks that the app lives and shows text.
    func openEveryScreen(of list: String, part: Int, parts: Int) throws {
        continueAfterFailure = true
        let url = try XCTUnwrap(Bundle(for: AppTestCase.self).url(forResource: list, withExtension: "txt"))
        let screens = try String(contentsOf: url, encoding: .utf8).split(whereSeparator: \.isWhitespace).map(String.init)
        for (index, screen) in screens.enumerated() where index % parts == part {
            XCTContext.runActivity(named: "screen \(screen)") { _ in
                launchDemo(screen)
                XCTAssertTrue(app.staticTexts.firstMatch.waitForExistence(timeout: 30), "Screen \(screen) shows no text")
                XCTAssertEqual(app.state, .runningForeground, "Screen \(screen): the app is not running")
                shot("screen-\(screen)")
            }
        }
    }
}
