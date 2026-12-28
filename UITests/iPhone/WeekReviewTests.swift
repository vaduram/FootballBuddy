import XCTest

/// "Your week" under the Sessions tab.
final class WeekReviewTests: PhoneTestCase {
    private func openWeek() {
        open(.sessions)
        tap(button("Your week", partly: true))
        expect(app.navigationBars["Your week"])
    }

    func testSessionAndRecoveryLinksOpen() {
        launchDemo("weekreview")
        expect(app.navigationBars["Your week"])
        expect(element("Monday"))
        shot("week-days")
        // Last week's sessions depend on the weekday the test runs on: a match, a training or both.
        tap(saMatching(app.buttons, "(label CONTAINS %@ OR label CONTAINS %@) AND label MATCHES %@", "Training", "Match",
                       "(?s).*[0-9]+ min.*"), "a session")
        expect(app.navigationBars.buttons["Export"])
        back()
        tap(app.buttons["Recovery"])
        expect(app.navigationBars["Recovery"])
    }

    func testTheHabitsAreDrawnAsBars() {
        launchDemo("habits")
        expect(app.navigationBars["Habits in your data"])
        expectText("Alcohol")
        shot("habit-bars")
        tapButton("About Alcohol")
        tap(app.buttons["Done"])
        expectGone(app.buttons["Done"], "the explanation")
    }

    func testLoadIsExplained() {
        launchDemo("weekreview")
        tapButton("About Training load")
        tap(app.buttons["Done"])
        expectGone(app.buttons["Done"], "the explanation")
    }

    func testSessionWithoutTheWatchIsAddedFromTheWeek() {
        launchEmpty()
        openWeek()
        tapButton("Add a session")
        expect(app.navigationBars["Session without the watch"])
        tap(app.navigationBars.buttons["Save"])
        back()
        expect(saRows("Training").firstMatch, "the added session in the list")
    }
}
