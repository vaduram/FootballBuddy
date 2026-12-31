import XCTest

final class ProfileSettingsTests: PhoneTestCase {
    func testPositionFootAndReferenceValuesStay() {
        launchEmpty()
        tmOpenGroup("Profile and zones")
        tmPick("Position", "Goalkeeper")
        tmPick("Stronger foot", "Left")
        tmPick("Values from", "Women's football")

        relaunch()
        tmOpenGroup("Profile and zones")
        expect(tmRow("Position", "Goalkeeper"))
        expect(tmRow("Stronger foot", "Left"))
        expect(tmRow("Values from", "Women's football"))
    }

    func testSpeedZonesModeAndSprintDurationStay() {
        launchEmpty()
        tmOpenGroup("Profile and zones")
        tap(tmRow("Speed zones"), "speed zones")
        tmExpectSelected(button("Standard"))
        tapButton("Personal")
        tmExpectSelected(button("Personal"))
        tmStep("zones.sprintDuration")
        expectText("2.5 s")

        relaunch()
        tmOpenGroup("Profile and zones")
        expect(tmRow("Speed zones", "Personal"))
        tap(tmRow("Speed zones"), "speed zones")
        tmExpectSelected(button("Personal"))
        revealText("2.5 s")
    }

    func testCustomMaximumHeartRateIsValidatedAndStays() {
        launchEmpty()
        tmOpenGroup("Profile and zones")
        tap(tmRow("Maximum heart rate"), "maximum heart rate")
        tapButton("From a lab or field test", partly: true)
        tmExpectSelected(button("From a lab or field test", partly: true))
        let field = app.textFields["bpm"]
        reveal(field)
        tmReplace(field, with: "205")
        revealText("Zones at 205 bpm")

        relaunch()
        tmOpenGroup("Profile and zones")
        expect(tmRow("Maximum heart rate", "205 bpm"))
        tap(tmRow("Maximum heart rate"), "maximum heart rate")
        tmReplace(app.textFields["bpm"], with: "250")
        back()
        expect(tmRow("Maximum heart rate", "205 bpm"), "250 is refused")
    }

    func testBirthYearAndZoneModeStay() {
        launchEmpty()
        tmOpenGroup("Profile and zones")
        tap(tmRow("Maximum heart rate"), "maximum heart rate")
        type("1990", into: app.textFields["Year of birth"])
        tapButton("% of reserve")
        tmExpectSelected(button("% of reserve"))

        relaunch()
        tmOpenGroup("Profile and zones")
        tap(tmRow("Maximum heart rate"), "maximum heart rate")
        tmExpectValue(app.textFields["Year of birth"], "1990")
        reveal(button("% of reserve"))
        tmExpectSelected(button("% of reserve"))
    }
}

final class WatchSettingsTests: PhoneTestCase {
    private let switches = ["Half-time tips on the watch", "I play for fun", "Match day card",
                            "Help improve rep counting"]

    func testEverySwitchStays() {
        launchEmpty()
        tmOpenGroup("Watch and match")
        for label in switches {
            tmFlip(label)
            tmExpectSwitch(label, on: true)
        }
        relaunch()
        tmOpenGroup("Watch and match")
        for label in switches {
            tmExpectSwitch(label, on: true)
        }
    }

    func testSwitchesThatStartOnStayOff() {
        launchEmpty()
        tmOpenGroup("Watch and match")
        for label in ["Lock the watch screen during activities", "Open the gym session on the watch", "Collect kick data"] {
            tmExpectSwitch(label, on: true)
            tmFlip(label)
            tmExpectSwitch(label, on: false)
        }
        relaunch()
        tmOpenGroup("Watch and match")
        tmExpectSwitch("Lock the watch screen during activities", on: false)
        tmExpectSwitch("Open the gym session on the watch", on: false)
        tmExpectSwitch("Collect kick data", on: false)
    }

    func testHalfLengthAndHalfLengthByFormat() {
        launchEmpty()
        tmOpenGroup("Watch and match")
        tmStep("settings.halfLength")
        expectText("50 min")
        tapButton("Half length by format", partly: true)
        tmStep("settings.half.7", up: false)
        expectText("45 min")

        relaunch()
        tmOpenGroup("Watch and match")
        expectText("50 min")
        tapButton("Half length by format", partly: true)
        tapButton("One length for all formats")
        expectGone(button("One length for all formats"))
    }

    func testMatchDayWordsStay() {
        launchEmpty()
        tmOpenGroup("Watch and match")
        tapButton("My routine, goal and cue word")
        type("Tape the ankle", into: app.textViews["matchday.routine"])
        type("Scan early", into: app.textFields["e.g. Look up before every pass"])
        type("Calm", into: app.textFields["e.g. Calm"])
        back()

        relaunch()
        tmOpenGroup("Watch and match")
        tapButton("My routine, goal and cue word")
        tmExpectValue(app.textViews["matchday.routine"], "Tape the ankle")
        tmExpectValue(app.textFields["e.g. Look up before every pass"], "Scan early")
        tmExpectValue(app.textFields["e.g. Calm"], "Calm")
    }
}

final class ReminderSettingsTests: PhoneTestCase {
    func testReminderSwitchesAndCheckInTimeStay() {
        launchEmpty()
        tmOpenGroup("Reminders and check-in")
        tmFlip("Morning check-in")
        tmExpectSwitch("Morning check-in", on: true)
        // The demo's nights end at 6:50, so the app offers seven o'clock by itself.
        expectText("07:00")
        tapButton("About When it rings")
        expectText("Follows when you usually wake up")
        app.navigationBars.buttons["Done"].tap()
        tmStep("settings.checkInTime")
        expectText("08:00")
        for label in ["FIFA 11+ on training days", "Bedtime"] {
            tmFlip(label)
            tmExpectSwitch(label, on: true)
        }
        for label in ["Weekly review", "Missed training days"] {
            tmFlip(label)
            tmExpectSwitch(label, on: false)
        }

        relaunch()
        tmOpenGroup("Reminders and check-in")
        tmExpectSwitch("Morning check-in", on: true)
        expectText("08:00")
        tmExpectSwitch("FIFA 11+ on training days", on: true)
        expect(tmRow("Team training", "Not set"))
        tmExpectSwitch("Bedtime", on: true)
        tmExpectSwitch("Weekly review", on: false)
        tmExpectSwitch("Missed training days", on: false)
    }

    func testReminderDayShowsWhenEachRingsAndTheCountsAreOneBar() {
        launchDemo("remindercounts")
        expectText("Reacted to")
        shot("reminders-counts")
        tapButton("About Reminders")
        expectText("comes half as often")
        app.navigationBars.buttons["Done"].tap()

        launchEmpty()
        tmOpenGroup("Reminders and check-in")
        tmFlip("Morning check-in")
        tmFlip("Bedtime")
        expect(app.descendants(matching: .any)["reminders.axis"], "the day with its reminders")
        shot("reminders-day")
    }

    func testCheckInSwitchesStay() {
        launchEmpty()
        tmOpenGroup("Reminders and check-in")
        let labels = ["Habit questions", "Yesterday evening: cold water and sauna", "Cycle mark"]
        for label in labels {
            tmFlip(label)
            tmExpectSwitch(label, on: true)
        }
        relaunch()
        tmOpenGroup("Reminders and check-in")
        for label in labels {
            tmExpectSwitch(label, on: true)
        }
    }
}

final class BodySettingsTests: PhoneTestCase {
    func testBodyMeasurementSwitchesStay() {
        launchEmpty()
        // Body fat and lean mass are offered only to a known adult.
        tmOpenGroup("Profile and zones")
        tap(tmRow("Maximum heart rate"), "maximum heart rate")
        type("1990", into: app.textFields["Year of birth"])
        back()
        back()
        tmOpenGroup("Body, nutrition and pain")
        tmFlip("Body measurements")
        tmExpectSwitch("Body measurements", on: true)
        tmFlip("Body fat and lean mass")
        tmFlip("Include in backups")

        relaunch()
        tmOpenGroup("Body, nutrition and pain")
        tmExpectSwitch("Body measurements", on: true)
        tmExpectSwitch("Body fat and lean mass", on: true)
        tmExpectSwitch("Include in backups", on: true)
    }

    func testNutritionSettingsStay() {
        launchEmpty()
        tmOpenGroup("Body, nutrition and pain")
        tmExpectSwitch("After-training card", on: true)
        tmPick("Approximate body mass", "about 75 kg")
        tmFlip("Include body mass in backups")
        tmFlip("Vegetarian examples")

        relaunch()
        tmOpenGroup("Body, nutrition and pain")
        tmExpectSwitch("After-training card", on: true)
        expect(tmRow("Approximate body mass", "about 75 kg"))
        tmExpectSwitch("Include body mass in backups", on: true)
        tmExpectSwitch("Vegetarian examples", on: true)
        tmFlip("After-training card")
        expectGone(tmRow("Approximate body mass"))

        relaunch()
        tmOpenGroup("Body, nutrition and pain")
        tmExpectSwitch("After-training card", on: false)
    }
}

final class DataSettingsTests: PhoneTestCase {
    func testHealthAndWeatherSwitchesStay() {
        launchEmpty()
        tmOpenGroup("Health and data")
        for label in ["Save effort to Health", "Fill in weather automatically"] {
            tmExpectSwitch(label, on: true)
            tmFlip(label)
            tmExpectSwitch(label, on: false)
        }
        relaunch()
        tmOpenGroup("Health and data")
        tmExpectSwitch("Save effort to Health", on: false)
        tmExpectSwitch("Fill in weather automatically", on: false)
    }

    func testSleepNeedAndShiftWorkStay() {
        launchEmpty()
        tmOpenGroup("Health and data")
        tap(tmRow("Sleep"), "sleep settings")
        tap(button("Not sure", partly: true), "sleep need picker")
        tap(button("8 h 0 min"))
        tmFlip("I work shifts")
        tmExpectSwitch("I work shifts", on: true)

        relaunch()
        tmOpenGroup("Health and data")
        expect(tmRow("Sleep", "8 h 0 min"))
        tap(tmRow("Sleep"), "sleep settings")
        tmExpectSwitch("I work shifts", on: true)
    }

    func testHealthSourcesChoiceStays() {
        launchEmpty()
        tmOpenGroup("Health and data")
        tap(tmRow("Health data sources", "Automatic"), "health sources")
        tmPick("Use", "Apple Watch")

        relaunch()
        tmOpenGroup("Health and data")
        expect(tmRow("Health data sources", "Chosen"))
    }

    func testNothingToShareSaysWhy() {
        launchEmpty()
        tmOpenGroup("Health and data")
        tapButton("Prepare all recordings for sharing")
        expectText("There is no recording yet.")
    }

    func testRecordingConsentGiveAndWithdraw() {
        launchDemo("consent")
        expect(app.navigationBars["Share recordings"])
        tapButton("I agree to share these recordings", partly: true)
        tmExpectSelected(button("I agree to share these recordings", partly: true))
        tapButton("Close")
        revealText("Consent to share recordings")
        tapButton("Withdraw consent")
        expectGone(button("Withdraw consent"))
    }
}

final class WatchScreenSettingsTests: PhoneTestCase {
    func testRemovedAndAddedFieldsStay() {
        launchEmpty()
        tmOpenGroup("Watch and match")
        tapButton("Watch screen")
        tap(button("Hide: Sprints"), "hide sprints")
        reveal(button("Add: Sprints"), "sprints are hidden")
        tapButton("Run")
        tap(button("Add: Sprints"), "add sprints to the run")
        reveal(button("Hide: Sprints"), "sprints are shown")

        relaunch()
        tmOpenGroup("Watch and match")
        tapButton("Watch screen")
        reveal(button("Add: Sprints"), "still hidden in a match")
        tapButton("Run")
        reveal(button("Hide: Sprints"), "still shown in a run")
    }
}
