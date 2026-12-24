import XCTest

/// The start screen: what is on today, every workout, rest and done days, the kick-off tile.
final class WatchStartTests: WatchTestCase {
    func testStartScreenEntries() {
        launchDemo("start")
        expectStartScreen()
        expect(button("2 × 45 min", partly: true), "the match tile")
        expect(button("Open session", partly: true), "the training tile")
        expect(button("My runs", partly: true), "the run tile")
        for name in ["Add heart rate strap", "Mark a pitch"] { reveal(button(name), name) }
        XCTAssertFalse(button("All workouts").exists, "No catalogue yet, so no list of all workouts")
    }

    func testTodayTilesOpenThePlanAndComeBack() {
        launchDemo("watchtoday")
        expect(button("Team training", partly: true), "today's training, first")
        XCTAssertFalse(button("Open session", partly: true).exists, "Today's training replaces the plain tile")
        tap(button("Football core circuit", partly: true))
        expectText("Football core circuit")
        tapButton("Cancel")
        expectStartScreen()
        expect(button("2 × 45 min", partly: true), "the match tile stays")
    }

    func testTodayTrainingStartsRecording() {
        launchDemo("watchtoday")
        tap(button("Team training", partly: true))
        expect(element("Elapsed time"), "the recording")
        expectText("Training")
    }

    func testRestDayAndDoneDay() {
        launchDemo("watchrest")
        expectText("Rest day: nothing planned.")
        expect(button("Open session", partly: true))
        app.terminate()
        launchDemo("watchdone")
        expectText("Done for today.")
        expect(button("Open session", partly: true))
    }

    func testAllWorkoutsOpenAPlanAndGoBack() {
        launchDemo("watchtoday")
        tapButton("All workouts")
        expect(element("Running"), "the first group")
        tap(button("Easy run", partly: true))
        expectText("Easy run")
        tapButton("Cancel")
        expect(element("Running"), "back in the list of all workouts")
        tapButton("All workouts")
        expectStartScreen()
    }

    func testKickOffTileOpensTheMatch() {
        launchDemo("startmatch")
        expect(button("FK Dubina", partly: true), "the kick-off tile")
        let matchTiles = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "2 × 45 min"))
        XCTAssertEqual(matchTiles.count, 1, "Only one match tile")
        tap(button("FK Dubina", partly: true))
        expectText("FK Dubina")
        expect(button("Start"), "the match set-up")
    }
}
