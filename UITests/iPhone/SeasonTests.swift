import XCTest

/// The season screen: its numbers, the goal of the half-season and the player card's name.
final class SeasonTests: PhoneTestCase {
    private var seasonCard: XCUIElement {
        saMatching(app.buttons, "label MATCHES %@", "(?s).*Season [0-9]{4}.*")
    }

    private func openSeason() {
        open(.form)
        tap(seasonCard, "the season card")
        expect(app.navigationBars.matching(NSPredicate(format: "identifier BEGINSWITH %@", "Season ")).firstMatch, "the season")
    }

    func testSeasonNumbersAndCardSheet() {
        launchDemo("season")
        for text in ["Matches", "Minutes played", "Goals", "Assists", "Your average rating"] {
            revealText(text)
        }
        tap(app.navigationBars.buttons["Share card"])
        expect(app.navigationBars["Share card"])
        tap(app.navigationBars.buttons["Close"])
        expectGone(app.navigationBars["Share card"])
    }

    func testScoresAndDatesAreWrittenOneWay() {
        launchDemo("season")
        revealText("Minutes played")
        shot("notation")
    }

    func testGoalIsAddedEditedAndDeleted() {
        launchEmpty()
        openSeason()
        tapButton("Write a goal for this half-season")
        type("Head up", into: saField("e.g. Two trainings a week"))
        tapButton("Save")
        expectText("Head up")

        relaunch()
        openSeason()
        expectText("Head up")
        tapButton("Edit")
        saReplace(saField("e.g. Two trainings a week"), with: "Both feet")
        tapButton("Save")
        expectText("Both feet")
        expectGone(element("Head up"))

        relaunch()
        openSeason()
        expectText("Both feet")
        tapButton("Edit")
        saReplace(saField("e.g. Two trainings a week"), with: "")
        tapButton("Save")
        expect(button("Write a goal for this half-season"))
        relaunch()
        openSeason()
        expect(button("Write a goal for this half-season"))
        expectGone(element("Both feet"))
    }

    func testCountedGoalShowsItsWeeks() {
        launchEmpty()
        openSeason()
        tapButton("Write a goal for this half-season")
        tapButton("Choose a goal the app counts")
        tapButton("2 trainings a week")
        expectText("2 trainings a week")
        expectText("This week: 0 of 2")
        shot("season-goal")
    }

    func testGoalShowsInTheWeek() {
        launchEmpty()
        openSeason()
        tapButton("Write a goal for this half-season")
        type("Head up", into: saField("e.g. Two trainings a week"))
        tapButton("Save")
        open(.sessions)
        tap(button("Your week", partly: true))
        expectText("Head up")
    }

    func testNameOnTheCardIsSaved() {
        launchEmpty()
        openSeason()
        tapButton("Edit card")
        type("Martin", into: saField("Name on card"))
        tap(app.navigationBars.buttons["Done"])
        expectGone(app.navigationBars["Player card"])
        relaunch()
        openSeason()
        tapButton("Edit card")
        XCTAssertEqual(reveal(saField("Name on card")).value as? String, "Martin")
    }
}
