import XCTest

/// The card about food and drink after a session.
final class AfterTrainingTests: PhoneTestCase {
    func testCardOnTheSummaryExplainsTheAmounts() {
        launchEmpty()
        saAddSession("Training")
        tap(saRows("Training").firstMatch)
        revealText("After training")
        tap(button("Why these amounts?", partly: true))
        expect(app.navigationBars["Why these amounts"])
        revealText("Sources")
        back()
        expect(app.navigationBars.buttons["Export"])
    }

    func testTheMealsAreOnPlates() {
        launchDemo("aftertraining")
        expect(app.navigationBars["Why these amounts"])
        expectText("cooked")
        shot("food-plates")
        launchDemo("aftertrainingveg")
        expect(app.navigationBars["Why these amounts"])
        XCTAssertFalse(element("chicken", partly: true).exists, "The vegetarian examples leave out meat")
        shot("food-plates-vegetarian")
        launchDemo("todayevening")
        revealText("After the match")
        shot("food-plates-today")
    }

    func testHiddenCardStaysHidden() {
        launchEmpty()
        saAddSession("Training")
        open(.today)
        let card = element("After training", partly: true)
        expect(reveal(card), "the card on Today")
        tapButton("Hide")
        expectGone(card, "the hidden card")
        relaunch()
        expect(app.tabBars.buttons["Today"])
        expectGone(card, "the hidden card after a restart")
    }
}
