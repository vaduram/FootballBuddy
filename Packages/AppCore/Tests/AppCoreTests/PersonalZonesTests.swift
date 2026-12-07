@testable import AppCore
import Foundation
import Testing

struct PersonalZonesTests {
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    func summary(daysAgo: Double, topKmh: Double? = nil, vift: Double? = nil, kind: SessionKind = .training) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: now.addingTimeInterval(-daysAgo * 86_400))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.sustainedTopSpeed = topKmh.map { $0 / 3.6 }
        if let vift { s.fitnessTest = FitnessTestOutcome(kind: .ift3015, viftKmh: vift, complete: true) }
        return s
    }

    @Test func oneGpsJumpCannotSetTheTopSpeed() {
        let robust = PersonalSpeeds.robustTopSpeed([28.0, 29.0, 43.0])
        let single = PersonalSpeeds.robustTopSpeed([27.5])
        let none = PersonalSpeeds.robustTopSpeed([])
        #expect(robust == 29.0)
        #expect(single == 27.5)
        #expect(none == nil)
    }

    @Test func manySessionsUseThe95thPercentileWhenItIsLower() {
        let values = (0..<41).map { 25.0 + Double($0) * 0.1 }
        let robust = PersonalSpeeds.robustTopSpeed(values) ?? 0
        // Second best 28.9; the 95th percentile of 41 values sits at index 38 = 28.8.
        #expect(isClose(robust, 28.8))
    }

    @Test func topSpeedComesFromTheLastTwelveMonthsOnly() {
        let speeds = PersonalSpeeds(summaries: [
            summary(daysAgo: 400, topKmh: 33), summary(daysAgo: 380, topKmh: 32),
            summary(daysAgo: 10, topKmh: 28), summary(daysAgo: 20, topKmh: 27), summary(daysAgo: 30, topKmh: 26),
        ], now: now)
        #expect(speeds.mssKmh == 27)
        #expect(speeds.mssSessions == 3)
        #expect(speeds.calibratedMSSKmh == nil)
    }

    @Test func fiveSessionsCalibrateTheTopSpeed() {
        let speeds = PersonalSpeeds(summaries: (1...5).map { summary(daysAgo: Double($0), topKmh: 25 + Double($0)) }, now: now)
        let calibrated = speeds.calibratedMSSKmh
        #expect(calibrated == 29)
    }

    @Test func aerobicSpeedIsVIFTMinusTwoFromARecentTest() {
        let speeds = PersonalSpeeds(summaries: [summary(daysAgo: 70, vift: 17.5), summary(daysAgo: 20, vift: 18)], now: now)
        let mas = speeds.masKmh
        #expect(mas == 16)
        #expect(!speeds.viftStale)
    }

    @Test func anOldTestAsksForARetestInsteadOfSettingZones() {
        let speeds = PersonalSpeeds(summaries: [summary(daysAgo: 100, vift: 18)], now: now)
        let mas = speeds.masKmh
        let vift = speeds.viftKmh
        #expect(mas == nil)
        #expect(vift == 18)
        #expect(speeds.viftStale)
    }

    @Test func anImplausibleTestIsIgnored() {
        let speeds = PersonalSpeeds(summaries: [summary(daysAgo: 5, vift: 9)], now: now)
        let vift = speeds.viftKmh
        #expect(vift == nil)
    }

    /// FITNESS.md §2.3 worked example: VIFT 18 → MAS 16; MSS 28 → sprint 22.4.
    @Test func workedExampleFromTheResearch() {
        let thresholds = SpeedThresholds.personal(mssKmh: 28, masKmh: 16)
        let zones = ZoneScale.speed(thresholds)
        #expect(thresholds.highSpeedSource == .aerobicSpeed)
        #expect(thresholds.sprintSource == .sprintSpeed)
        #expect(zones.bands.map { ($0.lowerBound * 10).rounded() / 10 } == [0, 7.2, 12.8, 16, 22.4])
    }

    @Test func aSmallSpeedReserveKeepsTheSprintEntryJustAboveFastRunning() {
        // 80 % of 25 = 20 would sit at MAS 20, so the step above fast running applies: 30 % of the reserve (1.5) capped at 1.0.
        let thresholds = SpeedThresholds.personal(mssKmh: 25, masKmh: 20)
        #expect(isClose(thresholds.sprintKmh, 21.0))
        // 30 % of the reserve: 20 + 0.3 × 2.
        let small = SpeedThresholds.personal(mssKmh: 22, masKmh: 20)
        #expect(isClose(small.sprintKmh, 20.6))
        let slow = SpeedThresholds.personal(mssKmh: 22, masKmh: nil)
        #expect(slow.sprintKmh > slow.highSpeedKmh)
    }

    @Test func thePlayerIsToldWhereEachThresholdComesFrom() {
        let strings = L10n.metrics(.en)
        let speeds = PersonalSpeeds(mssKmh: 28, mssSessions: 6, viftKmh: 18, viftDate: now, viftStale: false)
        let lines = strings.personalZoneLines(speeds: speeds, thresholds: .personal(mssKmh: 28, masKmh: 16),
                                              testDate: "2 Nov", language: .en)
        #expect(lines == [
            "Fast running from 16.0 km/h: your aerobic speed, from your 30-15 test on 2 Nov (18.0 km/h minus 2 km/h, about ±1.6 km/h).",
            "Sprinting from 22.4 km/h: 80 % of your top speed of 28.0 km/h (second best of the last 12 months, held for 2 s).",
        ])
        let learning = PersonalSpeeds(mssKmh: 27, mssSessions: 2, viftKmh: 18, viftDate: now, viftStale: true)
        let early = strings.personalZoneLines(speeds: learning, thresholds: .personal(mssKmh: nil, masKmh: nil),
                                              testDate: "2 Aug", language: .en)
        #expect(early[0].hasPrefix("Your last 30-15 test (2 Aug) is older than 12 weeks"))
        #expect(early[1] == "Sprinting stays at the standard 25.2 km/h until 5 sessions show your top speed (2 so far).")
        #expect(strings.maxHeartRateNote(.ageEstimate, source: .automatic)?.contains("±11 bpm") == true)
        #expect(strings.maxHeartRateNote(.measured, source: .automatic) == nil)
    }

    @Test func standardModeIgnoresThePersonalAnchors() {
        let settings = AppSettings()
        #expect(settings.speedThresholds(personalTopSpeedKmh: 28, aerobicSpeedKmh: 16) == .standard)
        #expect(settings.speedZones(personalTopSpeedKmh: 28, aerobicSpeedKmh: 16) == .footballSpeedKmh)
    }

    @Test func personalZonesStayValidForAnyAnchors() {
        for mss in [0.0, 10, 18, 22, 25, 30, 38] {
            for mas in [nil, 9.0, 10, 12, 16, 20, 26] as [Double?] {
                let thresholds = SpeedThresholds.personal(mssKmh: mss, masKmh: mas)
                let zones = ZoneScale.speed(thresholds)
                #expect(zones.bands.count == 5)
                #expect(thresholds.sprintKmh > thresholds.highSpeedKmh)
            }
        }
    }

    @Test func sessionsKeepTheStandardBandsBesideThePersonalOnes() {
        var settings = AppSettings()
        settings.speedZoneMode = .personal
        settings.sprintMinDuration = 2
        // 4 s at 23.4 km/h (6.5 m/s): a personal sprint above 22.4 km/h, no standard one.
        let record = SessionRecord(kind: .match, startDate: now,
                                   locations: Fixture.run(speeds: [3, 3, 6.5, 6.5, 6.5, 6.5, 3, 3]))
        let analysis = SessionAnalysis(record: record, settings: settings,
                                       context: AnalysisContext(currentYear: 2026, personalTopSpeedKmh: 28, aerobicSpeedKmh: 16))
        let summary = SessionSummary(record: record, analysis: analysis)
        #expect(analysis.report.movement.sprints.count == 1)
        #expect(analysis.standardSprints == 0)
        #expect(isClose(analysis.highSpeedMeters, 26))
        #expect(isClose(analysis.standardHighSpeedMeters, 26))
        #expect(isClose(analysis.standardSprintMeters, 0))
        #expect(summary.speedThresholds?.sprintSource == .sprintSpeed)
        #expect(summary.standardSprints == 0)
    }

    @Test func standardSprintsNeedTwoSeconds() {
        let record = SessionRecord(kind: .match, startDate: now, locations: Fixture.run(speeds: [3, 7.5, 3, 7.5, 7.5, 3]))
        let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        #expect(analysis.standardSprints == 1)
        #expect(isClose(analysis.standardSprintMeters, 22.5))
    }

    @Test func standardSprintsIgnoreTheLongerSprintThePlayerChose() {
        var settings = AppSettings()
        settings.sprintMinDuration = 3
        let record = SessionRecord(kind: .match, startDate: now, locations: Fixture.run(speeds: [3, 7.5, 3, 7.5, 7.5, 3]))
        let analysis = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
        #expect(analysis.standardSprints == 1)
        #expect(analysis.sprints.isEmpty)
    }
}

struct HeartRateMinutesTests {
    @Test func secondsAboveAShareCountHeldSamples() {
        let samples = [HeartRateSample(time: 0, bpm: 150), HeartRateSample(time: 5, bpm: 172),
                       HeartRateSample(time: 10, bpm: 181), HeartRateSample(time: 15, bpm: 160),
                       HeartRateSample(time: 100, bpm: 185)]
        #expect(HeartRateAnalyzer.secondsAtOrAbove(samples, bpm: 170) == 10)
        #expect(HeartRateAnalyzer.secondsAtOrAbove(samples, bpm: 180) == 5)
    }

    @Test func sessionSummaryCarriesMinutesAbove85And90Percent() {
        var settings = AppSettings()
        settings.maxHeartRateSource = .custom(200)
        let beats = (0..<120).map { HeartRateSample(time: Double($0) * 5, bpm: $0 < 60 ? 175 : 182) }
        let record = SessionRecord(kind: .match, startDate: Date(), heartRates: beats)
        let analysis = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
        let summary = SessionSummary(record: record, analysis: analysis)
        // 170 bpm = 85 %: every held sample; 180 bpm = 90 %: the last 59 held samples.
        #expect(summary.secondsAbove85 == 595)
        #expect(summary.secondsAbove90 == 295)
        #expect(analysis.maxHeartRateBasis == .custom)
    }

    @Test func noHeartRateNoMinutes() {
        let record = SessionRecord(kind: .match, startDate: Date())
        let summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                               context: AnalysisContext(currentYear: 2026)))
        #expect(summary.secondsAbove85 == nil)
    }

    @Test func reserveZonesNeedARestingHeartRate() {
        var settings = AppSettings()
        settings.heartRateZoneMode = .reserve
        let reserve = settings.heartRateZones(maxHeartRate: 200, restingHeartRate: 50)
        let fallback = settings.heartRateZones(maxHeartRate: 200, restingHeartRate: nil)
        // 50 + 0.6 × 150 = 140, … , 50 + 0.9 × 150 = 185.
        #expect(reserve.bands.map(\.lowerBound) == [0, 140, 155, 170, 185])
        #expect(fallback == .heartRate(maxHeartRate: 200))
    }

    @Test func restingBaselineNeedsSevenMorningsInThirtyDays() {
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        let days = (0..<6).map { DailyValue(day: now.addingTimeInterval(-Double($0) * 86_400), value: 50 + Double($0)) }
        #expect(RestingHeartRateBaseline.value(days, now: now) == nil)
        let more = days + [DailyValue(day: now.addingTimeInterval(-6 * 86_400), value: 60),
                           DailyValue(day: now.addingTimeInterval(-40 * 86_400), value: 90)]
        // 50, 51, 52, 53, 54, 55, 60 → median 53; the reading 40 days back is outside the window.
        #expect(RestingHeartRateBaseline.value(more, now: now) == 53)
    }

    @Test func theBasisTellsAnEstimateFromAMeasurement() {
        var settings = AppSettings()
        settings.birthYear = 1990
        #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: nil) == .ageEstimate)
        #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: 199) == .measured)
        #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: 150) == .ageEstimate)
        settings.birthYear = nil
        #expect(settings.maxHeartRateBasis(currentYear: 2026, measured: nil) == .fallback)
        #expect(MaxHeartRateBasis.fallback.isEstimated)
    }
}
