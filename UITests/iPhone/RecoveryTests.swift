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

    func testChartsSayTheVerdictAboveTheUsualBand() {
        launchDemo("recovery")
        shot("usual-band-today")
        reveal(saMatching(app.buttons, "label ENDSWITH %@", ", last 7 days"), "a chart of the week")
        shot("usual-band-charts")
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
        revealText("HOW STRONG IS THE EVIDENCE")
        back()
        stages.tap()
        XCTAssertEqual(stages.value as? String, "Show sleep stages")
        tap(app.buttons["Done"])
        expectGone(app.buttons["Done"], "the sleep sheet")
    }

    func testSleepCharts() {
        launchDemo("sleepcharts")
        revealText("LAST 14 NIGHTS")
        tap(button("How it works"))
        tap(app.buttons["Done"])
        expectGone(app.buttons["Done"], "the sleep sheet")
    }

    func testBloodOxygen() {
        launchDemo("bloodoxygenlow")
        revealText("Blood oxygen")
        tapButton("Measure now")
        revealText("Open Blood Oxygen on your watch.")
        tapButton("Calm down before a match or training", partly: true)
        expectGone(app.navigationBars["Recovery"], "Recovery under the breathing set")
        back()
        expect(app.navigationBars["Recovery"])
    }

    func testWatchNumbers() {
        launchDemo("watchnumbers")
        expect(app.navigationBars["Estimates from the watch"])
        revealText("VO₂max")
        revealText("Estimates by the watch. Follow the trend")
    }

    func testEmptyWatchNumbers() {
        launchEmpty()
        open(.form)
        app.segmentedControls.buttons["Body"].tap()
        tap(button("Estimates from the watch", partly: true))
        expectText("Nothing in Apple Health yet.")
    }
}
