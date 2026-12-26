import XCTest

/// Personal records in every category.
final class RecordsTests: PhoneTestCase {
    private let areas = ["match", "training", "run", "gym", "sleep"]
    private let empty = ["match": "Records appear after your first recorded match.",
                         "training": "Records appear after your first recorded training.",
                         "run": "Records appear after your first run.",
                         "gym": "Records appear after your first gym session.",
                         "sleep": "Records appear once Apple Health has a night of sleep."]

    /// The chips scroll sideways; `tap` brings the far ones into view by itself.
    private func pick(_ area: String) {
        let chip = app.buttons["records.area.\(area)"]
        expect(chip, "chip \(area)")
        chip.tap()
        XCTAssertTrue(chip.isSelected, "\(area) is not selected")
    }

    func testEveryCategoryHasRecords() {
        launchDemo("records")
        expect(app.navigationBars["Personal records"])
        for area in areas {
            pick(area)
            expectGone(element(empty[area] ?? "", partly: true), "no records under \(area)")
        }
    }

    func testRecordStepsSayHowItGrew() {
        launchDemo("records")
        pick("match")
        expect(element("How the record grew", partly: true), "the steps of a record")
        shot("records-steps")
    }

    func testMatchRecordOpensItsSession() {
        launchDemo("records")
        pick("match")
        tap(button("Top speed", partly: true))
        expect(app.navigationBars.buttons["Export"], "the session of the record")
    }

    func testEmptyCategoriesSayWhatIsMissing() {
        launchEmpty()
        open(.form)
        tap(button("Personal records", partly: true))
        for area in areas.dropLast() {  // the demo's Health may hold nights of sleep
            pick(area)
            expectText(empty[area] ?? "")
        }
    }
}
