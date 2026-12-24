import XCTest

/// The Form tab itself: the load chart and its ranges, the explanations and the links.
final class FormTrendsTests: PhoneTestCase {
    private var bars: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Week of "))
    }

    private func expectBars(_ format: String, _ count: Int, file: StaticString = #filePath, line: UInt = #line) {
        let done = XCTNSPredicateExpectation(predicate: NSPredicate(format: format, count), object: bars)
        XCTAssertEqual(XCTWaiter().wait(for: [done], timeout: 10), .completed, "\(bars.count) bars, \(format) \(count)",
                       file: file, line: line)
    }

    func testLoadRangesChangeTheChart() {
        launchDemo("trends")
        let four = app.segmentedControls.buttons["4 weeks"]
        reveal(app.segmentedControls.buttons["Season"])
        XCTAssertTrue(app.segmentedControls.buttons["12 weeks"].isSelected)
        let twelve = bars.count
        XCTAssertGreaterThan(twelve, 0)
        four.tap()
        XCTAssertTrue(four.isSelected)
        expectBars("count < %ld", twelve)
        let short = bars.count
        app.segmentedControls.buttons["Season"].tap()
        XCTAssertTrue(app.segmentedControls.buttons["Season"].isSelected)
        expectBars("count != %ld", short)
    }

    func testExplanationsAndCharts() {
        launchDemo("trends")
        tapButton("About Hard days")
        tap(app.buttons["Done"])
        expectGone(app.buttons["Done"], "the explanation")
        for text in ["Top speed per session", "Distance per match"] {
            expect(reveal(element(text, partly: true)), text)
        }
    }

    func testEveryLinkOpens() {
        launchDemo("trends")
        let links = ["Personal records", "Recovery", "Estimates from the watch", "Body", "Achievements"]
        for link in links {
            tap(saMatching(app.buttons, "label CONTAINS %@", link), link)
            expectGone(app.navigationBars["Form"], "Form, after opening \(link)")
            back()
            expect(app.navigationBars["Form"])
        }
    }

    func testEmptyFormSaysWhatIsMissing() {
        launchEmpty()
        open(.form)
        expect(reveal(element("No sessions yet.")), "no top speed")
        expect(reveal(element("No matches yet.")), "no match distance")
    }
}
