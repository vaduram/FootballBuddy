@testable import AppCore
import Testing

@Suite struct FeedbackStringsTests {
    private func reasons(_ s: FeedbackStrings) -> [String] {
        [s.needsOpponent, s.needsSet, s.needsRegion, s.needsAnswers, s.nothingChanged, s.sameTimeTwice, s.needsCorners(2),
         s.outlineWrong, s.needsAgreement, s.needsStrap, s.needsHandle, s.needsSharing, s.nothingRecorded, s.holdNote]
    }

    @Test func everyReasonIsASentenceOfItsOwn() {
        for language in AppLanguage.allCases {
            let all = reasons(FeedbackStrings.strings(language))
            #expect(Set(all).count == all.count)
            #expect(all.allSatisfy { $0.hasSuffix(".") })
        }
    }

    @Test func otherLanguagesAreTranslated() {
        let en = reasons(FeedbackStrings.strings(.en))
        for language in AppLanguage.allCases where language != .en {
            let all = reasons(FeedbackStrings.strings(language))
            #expect(zip(en, all).allSatisfy { $0 != $1 })
        }
    }

    @Test func cornersSayHowManyArePlaced() {
        for language in AppLanguage.allCases {
            #expect(FeedbackStrings.strings(language).needsCorners(3).contains("3"))
        }
    }
}
