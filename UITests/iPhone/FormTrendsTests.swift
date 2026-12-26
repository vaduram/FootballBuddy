import UIKit
import XCTest

/// The Form tab itself: the load chart and its ranges, the explanations and the links.
final class FormTrendsTests: PhoneTestCase {
    /// The bars under the picker, once they stand still.
    private func chart() -> Data {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 2))
        let picker = app.segmentedControls.containing(.button, identifier: "4 weeks").firstMatch.frame, scale = XCUIScreen.main.screenshot().image.scale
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
        for link in ["Personal records", "Achievements"] {
            opens(saMatching(app.buttons, "label CONTAINS %@", link), link)
        }
        app.segmentedControls.buttons["Body"].tap()
        opens(app.buttons["form.recovery"], "Recovery")
        opens(app.buttons["form.weight"], "Body")
        opens(saMatching(app.buttons, "label CONTAINS %@", "Estimates from the watch"), "Estimates from the watch")
    }

    private func opens(_ link: XCUIElement, _ name: String) {
        tap(link, name)
        expectGone(app.navigationBars["Form"], "Form, after opening \(name)")
        back()
        expect(app.navigationBars["Form"])
    }

    func testTheHalvesAndTheChoiceStays() {
        launchDemo("trends")
        expectText("Last 4 weeks")
        shot("form-football")
        app.segmentedControls.buttons["Body"].tap()
        expect(app.buttons["form.recovery"])
        shot("form-body")

        app.terminate()
        launchEmpty()
        open(.form)
        XCTAssertTrue(app.segmentedControls.buttons["Football"].isSelected)
        expectText("Nothing recorded in 4 weeks")
        app.segmentedControls.buttons["Body"].tap()
        relaunch()
        open(.form)
        XCTAssertTrue(app.segmentedControls.buttons["Body"].isSelected, "the last choice")
    }

    func testEmptyFormSaysWhatIsMissing() {
        launchEmpty()
        open(.form)
        revealText("No sessions yet.")
        revealText("No matches yet.")
    }
}
