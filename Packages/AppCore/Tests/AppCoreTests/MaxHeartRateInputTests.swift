import Testing
@testable import AppCore

@Suite struct MaxHeartRateInputTests {
    @Test func typedValuesInsideTheRangeAreAccepted() {
        #expect(MaxHeartRateSource.custom(typed: "205") == .custom(205))
        #expect(MaxHeartRateSource.custom(typed: " 120 ") == .custom(120))
        #expect(MaxHeartRateSource.custom(typed: "230") == .custom(230))
    }

    @Test func slipsAndPartialInputAreRejected() {
        for text in ["250", "119", "231", "20", "", "abc", "190.5", "-190", "2050"] {
            #expect(MaxHeartRateSource.custom(typed: text) == nil, "\(text)")
        }
    }
}
