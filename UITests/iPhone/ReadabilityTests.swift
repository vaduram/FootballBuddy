import XCTest

/// Screens whose text was covered, see-through or too pale; the pictures go to the report.
final class ReadabilityTests: PhoneTestCase {
    func testTheChosenDayStandsAboveTheRecoveryChart() {
        launchDemo("recoveryday")
        expect(app.navigationBars["Check-in"])
        expect(element("Your usual:", partly: true))
        shot("recovery-day")
    }

    func testTheEmergencyCallCard() {
        launchDemo("safetycollapse")
        expect(button("Call 112"))
        shot("emergency-call")
    }

    func testTheEffortSheet() {
        launchDemo("guidedeffort")
        expect(app.navigationBars["How did it go?"])
        shot("effort-sheet")
    }
}
