import XCTest

/// Body measurements and the results of the fitness tests.
final class BodyFitnessTests: PhoneTestCase {
    func testBodyTrendsAndTurningThemOff() {
        launchDemo("body")
        expect(app.navigationBars["Body"])
        tap(app.segmentedControls.buttons["12 weeks"])
        XCTAssertTrue(app.segmentedControls.buttons["12 weeks"].isSelected)
        tapButton("Turn off body measurements")
        expect(app.navigationBars["Form"])
        expectGone(saMatching(app.buttons, "label BEGINSWITH %@", "Body"), "the link to body measurements")
    }

    func testFitnessHistoryOpensItsSession() {
        launchDemo("fitnesstest")
        expect(app.navigationBars["Fitness test"])
        // The conditions of the run ("Evening · 14 °C") tell a test's row from the camera tests' links.
        let row = saMatching(app.buttons, "label CONTAINS %@ AND label MATCHES %@", " °C", "(?s).*(Mon|Tue|Wed|Thu|Fri|Sat|Sun).*")
        tap(row, "a test in the history")
        expect(app.navigationBars.buttons["Export"], "the session of the test")
    }

    func testFitnessResultOnTheSummary() {
        launchDemo("fitnessmax")
        expect(app.navigationBars.buttons["Export"])
        revealText("30-15")
    }

    func testEmptyFitnessTests() {
        launchEmpty()
        open(.training)
        tap(button("Fitness test", partly: true))
        expect(app.navigationBars["Fitness test"])
    }
}
