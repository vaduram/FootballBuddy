import XCTest

/// Achievements and this month's challenges.
final class AchievementsTests: PhoneTestCase {
    func testLevelsAndPastMonths() {
        launchDemo("achievements")
        expect(app.navigationBars["Achievements"])
        expectText("Earned: ")
        tap(button("Past months", partly: true))
        expect(app.navigationBars["Past months"])
        back()
        revealText("Levels")
    }

    func testBadgeAndChallengeTellMoreAfterATap() {
        launchDemo("achievements")
        expect(app.navigationBars["Achievements"])
        tap(app.buttons["challenge.card"].firstMatch, "a challenge")
        shot("achievements-challenges")
        tapButton("First match", partly: true)
        shot("achievements-badge")
        tap(app.navigationBars.buttons["Done"])
    }

    func testChallengeSwapCanBeCancelledAndDone() throws {
        launchDemo("challengeswap")
        tap(app.buttons["challenge.card"].firstMatch, "the closest challenge")
        let swap = button("Swap for another challenge")
        tap(swap, "the swap button")
        let title = saMatching(app.staticTexts, "label BEGINSWITH %@", "Swap for “")
        expect(title, "the question")
        let question = title.label
        saDismissDialog(question)
        expect(swap)

        let new = try XCTUnwrap(question.split(separator: "“").last?.split(separator: "”").first).description
        tap(swap)
        tap(app.buttons["Swap"])
        expect(reveal(element(new, partly: true)), "the new challenge \(new)")
        tap(app.buttons["challenge.card"].firstMatch, "a challenge after the swap")
        expectGone(swap, "a second swap this month")
    }
}
