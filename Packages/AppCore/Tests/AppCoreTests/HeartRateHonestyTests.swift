import Foundation
import Testing
@testable import AppCore

/// Research Dec 2026, package B5: minutes above 90 % only when they can be trusted (P16), gaps marked and not stretched
/// across fast running (C5), TRIMP from the wrist called approximate, the maximum learned by source (P44).
struct HeartRateHonestyTests {
    // MARK: Part 1: who sees minutes above 90 %

    @Test func theTrustRuleForAllFourCombinations() {
        #expect(HeartRateTrust.showsMinutesAbove90(sensor: .strap, basis: .measured))
        #expect(HeartRateTrust.showsMinutesAbove90(sensor: .strap, basis: .ageEstimate))
        #expect(HeartRateTrust.showsMinutesAbove90(sensor: .optical, basis: .measured))
        #expect(!HeartRateTrust.showsMinutesAbove90(sensor: .optical, basis: .ageEstimate))
    }

    @Test func aTypedMaximumCountsAsMeasuredAndTheFallbackDoesNot() {
        #expect(HeartRateTrust.showsMinutesAbove90(sensor: .optical, basis: .custom))
        #expect(!HeartRateTrust.showsMinutesAbove90(sensor: .optical, basis: .fallback))
        #expect(HeartRateTrust.showsMinutesAbove90(sensor: .strap, basis: .fallback))
        #expect(!HeartRateTrust.showsMinutesAbove90(sensor: nil, basis: .ageEstimate))
    }

    private func settings() -> AppSettings {
        var settings = AppSettings()
        settings.birthYear = 1992
        return settings
    }

    private func record(heartRateEvery step: Double) -> SessionRecord {
        let samples = stride(from: 0.0, through: 120, by: step).map { HeartRateSample(time: $0, bpm: 170) }
        return SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_795_953_600),
                             intervals: [ActiveInterval(period: 0, start: 0, end: 120)], heartRates: samples)
    }

    @Test func theAnalysisAppliesTheRuleToItsSensorAndItsMaximum() {
        let wrist = record(heartRateEvery: 5)
        let strap = record(heartRateEvery: 1)
        let estimated = AnalysisContext(currentYear: 2026)
        let measured = AnalysisContext(currentYear: 2026, measuredMaxHeartRate: 199)

        #expect(!SessionAnalysis(record: wrist, settings: settings(), context: estimated).showsMinutesAbove90)
        #expect(SessionAnalysis(record: wrist, settings: settings(), context: measured).showsMinutesAbove90)
        #expect(SessionAnalysis(record: strap, settings: settings(), context: estimated).showsMinutesAbove90)
        #expect(SessionAnalysis(record: strap, settings: settings(), context: measured).showsMinutesAbove90)
    }

    // MARK: Part 2: gaps

    private let zones = ZoneScale.heartRate(maxHeartRate: 200)

    /// A 50 s gap after the reading at 10 s (190 bpm), then one after 70 s (150 bpm). The player runs fast from 12 to 52 s.
    private var samples: [HeartRateSample] {
        [(0, 150), (5, 150), (10, 190), (60, 150), (65, 150), (70, 150), (120, 150), (125, 150)]
            .map { HeartRateSample(time: $0.0, bpm: $0.1) }
    }
    private let fast = [12.0...52.0]

    private func seconds(_ summary: HeartRateSummary?, bpm: Double) -> Double {
        let index = zones.bandIndex(for: bpm)!
        return summary?.zones[index].seconds ?? -1
    }

    @Test func timeInAGapDuringFastRunningIsNotAssignedToAZone() {
        let summary = HeartRateAnalyzer.summarize(samples, zones: zones, fastRunning: fast)
        // The 190 reading would hold 30 s; 28 of them lie inside the fast stretch (12 to 40).
        #expect(seconds(summary, bpm: 190) == 2)
        // The gap during walking keeps the 30-s hold: 5 + 5 + 5 + 5 + 30 + 5.
        #expect(seconds(summary, bpm: 150) == 55)
    }

    @Test func withoutFastRunningTheHoldStands() {
        let summary = HeartRateAnalyzer.summarize(samples, zones: zones)
        #expect(seconds(summary, bpm: 190) == 30)
        #expect(seconds(summary, bpm: 150) == 55)
    }

    @Test func theAverageAndTheStoredFiguresKeepThePlainHold() {
        let plain = HeartRateAnalyzer.summarize(samples, zones: zones)
        let gapped = HeartRateAnalyzer.summarize(samples, zones: zones, fastRunning: fast)
        let at150: Double = 150 * (5 + 5 + 5 + 5 + 30 + 5)
        let at190: Double = 190 * 30
        let expected: Double = (at150 + at190) / 85
        #expect(isClose(gapped?.average ?? 0, expected))
        #expect(gapped?.average == plain?.average)
        #expect(gapped?.maximum == plain?.maximum)
        #expect(HeartRateAnalyzer.secondsAtOrAbove(samples, bpm: 180) == 30)
    }

    @Test func aShortGapDuringFastRunningIsNotAGap() {
        let steady = [0.0, 10, 20].map { HeartRateSample(time: $0, bpm: 150) }
        let summary = HeartRateAnalyzer.summarize(steady, zones: zones, fastRunning: [0.0...20])
        #expect(seconds(summary, bpm: 150) == 20)
    }

    @Test func fastRunningComesFromTheSegmentsAtTheHighSpeedEntry() {
        let segments = [
            TrackSegment(start: 0, end: 1, meters: 2), TrackSegment(start: 1, end: 2, meters: 6),
            TrackSegment(start: 2, end: 3, meters: 7), TrackSegment(start: 3, end: 4, meters: 2),
            TrackSegment(start: 10, end: 11, meters: 6),
        ]
        // 19.8 km/h = 5.5 m/s.
        #expect(HeartRateAnalyzer.fastRunning(segments, aboveKmh: 19.8) == [1.0...3.0, 10.0...11.0])
        #expect(HeartRateAnalyzer.fastRunning(segments, aboveKmh: 30) == [])
    }

    @Test func coverageIsTheShareWithAValueAlsoWhileRunningFast() throws {
        let coverage = try #require(HeartRateCoverage.build(
            samples: samples, intervals: [ActiveInterval(period: 0, start: 0, end: 125)], fastRunning: fast))
        // A reading counts 5 s beside a gap, so of each 50 s gap 10 s are covered: 125 − 2 × 40 = 45 s.
        #expect(isClose(coverage.share, 45.0 / 125))
        #expect(coverage.percent == 36)
        // 40 s of fast running, 3 of them covered (12.5, 13.5 and 14.5).
        #expect(isClose(coverage.fastShare ?? -1, 3.0 / 40))
        #expect(coverage.fastPercent == 8)
        #expect(coverage.showsFastShare)
    }

    @Test func theFastShareIsLeftOutWhenItIsAboutTheWholeOrTooShort() throws {
        let steady = (0...60).map { HeartRateSample(time: Double($0) * 2, bpm: 150) }
        let intervals = [ActiveInterval(period: 0, start: 0, end: 120)]
        let full = try #require(HeartRateCoverage.build(samples: steady, intervals: intervals, fastRunning: [10.0...60]))
        #expect(full.share == 1)
        #expect(full.fastShare == 1)
        #expect(!full.showsFastShare)
        let short = try #require(HeartRateCoverage.build(samples: samples, intervals: [ActiveInterval(period: 0, start: 0, end: 125)],
                                                         fastRunning: [12.0...20]))
        #expect(short.fastShare == nil)
        #expect(!short.showsFastShare)
        #expect(HeartRateCoverage.build(samples: [], intervals: intervals) == nil)
    }

    @Test func theAnalysisCarriesTheFastWindowsAndTheCoverage() throws {
        var speeds = [Double](repeating: 2, count: 12)
        speeds += [Double](repeating: 7, count: 40)
        speeds += [Double](repeating: 2, count: 73)
        let session = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_795_953_600),
                                    intervals: [ActiveInterval(period: 0, start: 0, end: 125)],
                                    locations: Fixture.run(speeds: speeds), heartRates: samples)
        let analysis = SessionAnalysis(record: session, settings: settings(), context: AnalysisContext(currentYear: 2026))
        #expect(analysis.report.fastRunning.count == 1)
        let top = analysis.report.heartRate?.zones.last?.seconds
        #expect(top == 2)
        let coverage = try #require(analysis.heartRateCoverage)
        #expect(coverage.percent == 36)
        #expect(coverage.showsFastShare)
        #expect(analysis.periods.first?.heartRate?.zones.last?.seconds == 2)
    }

    // MARK: Part 3: TRIMP from the wrist is approximate

    private func lines(sensor: HeartRateSensor, effort: Int?) -> [String] {
        let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190)
        let profile = HeartRateProfile(firstBpm: 150, seconds: [3_000, 1_200], gapSeconds: 0, sensor: sensor)
        let session = LoadScenario.summary(start: LoadScenario.now, effort: effort, minutes: 75, profile: profile)
        return calibration.load(session).lines(calibration: calibration, language: .en)
    }

    @Test func aWristLoadSaysApproximateAndWhy() {
        let unrated = lines(sensor: .optical, effort: nil)
        #expect(unrated.first?.contains("approximate") == true)
        #expect(unrated.contains { $0.hasPrefix("Why?") && $0.contains("3.3 %") && $0.contains("9.0 %") && $0.contains("effort rating") })
        let rated = lines(sensor: .optical, effort: 6)
        #expect(rated.contains("Heart-rate load from the wrist sensor is approximate: the sensor is less exact at high intensity."))
        #expect(rated.contains { $0.hasPrefix("Why?") })
    }

    @Test func aStrapLoadHasNoLabel() {
        for effort in [nil, 6] {
            let text = lines(sensor: .strap, effort: effort).joined(separator: " | ")
            #expect(!text.contains("approximate"))
            #expect(!text.contains("Why?"))
        }
    }

    @Test func theApproximateLabelExistsInEverySixLanguage() {
        for language in AppLanguage.allCases {
            let strings = L10n.load(language)
            #expect(strings.sessionFromHeartRateApprox(120) != strings.sessionFromHeartRate(120))
            #expect(strings.sensorOpticalWhy.contains("3,3") || strings.sensorOpticalWhy.contains("3.3"))
        }
    }

    // MARK: Part 4: learning the maximum by source

    let now = Date(timeIntervalSince1970: 1_795_953_600)
    /// 34 years old: 208 − 0.7 × 34.
    let estimate = 184.2

    private func session(daysAgo: Double, heartRate: Double, sensor: HeartRateSensor = .optical,
                         test: FitnessTestKind? = nil) -> SessionSummary {
        let record = SessionRecord(kind: .training, startDate: now.addingTimeInterval(-daysAgo * 86_400))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.sustainedMaxHeartRate = heartRate
        s.heartRateProfile = HeartRateProfile(firstBpm: 100, seconds: [60], gapSeconds: 0, sensor: sensor)
        s.fitnessTest = test.map { FitnessTestOutcome(kind: $0, complete: true) }
        return s
    }

    @Test func aStrapSessionRaisesTheMaximumAtOnce() {
        let profile = PlayerProfile([session(daysAgo: 3, heartRate: 199, sensor: .strap)], now: now, ageEstimate: estimate)
        #expect(profile.maxHeartRate == 199)
    }

    @Test func aRunToExhaustionRaisesItAtOnceEvenOnTheWrist() {
        let profile = PlayerProfile([session(daysAgo: 3, heartRate: 197, sensor: .optical, test: .ift3015)],
                                    now: now, ageEstimate: estimate)
        #expect(profile.maxHeartRate == 197)
    }

    @Test func aSubmaximalTestDoesNotCount() {
        let profile = PlayerProfile([session(daysAgo: 3, heartRate: 197, sensor: .optical, test: .submax)],
                                    now: now, ageEstimate: estimate)
        #expect(profile.maxHeartRate == nil)
    }

    @Test func aWristSessionStillNeedsASecondOneWithin3Beats() {
        let one = PlayerProfile([session(daysAgo: 3, heartRate: 199)], now: now, ageEstimate: estimate)
        #expect(one.maxHeartRate == nil)
        let two = PlayerProfile([session(daysAgo: 3, heartRate: 199), session(daysAgo: 20, heartRate: 197)],
                                now: now, ageEstimate: estimate)
        #expect(two.maxHeartRate == 199)
    }

    @Test func aWristValueAboveAStrapValueStaysUnconfirmed() {
        let profile = PlayerProfile([session(daysAgo: 3, heartRate: 199), session(daysAgo: 8, heartRate: 190, sensor: .strap)],
                                    now: now, ageEstimate: estimate)
        #expect(profile.maxHeartRate == 190)
    }

    @Test func aStrapValueNeedsNoAgeEstimate() {
        let profile = PlayerProfile([session(daysAgo: 3, heartRate: 190, sensor: .strap)], now: now)
        #expect(profile.maxHeartRate == 190)
    }

    private func wrist(_ bpm: [Double]) -> [HeartRateSample] {
        bpm.enumerated().map { HeartRateSample(time: Double($0.offset) * 5, bpm: $0.element) }
    }

    private let spike: [Double] = Array(repeating: 150, count: 6) + [195, 196, 195] + Array(repeating: 150, count: 6)

    @Test func aWindowWithAJumpOfMoreThan25IsNoCandidate() {
        let samples = wrist(spike)
        #expect(HeartRateAnalyzer.sustainedMaximum(samples) == 195)
        #expect(HeartRateAnalyzer.sustainedMaximum(samples, skippingJumps: true) == 150)
    }

    @Test func aRecordingWithAJumpInEveryWindowKeepsThePlainRule() {
        let samples = wrist([120, 160, 120, 160, 120, 160, 120])
        #expect(HeartRateAnalyzer.sustainedMaximum(samples, skippingJumps: true) == 160)
        #expect(HeartRateAnalyzer.sustainedMaximum(samples) == 160)
    }

    @Test func aJumpOfExactly25IsStillACandidate() {
        let samples = wrist([150, 150, 175, 175, 175, 175, 175])
        #expect(HeartRateAnalyzer.sustainedMaximum(samples, skippingJumps: true) == 175)
    }

    @Test func onlyTheWristSensorSkipsJumps() {
        let optical = HeartRateAnalyzer.summarize(wrist(spike), zones: zones)
        #expect(optical?.sustainedMaximum == 150)
        let strap = spike.enumerated().map { HeartRateSample(time: Double($0.offset), bpm: $0.element) }
        #expect(HeartRateAnalyzer.summarize(strap, zones: zones)?.sustainedMaximum == 195)
    }

    @Test func aSteadyClimbIsNotAnArtefact() {
        let climb = wrist([120, 130, 140, 150, 160, 170, 180, 185, 186, 187])
        #expect(HeartRateAnalyzer.summarize(climb, zones: zones)?.sustainedMaximum == 185)
    }
}
