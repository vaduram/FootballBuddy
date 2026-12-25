@testable import AppCore
import Foundation
import Testing

struct PresentationTests {
    // MARK: The heatmap legend

    @Test func theBrightestSquaresShareIsOneOverTheSumOfTheValues() throws {
        // Cells of 3, 1 and 0 seconds: the busiest holds 3 of the 4 seconds.
        let map = Heatmap(columns: 3, rows: 1, values: [1, 1.0 / 3, 0])
        #expect(abs(try #require(map.peakShare) - 0.75) < 1e-9)
    }

    @Test func anEmptyMapHasNoShare() {
        #expect(Heatmap(columns: 2, rows: 1, values: [0, 0]).peakShare == nil)
    }

    // MARK: The steady-run band

    private func trend(bpm: [Double], noise: Double) -> HeartRateAtSpeed {
        let start = Date(timeIntervalSince1970: 1_790_000_000)
        return HeartRateAtSpeed(referenceKmh: 9, source: .watch, slope: 5, noiseBpm: noise,
                                points: bpm.enumerated().map { .init(date: start.addingTimeInterval(Double($0.offset) * 86_400), bpm: $0.element) },
                                recentMean: nil, previousMean: nil, recentCount: 0, previousCount: 0)
    }

    @Test func theUsualBandIsTheMeanPlusAndMinusTheOwnSpread() throws {
        let values: [Double] = [150, 152, 154, 156, 158, 150, 152, 158]
        let sd = Stats(values)!.sd, mean = Stats(values)!.mean
        let band = try #require(trend(bpm: values, noise: sd).usualBand)
        #expect(abs(band.lowerBound - (mean - sd)) < 1e-9 && abs(band.upperBound - (mean + sd)) < 1e-9)
    }

    @Test func noBandUntilTheSpreadIsTheirOwn() {
        #expect(trend(bpm: [150, 152, 154, 156, 158, 150, 152], noise: HeartRateAtSpeedTrend.defaultNoiseBpm).usualBand == nil)
    }

    // MARK: Nothing says a series was broken

    @Test func noBadgeOrStreakTextSaysASeriesWasBroken() {
        let words = ["broke", "broken", " lost", "ended", "přerušen", "ztrac", "zruš", "unterbroch", "verloren", "gerissen", "beendet",
                     "interrompu", "perdu", "rompu", "interrumpid", "perdid", "rota", "roto", "przerwan", "utrac", "zerwan"]
        for language in AppLanguage.allCases {
            let s = L10n.motivation(language)
            var texts = [s.streakPauseNote, s.levelsNote, s.principle]
            for kind in AchievementKind.allCases { texts += [s.title(kind), s.rule(kind)] }
            for unit in AchievementUnit.allCases { texts += [s.streakNow(3, unit), s.progress(1, 4, unit)] }
            for text in texts {
                for word in words {
                    #expect(!text.lowercased().contains(word), "\(language): \(text)")
                }
            }
        }
    }

    // MARK: Labels with their number

    @Test func theReadinessLabelsCarryTheirNumbers() {
        for language in AppLanguage.allCases {
            let t = L10n.insights(language)
            #expect(t.rdLearning(1, 4).contains("1") && t.rdLearning(1, 4).contains("4"))
            #expect(t.ciOK(18, 19).contains("18") && t.ciOK(18, 19).contains("19"))
        }
    }

    @Test func theLegendAndTheBandSayTheirNumbers() {
        for language in AppLanguage.allCases {
            let s = ReminderPlanStrings.strings(language)
            let legend = s.heatLegend("4.2", 294)
            #expect(legend.contains("4.2") && legend.contains("294"))
            let band = s.usualBand(148, 158)
            #expect(band.contains("148") && band.contains("158"))
            let counts = s.remindersCounts(12, 5)
            #expect(counts.contains("12") && counts.contains("5") && counts.contains("4"))
        }
    }
}

extension LocalizationAuditTests {
    static func fields(of s: ReminderPlanStrings) -> [String: [String]] {
        [
            "remindersTitle": [s.remindersTitle],
            "remindersCounts": [s.remindersCounts(Probe.ints[0], Probe.ints[1])] + Probe.counts.map { s.remindersCounts($0, 4) }
                + Probe.counts.map { s.remindersCounts(4, $0) },
            "remindersActed": [s.remindersActed],
            "remindersOnDevice": [s.remindersOnDevice],
            "remindersThinning": [s.remindersThinning],
            "remindersThinnedNow": [s.remindersThinnedNow(Probe.texts[0])],
            "kindCheckIn": [s.kindCheckIn],
            "kindWarmUp": [s.kindWarmUp],
            "kindHomeStrength": [s.kindHomeStrength],
            "kindBedtime": [s.kindBedtime],
            "kindWeeklyReview": [s.kindWeeklyReview],
            "kindEffort": [s.kindEffort],
            "kindPlan": [s.kindPlan],
            "kindSupplements": [s.kindSupplements],
            "planTitle": [s.planTitle],
            "planIntro": [s.planIntro],
            "planWhat": [s.planWhat],
            "planWhen": [s.planWhen],
            "planWhere": [s.planWhere],
            "planFallback": [s.planFallback],
            "itemCopenhagen": [s.itemCopenhagen],
            "itemNordic": [s.itemNordic],
            "itemElevenPlusPart2": [s.itemElevenPlusPart2],
            "partMorning": [s.partMorning],
            "partAfternoon": [s.partAfternoon],
            "partEvening": [s.partEvening],
            "placeHome": [s.placeHome],
            "placeGym": [s.placeGym],
            "placePitch": [s.placePitch],
            "planMake": [s.planMake],
            "planChange": [s.planChange],
            "planRemove": [s.planRemove],
            "planSave": [s.planSave],
            "planSummary": [s.planSummary(Probe.texts[0], Probe.texts[1], Probe.texts[2], Probe.texts[3])],
            "planFallbackLine": [s.planFallbackLine(Probe.texts[0], Probe.texts[1])],
            "planNote": [s.planNote],
            "planNotificationTitle": [s.planNotificationTitle],
            "heatLegend": [s.heatLegend(Probe.texts[0], Probe.ints[0])],
            "usualBand": [s.usualBand(Probe.ints[0], Probe.ints[1])],
        ]
    }
}
