import XCTest

final class ClubTests: PhoneTestCase {
    private func openClub() {
        tmOpenGroup("Club, fixtures and pitches")
        tap(tmRow("Club"), "club")
        expect(app.navigationBars["Club & fixtures"])
    }

    func testCountryCompetitionClubAndSourceStay() {
        launchEmpty()
        openClub()
        tap(tmRow("Country"), "country")
        tapButton("Albania")
        expect(tmRow("Country", "Albania"))
        type("First League", into: app.textFields["Competition, e.g. I. A třída"])
        type("SK Testov", into: app.textFields["Your club, as the fixtures write it"])
        app.typeText("\n")
        tmPick("Fixtures from", "By hand")
        revealText("Add matches on the Fixtures screen.")

        relaunch()
        openClub()
        expect(tmRow("Country", "Albania"))
        tmExpectValue(app.textFields["Competition, e.g. I. A třída"], "First League")
        tmExpectValue(app.textFields["Your club, as the fixtures write it"], "SK Testov")
        reveal(tmRow("Fixtures from", "By hand"))
    }

    func testCalendarLinkStays() {
        launchEmpty()
        openClub()
        tmPick("Fixtures from", "Calendar link")
        let link = app.textFields["https:// or webcal:// link"]
        type("https://example.com/a.ics", into: link)

        relaunch()
        openClub()
        reveal(link)
        tmExpectValue(link, "https://example.com/a.ics")
    }

    func testLevelAmbitionAndTrainingsStay() {
        launchEmpty()
        openClub()
        tap(tmRow("Level"), "level")
        tap(button("Regional amateur", partly: true))
        tmStep("club.trainings")
        expectText("3× a week")
        tmPick("What you aim for", "Get better")

        relaunch()
        openClub()
        reveal(tmRow("Level", "Regional amateur"))
        expectText("3× a week")
        reveal(tmRow("What you aim for", "Get better"))
    }

    func testSuggestedCalendarNotNow() {
        launchDemo("calendarsuggest")
        expectText("Found your matches")
        tapButton("Not now")
        expectGone(button("Use this calendar"))
    }

    func testSuggestedCalendarUse() {
        launchDemo("calendarsuggest")
        tapButton("Use this calendar")
        expectGone(button("Use this calendar"))
    }

    func testChooseOwnTeam() {
        launchDemo("fixtureteams")
        tapButton("TJ Sokol Lipová B")
        expectGone(button("All teams"), "the choice goes away once made")
    }
}

final class TeamScheduleTests: PhoneTestCase {
    private func openSchedule() {
        tmOpenGroup("Club, fixtures and pitches")
        tap(tmRow("Team training"), "team training")
        expect(app.navigationBars["Training schedule"])
    }

    private func add(_ day: String, name: String) {
        tap(app.navigationBars.buttons["Add training"], "Add training")
        tapButton(day)
        tmExpectSelected(button(day))
        type(name, into: app.textFields["Name (optional)"])
        tap(app.navigationBars.buttons["Save"], "Save")
    }

    func testAddEditAndDeleteTraining() {
        launchEmpty()
        openSchedule()
        expectText("No team trainings yet.")
        add("Monday", name: "Pitch run")
        expect(button("Monday, Pitch run", partly: true))

        relaunch()
        openSchedule()
        tap(button("Monday, Pitch run", partly: true))
        tapButton("Friday")
        tmStep("schedule.duration")
        tap(app.navigationBars.buttons["Save"], "Save")
        expect(button("Friday, Pitch run", partly: true))
        expect(button("105 min", partly: true))
        tap(button("Friday, Pitch run", partly: true))
        tapButton("Delete training")
        expectText("No team trainings yet.")

        leaveApp()
        relaunch()
        openSchedule()
        expectText("No team trainings yet.")
    }

    func testSwipeDeletesAndCancelAddsNothing() {
        launchEmpty()
        openSchedule()
        tap(app.navigationBars.buttons["Add training"], "Add training")
        tapButton("Cancel")
        expectText("No team trainings yet.")
        add("Tuesday", name: "Gym")
        button("Tuesday, Gym", partly: true).swipeLeft(velocity: .slow)
        tapButton("Delete")
        expectText("No team trainings yet.")
    }

    func testExtraActivitiesStay() {
        launchEmpty()
        tmOpenGroup("Club, fixtures and pitches")
        tmFlip("Find pitches automatically")
        tmFlip("Suggest extra activities")
        tapButton("Swimming")
        tmExpectSelected(button("Swimming"))

        relaunch()
        tmOpenGroup("Club, fixtures and pitches")
        tmExpectSwitch("Find pitches automatically", on: false)
        tmExpectSwitch("Suggest extra activities", on: true)
        reveal(button("Swimming"))
        tmExpectSelected(button("Swimming"))
    }
}

final class FixtureTests: PhoneTestCase {
    private func openFixtures() {
        tmOpenGroup("Club, fixtures and pitches")
        tap(tmRow("Fixtures"), "fixtures")
        expect(app.navigationBars["Fixtures"])
    }

    private func add(_ opponent: String) {
        tap(app.navigationBars.buttons["Add match"], "Add match")
        type(opponent, into: app.textFields["Opponent"])
        tap(app.navigationBars.buttons["Save"], "Save")
    }

    func testAddEditAndDeleteInTheEditor() {
        launchEmpty()
        openFixtures()
        expectText("No fixtures yet.")
        add("FK Testov")
        expect(button("FK Testov", partly: true))

        relaunch()
        openFixtures()
        tap(button("FK Testov", partly: true))
        tapButton("Away")
        tmReplace(app.textFields["Opponent"], with: "FK Zmena")
        tap(app.navigationBars.buttons["Save"], "Save")
        expect(button("FK Zmena", partly: true))
        expect(button("AWAY", partly: true))
        tap(button("FK Zmena", partly: true))
        tapButton("Delete match")
        expectText("No fixtures yet.")

        leaveApp()
        relaunch()
        openFixtures()
        expectText("No fixtures yet.")
    }

    func testSwipeDeletes() {
        launchEmpty()
        openFixtures()
        add("FK Swipe")
        let row = button("FK Swipe", partly: true)
        expect(row)
        row.swipeLeft(velocity: .slow)
        tapButton("Delete")
        expectText("No fixtures yet.")
    }

    func testUndoBringsTheMatchBack() {
        launchEmpty()
        openFixtures()
        add("FK Undo")
        let row = button("FK Undo", partly: true)
        expect(row)
        row.swipeLeft(velocity: .slow)
        tapButton("Delete")
        expectText("Match deleted")
        shot("undo-bar")
        tapButton("Undo")
        expect(row, "the match again")
    }

    func testOpponentIsRequiredAndCancelAddsNothing() {
        launchEmpty()
        openFixtures()
        tap(app.navigationBars.buttons["Add match"], "Add match")
        tap(app.navigationBars.buttons["Save"], "Save")
        expectText("Fill in the opponent, or turn on the weekly repeat.")
        tmDismissDialog()
        tap(app.navigationBars.buttons["Cancel"], "Cancel")
        expectText("No fixtures yet.")
    }

    func testWeeklyRepeatAddsEveryWeek() {
        launchEmpty()
        openFixtures()
        tap(app.navigationBars.buttons["Add match"], "Add match")
        type("FK Weekly", into: app.textFields["Opponent"])
        tmFlip("Repeats every week")
        expectText("For 10 weeks")
        tap(app.navigationBars.buttons["Save"], "Save")
        expect(button("FK Weekly", partly: true))
        XCTAssertGreaterThan(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "FK Weekly")).count, 1)
    }

    func testDepartureTimeForAnAwayMatchFromTheCalendar() {
        launchDemo("fixtures")
        tap(button("AWAY", partly: true), "an away match")
        expect(app.navigationBars["Departure time"])
        tmFlip("Departure time")
        tap(app.navigationBars.buttons["Save"], "Save")
        tap(button("AWAY", partly: true))
        tmExpectSwitch("Departure time", on: true)
    }
}

final class PitchListTests: PhoneTestCase {
    private func menu(_ item: String) {
        tap(button("Pitch options"), "pitch options")
        tapButton(item)
    }

    func testEmptyList() {
        launchEmpty()
        tmOpenGroup("Club, fixtures and pitches")
        tap(tmRow("Saved pitches"), "saved pitches")
        expectText("No saved pitches yet.")
    }

    func testRename() {
        launchDemo("pitches")
        menu("Rename")
        let alert = app.alerts["Rename pitch"]
        expect(alert)
        tmReplace(alert.textFields.firstMatch, with: "Field one")
        alert.buttons["Save"].tap()
        revealText("Field one")
    }

    func testDeleteUndoThenDelete() {
        launchDemo("pitches")
        expect(element("Home ground"))
        menu("Delete")
        expectGone(element("Home ground"))
        tapButton("Undo")
        expect(element("Home ground"))
        menu("Delete")
        expectGone(element("Home ground"))
        expectText("Pitch at Polní")
    }

    func testAEDAnswerAndNote() {
        launchDemo("pitches")
        tapButton("Not yet")
        tmExpectSelected(button("Not yet"))
        tapButton("Yes")
        tmExpectSelected(button("Yes"))
        tmExpectSelected(button("Not yet"), false)
    }
}
