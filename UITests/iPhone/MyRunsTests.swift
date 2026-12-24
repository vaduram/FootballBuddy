import XCTest

/// Quick goals, My runs and the run builder.
final class MyRunsTests: PhoneTestCase {
    private func openMyRuns() {
        trainingLaunch()
        tapButton("your own runs", partly: true)
        expect(app.navigationBars["Run"])
    }

    private func reopenMyRuns() {
        relaunch()
        open(.training)
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Run")).firstMatch, "the Run card")
        expect(app.navigationBars["Run"])
    }

    private func build() {
        tapButton("Build a run")
        expect(app.navigationBars["Build a run"])
    }

    private func save() {
        app.navigationBars.buttons["Save"].tap()
        expectGone(app.navigationBars["Build a run"])
    }

    private var menus: XCUIElementQuery { app.buttons.matching(identifier: "Edit run") }

    private func openMenu() {
        tap(menus.firstMatch, "the run's menu")
    }

    /// The menu of the open step; a tap while the rows still move opens nothing, so it is tried twice.
    private func openStepMenu() {
        let menu = menus.firstMatch
        tap(menu, "step menu")
        if button("Duplicate step").waitForExistence(timeout: 5) { return }
        menu.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        if button("Duplicate step").waitForExistence(timeout: 5) { return }
        shot("step-menu")
        let seen = app.buttons.allElementsBoundByIndex.map { "\($0.label) \($0.frame.integral)\($0.isHittable ? "" : " covered")" }
        XCTFail("The step menu did not open. Buttons: \(seen.joined(separator: "; "))")
    }

    private func pick(_ picker: String, _ option: String) {
        tapButton(picker, partly: true)
        trainingMenuItem(option)
    }

    func testEveryQuickGoalStartsAndSaves() {
        openMyRuns()
        expectText("Nothing saved yet. Build a run, or save one after you run it.")
        for goal in ["Open goal", "Time", "Distance", "Calories", "Pace goal"] {
            tapButton(goal)
            expect(app.navigationBars[goal])
            if goal == "Open goal" { expectText("Runs until you end it.") }
            if goal == "Calories" { expectText("Calories are the watch’s estimate") }
            // Saved runs under the sheet have the same button, so the last one is tapped, once the sheet's end is in view.
            reveal(button("Save to My runs"), "Save to My runs")
            trainingTapLast("Start on watch")
            expectText("open on your watch")
            tapButton("Save to My runs")
            expectText("In My runs")
            app.navigationBars.buttons["Cancel"].tap()
            expectGone(app.navigationBars[goal])
        }
        XCTAssertFalse(element("Nothing saved yet", partly: true).exists)
    }

    func testQuickGoalValuesChangeAndAreKept() {
        openMyRuns()
        tapButton("Pace goal")
        expect(app.navigationBars["Pace goal"])
        let pace = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", " /km")).firstMatch
        expect(pace, "pace")
        let before = pace.label
        trainingStep(0)
        trainingExpectValue(pace, NSPredicate(format: "label != %@", before), "The pace should follow the distance")
        tapButton("Save to My runs")
        expectText("In My runs")
        app.navigationBars.buttons["Cancel"].tap()
        XCTAssertEqual(menus.count, 1)
        reopenMyRuns()
        expect(menus.firstMatch, "the saved run after a relaunch")
    }

    func testBuildIntervalsWithEveryPart() {
        openMyRuns()
        build()
        expectText("Total")
        // The block's repeats are the first stepper while there is no warm-up.
        trainingStep(0)
        expectText("Repeat 2×")
        type("Test intervals", into: app.textFields["Name"])
        app.typeText("\n")
        trainingFlip("Warm-up")
        expectText("10 min")
        trainingFlip("Cool-down")
        tapButton("Add step")
        expectText("Recovery")
        expectText("1:30")
        save()
        expectText("Test intervals")
        expectText("Warm-up")
        expectText("Cool-down")
        expectText("Recovery")
        reopenMyRuns()
        expectText("Test intervals")
        expectText("Recovery")
    }

    func testEveryStepEndAndTarget() {
        openMyRuns()
        build()
        pick("Ends by", "Time")
        expectText("2 min")
        pick("Ends by", "Calories")
        expectText("100 kcal")
        pick("Ends by", "A tap")
        expectText("A tap")
        pick("Ends by", "Distance")
        expectText("1 km")
        pick("Target", "Pace")
        expectText("5:00–5:30 /km")
        pick("Target", "Heart rate")
        expectText("130–150 bpm")
        pick("Target", "In")
        expectText("6:00")
        pick("Target", "None")
        expectGone(element("6:00", partly: true))
        pick("Kind", "Recovery")
        expectText("Recovery")
        save()
        expectText("Recovery")
    }

    func testStepsAndBlocksAddRemoveReorderAndLimit() {
        openMyRuns()
        build()
        tapButton("Add block")
        tapButton("Remove block")
        expectGone(button("Remove block"), "Remove block with one block left")

        // The open step's menu: duplicate, then the copy can move and be removed.
        openStepMenu()
        trainingMenuItem("Duplicate step")
        openStepMenu()
        trainingMenuItem("Move down")
        openStepMenu()
        expect(button("Move up"), "Move up of the second step")
        trainingMenuItem("Remove step")

        let add = button("Add step")
        for _ in 0..<7 { tap(add, "Add step") }
        reveal(add, "Add step")
        XCTAssertFalse(add.isEnabled, "A block holds at most 8 steps")
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(app.navigationBars["Build a run"])
        expectText("Nothing saved yet")
    }

    func testBuilderDoesNotCloseBySwipeAndCancelKeepsNothing() {
        openMyRuns()
        build()
        app.navigationBars["Build a run"].swipeDown(velocity: .fast)
        expect(app.navigationBars["Build a run"])
        app.navigationBars.buttons["Cancel"].tap()
        expectGone(app.navigationBars["Build a run"])
        XCTAssertEqual(menus.count, 0)
    }

    func testNameIsLimitedTo40Characters() {
        openMyRuns()
        build()
        type(String(repeating: "a", count: 45), into: app.textFields["Name"])
        save()
        expect(app.staticTexts[String(repeating: "a", count: 40)], "the name cut to 40 characters")
    }

    func testEditRenameDuplicateDelete() {
        openMyRuns()
        build()
        save()
        expect(app.staticTexts["1 km"].firstMatch)

        openMenu()
        trainingMenuItem("Edit run")
        expect(app.navigationBars["Edit run"])
        type("Edited", into: app.textFields["Name"])
        app.navigationBars.buttons["Save"].tap()
        expectGone(app.navigationBars["Edit run"])
        expect(app.staticTexts["Edited"])

        openMenu()
        trainingMenuItem("Rename")
        let field = app.alerts.textFields.firstMatch
        expect(field, "rename field")
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "Tempo")
        app.alerts.buttons["Save"].tap()
        expect(app.staticTexts["Tempo"])

        openMenu()
        trainingMenuItem("Duplicate")
        expect(app.staticTexts["Tempo (copy)"])
        reopenMyRuns()
        expect(app.staticTexts["Tempo"])
        expect(app.staticTexts["Tempo (copy)"])

        openMenu()
        trainingMenuItem("Delete")
        expectText("It goes from the iPhone and the watch. Finished runs stay.")
        trainingCancelDialog("It goes from the iPhone and the watch.")
        XCTAssertEqual(menus.count, 2)
        openMenu()
        trainingMenuItem("Delete")
        expectText("It goes from the iPhone and the watch.")
        trainingTapLast("Delete")
        expectGone(menus.element(boundBy: 1), "the deleted run")
        XCTAssertEqual(menus.count, 1)
        reopenMyRuns()
        expect(menus.firstMatch)
        XCTAssertEqual(menus.count, 1)
    }
}
