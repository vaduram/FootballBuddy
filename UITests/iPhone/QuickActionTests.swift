import XCTest

final class QuickActionTests: PhoneTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    func testTheIconsMenuOpensTheCheckIn() {
        launchEmpty()
        expect(app.tabBars.buttons["Today"])
        XCUIDevice.shared.press(.home)
        let icon = springboard.icons["Football Buddy"].firstMatch
        XCTAssertTrue(icon.waitForExistence(timeout: 10), "the app's icon")
        icon.press(forDuration: 1.5)
        let action = springboard.buttons["Morning check-in"].firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 5), "the quick action")
        action.tap()
        expect(app.navigationBars["Check-in"])
    }
}
