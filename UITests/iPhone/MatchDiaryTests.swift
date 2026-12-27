import XCTest

/// The match diary: result, setup, minutes, position, counters, rating, enjoyment, note and the two questions.
final class MatchDiaryTests: PhoneTestCase {
    /// The whole diary; a match without one opens on the three short steps.
    private func openDiary() {
        openCard()
        let more = app.navigationBars.buttons["More"]
        if more.exists {
            more.tap()
            expect(app.navigationBars.buttons["Save"])
        }
    }

    private func openCard() {
        tap(button("Match diary", partly: true), "the diary card")
        expect(app.navigationBars["Match diary"])
    }

    /// Taps `value` on one of the 1 to 10 scales.
    private func pick(_ identifier: String, _ value: Int) {
        let scale = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        reveal(scale, identifier)
        scale.coordinate(withNormalizedOffset: CGVector(dx: (Double(value) - 0.5) / 10, dy: 0.8)).tap()
        let shows = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value BEGINSWITH %@", "\(value) "), object: scale)
        XCTAssertEqual(XCTWaiter().wait(for: [shows], timeout: 10), .completed, "\(identifier) is not \(value)")
    }

    func testThreeStepsAfterAMatch() {
        launchEmpty()
        saAddSession("Match")
        tap(saRows("Match, Match").firstMatch)
        openCard()
        tapButton("Add score")
        tapButton("Your team's goals +1")
        tapButton("Your team's goals +1")
        tapButton("Opponent's goals +1")
        shot("after-match-result")
        tapButton("Continue")
        tapButton("Goals +1")
        tapButton("Assists +1")
        shot("after-match-deeds")
        tapButton("Continue")
        // A match added by hand already has its effort, so only the rating is asked.
        let scale = app.descendants(matching: .any).matching(identifier: "aftermatch.rating").firstMatch
        XCTAssertEqual(expect(scale).value as? String, "Not set", "the rating starts empty")
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "aftermatch.effort").firstMatch.exists)
        pick("aftermatch.rating", 8)
        shot("after-match-feeling")
        tapButton("Save")
        expectGone(app.navigationBars["Match diary"])
        reveal(element("2 scored, 1 conceded", partly: true))

        reopenAfterRestart()
        XCTAssertTrue(reveal(app.buttons["Rating 8 of 10"]).isSelected)
    }

    /// Drags the sheet by its title most of the way down.
    private func pullDown() {
        let title = app.navigationBars["Match diary"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        title.press(forDuration: 0.1, thenDragTo: title.withOffset(CGVector(dx: 0, dy: 600)))
    }

    /// A swipe down closes the untouched card, but not one with something entered.
    func testSwipeDownKeepsWhatWasEntered() {
        launchEmpty()
        saAddSession("Match")
        tap(saRows("Match, Match").firstMatch)
        openCard()
        pullDown()
        expectGone(app.navigationBars["Match diary"])
        openCard()
        tapButton("Add score")
        tapButton("Your team's goals +1")
        pullDown()
        expect(app.navigationBars["Match diary"], "the card with a score")
        app.navigationBars.buttons["Later"].tap()
        expectGone(app.navigationBars["Match diary"])
    }

    func testMoreKeepsWhatTheStepsHold() {
        launchEmpty()
        saAddSession("Match")
        tap(saRows("Match, Match").firstMatch)
        openCard()
        tapButton("Add score")
        tapButton("Opponent's goals +1")
        tap(app.navigationBars.buttons["More"])
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Match diary"])
        expectText("0 scored, 1 conceded")
    }

    private func addMatchAndOpenDiary() {
        launchEmpty()
        saAddSession("Match")
        tap(saRows("Match, Match").firstMatch)
        openDiary()
    }

    private func reopenAfterRestart() {
        relaunch()
        open(.sessions)
        tap(saRows("Match, Match").firstMatch)
        openDiary()
    }

    private var answerFields: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(
            format: "placeholderValue == %@ OR label == %@", "A few words (optional)", "A few words (optional)"))
    }

    func testDiaryWithoutARatingStillShowsWhatWasEntered() {
        addMatchAndOpenDiary()
        tap(app.buttons["Add score"])
        saPlus(0, times: 2)
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Match diary"])
        expectText("2 scored, 0 conceded")
        XCTAssertFalse(element("Add minutes, goals", partly: true).exists, "A saved diary does not ask to be added")
    }

    func testResultFormatMinutesGoalsCounterRatingAndNoteAreSaved() {
        addMatchAndOpenDiary()
        saReplace(saField("Team name"), with: "Rovers")
        app.typeText("\n")  // the keyboard would leave only a strip of the page
        tap(app.segmentedControls.buttons["Away"])
        tap(app.buttons["Add score"])
        saPlus(0, times: 2)
        saPlus(1)
        tap(saMatching(app.buttons, "label CONTAINS %@ OR value CONTAINS %@", "11 a side", "11 a side"), "the format menu")
        tap(app.buttons["7 a side"])
        tap(app.segmentedControls.buttons["Friendly"])
        saMinus(2)
        expectText("89 min")
        tap(app.segmentedControls.buttons["Forward"])
        saPlus(3, times: 2)  // goals
        saPlus(4)            // assists
        saPlus(5, times: 3)  // shots on target
        tap(app.buttons["Rating 8 of 10"])
        tap(saMatching(app.buttons, "label ENDSWITH %@", "4 / 5"), "enjoyed 4 of 5")
        saReplace(saField("How did it go?"), with: "Windy")
        tap(app.navigationBars.buttons["Save"])
        expectGone(app.navigationBars["Match diary"])
        for text in ["2 scored, 1 conceded", "Rovers", "Away", "89", "Shots on target, 3", "7 a side", "Friendly", "4 / 5"] {
            expectText(text)
        }

        reopenAfterRestart()
        XCTAssertEqual(saField("Team name").value as? String, "Rovers")
        XCTAssertTrue(app.segmentedControls.buttons["Away"].isSelected)
        expectText("89 min")
        XCTAssertTrue(reveal(app.segmentedControls.buttons["Friendly"]).isSelected)
        XCTAssertTrue(reveal(app.segmentedControls.buttons["Forward"]).isSelected)
        XCTAssertTrue(reveal(app.buttons["Rating 8 of 10"]).isSelected)
        XCTAssertTrue(reveal(saMatching(app.buttons, "label ENDSWITH %@", "4 / 5")).isSelected)
        reveal(saFilled("Windy"), "the note")
    }

    func testGoalkeeperCounters() {
        addMatchAndOpenDiary()
        tap(app.segmentedControls.buttons["Goalkeeper"])
        expectText("Saves")
        expectText("Goals conceded")
        expectGone(element("Shots on target"), "the outfield counter")
        // Without a score: minutes, goals, assists, saves, goals conceded.
        saPlus(3, times: 3)
        saPlus(4, times: 2)
        tap(app.buttons["Rating 6 of 10"])
        tap(app.navigationBars.buttons["Save"])
        expectText("Saves, 3")
        expectText("Goals conceded, 2")
        relaunch()
        open(.sessions)
        tap(saRows("Match, Match").firstMatch)
        expectText("Saves, 3")
        expectText("Goals conceded, 2")
    }

    func testReflectionTagsAndTextAreSaved() {
        addMatchAndOpenDiary()
        tap(app.buttons["Rating 7 of 10"])
        tap(button("Look back", partly: true))
        expectText("What went well?")
        tap(app.buttons.matching(identifier: "Positioning").element(boundBy: 0), "Positioning went well")
        XCTAssertTrue(app.buttons.matching(identifier: "Positioning").element(boundBy: 0).isSelected)
        saReplace(answerFields.element(boundBy: 0), with: "Early runs")
        tap(app.buttons.matching(identifier: "Communication").element(boundBy: 1), "Communication next time")
        // The filled field may have lost its placeholder, so the empty one is the last.
        saReplace(answerFields.element(boundBy: answerFields.count - 1), with: "Call louder")
        tap(app.navigationBars.buttons["Save"])
        for text in ["Positioning", "Early runs", "Communication", "Call louder"] { expectText(text) }

        relaunch()
        open(.sessions)
        tap(saRows("Match, Match").firstMatch)
        for text in ["Positioning", "Early runs", "Communication", "Call louder"] { expectText(text) }
    }

    func testLaterKeepsNothing() {
        addMatchAndOpenDiary()
        tap(app.buttons["Rating 9 of 10"])
        tap(app.navigationBars.buttons["Later"])
        expectGone(app.navigationBars["Match diary"])
        openDiary()
        XCTAssertFalse(reveal(app.buttons["Rating 9 of 10"]).isSelected)
    }
}
