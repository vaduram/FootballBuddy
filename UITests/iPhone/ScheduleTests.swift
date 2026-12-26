import XCTest

/// The weekly team trainings and the extra activities with their suggestions.
final class ScheduleTests: PhoneTestCase {
    private func openSchedule() {
        trainingOpenSchedule()
        expect(app.navigationBars["Training schedule"])
    }

    private var row: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "18:00 · ")).firstMatch
    }

    private func addThursday() {
        app.navigationBars.buttons["Add training"].tap()
        expect(app.navigationBars["New training"])
        trainingExpectSelected(button("Tuesday"))
        tapButton("Thursday")
        trainingExpectSelected(button("Thursday"))
        tapButton("Save")
        expectGone(app.navigationBars["New training"])
    }

    func testAddEditDeleteTraining() {
        trainingLaunch()
        openSchedule()
        expectText("No team trainings yet.")
        app.navigationBars.buttons["Add training"].tap()
        expect(app.navigationBars["New training"])
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(app.navigationBars["New training"])
        expectText("No team trainings yet.")

        addThursday()
        expectText("18:00 · 90 min")
        back()
        expect(button("Thu 18:00", partly: true), "the summary on the card")

        relaunch()
        open(.training)
        openSchedule()
        tap(row, "the training")
        expect(app.navigationBars["Edit training"])
        trainingStep(0)
        type("Pitch", into: app.textFields["Name (optional)"])
        app.navigationBars.buttons["Save"].tap()
        expectText("18:00 · 105 min")
        expectText("Pitch")

        tap(row, "the training")
        tapButton("Delete training")
        expectText("No team trainings yet.")
    }

    func testSwipeDeletesATraining() {
        trainingLaunch()
        openSchedule()
        addThursday()
        expect(row)
        row.swipeLeft()
        tapButton("Delete")
        expectText("No team trainings yet.")
        leaveApp()
        relaunch()
        open(.training)
        openSchedule()
        expectText("No team trainings yet.")
    }

    func testExtraActivitiesSuggestAndDismiss() {
        trainingLaunch()
        tapButton("This week", partly: true)
        expectText("Extra activities are off.")
        open(.me)
        tapButton("Club, fixtures", partly: true)
        trainingFlip("Suggest extra activities")
        // Not a run: with no trainings entered the app assumes two a week and then plans no extra running.
        for chip in ["Mobility / yoga", "Swimming"] {
            tapButton(chip)
            trainingExpectSelected(button(chip))
        }
        tapButton("Swimming")
        trainingExpectSelected(button("Swimming"), false)
        open(.training)
        expect(app.navigationBars["Week plan"])
        expectGone(element("Extra activities are off.", partly: true))
        reveal(button("Dismiss"), "a suggestion")
        expect(button("Start"), "Start of a suggestion")
        button("Dismiss").tap()
        reveal(button("Undo"), "the dismissed suggestion")
    }

    func testAnEmptyWeekSaysThatTheTeamsTrainingsAreAGuess() {
        trainingLaunch()
        tapButton("This week", partly: true)
        expectText("Extra activities are off.")
        open(.me)
        tapButton("Club, fixtures", partly: true)
        trainingFlip("Suggest extra activities")
        tapButton("Easy run")
        open(.training)
        expect(app.navigationBars["Week plan"])
        expectText("We don't know how often your team trains")
        // Its row leads to where the number is set.
        tapButton("Team trainings a week", partly: true)
        tmStep("club.trainings", up: false)
        expectText("1× a week")
        app.navigationBars.buttons.firstMatch.tap()
        expect(app.navigationBars["Week plan"])
        expectGone(element("We don't know how often your team trains", partly: true))
        reveal(button("Dismiss"), "an easy run in the plan")
    }
}
