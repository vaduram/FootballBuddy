import XCTest

/// The Training tab itself: its week card and its tiles.
final class TrainingTabTests: PhoneTestCase {
    func testTilesOpenEveryKind() {
        trainingLaunch()
        expectText("This week")
        for tile in ["FIFA 11+ warm-up", "Running", "Gym", "Home strength", "Mobility", "All trainings"] {
            expect(button(tile), tile)
        }

        trainingStart("Running")
        expectText("What do you want to improve?")
        back()
        trainingStart("Gym")
        expectText("Body part")
        back()
        trainingStart("Home strength")
        expect(app.navigationBars.firstMatch)
        expectGone(app.navigationBars["Training"], "Training under home strength")
        back()
        trainingStart("Mobility")
        expect(button("Hips", partly: true), "mobility areas")
        back()
        trainingStart("All trainings")
        expect(app.navigationBars["Add a training"])
        back()
        trainingStart("FIFA 11+ warm-up")
        expect(app.navigationBars["FIFA 11+ warm-up"])
    }

    func testTheTilesAsPictures() {
        trainingLaunch()
        expect(button("Running"), "the running tile")
        shot("training-tiles")
        revealText("Exercise technique")
        shot("training-tiles-plan")
        app.terminate()
        start(["-demo", "-screen", "training", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"],
              language: "de", region: "de_DE")
        expect(app.navigationBars["Training"])
        shot("training-tiles-large-german")
    }

    func testTheWeekIsAStripOfSevenDays() {
        trainingLaunch()
        expectText("Monday")
        expectText("Sunday")
        shot("week-strip-training")
        tapButton("This week", partly: true)
        expect(app.navigationBars["Week plan"])
        expectText("Monday")
        shot("week-strip-plan")
    }

    func testCardsOpenTheirScreens() {
        trainingLaunch()
        tapButton("My runs")
        expect(app.navigationBars["Run"])
        back()
        expect(button("Jump test", partly: true), "jump test row")
        expect(button("30 m sprint", partly: true), "sprint test row")
        tapButton("Fitness test", partly: true)
        expect(app.navigationBars["Fitness test"])
        back()
        tapButton("All trainings", partly: true)
        expect(app.navigationBars["Add a training"])
        back()
        trainingOpenSchedule()
        expect(app.navigationBars["Training schedule"])
        back()
        tapButton("Training plan", partly: true)
        expect(app.navigationBars["Training plan"])
        back()
        tapButton("Exercise technique", partly: true)
        expect(app.navigationBars["Exercise technique"])
    }
}
