import XCTest

/// Fitness tests: choice, instructions, course check, stop dialog, stage entry and results.
final class WatchFitnessTests: WatchTestCase {
    func testChooseStartStopAndCancel() {
        launchDemo("start")
        tapButton("Fitness test")
        tap(button("Submax run", partly: true))
        expectText("Warm up the same 10 minutes")
        tapButton("Cancel")
        tap(button("Submax run", partly: true))
        tapButton("Start")
        expectText("Next: 10 km/h")
        // Nothing to save in the countdown, so no question.
        tapButton("Stop test")
        expectStartScreen()
        tapButton("Fitness test")
        tapButton("Cancel")
        expectStartScreen()
    }

    func testIFTStartAndStopInCountdown() {
        launchDemo("fitnesstest")
        tap(button("30-15 IFT", partly: true))
        expectText("Course: 40 m")
        tapButton("Start")
        expectText("Stage 1")
        tapButton("Stop test")
        expectStartScreen()
    }

    func testCourseCheck() {
        launchDemo("fitnesscourse")
        tapButton("Check the cones with GPS")
        expectText("Stand at the first cone")
        tapButton("I'm at the cone")
        expectText("Walk to the far cone")
        tapButton("I'm at the cone")
        expectText("too imprecise")
        tapButton("Done")
        expectText("Course: 40 m")
    }

    func testCourseResult() {
        launchDemo("fitnessgps")
        expectText("GPS: about 41 m")
        expectText("Looks right")
        tapButton("Done")
        expectText("Course: 40 m")
    }

    func testStopDialogCancelAndDiscard() {
        launchDemo("fitnessrun")
        expectText("Stage 2 of 3")
        expectText("Faster")
        tapButton("Stop test")
        expectText("End the test?")
        tapButton("Cancel")
        expectText("Stage 2 of 3")
        tapButton("Stop test")
        tapButton("Discard")
        expectStartScreen()
    }

    func testSubmaxEndAndSave() {
        launchDemo("fitnessrun")
        tapButton("Stop test")
        tapButton("End and save")
        expectText("Not all stages were run")
        expectText("Saved. It goes to your iPhone")
        tapButton("Done")
        expectStartScreen()
    }

    func testIFTEndAsksForTheStage() {
        launchDemo("fitnessift")
        tapButton("Stop test")
        tapButton("End and save")
        expectText("Last stage completed")
        tapButton("Save")
        // The big number is read out with the unit in words.
        expectText("VIFT 13 kilo")
        tapButton("Done")
        expectStartScreen()
    }

    func testAutomaticEndSave() {
        launchDemo("fitnessend")
        expectText("Test ended at stage 14")
        tapButton("Save")
        expectText("VIFT 14.5 kilo")
        tapButton("Done")
        expectStartScreen()
    }

    func testAutomaticEndChangeStage() {
        launchDemo("fitnessend")
        tapButton("Change")
        expectText("Last stage completed")
        turnCrown(2)
        tapButton("Save")
        expect(button("Done"), "the result")
        XCTAssertFalse(element("VIFT 14.5 kilo", partly: true).exists, "The stage turned on the wheel is the one saved")
    }

    func testStillRunningGoesOn() {
        launchDemo("fitnessend")
        tapButton("Still running")
        expectText("Stage 14")
        expect(button("Stop test"))
    }

    func testSubmaxResult() {
        launchDemo("fitnessdone")
        expectText("corrected for pace")
        expectText("Heart rate fell 31 bpm")
        expectText("chest strap")
        tapButton("Done")
        expectStartScreen()
    }
}
