import XCTest

/// Mobility and yoga: areas, whole sets, exercises, the watch and marking done.
final class MobilityTests: PhoneTestCase {
    private func openHips() {
        trainingStart("Mobility")
        tapButton("Hips")
        tapButton("Start")
        expect(app.navigationBars["Hips"])
    }

    func testChoosingOnTheBody() {
        trainingLaunch()
        trainingStart("Mobility")
        tapButton("Back of the thighs")
        trainingExpectSelected(button("Back of the thighs"))
        expectText("The back of the thighs, from moving to holding.")
        let long = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Long")).firstMatch
        tap(long)
        shot("mobility-body")
        tapButton("Start")
        expect(app.navigationBars["Back of the thighs"])
        trainingExpectSelected(app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Long")).firstMatch)
    }

    func testLengthsAndExercisePage() {
        trainingLaunch()
        openHips()
        let long = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Long")).firstMatch
        let short = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Short")).firstMatch
        expect(long)
        tap(long)
        trainingExpectSelected(long)
        tap(short)
        trainingExpectSelected(short)
        tapButton("Leg swings, front and back", partly: true)
        expect(app.navigationBars["Leg swings, front and back"])
        expectText("How")
        reveal(element("Common mistake", partly: true), "common mistake")
        reveal(element("Take care", partly: true), "take care")
        back()
        expect(app.navigationBars["Hips"])
    }

    func testStartOnWatch() {
        trainingLaunch()
        openHips()
        tapButton("Start on watch")
        expectText("open on your watch")
        expect(button("Start again on watch"))
    }

    func testMarkDoneAndUndo() {
        trainingLaunch()
        openHips()
        tapButton("Done")
        expect(app.navigationBars["How did it go?"])
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(app.navigationBars["How did it go?"])
        trainingMarkDone()
        expectText("Logged as an extra")
        back()
        back()
        tapButton("This week", partly: true)
        tapButton("Undo")
        expectGone(button("Undo"))
    }

    func testWholeSets() {
        trainingLaunch()
        trainingOpenLibrary()
        tapButton("Before training, after a match", partly: true)
        expect(app.navigationBars["Whole sets"])
        tapButton("Slow breathing, about 6 breaths a minute.", partly: true)
        expectText("Why it works")
        reveal(button("Start on watch"), "Start on watch")
    }
}
