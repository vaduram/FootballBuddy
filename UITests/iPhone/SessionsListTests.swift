import XCTest

/// The Sessions tab: the empty state, the filters and every kind of row.
final class SessionsListTests: PhoneTestCase {
    func testEmptyStateKeepsTheScheduleAndTheWeek() {
        launchEmpty()
        open(.sessions)
        expectText("Your first match will show up here")
        shot("sessions-empty")
        tap(button("How to record it on the watch"))
        expectText("Choose Match or Training and play")
        tap(app.navigationBars.buttons["Done"])
        tap(button("Match schedule", partly: true))
        expectText("No fixtures yet.")
        back()
        tap(button("Your week", partly: true))
        expect(app.navigationBars["Your week"])
    }

    func testMonthsHaveAHeadingWithTotals() {
        launchDemo("sessionsruns")
        expect(saMatching(app.staticTexts, "label CONTAINS %@ AND label CONTAINS %@", "match", " km"), "a month's totals")
        shot("sessions-months")
    }

    func testActivitiesHaveTheirColourAndIcon() {
        launchDemo("sessionsruns")
        expect(saMatchRows.firstMatch, "a match row")
        shot("activity-colours")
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

        XCTAssertNotNil(Int(all.value as? String ?? ""), "the count on the chip: \(String(describing: all.value))")
        shot("sessions-all")
        saFilter("match")
        XCTAssertTrue(app.buttons["sessions.filter.match"].isSelected)
        shot("sessions-matches")
        XCTAssertFalse(all.isSelected)
        expect(saMatchRows.firstMatch, "a match row")
        expectGone(trainings.firstMatch, "training rows under Matches")

        saFilter("training")
        expect(trainings.firstMatch, "a training row")
        expectGone(saMatchRows.firstMatch, "match rows under Training")

        saFilter("run")
        expect(run, "a run row")
        expectGone(saMatchRows.firstMatch, "match rows under Run")
        expectGone(trainings.firstMatch, "training rows under Run")

        saFilter("gym")
        expect(other, "a gym row")
        expectGone(run, "run rows under Gym")
        expectGone(saMatchRows.firstMatch, "match rows under Gym")

        saFilter("other")
        XCTAssertTrue(app.buttons["sessions.filter.other"].isSelected)
        expect(other, "another activity row")
        expectGone(saMatchRows.firstMatch, "match rows under Other")

        saFilter("all")
        expect(saMatchRows.firstMatch, "match rows are back")
    }

    func testMatchTrainingAndRunRowsOpen() {
        launchDemo("sessionsruns")
        saFilter("match")
        tap(saMatchRows.firstMatch)
        expect(element("Export"), "the match summary")
        expect(element("Match diary", partly: true))
        back()
        saFilter("training")
        tap(saRows("Training").firstMatch)
        expect(element("Export"), "the training summary")
        back()
        saFilter("run")
        tap(saMatching(app.buttons, "label BEGINSWITH %@ AND NOT identifier BEGINSWITH %@", "4 × 4", "sessions."))
        expect(app.buttons["run.delete"], "the run")
        expectText("Avg pace")
    }

    func testGymAndOtherRowsOpen() {
        launchDemo("sessionsruns")
        let row = saMatching(app.buttons, "value MATCHES %@", ".*[0-9] min($|[ ,].*)")
        for filter in ["gym", "other"] {
            saFilter("\(filter)")
            tap(row, "a \(filter) row")
            expectGone(app.navigationBars["Sessions"], "the list, after opening a \(filter) row")
            back()
            expect(app.navigationBars["Sessions"])
        }
    }
}
