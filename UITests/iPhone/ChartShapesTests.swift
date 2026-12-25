import XCTest

/// The shapes of the charts: the distance per week, heart rate and speed zones and the sleep stages.
final class ChartShapesTests: PhoneTestCase {
    func testDistancePerWeek() {
        launchDemo()
        open(.sessions)
        revealText("Distance per week")
        revealText("Touch a week for its numbers")
        expect(saMatching(app.descendants(matching: .any), "label BEGINSWITH %@", "Week of"), "a bar")
        shot("chart-distance-week")
    }

    func testHeartRateZonesOpenTheirLimits() {
        launchDemo("summarycharts")
        let limits = button("Zone limits", partly: true)
        reveal(limits, "the zone limits")
        shot("chart-heart-zones")
        expectGone(element("Above 85 %", partly: true))
        limits.tap()
        revealText("Above 85 %")
        revealText("bpm")
        shot("chart-heart-zones-limits")
    }

    func testSpeedRulerMarksTheTopSpeed() {
        launchDemo("speedzones")
        expectText("Zones in km/h")
        expect(element("Your top speed", partly: true), "the mark of the top speed")
        shot("chart-speed-ruler")
        tap(button("About Speed zones"))
        shot("chart-speed-ruler-info")
        tap(app.buttons["Done"])
        expectGone(app.buttons["Done"], "the explanation")
    }

    func testSleepStagesShowBandsAndTheRangeAfterATap() {
        launchDemo("sleepstages")
        let deep = saMatching(app.buttons, "label BEGINSWITH %@", "Deep")
        reveal(deep, "the deep sleep row")
        revealText("Band: your usual")
        shot("chart-sleep-stages")
        deep.tap()
        revealText("usually ")
        shot("chart-sleep-stage-range")
    }
}
