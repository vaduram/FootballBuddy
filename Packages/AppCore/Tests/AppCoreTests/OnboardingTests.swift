import Foundation
import Testing
@testable import AppCore

struct OnboardingFlowTests {
    @Test func goesThroughOneQuestionAfterAnother() {
        var step = OnboardingStep.welcome
        var seen: [OnboardingStep] = [step]
        while step != .watch {
            step = step.next(lookupsAnswered: false)
            seen.append(step)
        }
        #expect(seen == OnboardingStep.allCases)
        #expect(OnboardingStep.counted == 5)
        let last = OnboardingStep.watch.next(lookupsAnswered: false)
        #expect(last == OnboardingStep.watch)
    }

    @Test func anAnsweredLookupQuestionIsNotAskedAgain() {
        let next = OnboardingStep.club.next(lookupsAnswered: true)
        #expect(next == OnboardingStep.watch)
    }

    @Test func theSleepCardAsksHealthFirstThenTheNeedOnce() {
        var profile = SleepProfile()
        let health: SleepCardAsk? = .health
        let need: SleepCardAsk? = .sleepNeed
        #expect(SleepCardAsk.pending(healthAsked: false, profile: profile) == health)
        #expect(SleepCardAsk.pending(healthAsked: true, profile: profile) == need)
        // "Not sure" leaves no hours and still counts as an answer.
        profile.needAsked = true
        #expect(SleepCardAsk.pending(healthAsked: true, profile: profile) == nil)
        profile = SleepProfile()
        profile.needAnswerHours = 8
        #expect(SleepCardAsk.pending(healthAsked: true, profile: profile) == nil)
    }

    @Test func someoneWhoSawTheQuestionInTheOldOnboardingIsNotAskedAgain() throws {
        func decoded(_ json: String) throws -> Bool? {
            try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8)).sleepProfile.needAsked
        }
        let done: Bool? = true
        let notYet: Bool? = false
        #expect(try decoded(#"{"onboardingDone":true}"#) == done)
        #expect(try decoded(#"{"onboardingDone":true,"sleepProfile":{}}"#) == done)
        #expect(try decoded(#"{"onboardingDone":false}"#) == notYet)
        var fresh = AppSettings()
        fresh.onboardingDone = true
        let saved = try JSONEncoder().encode(fresh)
        #expect(try JSONDecoder().decode(AppSettings.self, from: saved).sleepProfile.needAsked == notYet)
    }
}
