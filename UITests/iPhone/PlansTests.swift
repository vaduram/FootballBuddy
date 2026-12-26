import XCTest

/// Training plans and the off-season break questionnaire.
final class PlansTests: PhoneTestCase {
    private func openPlans() {
        tapButton("Training plan", partly: true)
        expect(app.navigationBars["Training plan"])
    }

    private func next() {
        app.navigationBars.buttons["Next"].tap()
    }

    private func question(_ number: Int, of count: Int) {
        expectText("Question \(number) of \(count)")
    }

    private func openQuiz() {
        // The title follows the month.
        let title = NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", "Winter break", "Off-season")
        tap(reveal(app.buttons.matching(title).firstMatch, "the season break"), "the season break")
        expect(app.navigationBars["Plan your break"])
    }

    func testStartAndStopAPlan() {
        trainingLaunch()
        openPlans()
        expectText("Choose a plan")
        tapButton("Pre-season build-up", partly: true)
        expectText("Week 1 starts this week.")
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(element("Week 1 starts this week.", partly: true))
        tapButton("Pre-season build-up", partly: true)
        trainingStep(0)
        expectText("6 weeks")
        app.navigationBars.buttons["Start"].tap()
        expectText("Your plan")
        back()
        expect(button("Training plan"), "the tile")

        relaunch()
        open(.training)
        openPlans()
        expectText("Your plan")
        tapButton("Stop plan")
        trainingCancelDialog("Stop the plan?")
        expect(button("Stop plan"), "the running plan")
        tapButton("Stop plan")
        expectText("Stop the plan?")
        trainingTapLast("Stop plan")
        expectText("Choose a plan")
    }

    func testDemoRunningPlan() {
        launchDemo("plans")
        expectText("Your plan")
        revealText("Active")
    }

    func testBreakQuestionnaireToPlanAndChange() {
        trainingLaunch()
        openPlans()
        openQuiz()
        question(1, of: 8)
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(app.navigationBars["Plan your break"])

        openQuiz()
        trainingFlip("Last match of the season")
        expect(app.datePickers.firstMatch, "the date of the last match")
        trainingFlip("First team training")
        trainingFlip("First league match")
        next()
        question(2, of: 8)
        tapButton("Work on myself", partly: true)
        question(2, of: 9)
        next()

        question(3, of: 9)
        tapButton("Speed and starts", partly: true)
        expectText("How should the goals take turns?")
        trainingFlip("Add weaker foot and technique")
        next()

        question(4, of: 9)
        expectText("3 days a week")
        trainingFlip("Monday")
        trainingFlip("Thursday")
        expectText("2 days a week")
        app.navigationBars.buttons["Back"].tap()
        question(3, of: 9)
        next()
        next()

        question(5, of: 9)
        tapButton("45 min")
        next()
        question(6, of: 9)
        trainingFlip("Pool")
        next()
        question(7, of: 9)
        tapButton("Indoor football or futsal")
        expectText("1× a week")
        next()
        question(8, of: 9)
        next()
        question(9, of: 9)
        tapButton("No test")
        next()

        expect(app.navigationBars["Your break"])
        expectText("Week by week to the first team training")
        app.navigationBars.buttons["Start the plan"].tap()
        // The last match is today, so the break starts next Monday; the team is back three weeks from today.
        expectText("Starts ")
        revealText("Ends at your first team training on")

        relaunch()
        open(.training)
        openPlans()
        expectText("Starts ")
        tapButton("Change answers")
        expect(app.navigationBars["Plan your break"])
        next()
        tapButton("Rest and keep fit", partly: true)
        question(2, of: 8)
        app.navigationBars.buttons["Back"].tap()
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(app.navigationBars["Plan your break"])

        tapButton("Stop plan")
        expectText("Stop the plan?")
        trainingTapLast("Stop plan")
        expectText("Choose a plan")
    }
}
