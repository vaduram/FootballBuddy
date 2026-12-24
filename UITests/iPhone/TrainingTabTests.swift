import XCTest

/// The Training tab itself: its cards and the start sheet.
final class TrainingTabTests: PhoneTestCase {
    func testStartSheetOpensEveryKind() {
        trainingLaunch()
        expectText("This week")
        tapButton("Start training", partly: true)
        expect(app.navigationBars["Start training"])
        for tile in ["FIFA 11+ warm-up", "Running", "Strength (gym or home)", "Mobility"] {
            expect(button(tile), tile)
        }
        tapButton("Close")
        expectGone(app.navigationBars["Start training"])

        trainingStart("Running")
        expectText("What do you want to improve?")
        back()
        trainingStart("Strength (gym or home)")
        expectText("Body part")
        back()
        trainingStart("Mobility")
        expect(button("Hips", partly: true), "mobility areas")
        back()
        tapButton("Start training", partly: true)
        expect(app.navigationBars["Start training"])
        // The sheet's row is in front of the card with the same name.
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "All trainings"))
        expect(rows.firstMatch)
        rows.allElementsBoundByIndex.last?.tap()
        expect(app.navigationBars["Add a training"])
        back()
        trainingStart("FIFA 11+ warm-up")
        expect(app.navigationBars["FIFA 11+ warm-up"])
    }

    func testCardsOpenTheirScreens() {
        trainingLaunch()
        tapButton("your own runs", partly: true)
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
        tapButton("Team training", partly: true)
        expect(app.navigationBars["Training schedule"])
        back()
        tapButton("Training plan", partly: true)
        expect(app.navigationBars["Training plan"])
        back()
        tapButton("Exercise technique", partly: true)
        expect(app.navigationBars["Exercise technique"])
    }
}
