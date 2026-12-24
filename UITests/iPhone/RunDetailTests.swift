import XCTest

/// A guided run, a run from Apple Health and a combined session: what they show, the effort added later and delete.
final class RunDetailTests: PhoneTestCase {
    private var fourByFour: XCUIElement {
        saMatching(app.buttons, "label BEGINSWITH %@", "4 × 4")
    }

    func testRunShowsItsNumbers() {
        launchDemo("rundetail")
        for text in ["Distance", "Avg speed", "Avg pace", "Top speed", "Avg heart rate", "Max heart rate"] {
            expect(reveal(element(text, partly: true)), text)
        }
        expect(reveal(element("Reps", partly: true)), "Reps")
        expect(reveal(element("Route", partly: true)), "Route")
    }

    func testCombinedRunShowsBothParts() {
        launchDemo("rundetailcombined")
        expectText(" + ")
        expect(reveal(element("Reps", partly: true)), "Reps")
        expect(reveal(element("4 × 4 min")), "the first part's heading")
        expect(reveal(element("Sprints")), "the second part's heading")
    }

    func testEffortIsAddedLater() {
        launchDemo("rundetailhealth")
        expectText("From Apple Health")
        expectText("Effort about 6")
        tapButton("Add effort")
        expect(app.navigationBars["How did it go?"])
        saPlus(1)
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["How did it go?"])
        expectText("Effort 7 · load")
        expectGone(button("Add effort"))
    }

    func testDeleteRunCanBeCancelledAndRemovesIt() {
        launchDemo("sessionsruns")
        tap(app.buttons["sessions.filter.run"])
        tap(fourByFour, "the 4 × 4 run")
        tap(app.buttons["run.delete"])
        saDismissDialog("Delete this run?")
        expect(app.buttons["run.delete"])
        tap(app.buttons["run.delete"])
        tap(app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "Delete run", "run.delete")).firstMatch)
        expect(app.navigationBars["Sessions"])
        expectGone(fourByFour, "the deleted run")
    }

    /// A run opened from the records and deleted there leaves the records, not "Run not found".
    func testDeletingARunFromTheRecordsReturnsToThem() {
        launchDemo("recordsrun")
        expect(app.navigationBars["Personal records"])
        tap(app.buttons["records.area.run"])
        tap(button("Longest run", partly: true))
        tap(app.buttons["run.delete"])
        tap(app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "Delete run", "run.delete")).firstMatch)
        expect(app.navigationBars["Personal records"])
        expectGone(element("Run not found"))
    }
}
