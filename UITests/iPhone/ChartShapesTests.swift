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
}
