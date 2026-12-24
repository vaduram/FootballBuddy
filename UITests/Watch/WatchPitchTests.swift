import XCTest

/// Pitch marking and the heart rate strap (the demo walks to each corner at once).
final class WatchPitchTests: WatchTestCase {
    func testMarkAllFourCorners() {
        launchDemo("start")
        tapButton("Mark a pitch")
        for (index, corner) in ["A", "B", "C", "D"].enumerated() {
            expectText("Corner \(corner)")
            expectText("\(index) of 4")
            tapButton("Mark corner")
        }
        expectText("Pitch saved")
        expectText("sent to iPhone")
        tapButton("Done")
        expectStartScreen()
    }

    func testCancelMarking() {
        launchDemo("start")
        tapButton("Mark a pitch")
        expectText("Corner A")
        tapButton("Mark corner")
        expectText("Corner B")
        tapButton("Cancel")
        expectStartScreen()
    }

    func testNoMarkWithoutGPS() {
        launchDemo("pitch")
        expectText("Corner C")
        expectText("Waiting for GPS")
        XCTAssertFalse(expect(button("Mark corner")).isEnabled, "Mark corner waits for GPS")
    }

    func testSavedPitchDone() {
        launchDemo("pitchdone")
        expectText("Pitch saved")
        tapButton("Done")
        expectStartScreen()
    }

    func testConnectAndForgetStrap() {
        launchDemo("strap")
        expectText("Wear the strap")
        tapButton("Polar H10 A1B2C3")
        expect(button("Forget strap"))
        tapButton("Heart rate strap")
        tapButton("Strap: Polar H10 A1B2C3")
        expect(button("Forget strap"), "the strap stays connected")
        tapButton("Heart rate strap")
        expectStartScreen()
    }

    func testForgetStrapGoesBackToSearch() {
        launchDemo("strap")
        tapButton("HRM-Pro")
        tapButton("Forget strap")
        expectText("Wear the strap")
        XCTAssertFalse(button("HRM-Pro").exists, "The forgotten strap is gone from the list")
    }
}
