import XCTest

/// Recovery and its details, blood oxygen, sleep stages and charts, and the watch's estimates.
final class RecoveryTests: PhoneTestCase {
    func testTrendPeriodAndDayByDay() {
        launchDemo("recovery")
        expect(app.navigationBars["Recovery"])
        let week = saMatching(app.buttons, "label ENDSWITH %@", ", last 7 days")
        reveal(week, "a chart of the week")
        tap(app.segmentedControls.buttons["4 weeks"])
        expect(saMatching(app.buttons, "label ENDSWITH %@", ", last four weeks"), "four weeks")
        expectGone(week, "the week's charts")
        tap(saMatching(app.buttons, "label ENDSWITH %@", ", last four weeks"), "a chart")
        expectGone(app.navigationBars["Recovery"], "Recovery under the detail")
        expect(app.segmentedControls.firstMatch, "the detail's period")
        back()
        expect(app.navigationBars["Recovery"])
    }

    func testSleepCardOpensItsExplanation() {
        launchDemo("recovery")
        tap(saMatching(app.buttons, "label BEGINSWITH[c] %@ AND NOT label CONTAINS %@", "Sleep", ", last "), "the sleep card")
        expect(app.buttons["Done"], "the sleep sheet")
    }

    func testSleepStagesOpenAndClose() {
        launchDemo("sleepstages")
        let stages = saMatching(app.buttons, "label CONTAINS %@", "SLEEP STAGES")
        reveal(stages, "the stages")
        if stages.value as? String == "Show sleep stages" { stages.tap() }
        XCTAssertEqual(stages.value as? String, "Hide sleep stages")
        tap(saMatching(app.buttons, "label BEGINSWITH %@", "Deep"), "the deep sleep row")
        expect(reveal(element("HOW STRONG IS THE EVIDENCE")), "the stage's page")
        back()
        stages.tap()
        XCTAssertEqual(stages.value as? String, "Show sleep stages")
        tap(app.buttons["Done"])
        expectGone(app.buttons["Done"], "the sleep sheet")
    }

    func testSleepCharts() {
        launchDemo("sleepcharts")
        expect(reveal(element("LAST 14 NIGHTS")), "the charts")
        tap(button("How it works"))
        tap(app.buttons["Done"])
        expectGone(app.buttons["Done"], "the sleep sheet")
    }

    func testBloodOxygen() {
        launchDemo("bloodoxygenlow")
        expect(reveal(element("Blood oxygen", partly: true)), "the card")
        tapButton("Measure now")
        expect(reveal(element("Open Blood Oxygen on your watch.", partly: true)), "how to measure")
        tapButton("Calm down before a match or training", partly: true)
        expectGone(app.navigationBars["Recovery"], "Recovery under the breathing set")
        back()
        expect(app.navigationBars["Recovery"])
    }

    func testWatchNumbers() {
        launchDemo("watchnumbers")
        expect(app.navigationBars["Estimates from the watch"])
        expect(reveal(element("VO₂max", partly: true)), "VO2max")
        expect(reveal(element("Estimates by the watch. Follow the trend", partly: true)), "the note")
    }

    func testEmptyWatchNumbers() {
        launchEmpty()
        open(.form)
        tap(button("Estimates from the watch", partly: true))
        expectText("Nothing in Apple Health yet.")
    }
}
