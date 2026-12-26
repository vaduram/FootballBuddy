import XCTest

final class OnboardingTests: PhoneTestCase {
    private func goToHealth() {
        launchEmpty(onboarded: false)
        tapButton("Get started")
        expect(element("Step 1 of 5"))
    }

    private func finishFromClub(allowLookups: Bool) {
        expectText("Where do you play?")
        expect(element("Step 3 of 5"))
        tapButton("Skip for now")
        expect(element("Step 4 of 5"))
        expectText("Weather and pitch lookup")
        tapButton(allowLookups ? "Allow" : "Don't allow")
        expect(element("Step 5 of 5"))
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

    func testAllStepsWithTypedBirthYearAndAllowedLookups() {
        goToHealth()
        expectText("Sleep and heart rate from your watch")
        expectText("Football Buddy keeps your data on your devices.")
        shot("onboarding-health")
        tapButton("Allow")
        expectText("What year were you born?")
        shot("onboarding-birth")
        type("1988", into: app.textFields.firstMatch)
        tapButton("Continue")
        shot("onboarding-club")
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
        goToHealth()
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
        goToHealth()
        tapButton("Skip for now")
        tapButton("Skip for now")
        type("SK Onboarding", into: app.textFields["Your club, as the fixtures write it"])
        app.typeText("\n")
        tapButton("Continue")
        tapButton("Allow")
        shot("onboarding-watch")
        tapButton("Done")
        tapButton("Skip")

        relaunch()
        tmOpenGroup("Club, fixtures and pitches")
        expect(tmRow("Club", "SK Onboarding"), "the club from the onboarding")
    }

    func testTheSleepCardAsksTheNeedOnce() {
        launchDemo("sleepask")
        let question = "How many hours of sleep do you need to feel rested?"
        expectText(question)
        shot("sleep-card-question")
        tapButton("Choose")
        tapButton("Not sure")
        expectGone(element(question))
    }

    func testTourNextBackCloseAndOpenAgain() {
        goToHealth()
        tapButton("Skip for now")
        tapButton("Skip for now")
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
