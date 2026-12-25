import XCTest

final class MeSettingsTests: PhoneTestCase {
    func testMeTabShortcutsAndSettingsList() {
        launchDemo("settings")
        expect(button("Profile and zones"))
        expect(button("About the app"))
        shot("me-settings-list")
        tmOpenGroup("Watch and match")
        tapButton("About Apple Watch")
        expectText("Water Lock")
        shot("me-settings-info")
    }

    func testBadgesAndFriendsOpen() {
        launchEmpty()
        open(.me)
        tapButton("adge", partly: true)
        expect(app.navigationBars["Achievements"])
        back()
        tapButton("Friends")
        expect(app.navigationBars["Community"])
    }
}
