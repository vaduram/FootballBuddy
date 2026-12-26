import XCTest

/// The exercise drawings: list, playing, speed, scrubbing and the other side.
final class TechniqueTests: PhoneTestCase {
    private func openList() {
        trainingLaunch()
        tapButton("Exercise technique", partly: true)
        expect(app.navigationBars["Exercise technique"])
        tapButton("About Exercise technique")
        expectText("Our own drawings of each exercise's key positions.")
        tapButton("Done")
    }

    func testPlayPauseSpeedAndScrub() {
        openList()
        tapButton("Nordic hamstring curl", partly: true)
        reveal(button("Play"), "Play")
        button("Play").tap()
        expect(button("Pause"))
        let half = app.buttons.matching(NSPredicate(format: "label IN %@", ["Half speed", "½×"])).firstMatch
        tap(half, "half speed")
        trainingExpectSelected(half)
        app.sliders.firstMatch.adjust(toNormalizedSliderPosition: 0.5)
        expect(button("Play"), "paused by scrubbing")
        reveal(button("About Key positions after"), "sources")
    }

    func testOtherSide() {
        openList()
        tapButton("Reverse lunge", partly: true)
        tapButton("Other side")
        expect(button("Other side"))
    }

    func testReducedMotionShowsStillPictures() {
        launchDemo("exercisestill")
        expectText("Reduce Motion is on")
    }
}
