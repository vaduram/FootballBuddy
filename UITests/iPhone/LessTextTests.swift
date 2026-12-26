import XCTest

/// A card keeps one line; the rest is behind its ⓘ.
final class LessTextTests: PhoneTestCase {
    func testCourseNotesAreBehindTheInfoButton() {
        launchDemo("fitnesstest")
        let info = reveal(button("About Course: 40 m"), "the course notes")
        shot("less-text-card")
        tap(info)
        expectText("No full-size pitch? Measure 40 m with a tape.")
        shot("less-text-info")
        tapButton("Done")
    }
}
