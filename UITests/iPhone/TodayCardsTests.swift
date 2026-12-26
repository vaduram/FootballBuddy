import XCTest

final class TodayCardsTests: PhoneTestCase {
    func testDayPartsChangeTheHeadingAndTheOrder() {
        for (screen, chip) in [("today", "Morning"), ("todayday", "During the day"), ("todayevening", "Evening")] {
            launchDemo(screen)
            expect(app.staticTexts[chip], "day part \(chip)")
            expect(app.staticTexts["Now"], "the floor of what matters now")
            shot("daypart-\(screen)")
            revealText("How you are")
            shot("daypart-\(screen)-state")
            revealText("Later")
            shot("daypart-\(screen)-later")
            app.terminate()
        }
    }

    func testTheEveningKeepsThePlanInARowThatOpens() {
        launchDemo("todayevening")
        tapButton("Plan for today", partly: true)
        reveal(button("Week plan"))
        shot("later-plan-open")
    }

    func testReadinessCardOpensItsDetailAndExplanations() {
        launchDemo("today")
        tapButton("Football readiness", partly: true)
        expect(app.navigationBars["Football readiness"])
        tapButton("About Readiness")
        expect(app.navigationBars.buttons["Done"])
        app.navigationBars.buttons["Done"].tap()
        tapButton("Measure morning HRV with a chest strap")
        expect(app.navigationBars["Morning HRV"])
        tapButton("Close")
        expectGone(app.navigationBars["Morning HRV"])
        back()
        expect(element("Morning"), "back on Today")
    }

    func testReadinessWhyFoldsWhatIsFine() {
        launchDemo("score")
        expect(app.navigationBars["Football readiness"])
        shot("readiness-why")
        tap(app.buttons["readiness.headline"], "the line beside the ring")
        revealText("Each sign is compared with your own usual values")
        shot("readiness-why-open")
    }

    func testHowReadinessAndLoadWork() {
        launchEmpty()
        tapButton("How readiness and load work")
        expect(app.navigationBars["How it works"])
        tapButton("Training load", partly: true)
        expectText("Training load")
        back()
        expect(app.navigationBars["How it works"])
    }

    func testWarmUpDoneCountsAndStays() {
        launchEmpty()
        tapButton("FIFA 11+ warm-up", partly: true)
        expect(app.navigationBars["FIFA 11+ warm-up"])
        tapButton("Close")
        expect(button("0 of 2 this week", partly: true), "closing records nothing")
        tapButton("FIFA 11+ warm-up", partly: true)
        tapButton("Done")
        expect(button("1 of 2 this week", partly: true))

        relaunch()
        expect(button("1 of 2 this week", partly: true))
    }

    func testWarmUpModesAndLevel() {
        launchEmpty()
        tapButton("FIFA 11+ warm-up", partly: true)
        tmPick("Level for part 2", "Level 2")
        tapButton("Done")
        tapButton("FIFA 11+ warm-up", partly: true)
        expect(tmRow("Level for part 2", "Level 2"), "the level is kept")
        tap(tmRow("When"), "warm-up mode")
        tap(button("Before a match", partly: true))
        expectGone(tmRow("Level for part 2"), "no level before a match")
    }

    func testNextMatchByHandSetImportantAndClear() {
        launchEmpty()
        tapButton("Set date")
        expect(button("Clear next match"))
        tmFlip("Important match")
        tmExpectSwitch("Important match", on: true)

        relaunch()
        reveal(button("Clear next match"))
        tmExpectSwitch("Important match", on: true)
        tapButton("Clear next match")
        expect(button("Set date"))
        relaunch()
        reveal(button("Set date"))
    }

    func testNextMatchCardOpensFixtures() {
        launchDemo("today")
        tapButton("Next match", partly: true)
        expect(app.navigationBars["Fixtures"])
    }

    func testEmptyNextMatchOpensClub() {
        launchEmpty()
        tapButton("Load your club's fixtures")
        expect(app.navigationBars["Club & fixtures"])
    }

    func testWidgetsDrawOnePictureEach() {
        launchDemo("widgets")
        expectText("usual")
        shot("widgets-pictures")
    }

    func testPlanCardOpensTheWeekPlan() {
        launchDemo("today")
        tapButton("Week plan")
        expect(app.navigationBars["Week plan"])
        back()
        tapButton("About Suggested today")
        expect(app.navigationBars.buttons["Done"])
    }

    func testBedtimeReminderSwitch() {
        launchDemo("bedtime")
        expect(app.navigationBars["Sleep plan"])
        tmExpectSwitch("Evening reminder", on: true)
        tmFlip("Evening reminder")
        tmExpectSwitch("Evening reminder", on: false)
    }

    func testWelcomeBackCloses() {
        launchDemo("welcomeback")
        expectText("Welcome back")
        tapButton("Close")
        expectGone(element("Welcome back"))
    }

    func testMatchDayOfferTurnOn() {
        launchDemo("matchdayoffer")
        tapButton("Turn on")
        expectText("Match-day steps")
    }

    func testMatchDayOfferDismiss() {
        launchDemo("matchdayoffer")
        tapButton("Don't ask again")
        expectGone(button("Turn on"))
        XCTAssertFalse(element("Match-day steps").exists)
    }

    func testMatchDayCardBeforeKickoff() {
        launchDemo("matchdaykickoff")
        expectText("in 1 h 0 min")
        XCTAssertFalse(app.staticTexts["Later"].exists, "Before a match the day keeps one column")
        shot("match-day-board")
        revealText("Match-day steps")
        revealText("Cue word: Calm")
        shot("match-day-axis")
        revealText("Goal: Look up before every pass")
        revealText("Cue word: Calm")
        tapButton("Edit my routine, goal and cue word")
        expect(app.navigationBars["Match day: my words"])
        tmReplace(app.textFields["e.g. Calm"], with: "Brave")
        tapButton("Done")
        revealText("Cue word: Brave")
    }

    func testMatchDayMorningAfterTheCheckInOpensTheWords() {
        launchDemo("matchdaymorning")
        expectText("in 5 h 0 min")
        shot("match-day-morning")
        revealText("Eat a meal 3–4 hours before kickoff.")
        shot("match-day-morning-axis")
        XCTAssertFalse(button("Start with the morning check-in.").exists, "The demo has answered this morning")
        tapButton("Edit my routine, goal and cue word")
        expect(app.navigationBars["Match day: my words"])
    }
}

final class HRVTests: PhoneTestCase {
    func testWithoutAStrapTheMeasurementDoesNotStart() {
        launchDemo("hrv")
        expect(app.navigationBars["Morning HRV"])
        tapButton("Start 2.5 min measurement", partly: true)
        expectText("Connect the chest strap first.")
        tmDismissDialog()
        tapButton("What is HRV and why measure it?")
        expect(app.navigationBars.buttons["Done"])
        app.navigationBars.buttons["Done"].tap()
        tapButton("Close")
        expectGone(app.navigationBars["Morning HRV"])
    }

    func testCountdownCancelAndStartNow() {
        launchDemo("hrvauto")
        expectText("The measurement starts by itself in")
        tapButton("Cancel")
        expect(button("Start 2.5 min measurement", partly: true))
        tap(button("Start 2.5 min measurement", partly: true))
        expectText("Settle down")
        tapButton("Close")
        expectGone(app.navigationBars["Morning HRV"])
    }
}
