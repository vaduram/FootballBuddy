import XCTest

final class IllnessTests: PhoneTestCase {
    func testTestSessionAndItsFirstCheck() {
        launchDemo("illnessoffer")
        expectText("First session after your illness")
        tapButton("I have done the test session")
        expectText("Check after 10–20 minutes")
        tapButton("None of these")
        expectText("The next check comes 24 hours after the test session.")
    }

    func testSymptomsAtTheCheckStopTheDay() {
        launchDemo("illnessoffer")
        tapButton("I have done the test session")
        tapButton("Something from the list")
        expectText("Stop for today.")
    }

    func testSkippingTheTestSessionClosesTheCard() {
        launchDemo("illnessoffer")
        tapButton("Skip the test session")
        expectGone(element("First session after your illness"))
    }
}

final class SafetyTests: PhoneTestCase {
    func testLibraryOpensEveryCard() {
        launchEmpty()
        tapButton("Health and safety")
        expect(app.navigationBars["Health and safety"])
        for title in ["Collapse on the pitch", "Heart and sport after 35", "Recovery: what really works", "After an ankle sprain"] {
            tapButton(title, partly: true)
            expect(app.navigationBars[title])
            shot("safety-\(title)")
            back()
            expect(app.navigationBars["Health and safety"])
        }
    }

    func testCollapseCardHasTheEmergencyCallAndTheReasons() {
        launchDemo("safetycollapse")
        expect(button("Call 112"))
        tapButton("Why?")
        reveal(element("FIFA Sudden Death Registry", partly: true))
    }

    func testAnkleCardOpensTheRoutine() {
        launchDemo("safetyankle")
        tapButton("balance", partly: true)
        expectGone(app.navigationBars["After an ankle sprain"])
    }

    func testMatchCardOpensTheCollapseCard() {
        launchEmpty()
        tapButton("Collapse on the pitch")
        expect(app.navigationBars["Collapse on the pitch"])
    }
}
