import XCTest

/// Every demo screen opens without a crash.
final class WatchScreensTests: WatchTestCase {
    func testScreensPart1() throws { try openEveryScreen(of: "DemoScreens-Watch", part: 0, parts: 2) }
    func testScreensPart2() throws { try openEveryScreen(of: "DemoScreens-Watch", part: 1, parts: 2) }
}
