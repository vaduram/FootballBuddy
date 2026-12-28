import XCTest

final class PlayerCardTests: PhoneTestCase {
    func testNameOnTheCardStays() {
        launchEmpty()
        open(.me)
        tap(app.buttons["me.playerCard"], "the player card")
        expect(app.navigationBars["Player card"])
        type("Testovic", into: app.textFields["Name on card"])
        tap(app.navigationBars.buttons["Done"], "Done")
        expect(element("Testovic", partly: true))

        relaunch()
        open(.me)
        expect(element("Testovic", partly: true))
        tap(app.buttons["me.playerCard"], "the player card")
        reveal(app.textFields["Name on card"])
        tmExpectValue(app.textFields["Name on card"], "Testovic")
    }

    func testCompareLevelsOpens() {
        launchEmpty()
        open(.me)
        tapButton("Levels")
        expectText("How demanding is your competition")
    }
}

final class BackupAndDeleteTests: PhoneTestCase {
    private func openData() {
        tmOpenGroup("Health and data")
    }

    func testBackUpMakesAFileToShare() {
        launchEmpty()
        openData()
        tapButton("Back up all data")
        expect(button("Share backup (0 sessions)", partly: true))
        revealText("Last backup")
    }

    func testRestoreSheetCancel() {
        launchDemo("backup")
        expect(app.navigationBars["Restore backup"])
        expectText("Made on")
        tap(app.navigationBars.buttons["Cancel"], "Cancel")
        expectGone(app.navigationBars["Restore backup"])
    }

    func testRestoreSheetRestore() {
        launchDemo("backup")
        tapButton("Use the backup's settings")
        tap(app.navigationBars.buttons["Restore"], "Restore")
        expectGone(app.navigationBars["Restore backup"])
    }

    private func enterData() {
        tapButton("Start the morning check-in")
        tmAnswerCheckIn()
        tapButton("Save")
        tmOpenGroup("Club, fixtures and pitches")
        tap(tmRow("Fixtures"), "fixtures")
        tap(app.navigationBars.buttons["Add match"], "Add match")
        type("FK Smazat", into: app.textFields["Opponent"])
        tap(app.navigationBars.buttons["Save"], "Save")
        expect(button("FK Smazat", partly: true))
        back()
        back()
    }

    private func expectData(kept: Bool) {
        open(.today)
        expect(button(kept ? "Edit the morning check-in" : "Start the morning check-in"))
    }

    func testDeleteAllCancelKeepsEverything() {
        launchEmpty()
        enterData()
        openData()
        tapButton("Delete all data")
        expect(app.navigationBars["Delete all your data?"])
        tapButton("Hold to delete")
        expect(app.navigationBars["Delete all your data?"], "a tap alone deletes nothing")
        tap(app.navigationBars.buttons["Cancel"], "Cancel")
        expectData(kept: true)
    }

    func testDeleteAllByHolding() {
        launchEmpty()
        enterData()
        openData()
        tapButton("Delete all data")
        let hold = button("Hold to delete")
        expect(hold)
        hold.press(forDuration: 2.5)
        expectGone(app.navigationBars["Delete all your data?"])
        expectData(kept: false)

        relaunch()
        expectData(kept: false)
    }
}

final class CommunityTests: PhoneTestCase {
    func testSharedProfileLeagueAndFriends() {
        launchDemo("community")
        expectText("#MartinV")
        tapButton("Compare in your competition")
        tapButton("#PetrK", partly: true)
        expect(app.navigationBars["#PetrK"])
        back()
        back()
        tapButton("Friends")
        expect(app.navigationBars["Friends"])
    }

    func testReportBlockAndUnblockAPlayer() {
        launchDemo("community")
        tapButton("Compare in your competition")
        tapButton("#PetrK", partly: true)
        tapButton("More")
        tapButton("Report")
        tapButton("Offensive name")
        expectText("Thanks, the report was sent.")
        tapButton("More")
        tapButton("Block")
        expectGone(app.navigationBars["#PetrK"])
        back()
        tapButton("Friends")
        reveal(button("Unblock"))
        tapButton("Unblock")
        expectGone(button("Unblock"))
    }

    func testStopSharingAndSetUpAgain() {
        launchDemo("community")
        tapButton("Change what you share")
        expect(app.navigationBars["Share with others"])
        tapButton("Not now")
        tapButton("Stop sharing and delete my shared data")
        tapButton("Delete")
        tapButton("Set up sharing")
        let handle = app.textFields["Handle, e.g. MartinV"]
        expect(handle)
        tmReplace(handle, with: "Tester9")
        expectText("Others see you as #Tester9")
        app.typeText("\n")
        tapButton("I agree, share it")
        expectText("#Tester9")
    }

    func testHandleIsRequired() {
        launchDemo("community")
        tapButton("Stop sharing and delete my shared data")
        tapButton("Delete")
        tapButton("Set up sharing")
        tapButton("I agree, share it")
        expectText("Enter a handle of 3 to 20 letters or digits first.")
    }
}

final class AboutTests: PhoneTestCase {
    func testAboutPagesAndNotices() {
        launchEmpty()
        tmOpenGroup("About the app")
        revealText("Version")
        tapButton("What the app is and is not")
        expectText("It is not a medical device.")
        tapButton("The watch in a league match")
        expect(app.navigationBars["Before a league match"])
        back()
        tapButton("Wearing the watch")
        expectText("Goalkeepers: consider a heart rate chest strap")
        back()
        back()
        tapButton("How readiness and load work")
        expect(app.navigationBars["How it works"])
        back()
        tapButton("Health and safety")
        expect(app.navigationBars["Health and safety"])
    }
}
