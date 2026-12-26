import XCTest

/// The iPhone app. `launchEmpty` and `relaunch` run on the UI tests' own store (`UITestRun` in the app), so a test can check that
/// what it entered is still there after a restart.
class PhoneTestCase: AppTestCase {
    enum Tab: String { case today = "Today", sessions = "Sessions", training = "Training", form = "Form", me = "Me" }

    /// A new player's app without data; `onboarded: false` starts with the first-run questions.
    func launchEmpty(onboarded: Bool = true, language: String = "en", region: String = "en_GB") {
        start(["-demo", "-uitest-store", "-uitest-reset"] + (onboarded ? ["-uitest-onboarded"] : []), language: language, region: region)
    }

    /// To the home screen, which makes a deletion that could still be undone final.
    func leaveApp() {
        XCUIDevice.shared.press(.home)
        _ = app.wait(for: .runningBackground, timeout: AppTestCase.patience)
    }

    /// Closes the app and opens it on what `launchEmpty` and the test saved.
    func relaunch() {
        app.terminate()
        start(["-demo", "-uitest-store"])
    }

    func open(_ tab: Tab, file: StaticString = #filePath, line: UInt = #line) {
        let item = app.tabBars.buttons[tab.rawValue]
        // After a scroll down the bar shows only the open tab (iOS 26). A swipe made while a sheet closes is lost.
        for _ in 0..<4 where !item.exists || !item.isHittable {
            app.swipeDown()
            _ = item.waitForExistence(timeout: 2)
        }
        expect(item, "tab \(tab.rawValue)", file: file, line: line)
        item.tap()
    }

    /// The navigation bar's back button.
    func back() {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    func type(_ text: String, into field: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        tap(field, file: file, line: line)
        field.typeText(text)
    }
}
