import XCTest

final class OnboardingTests: PhoneTestCase {
    private func goToPermissions() {
        launchEmpty(onboarded: false)
        tapButton("Get started")
        expectText("Step 1 of 4")
    }

    private func finishFromClub(allowLookups: Bool) {
        expectText("Where do you play?")
        expectText("Step 2 of 4")
        tapButton("Skip for now")
        expectText("Step 3 of 4")
        expectText("Weather and pitch lookup")
        tapButton(allowLookups ? "Allow" : "Don't allow")
        expectText("Step 4 of 4")
        expectText("Your watch")
        tapButton("Done")
    }

    private func expectBirthYear(_ year: String) {
        tmOpenGroup("Profile and zones")
        tap(tmRow("Maximum heart rate"), "maximum heart rate")
        let field = app.textFields["Year of birth"]
        reveal(field)
        tmExpectValue(field, year)
    }

    func testAllFourStepsWithTypedBirthYearAndAllowedLookups() {
        goToPermissions()
        tapButton("Allow")
        let year = app.textFields.firstMatch
        type("1988", into: year)
        tapButton("Continue")
        finishFromClub(allowLookups: true)
        expectText("Page 1 of 8")
        tapButton("Skip")
        expect(app.tabBars.buttons["Today"])
        tmOpenGroup("Health and data")
        tmExpectSwitch("Fill in weather automatically", on: true)

        relaunch()
        expect(app.tabBars.buttons["Today"], "the app, not the onboarding")
        expectBirthYear("1988")
    }

    func testBirthYearOutOfRangeIsNotSavedAndLookupsRefused() {
        goToPermissions()
        tapButton("Allow")
        type("1800", into: app.textFields.firstMatch)
        tapButton("Continue")
        finishFromClub(allowLookups: false)
        tapButton("Skip")
        tmOpenGroup("Health and data")
        tmExpectSwitch("Fill in weather automatically", on: false)
        back()
        expectBirthYear("Year of birth")
    }

    func testClubStepKeepsWhatWasTyped() {
        goToPermissions()
        tapButton("Continue")
        type("SK Onboarding", into: app.textFields["Your club, as the fixtures write it"])
        app.typeText("\n")
        tapButton("Continue")
        tapButton("Allow")
        tapButton("Done")
        tapButton("Skip")

        relaunch()
        tmOpenGroup("Club, fixtures and pitches")
        expect(tmRow("Club", "SK Onboarding"), "the club from the onboarding")
    }

    func testTourNextBackCloseAndOpenAgain() {
        goToPermissions()
        tapButton("Continue")
        finishFromClub(allowLookups: false)
        expect(element("Page 1 of 8"))
        XCTAssertFalse(button("Back").exists, "No Back on the first page")
        tapButton("Next")
        expect(element("Page 2 of 8"))
        expectText("Your training and matches")
        tapButton("Back")
        expect(element("Page 1 of 8"))
        for page in 2...8 {
            tapButton("Next")
            expect(element("Page \(page) of 8"))
        }
        expectText("Three first steps")
        tapButton("Let's go")
        expectGone(element("Page 8 of 8"))
        tmOpenGroup("About the app")
        tapButton("App tour")
        expect(element("Page 1 of 8"))
        tapButton("Skip")
        expectGone(element("Page 1 of 8"))
        expect(app.navigationBars["About the app"])
    }
}

final class KickNoticeTests: PhoneTestCase {
    private func answer(_ title: String, collecting: Bool) {
        launchDemo("kickconsent")
        expectText("Kick data while we test")
        tapButton(title)
        expectGone(element("Kick data while we test"))
        tmOpenGroup("Watch and match")
        tmExpectSwitch("Collect kick data", on: collecting)
    }

    func testKickNoticeKeepsCollecting() {
        answer("OK", collecting: true)
    }

    func testKickNoticeTurnsCollectingOff() {
        answer("Turn off", collecting: false)
    }
}
