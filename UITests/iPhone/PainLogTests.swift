import XCTest

final class PainLogTests: PhoneTestCase {
    private func openForm() {
        tapButton("Log pain")
        tapButton("I agree")
        expectText("Where does it hurt?")
    }

    /// Answers every safety question that is on the screen, scrolling to the end of the form.
    private func answerAll(_ answer: String) {
        let open = app.buttons.matching(NSPredicate(format: "label == %@", answer))
        for _ in 0..<8 {
            for choice in open.allElementsBoundByIndex where choice.isHittable && !choice.isSelected {
                choice.tap()
            }
            app.swipeUp(velocity: .slow)
        }
    }

    private func save() {
        tap(app.navigationBars.buttons["Save"], "Save")
    }

    private func done() {
        tap(app.navigationBars.buttons["Done"], "Done")
    }

    private func logKnee() {
        openForm()
        tapButton("Knee")
        tmExpectSelected(button("Knee"))
        answerAll("No")
        save()
        expectText("Knee · 2/10")
    }

    func testNotNowKeepsTheLogOffAndAsksAgain() {
        launchEmpty()
        tapButton("Log pain")
        expectText("Before your first entry")
        tapButton("Not now")
        expectGone(element("Before your first entry", partly: true))
        tapButton("Log pain")
        expectText("Before your first entry")
    }

    func testSaveNeedsAPlace() {
        launchEmpty()
        openForm()
        save()
        expectText("Choose where it hurts first.")
    }

    func testNewEntryResultAndItStays() {
        launchEmpty()
        openForm()
        tapButton("Knee")
        tapButton("Suddenly")
        tmExpectSelected(button("Suddenly"))
        tapButton("Gradually")
        let note = app.descendants(matching: .any)
            .matching(NSPredicate(format: "placeholderValue BEGINSWITH %@", "Only you see it.")).firstMatch
        type("after the sprint", into: note)
        answerAll("No")
        save()
        expectText("Knee · 2/10")
        reveal(element("after the sprint", partly: true))
        done()
        reveal(button("Knee · 2/10", partly: true))

        relaunch()
        tap(button("Knee · 2/10", partly: true), "the saved entry")
        expectText("after the sprint")
    }

    func testChangeLevelThenItIsGone() {
        launchEmpty()
        logKnee()
        done()
        tap(button("Knee · 2/10", partly: true))
        tapButton("Update")
        let slider = app.sliders.firstMatch
        reveal(slider)
        slider.adjust(toNormalizedSliderPosition: 0.5)
        answerAll("No")
        save()
        expectText("Recovery only today")
        done()
        XCTAssertFalse(button("Knee · 2/10", partly: true).exists, "The old level is replaced")
        tap(button("Knee · ", partly: true))
        tapButton("Update")
        tapButton("It's gone")
        expectText("No pain")
        done()
        expectGone(button("Knee · ", partly: true))
        reveal(element("Nothing logged. If something hurts, log it here."))
    }

    func testRedFlagShowsTheEmergencyScreen() {
        launchEmpty()
        openForm()
        tapButton("Lower back")
        answerAll("Yes")
        save()
        expectText("Get medical help now")
        expect(button("Call 112"))
        done()
        expectText("Get medical help now")
    }

    func testEntryFromTheCheckIn() {
        launchEmpty()
        tapButton("Start the morning check-in")
        tapButton("Anything hurting?", partly: true)
        tapButton("I agree")
        tapButton("Ankle")
        answerAll("No")
        save()
        expectText("Ankle · 2/10")
        done()
        reveal(button("Ankle · 2/10", partly: true))
    }

    func testDeleteTheLogInSettings() {
        launchEmpty()
        logKnee()
        done()
        tmOpenGroup("Body, nutrition and pain")
        reveal(element("1 entry", partly: true))
        tapButton("Delete the pain log")
        tmDismissDialog()
        reveal(element("1 entry", partly: true))
        tapButton("Delete the pain log")
        tap(app.buttons.matching(NSPredicate(format: "label == %@", "Delete the pain log")).element(boundBy: 1), "confirm delete")
        expectText("0 entries")

        relaunch()
        tmOpenGroup("Body, nutrition and pain")
        reveal(element("0 entries", partly: true))
    }

    func testWithdrawingAgreementTurnsTheLogOff() {
        launchEmpty()
        logKnee()
        done()
        tmOpenGroup("Body, nutrition and pain")
        tapButton("Withdraw agreement and delete")
        tap(app.buttons.matching(NSPredicate(format: "label == %@", "Withdraw agreement and delete")).element(boundBy: 1), "confirm")
        expect(button("Turn on the pain log"))
    }
}
