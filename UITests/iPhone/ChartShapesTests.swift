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
}
