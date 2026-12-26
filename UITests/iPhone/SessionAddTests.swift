import XCTest

/// The + of the Sessions tab: a session without the watch, a match, the pain log, the gym builder and the import.
final class SessionAddTests: PhoneTestCase {
    func testSessionWithKindStartLengthAndEffortIsSaved() throws {
        launchEmpty()
        open(.sessions)
        saAddMenu("Session without the watch")
        tap(app.segmentedControls.buttons["Match"])

        let before = try XCTUnwrap(Calendar.current.date(byAdding: .month, value: -1, to: Date()))
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "MMMM"
        let day = "15 \(formatter.string(from: before))"
        tap(app.datePickers.firstMatch.buttons.element(boundBy: 0), "the start date")
        tap(app.buttons["Previous Month"])
        tap(saMatching(app.buttons, "label CONTAINS %@", day), day)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()

        saPlus(0, times: 2)
        expectText("100 min")
        tap(saMatching(app.buttons, "label CONTAINS %@ OR value CONTAINS %@", "5 · Hard", "5 · Hard"), "the effort menu")
        tap(app.buttons["8 · Very hard"])
        tap(app.navigationBars.buttons["Save"])

        let row = saRows("Match, Match")
        expect(row.firstMatch, "the added match")
        XCTAssertTrue((row.firstMatch.value as? String)?.contains(day) == true, "start: \(String(describing: row.firstMatch.value))")

        relaunch()
        open(.sessions)
        expect(row.firstMatch, "the added match after a restart")
        XCTAssertTrue((row.firstMatch.value as? String)?.contains(day) == true, "start: \(String(describing: row.firstMatch.value))")
        tap(row.firstMatch)
        tap(button("Details · effort 8", partly: true))
        expectText("800")  // load: effort 8 × 100 minutes
    }

    func testCancelAddsNothing() {
        launchEmpty()
        open(.sessions)
        saAddMenu("Session without the watch")
        tap(app.navigationBars.buttons["Cancel"])
        expectGone(app.navigationBars["Session without the watch"])
        expectText("Your first match will show up here")
    }

    func testMatchFromTheMenuIsKept() {
        launchEmpty()
        open(.sessions)
        saAddMenu("Add match")
        expect(app.navigationBars["Add match"])
        type("Rovers", into: saField("Opponent"))
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Add match"])
        expect(button("Rovers", partly: true), "the next match on the schedule row")
        relaunch()
        open(.sessions)
        tap(button("Match schedule", partly: true))
        expectText("Rovers")
    }

    func testGoallessDrawIsSaved() {
        launchEmpty()
        saAddSession("Match")
        let row = saRows("Match, Match").firstMatch
        tap(row, "the added match")
        tap(button("Details", partly: true))
        tap(app.buttons["Add score"])
        tap(app.navigationBars.buttons["Save"])
        back()
        expect(saMatching(app.buttons, "value CONTAINS %@", "0 scored, 0 conceded"), "0:0 on the row")
        relaunch()
        open(.sessions)
        expect(saMatching(app.buttons, "value CONTAINS %@", "0 scored, 0 conceded"), "0:0 after a restart")
    }

    func testPainLogOpens() {
        launchEmpty()
        open(.sessions)
        saAddMenu("Log pain")
        tapButton("Not now")
        expectGone(button("I agree"), "the pain log consent")
        saAddMenu("Log pain")
        tapButton("I agree")
        expectText("Where does it hurt?")
        tap(app.navigationBars.buttons["Cancel"])
        expectGone(element("Where does it hurt?"))
    }

    func testGymBuilderOpens() {
        launchEmpty()
        open(.sessions)
        saAddMenu("Build a session")
        expect(app.navigationBars["Gym sessions"])
    }

    func testImportOpensTheFilePickerAndCanBeCancelled() {
        launchEmpty()
        open(.sessions)
        saAddMenu("Import from another watch")
        let close = saMatching(app.buttons, "label == %@ OR label == %@", "Cancel", "Close")
        expect(close, "the file picker")
        close.tap()
        expectGone(close, "the file picker")
        expect(app.navigationBars["Sessions"])
        expectText("Your first match will show up here")
    }
}

/// The match schedule behind the Sessions tab.
final class FixtureEditTests: PhoneTestCase {
    private func openSchedule() {
        open(.sessions)
        tap(button("Match schedule", partly: true))
        expect(app.navigationBars["Fixtures"])
    }

    private func addMatch(_ opponent: String) {
        tap(app.navigationBars.buttons["Add match"])
        type(opponent, into: saField("Opponent"))
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Add match"])
    }

    func testMatchIsAddedEditedAndDeleted() {
        launchEmpty()
        openSchedule()
        addMatch("Rovers")
        tap(button("Rovers", partly: true))
        saReplace(saField("Opponent"), with: "United")
        tap(app.navigationBars.buttons["Save"])
        expect(button("United", partly: true))
        expectGone(element("Rovers", partly: true))

        relaunch()
        openSchedule()
        button("United", partly: true).swipeLeft()
        tap(app.buttons["Delete"])
        expectText("No fixtures yet.")
        leaveApp()
        relaunch()
        openSchedule()
        expectText("No fixtures yet.")
    }

    func testMatchIsDeletedInItsEditor() {
        launchEmpty()
        openSchedule()
        addMatch("Rovers")
        tap(button("Rovers", partly: true))
        tapButton("Delete match")
        expectText("No fixtures yet.")
    }

    func testSaveNeedsAnOpponent() {
        launchEmpty()
        openSchedule()
        tap(app.navigationBars.buttons["Add match"])
        tap(app.navigationBars.buttons["Save"])
        expectText("Fill in the opponent, or turn on the weekly repeat.")
    }
}
