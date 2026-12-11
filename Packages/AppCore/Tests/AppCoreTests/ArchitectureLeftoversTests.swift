@testable import AppCore
import Foundation
import Testing

struct ArchitectureLeftoversTests {
    @Test func frenchSingularCoversZeroAndOne() {
        #expect(frenchPlural(0, "jour", "jours") == "jour")
        #expect(frenchPlural(1, "jour", "jours") == "jour")
        #expect(frenchPlural(2, "jour", "jours") == "jours")
        #expect(L10n.weekReview(.fr).hardDays(0) == "0 jour dur cette semaine")
        #expect(L10n.weekReview(.fr).hardDays(3) == "3 jours durs cette semaine")
    }

    @Test func everyReadinessSignHasAWeightAndAnInsight() {
        #expect(Set(ReadinessScoring.weights.keys) == Set(ReadinessSign.allCases.map(\.rawValue)))
        #expect(abs(ReadinessScoring.weights.values.reduce(0, +) - 1) < 1e-9)
        let insightIDs = Set(PersonalInsights.ids)
        for sign in ReadinessSign.allCases {
            #expect(insightIDs.contains(sign.insightID), "\(sign)")
            #expect(MetricGuide.explanation(forComponent: sign.rawValue, language: .en) != nil, "\(sign)")
        }
        #expect(MetricGuide.explanation(forComponent: "ill", language: .en) == nil)
    }

    @Test func theFootballSpeedBandsFollowTheStandardThresholds() {
        let bands = ZoneScale.footballSpeedKmh.bands
        #expect(bands.first { $0.id == ZoneBand.highSpeedID }?.lowerBound == SpeedThresholds.standard.highSpeedKmh)
        #expect(bands.first { $0.id == ZoneBand.sprintID }?.lowerBound == SpeedThresholds.standard.sprintKmh)
        #expect(bands.first { $0.id == "jog" }?.lowerBound == SpeedThresholds.jogKmh)
    }

    @Test func theWorkoutPainStopLevelFollowsThePainGuard() {
        #expect(WorkoutRules.painStopLevel == PainGuard.stopAbove + 1)
    }

    @Test func everyLanguageNamesEveryReadinessSign() {
        for language in AppLanguage.allCases {
            let r = L10n.readiness(language)
            for sign in ReadinessSign.allCases {
                #expect(!(r.signNames[sign] ?? "").isEmpty, "\(language) \(sign)")
                #expect(r.signName(sign.rawValue) == r.signNames[sign])
            }
            #expect(r.signName("ill") == nil)
            #expect(r.signNames.count == ReadinessSign.allCases.count, "\(language)")
        }
    }

    @Test func storedSignIDsStayTheOnesOldPayloadsCarry() throws {
        #expect(ReadinessSign.allCases.map(\.rawValue) == ["wellness", "sleep", "restingHR", "hrv"])
        let signs = Data(#"[{"id":"wellness","status":"normal"},{"id":"restingHR","status":"deviation"},{"id":"hrv","status":"insufficientData"}]"#.utf8)
        let decoded = try JSONDecoder().decode([ReadinessSnapshot.Sign].self, from: signs)
        #expect(decoded.map(\.id) == ["wellness", "restingHR", "hrv"])
        #expect(decoded.compactMap { ReadinessSign(rawValue: $0.id) } == [.wellness, .restingHR, .hrv])
        let points = Data(#"[{"id":"sleep","points":-35},{"id":"ill","points":-50}]"#.utf8)
        let decodedPoints = try JSONDecoder().decode([ReadinessSnapshot.Points].self, from: points)
        #expect(decodedPoints.compactMap { ReadinessSign(rawValue: $0.id) } == [.sleep])
    }

    @Test func theAccelerationTextFollowsTheRule() {
        let standard = SpeedChangeRule()
        #expect(L10n.metrics(.en).accelerationBadge(standard, language: .en) == "9+ km/h within 3 s")
        #expect(L10n.metrics(.en).accelerationRule(standard, language: .en).hasPrefix("Speed-ups of 9 km/h or more within 3 s, to at least 60 % of your top speed."))
        let changed = SpeedChangeRule(minGain: 3.0, windowSeconds: 4, reachShare: 0.7)
        for language in AppLanguage.allCases {
            let strings = L10n.metrics(language)
            let comma = language.usesDecimalComma
            let text = strings.accelerationRule(changed, language: language)
            #expect(text.contains("10" + (comma ? ",8" : ".8")), "\(language) \(text)")
            #expect(text.contains("70 %") && text.contains(" 4 s"), "\(language) \(text)")
            #expect(!text.contains("60 %") && !text.contains(" 3 s"), "\(language) \(text)")
            #expect(strings.accelerationBadge(changed, language: language).hasPrefix("10" + (comma ? ",8" : ".8") + "+"), "\(language)")
            #expect(strings.accelerationRule(standard, language: language).contains("9 km/h"), "\(language)")
        }
    }

    @Test func personalSpeedZonesKeepTheStandardBandsOutsideTheirOwnEntries() {
        let personal = ZoneScale.speed(SpeedThresholds(highSpeedKmh: 22, sprintKmh: 28, highSpeedSource: .aerobicSpeed, sprintSource: .sprintSpeed))
        let standard = ZoneScale.footballSpeedKmh
        #expect(personal.bands.map(\.id) == standard.bands.map(\.id))
        #expect(personal.bands.first { $0.id == ZoneBand.highSpeedID }?.lowerBound == 22)
        #expect(personal.bands.first { $0.id == ZoneBand.sprintID }?.lowerBound == 28)
        #expect(standard.bands.first { $0.id == "run" }?.lowerBound == SpeedThresholds.standardRunKmh)
    }
}
