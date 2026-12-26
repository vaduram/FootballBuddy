import XCTest

/// Match and training: set-up, referee notice, live pages, controls, half time, end, effort and the saved screen.
final class WatchMatchTests: WatchTestCase {
    /// The first line of a half-time tip that is due.
    private var nowLine: XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Now")).firstMatch
    }

    func testSetupStepsChangeTheMatch() {
        launchDemo("start")
        tap(button("2 × 45 min", partly: true))
        tap(button("2 × 45 min", partly: true), "the length on the set-up screen")
        step("setup.halfMinutes", up: true)
        step("setup.halves", up: false)
        tapButton("Done")
        tapButton("Match")
        expect(button("1 × 50 min", partly: true), "the tile shows the new set-up")
    }

    func testStartIsOnTheFirstScreen() {
        launchDemo("startmatch")
        tap(button("FK Dubina", partly: true))
        expectOnScreen(button("Start"))
        expect(button("2 × 45 min", partly: true), "the length, one tap further")
        shot("watch-match-start")
    }

    func testRefereeNoticeBackAndStartOnce() {
        launchDemo("start")
        tap(button("2 × 45 min", partly: true))
        tapButton("Start")
        expectText("Law 4")
        tapButton("Before a league match")
        expectStartScreen()
        // Read once: the next match starts at once.
        tap(button("2 × 45 min", partly: true))
        tapButton("Start")
        expect(element("Elapsed time"), "the match is running")
        expectText("1st half")
    }

    func testRefereeStartButtonStartsTheMatch() {
        launchDemo("referee")
        tapButton("Start the match")
        expectText("1st half")
        let clock = element("Elapsed time")
        expectChange(clock, "value", from: valueText(clock))
    }

    func testMatchFromStartToSaved() {
        launchDemo("live")
        expectText("1st half")
        app.swipeRight()
        expectOnScreen(button("Off the pitch"))
        button("Off the pitch").tap()
        expectOnScreen(button("Back on"))
        button("Back on").tap()
        expectOnScreen(button("Off the pitch"))
        button("Half-time").tap()
        tapButton("Start 2nd half")
        expectText("2nd half")
        app.swipeRight()
        expectOnScreen(button("End"))
        XCTAssertFalse(button("Half-time").exists, "No half time in the last half")
        button("End").tap()
        tapButton("End session")
        expect(effortQuestion)
        tapButton("Save")
        expect(element("Saved"), "the finished screen")
        expectText("Sending to iPhone")
        tapButton("Done")
        expectStartScreen()
    }

    func testEndCanBeCancelled() {
        launchDemo("controls")
        tapButton("End")
        expect(button("End session"))
        closeDialog()
        expectGone(button("End session"))
        expectOnScreen(button("End"))
        XCTAssertFalse(effortQuestion.exists)
    }

    func testTrainingPauseResumeAndSkipEffort() {
        launchDemo("start")
        tap(button("Open session", partly: true))
        expectText("Training")
        app.swipeRight()
        expectOnScreen(button("Pause"))
        XCTAssertFalse(button("Half-time").exists, "Training has no half time")
        button("Pause").tap()
        expectOnScreen(button("Resume"))
        app.swipeLeft()
        expect(element("Paused"))
        app.swipeRight()
        expectOnScreen(button("Resume"))
        button("Resume").tap()
        expectOnScreen(button("Pause"))
        button("End").tap()
        tapButton("End session")
        tapButton("Skip")
        expect(element("Saved"))
        expectText("Training")
        tapButton("Done")
        expectStartScreen()
    }

    func testPausedMatchSaysOffThePitch() {
        launchDemo("liveoff")
        expect(element("Off the pitch"))
        app.swipeRight()
        expectOnScreen(button("Back on"))
        button("Back on").tap()
        expectOnScreen(button("Off the pitch"))
    }

    func testLivePages() {
        launchDemo("live")
        expect(element("Heart rate"))
        expect(element("Distance"))
        app.swipeLeft()
        expectOnScreen(element("Zone 1"))
        app.swipeRight()
        app.swipeRight()
        expectOnScreen(button("End"))
    }

    func testLiveNumbersAndTheSecondPage() {
        launchDemo("live")
        expectOnScreen(element("Fastest sprint"))
        expectOnScreen(element("Sprints"))
        app.swipeUp()
        expectOnScreen(element("Kicks"))
        expectOnScreen(element("Accelerations"))
        expectOnScreen(element("Total time"))
        app.swipeDown()
        expectOnScreen(element("Heart rate"))
    }

    func testHalftimeStartNext() {
        launchDemo("halftime")
        expect(element("Half-time"))
        expect(element("Distance"))
        tapButton("Start 2nd half")
        expectText("2nd half")
    }

    func testHalftimeEndSession() {
        launchDemo("halftime")
        tapButton("End session")
        expect(element("End this session?"))
        XCTAssertFalse(effortQuestion.exists, "The match ends only after the question")
        tapShownButton("End session")
        expect(effortQuestion)
    }

    func testHalftimeTips() {
        launchDemo("halftimetips")
        expectText("Drink, and eat something sweet")
        expectText("easy jogging")
        XCTAssertFalse(nowLine.exists, "The break has just started")
        tapButton("Start 2nd half")
        expectText("2nd half")
        app.terminate()
        launchDemo("halftimenow")
        expect(nowLine, "the warm-up line marked Now")
        expectText("easy jogging")
    }

    func testBreakPromptAccepted() {
        launchDemo("breakprompt")
        expectText("No movement for")
        tapShownButton("Half-time")
        expect(button("Start 2nd half"))
    }

    func testBreakPromptNotNow() {
        launchDemo("breakprompt")
        tapButton("Not now")
        expectGone(button("Not now"))
        expectText("1st half")
    }

    func testEffortWithTheCrown() {
        launchDemo("effort")
        expect(effortQuestion)
        expectText("Estimate from your data")
        let before = valueText(effortQuestion)
        turnCrown()
        expectChange(effortQuestion, "value", from: before)
        tapButton("Save")
        expect(element("Saved"))
    }

    func testSummaryPraisesANewBest() {
        launchDemo("finished")
        expectText("Your fastest yet")
        shot("watch-summary")
    }

    func testFinishedDoneReturnsToStart() {
        launchDemo("finished")
        expect(element("Saved"))
        expectText("Sending to iPhone")
        tapButton("Done")
        expectStartScreen()
    }

    func testSavedOnLowBattery() {
        launchDemo("batterysaved")
        expectText("Battery low")
        expectText("Saved on this watch")
        tapButton("Done")
        expectStartScreen()
    }
}
