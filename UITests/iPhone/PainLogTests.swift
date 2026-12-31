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
        func sweep(up: Bool) {
            for _ in 0..<12 {
                for choice in open.allElementsBoundByIndex where isInFront(choice) && !choice.isSelected {
                    choice.tap()
                }
                swipe(up: up)
            }
        }
        sweep(up: true)
        // Up and down again only for a question the way down missed; the form says so under the last one.
        guard element("Answer every question to save.").exists else { return }
        sweep(up: false)
        sweep(up: true)
    }

    private func save() {
        tapButton("Save")  // the one in front: the check-in under the form has its own
    }

    /// Taps the row and then the button of its dialog, which has the same words.
    private func tapAndConfirm(_ label: String) {
        let same = app.buttons.matching(NSPredicate(format: "label == %@", label))
        guard let row = reveal(any: same, "button \(label)") else { return }
        let place = row.frame
        row.tap()
        let both = XCTNSPredicateExpectation(predicate: NSPredicate(format: "count > 1"), object: same)
        XCTAssertEqual(XCTWaiter().wait(for: [both], timeout: AppTestCase.patience), .completed, "No dialog: \(label)")
        same.allElementsBoundByIndex.first { $0.frame != place && $0.isHittable }?.tap()
    }

    private func done() {
        tapButton("Done")
    }

    private func logKnee() {
        openForm()
        tapButton("Knee")
        tmExpectSelected(button("Knee"))
        answerAll("No")
        save()
        expectText("Knee · 2/10")
    }

    func testATapOnTheBodyPicksThePlace() {
        launchEmpty()
        openForm()
        /// `x` and `y` in the figure's own units (140 × 310).
        func tap(_ side: String, _ x: Double, _ y: Double) {
            let figure = element(side)
            expect(figure)
            figure.coordinate(withNormalizedOffset: CGVector(dx: x / 140, dy: y / 310)).tap()
        }
        tap("From the front", 86, 212)
        tmExpectSelected(button("Knee"))
        shot("pain-body-knee")
        tap("From behind", 70, 112)
        tmExpectSelected(button("Lower back"))
        XCTAssertFalse(button("Knee").isSelected)
        shot("pain-body-back")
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
        revealText("after the sprint")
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
        revealText("Nothing logged. If something hurts, log it here.")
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

    func testTheEmergencyTextsOpenBeforeTheConsentAndCanBeRecordedAfterIt() {
        let record = "Record it and stop training suggestions"
        launchEmpty()
        tapButton("Log pain")
        tapButton("Chest pain or fainting")
        expectText("Get medical help now")
        expect(button("Call 999"))
        expect(button("Call 112"))
        shot("pain-chest-warning")
        XCTAssertFalse(button(record).exists, "Nothing can be stored without the consent")
        app.navigationBars["Pain log"].buttons.element(boundBy: 0).tap()  // the sheet's own bar
        tapButton("I agree")
        tapButton("Knock to the head")
        shot("pain-head-knock")
        tapButton(record)
        expectText("Knock to the head")
        done()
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
        revealText("1 entry")
        tapButton("Delete the pain log")
        tmDismissDialog()
        revealText("1 entry")
        tapAndConfirm("Delete the pain log")
        expectText("0 entries")

        relaunch()
        tmOpenGroup("Body, nutrition and pain")
        revealText("0 entries")
    }

    func testWithdrawingAgreementTurnsTheLogOff() {
        launchEmpty()
        logKnee()
        done()
        tmOpenGroup("Body, nutrition and pain")
        tapAndConfirm("Withdraw agreement and delete")
        expect(button("Turn on the pain log"))
    }
}
