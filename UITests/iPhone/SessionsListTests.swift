import XCTest

/// The Sessions tab: the empty state, the filters and every kind of row.
final class SessionsListTests: PhoneTestCase {
    func testEmptyStateKeepsTheScheduleAndTheWeek() {
        launchEmpty()
        open(.sessions)
        expectText("No sessions yet")
        expectText("Your first training or match shows up here after the watch sends it.")
        tap(button("Match schedule", partly: true))
        expectText("No fixtures yet.")
        back()
        tap(button("Your week", partly: true))
        expect(app.navigationBars["Your week"])
    }

    func testFiltersNarrowTheList() {
        launchDemo("sessionsruns")
        let all = app.buttons["sessions.filter.all"]
        expect(all)
        XCTAssertTrue(all.isSelected)
        let trainings = saRows("Training")
        let other = saMatching(app.buttons, "value MATCHES %@", ".*[0-9] min($|[ ,].*)")
        let run = saMatching(app.buttons, "label BEGINSWITH %@ AND NOT identifier BEGINSWITH %@", "4 × 4", "sessions.")
        expect(saMatchRows.firstMatch, "a match row")
        expect(trainings.firstMatch, "a training row")

        tap(app.buttons["sessions.filter.match"])
        XCTAssertTrue(app.buttons["sessions.filter.match"].isSelected)
        XCTAssertFalse(all.isSelected)
        expect(saMatchRows.firstMatch, "a match row")
        expectGone(trainings.firstMatch, "training rows under Matches")

        tap(app.buttons["sessions.filter.training"])
        expect(trainings.firstMatch, "a training row")
        expectGone(saMatchRows.firstMatch, "match rows under Training")

        tap(app.buttons["sessions.filter.run"])
        expect(run, "a run row")
        expectGone(saMatchRows.firstMatch, "match rows under Run")
        expectGone(trainings.firstMatch, "training rows under Run")

        tap(app.buttons["sessions.filter.gym"])
        expect(other, "a gym row")
        expectGone(run, "run rows under Gym")
        expectGone(saMatchRows.firstMatch, "match rows under Gym")

        tap(app.buttons["sessions.filter.other"])
        XCTAssertTrue(app.buttons["sessions.filter.other"].isSelected)
        expect(other, "another activity row")
        expectGone(saMatchRows.firstMatch, "match rows under Other")

        tap(app.buttons["sessions.filter.all"])
        expect(saMatchRows.firstMatch, "match rows are back")
    }

    func testMatchTrainingAndRunRowsOpen() {
        launchDemo("sessionsruns")
        tap(app.buttons["sessions.filter.match"])
        tap(saMatchRows.firstMatch)
        expect(element("Export"), "the match summary")
        expect(element("Match diary", partly: true))
        back()
        tap(app.buttons["sessions.filter.training"])
        tap(saRows("Training").firstMatch)
        expect(element("Export"), "the training summary")
        back()
        tap(app.buttons["sessions.filter.run"])
        tap(saMatching(app.buttons, "label BEGINSWITH %@ AND NOT identifier BEGINSWITH %@", "4 × 4", "sessions."))
        expect(app.buttons["run.delete"], "the run")
        expectText("Avg pace")
    }

    func testGymAndOtherRowsOpen() {
        launchDemo("sessionsruns")
        let row = saMatching(app.buttons, "value MATCHES %@", ".*[0-9] min($|[ ,].*)")
        for filter in ["gym", "other"] {
            tap(app.buttons["sessions.filter.\(filter)"])
            tap(row, "a \(filter) row")
            expectGone(app.navigationBars["Sessions"], "the list, after opening a \(filter) row")
            back()
            expect(app.navigationBars["Sessions"])
        }
    }
}
