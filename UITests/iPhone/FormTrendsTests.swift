import UIKit
import XCTest

/// The Form tab itself: the load chart and its ranges, the explanations and the links.
final class FormTrendsTests: PhoneTestCase {
    /// The bars under the picker, once they stand still.
    private func chart() -> Data {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 2))
        let picker = app.segmentedControls.firstMatch.frame, scale = XCUIScreen.main.screenshot().image.scale
        let below = CGRect(x: picker.minX, y: picker.maxY + 45, width: picker.width, height: 160)
        let image = XCUIScreen.main.screenshot().image.cgImage
        return image?.cropping(to: below.applying(.init(scaleX: scale, y: scale))).flatMap { UIImage(cgImage: $0).pngData() } ?? Data()
    }

    func testLoadRangesChangeTheChart() {
        launchDemo("trends")
        let four = app.segmentedControls.buttons["4 weeks"]
        reveal(app.segmentedControls.buttons["Season"])
        XCTAssertTrue(app.segmentedControls.buttons["12 weeks"].isSelected)
        // The bars are not in the element tree, so the chart itself is compared as a picture.
        let twelve = chart()
        four.tap()
        XCTAssertTrue(four.isSelected)
        let short = chart()
        XCTAssertNotEqual(short, twelve, "4 weeks should draw another chart")
        app.segmentedControls.buttons["Season"].tap()
        XCTAssertTrue(app.segmentedControls.buttons["Season"].isSelected)
        XCTAssertNotEqual(chart(), short, "Season should draw another chart")
    }

    func testAChosenWeekShowsItsNumbers() {
        launchDemo("trendsweek")
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 2))
        shot("form-chosen-week")
        revealText("Distance per match")
        shot("form-session-charts")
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
        revealText("No sessions yet.")
        revealText("No matches yet.")
    }
}
