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
}
