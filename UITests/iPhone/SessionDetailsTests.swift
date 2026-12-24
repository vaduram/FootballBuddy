import XCTest

/// Details of a session: every field edited, saved and read back after a restart; delete with cancel and confirm.
final class SessionDetailsTests: PhoneTestCase {
    func testEveryFieldIsSaved() {
        launchEmpty()
        saAddSession("Training")
        tap(saRows("Training").firstMatch)
        tap(button("Details · effort 5", partly: true))
        expect(app.navigationBars["Details"])

        tap(app.segmentedControls.buttons["Match"])
        saReplace(saField("Name"), with: "Cup final")
        saReplace(saField("Team name"), with: "Rovers")
        tap(app.buttons["Add score"])
        saPlus(0, times: 2)
        saPlus(1)
        tap(app.buttons["Effort 9, Very hard"])
        saFlip("Hard day outside football")
        saReplace(saField("How did it go?"), with: "Felt good")
        tap(app.navigationBars.buttons["Save"])

        expectText("Cup final")
        expect(button("Details · effort 9", partly: true))
        relaunch()
        open(.sessions)
        let row = saRows("Cup final, Match").firstMatch
        expect(row, "the renamed match")
        XCTAssertTrue((row.value as? String)?.contains("2 scored, 1 conceded") == true, "score: \(String(describing: row.value))")
        tap(row)
        tap(button("Details · effort 9", partly: true))
        expect(app.segmentedControls.buttons["Match"])
        XCTAssertTrue(app.segmentedControls.buttons["Match"].isSelected)
        XCTAssertEqual(saField("Name").value as? String, "Cup final")
        XCTAssertEqual(saField("Team name").value as? String, "Rovers")
        XCTAssertTrue(reveal(app.buttons["Effort 9, Very hard"]).isSelected)
        XCTAssertEqual(reveal(app.switches["Hard day outside football"]).value as? String, "1")
        reveal(saFilled("Felt good"), "the note")
    }

    func testPitchAndDrinkAreSaved() {
        launchDemo("details")
        expect(app.navigationBars["Details"])
        let menu = saMatching(app.descendants(matching: .any), "(elementType == 9 OR elementType == 14) AND (label CONTAINS %@ OR value CONTAINS %@)",
                              "Home ground", "Home ground")
        tap(menu, "the pitch menu")
        trainingMenuItem("Guess from track")
        tap(saMatching(app.buttons, "label CONTAINS %@ OR value CONTAINS %@", "Guess from track", "Guess from track"), "the pitch menu")
        trainingMenuItem("Home ground")
        expectText("Drank during the session")
        saPlus(app.buttons.matching(NSPredicate(format: "identifier ENDSWITH %@ OR label ENDSWITH %@", "Increment", "Increment")).count - 1,
               times: 3)
        expectText("0.3")
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Details"])
        tap(button("Details", partly: true))
        expect(app.navigationBars["Details"])
        expect(reveal(saMatching(app.buttons, "label CONTAINS %@ OR value CONTAINS %@", "Home ground", "Home ground")), "the saved pitch")
        expectText("0.3")
    }

    func testDeleteCanBeCancelledAndRemovesEverywhere() {
        launchEmpty()
        saAddSession("Training")
        open(.today)
        expect(reveal(element("After training", partly: true)), "the card after the session")
        open(.form)
        tap(button("Personal records", partly: true))
        tap(app.buttons["records.area.training"])
        expectText("Longest training")

        open(.sessions)
        tap(saRows("Training").firstMatch)
        tap(button("Details", partly: true))
        tapButton("Delete session")
        saDismissDialog("Delete this session?")
        expect(app.navigationBars["Details"])
        tapButton("Delete session")
        tap(app.buttons["Delete"])
        expect(app.navigationBars["Sessions"])
        expectText("No sessions yet")

        for restarted in [false, true] {
            if restarted { relaunch() }
            open(.sessions)
            expectText("No sessions yet")
            open(.today)
            expectGone(element("After training", partly: true), "the card of the deleted session")
            open(.form)
            // Before the restart the Form tab still shows the records it was left on.
            if restarted {
                tap(button("Personal records", partly: true))
                tap(app.buttons["records.area.training"])
            }
            expectText("Records appear after your first recorded training.")
            expectGone(element("Longest training", partly: true), "the record of the deleted session")
        }
    }
}
