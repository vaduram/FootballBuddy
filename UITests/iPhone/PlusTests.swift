import XCTest

/// Football Buddy Plus: nothing of it shows while it is not sold; the `plus-` demo screens show the app of a player without it.
final class PlusTests: PhoneTestCase {
    private func locked(_ part: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "plus.locked.\(part)").firstMatch
    }

    private var yearly: XCUIElement { app.buttons["plus.year"] }

    func testNothingIsLockedWhilePlusIsNotSold() {
        launchDemo("score")
        expect(app.descendants(matching: .any).matching(identifier: "readiness.rest").firstMatch)
        XCTAssertFalse(locked("readinessDetail").exists)
        launchDemo("season")
        expectText("Season 20", within: 20)
        XCTAssertFalse(locked("season").exists)
        launchDemo("settings")
        reveal(button("Community", partly: true))
        XCTAssertFalse(button("Football Buddy Plus").exists)
    }

    func testALockedPartOpensTheShopAndClosesAgain() {
        launchDemo("plus-score")
        tap(locked("readinessDetail"))
        expect(yearly)
        shot("plus-shop")
        reveal(app.buttons["plus.code"])
        shot("plus-code")
        tapButton("Close")
        expectGone(yearly)
        expect(locked("readinessDetail"))
    }

    func testTheSeasonNumbersAreLockedBelowTheCard() {
        launchDemo("plus-season")
        reveal(locked("season"))
        shot("plus-season-locked")
    }

    func testLongTrendsAndNewRunsLeadToTheShop() {
        launchDemo("plus-trends")
        tapButton("12 weeks")
        expect(yearly)
        launchDemo("plus-myruns")
        let new = button("Build a run")
        reveal(new)
        tap(new)
        expect(yearly)
    }

    func testALongMobilitySetIsLockedAndTheShortOneIsNot() {
        launchDemo("plus-mobilityset")
        XCTAssertFalse(locked("longMobility").exists)
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Long ·")).firstMatch, "the long set")
        expect(locked("longMobility"))
    }
}
