import XCTest

/// Every demo screen opens without a crash.
final class ScreensTests: PhoneTestCase {
    func testScreensPart1() throws { try openEveryScreen(of: "DemoScreens-iPhone", part: 0, parts: 4) }
    func testScreensPart2() throws { try openEveryScreen(of: "DemoScreens-iPhone", part: 1, parts: 4) }
    func testScreensPart3() throws { try openEveryScreen(of: "DemoScreens-iPhone", part: 2, parts: 4) }
    func testScreensPart4() throws { try openEveryScreen(of: "DemoScreens-iPhone", part: 3, parts: 4) }
}
