import XCTest

/// Supplements on Today: what gets in each other's way is planned apart.
final class SupplementPlanTests: PhoneTestCase {
    func testIronIsPlannedApartFromMultivitaminAndCalcium() {
        launchDemo("supplementstoday")
        revealText("Supplements today")
        revealText("empty stomach, no coffee")
        revealText("Multivitamin")
        revealText("Calcium")
        revealText("your doctor's instructions")
        shot("supplements-iron-multivitamin-calcium")
    }
}
