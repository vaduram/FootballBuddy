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
        expect(reveal(element("Levels")), "the levels")
    }

    func testChallengeSwapCanBeCancelledAndDone() throws {
        launchDemo("challengeswap")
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
        expectGone(swap, "a second swap this month")
    }
}
