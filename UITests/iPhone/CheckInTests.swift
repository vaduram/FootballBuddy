import XCTest

final class CheckInTests: PhoneTestCase {
    private let questions = ["Fatigue", "Sleep quality", "Muscle soreness", "Tension, nervousness", "Mood"]

    private func start() {
        tapButton("Start the morning check-in")
        expect(app.navigationBars["Check-in"])
    }

    private func edit() {
        tapButton("Edit the morning check-in")
        expect(app.navigationBars["Check-in"])
    }

    private func save() {
        tapButton("Save")
        expectGone(app.navigationBars["Check-in"])
        expect(button("Edit the morning check-in"), "the check-in is done")
    }

    func testAnswersAreSavedAndStayAfterRestart() {
        launchEmpty()
        start()
        let answers = [1, 2, 4, 5, 1]
        for (question, value) in zip(questions, answers) {
            tapButton("\(question) \(value)")
            tmExpectSelected(button("\(question) \(value)"))
        }
        save()

        relaunch()
        edit()
        for (question, value) in zip(questions, answers) {
            reveal(button("\(question) \(value)"))
            tmExpectSelected(button("\(question) \(value)"))
            tmExpectSelected(button("\(question) 3"), false)
        }
    }

    func testNothingIsChosenAndSaveWaitsForAllAnswers() {
        launchEmpty()
        start()
        for question in questions { tmExpectSelected(button("\(question) 3"), false) }
        XCTAssertFalse(expect(button("Answer every question first.")).isEnabled)
        for question in questions.dropLast() { tapButton("\(question) 4") }
        expect(button("Answer every question first."))
        tapButton("Mood 5")
        shot("check-in-faces")
        save()
    }

    func testEveryValueCanBeChosen() {
        launchEmpty()
        start()
        for value in 1...5 {
            tapButton("Fatigue \(value)")
            tmExpectSelected(button("Fatigue \(value)"))
            for other in 1...5 where other != value {
                XCTAssertFalse(button("Fatigue \(other)").isSelected, "Fatigue \(other) stays selected beside \(value)")
            }
        }
    }

    func testCancelSavesNothing() {
        launchEmpty()
        start()
        tapButton("Fatigue 1")
        tapButton("Cancel")
        expectGone(app.navigationBars["Check-in"])
        expect(button("Start the morning check-in"))
        start()
        tmExpectSelected(button("Fatigue 1"), false)
    }

    func testChangeLater() {
        launchEmpty()
        start()
        tmAnswerCheckIn()
        save()
        edit()
        tapButton("Fatigue 5")
        save()
        relaunch()
        edit()
        tmExpectSelected(button("Fatigue 5"))
        tmExpectSelected(button("Fatigue 3"), false)
    }

    func testIllDaySaysRestAndKeepsTheLevel() {
        launchEmpty()
        start()
        tmFlip("I feel ill")
        tapButton("Whole-body symptoms", partly: true)
        tmExpectSelected(button("Whole-body symptoms", partly: true))
        tapButton("Only a cold", partly: true)
        tmExpectSelected(button("Only a cold", partly: true))
        tmExpectSelected(button("Whole-body symptoms", partly: true), false)
        tmAnswerCheckIn(2)
        save()
        expectText("Rest today")
        XCTAssertFalse(button("FIFA 11+ warm-up", partly: true).exists, "No warm-up on an ill day")

        relaunch()
        expectText("Rest today")
        edit()
        tmExpectSwitch("I feel ill", on: true)
        reveal(button("Only a cold", partly: true))
        tmExpectSelected(button("Only a cold", partly: true))
        tmFlip("I feel ill")
        expectGone(button("Only a cold", partly: true))
    }

    func testHabitsAndEveningMarks() {
        launchEmpty()
        tmOpenGroup("Reminders and check-in")
        for label in ["Habit questions", "Yesterday evening: cold water and sauna", "Cycle mark"] {
            tmFlip(label)
            tmExpectSwitch(label, on: true)
        }
        open(.today)
        start()
        let chosen = ["Cold water", "Sauna", "My cycle affects me today", "1–2 drinks", "Yes", "2"]
        for title in chosen {
            tapButton(title)
            tmExpectSelected(button(title))
        }
        tmAnswerCheckIn()
        save()

        relaunch()
        edit()
        for title in chosen {
            reveal(button(title))
            tmExpectSelected(button(title))
        }
    }

    func testNoneOfTheseClearsTheEveningAnswers() {
        launchEmpty()
        tmOpenGroup("Reminders and check-in")
        tmFlip("Yesterday evening: cold water and sauna")
        open(.today)
        start()
        tapButton("Cold water")
        tapButton("Sauna")
        tapButton("None of these")
        tmExpectSelected(button("None of these"))
        tmExpectSelected(button("Cold water"), false)
        tmExpectSelected(button("Sauna"), false)
    }

    func testWhyTheseQuestions() {
        launchEmpty()
        start()
        tapButton("Why these five questions?")
        expect(app.navigationBars.buttons["Done"])
        app.navigationBars.buttons["Done"].tap()
        expectGone(app.navigationBars.buttons["Done"])
        expect(app.navigationBars["Check-in"])
    }
}
