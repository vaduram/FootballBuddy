import AppCore
import Foundation
import Testing

struct IFTMaxHeartRateTests {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    static let year = 2027
    /// Born 1992: 208 - 0.7 x 35 = 183.5.
    static func settings(_ source: MaxHeartRateSource) -> AppSettings {
        var s = AppSettings()
        s.birthYear = 1992
        s.maxHeartRateSource = source
        return s
    }
    static func ift(complete: Bool = true, source: FitnessHeartRateSource? = nil) -> FitnessTestOutcome {
        FitnessTestOutcome(kind: .ift3015, viftKmh: 19, lastCompletedStage: complete ? 19 : nil, complete: complete,
                           heartRateSource: source)
    }
    static func note(_ source: MaxHeartRateSource, peak: Double? = 189, profile: Double? = 189, outcome: FitnessTestOutcome = ift(),
                     daysAgo: Double = 2) -> IFTMaxHeartRateNote? {
        IFTMaxHeartRateNote.make(outcome: outcome, peak: peak, testDate: now.addingTimeInterval(-daysAgo * 86_400), now: now,
                                 settings: settings(source), profileMaximum: profile, currentYear: year)
    }

    @Test func automaticAboveTheEstimateMakesTheTestTheMaximum() {
        #expect(Self.note(.automatic)?.effect == .becomesMaximum)
        #expect(Self.note(.automatic)?.peak == 189)
    }

    @Test func automaticWithAHigherEarlierSessionKeepsThatValue() {
        #expect(Self.note(.automatic, profile: 193.4)?.effect == .earlierHigher(193))
    }

    @Test func automaticUnderTheEstimateKeepsTheEstimate() {
        #expect(Self.note(.automatic, peak: 178, profile: 178)?.effect == .ageEstimateKept(184))
        #expect(Self.note(.automatic, peak: 178, profile: nil)?.effect == .ageEstimateKept(184))
    }

    @Test func highestMeasuredUsesTheProfileEvenBelowTheEstimate() {
        #expect(Self.note(.measured, peak: 178, profile: 178)?.effect == .becomesMaximum)
        #expect(Self.note(.measured, peak: 178, profile: 181)?.effect == .earlierHigher(181))
    }

    @Test func estimateAndCustomKeepTheSetting() {
        #expect(Self.note(.estimate)?.effect == .settingKept)
        #expect(Self.note(.custom(192))?.effect == .settingKept)
    }

    @Test func noSentenceWithoutAFinishedThirty15TestWithHeartRate() {
        #expect(Self.note(.automatic, outcome: Self.ift(complete: false)) == nil)
        #expect(Self.note(.automatic, peak: nil) == nil)
        #expect(Self.note(.automatic, peak: 0) == nil)
        let submax = FitnessTestOutcome(kind: .submax, complete: true)
        #expect(Self.note(.automatic, outcome: submax) == nil)
    }

    @Test func aTestOlderThanTheProfileWindowGetsNoSentence() {
        #expect(Self.note(.automatic, daysAgo: 364) != nil)
        #expect(Self.note(.automatic, daysAgo: 366) == nil)
    }

    @Test func wristSensorIsTheDefaultAndTheStrapIsRead() {
        #expect(Self.note(.automatic)?.wristSensor == true)
        #expect(Self.note(.automatic, outcome: Self.ift(source: .strap))?.wristSensor == false)
        #expect(Self.note(.automatic, outcome: Self.ift(source: .watch))?.wristSensor == true)
    }

    @Test func textsAreFilledAndCarryTheirNumbers() {
        for language in AppLanguage.allCases {
            let s = IFTMaxStrings.strings(language)
            #expect(s.peakLine(189).contains("189"))
            #expect(s.earlierHigher(193).contains("193"))
            #expect(s.ageEstimateKept(184).contains("184"))
            let texts = [s.becomesMaximum, s.settingKept, s.cautionWrist, s.cautionStrap, s.settingsLine]
            #expect(texts.allSatisfy { !$0.isEmpty })
            #expect(s.cautionWrist != s.cautionStrap)
            let note = IFTMaxHeartRateNote(peak: 189, effect: .earlierHigher(193), wristSensor: true)
            #expect(s.effect(note) == s.earlierHigher(193))
            #expect(s.caution(note) == s.cautionWrist)
        }
    }

    @Test func textsNeverClaimValidationDiagnosisOrAMaximalTest() {
        let banned = ["validated", "validiert", "validé", "validado", "zwalidowan", "validovan", "diagnos"]
        for language in AppLanguage.allCases {
            let s = IFTMaxStrings.strings(language)
            let all = [s.becomesMaximum, s.settingKept, s.cautionWrist, s.cautionStrap, s.settingsLine,
                       s.peakLine(1), s.earlierHigher(1), s.ageEstimateKept(1)].joined(separator: " ").lowercased()
            for word in banned { #expect(!all.contains(word), "\(language): \(word)") }
        }
    }
}

extension LocalizationAuditTests {
    static func fields(of s: IFTMaxStrings) -> [String: [String]] {
        [
            "peakLine": [s.peakLine(Probe.ints[0])],
            "becomesMaximum": [s.becomesMaximum],
            "earlierHigher": [s.earlierHigher(Probe.ints[0])],
            "ageEstimateKept": [s.ageEstimateKept(Probe.ints[0])],
            "settingKept": [s.settingKept],
            "cautionWrist": [s.cautionWrist],
            "cautionStrap": [s.cautionStrap],
            "settingsLine": [s.settingsLine],
        ]
    }
}
