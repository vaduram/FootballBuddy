@testable import AppCore
import Foundation
import Testing

struct LookupConsentTests {
    let now = Date(timeIntervalSince1970: 1_795_870_800)

    /// S1: a new install sends nothing before the onboarding answer, though both switches default to on.
    @Test func nothingIsSentBeforeTheAnswer() {
        let settings = AppSettings()
        #expect(settings.needsLookupAnswer)
        #expect(settings.weatherGate == .hold)
        #expect(settings.pitchLookupGate == .hold)
    }

    @Test func allowTurnsBothOnAndDontAllowBothOff() {
        var settings = AppSettings()
        settings.automaticWeather = false
        settings.answerLookups(allow: true, at: now)
        #expect(settings.weatherGate == .send)
        #expect(settings.pitchLookupGate == .send)
        let answered = settings.lookupConsentAnswered ?? .distantPast
        #expect(answered == now)
        settings.answerLookups(allow: false, at: now.addingTimeInterval(60))
        #expect(settings.weatherGate == .drop)
        #expect(settings.pitchLookupGate == .drop)
        #expect(!settings.needsLookupAnswer)
    }

    /// Settings changes each service on its own after the answer.
    @Test func eachSwitchDecidesForItsServiceAfterTheAnswer() {
        var settings = AppSettings()
        settings.answerLookups(allow: true, at: now)
        settings.automaticPitchLookup = false
        #expect(settings.weatherGate == .send)
        #expect(settings.pitchLookupGate == .drop)
        var unanswered = AppSettings()
        unanswered.automaticWeather = false
        #expect(unanswered.weatherGate == .drop)
        #expect(unanswered.pitchLookupGate == .hold)
    }

    /// Existing installs: settings saved before the question ask it once; the answer survives a save.
    @Test func settingsFromBeforeTheQuestionAskItOnce() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"automaticWeather":true}"#.utf8))
        #expect(old.needsLookupAnswer)
        #expect(old.weatherGate == .hold)
        #expect(old.deletedPitches.isEmpty)
        var answered = old
        answered.answerLookups(allow: false, at: now)
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(answered))
        let date = decoded.lookupConsentAnswered ?? .distantPast
        #expect(date == now)
        #expect(!decoded.automaticWeather && !decoded.automaticPitchLookup)
        let broken = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"lookupConsentAnswered":"soon","deletedPitches":7,"automaticWeather":false}"#.utf8))
        #expect(broken.needsLookupAnswer)
        #expect(broken.deletedPitches.isEmpty)
        #expect(!broken.automaticWeather)
    }
}
