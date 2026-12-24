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
        query.matching(NSPredicate(format: partly ? "label CONTAINS[c] %@" : "label ==[c] %@", text)).firstMatch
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
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: seconds), .completed, "Still on the screen: \(what ?? "\(element)")",
                       file: file, line: line)
    }

    // MARK: Acting

    /// Scrolls down until the element can be tapped, then taps it.
    func tap(_ element: XCUIElement, _ what: String? = nil, file: StaticString = #filePath, line: UInt = #line) {
        reveal(element, what, file: file, line: line)
        element.tap()
    }

    func tapButton(_ text: String, partly: Bool = false, file: StaticString = #filePath, line: UInt = #line) {
        tap(button(text, partly: partly), "button \"\(text)\"", file: file, line: line)
    }

    @discardableResult
    func reveal(_ element: XCUIElement, _ what: String? = nil, swipes: Int = 12, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        if element.waitForExistence(timeout: 5), element.isHittable { return element }
        for _ in 0..<swipes {
            app.swipeUp(velocity: .slow)
            if element.exists, element.isHittable { return element }
        }
        XCTFail("Not on the screen, or covered: \(what ?? "\(element)")", file: file, line: line)
        return element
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
