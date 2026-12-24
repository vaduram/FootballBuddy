import XCTest

final class TabsTests: PhoneTestCase {
    func testEveryTabOpensWithDemoData() {
        launchDemo()
        for tab in [Tab.sessions, .training, .form, .me, .today] {
            open(tab)
            XCTAssertTrue(app.tabBars.buttons[tab.rawValue].isSelected)
            shot("tab-\(tab.rawValue)")
        }
    }

    func testEveryTabOpensWithoutData() {
        launchEmpty()
        for tab in [Tab.sessions, .training, .form, .me, .today] {
            open(tab)
            XCTAssertTrue(app.tabBars.buttons[tab.rawValue].isSelected)
            shot("empty-\(tab.rawValue)")
        }
    }
}
