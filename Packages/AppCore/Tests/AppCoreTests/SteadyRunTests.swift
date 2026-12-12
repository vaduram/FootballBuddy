@testable import AppCore
import Foundation
import Testing

/// Heart rate at speed from steady runs in ordinary sessions (docs/research/algorithms/FITNESS.md 2.2).
struct SteadyRunTests {
    /// Per-second speeds in km/h; heart rate settles towards `bpm(speed)` and is sampled every `heartEvery` seconds.
    func session(_ kmh: [Double], heartEvery: Int = 5, bpm: (Double) -> Double = { 80 + 6.5 * $0 }) -> SessionRecord {
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_790_000_000))
        record.locations = Fixture.run(speeds: kmh.map { $0 / 3.6 })
        var heart = 100.0
        for (second, speed) in kmh.enumerated() {
            heart += (bpm(speed) - heart) / 20
            if second % heartEvery == 0 {
                record.heartRates.append(HeartRateSample(time: Double(second), bpm: heart.rounded()))
            }
        }
        record.intervals = [ActiveInterval(period: 0, start: 0, end: Double(kmh.count))]
        return record
    }

    /// Walking, a 5-minute jog, then football: short bursts that never stay steady.
    var warmUpThenPlay: [Double] {
        Array(repeating: 5, count: 120) + Array(repeating: 9, count: 300)
            + (0..<900).map { [3, 14, 6, 18, 2, 11][($0 / 10) % 6] }
    }

    @Test func aWarmUpJogIsOneSteadyRun() throws {
        let runs = SteadyRunDetector.runs(session(warmUpThenPlay))
        #expect(runs.count == 1)
        let run = try #require(runs.first)
        #expect(abs(run.speedKmh - 9) < 0.2)
        #expect(run.seconds >= 180 && run.seconds <= 240)
        #expect(abs(run.heartRate - 138.5) < 2, "\(run.heartRate)")
        #expect(run.source == .watch)
    }

    @Test func oneSecondHeartRateMeansAStrap() throws {
        let run = try #require(SteadyRunDetector.runs(session(warmUpThenPlay, heartEvery: 1)).first)
        #expect(run.source == .strap)
    }

    @Test func tooShortTooSlowTooFastOrUnsteadyIsNoRun() {
        let walk = Array(repeating: 4.0, count: 60)
        #expect(SteadyRunDetector.runs(session(walk + Array(repeating: 9, count: 150) + walk)).isEmpty)
        #expect(SteadyRunDetector.runs(session(walk + Array(repeating: 6, count: 300) + walk)).isEmpty)
        #expect(SteadyRunDetector.runs(session(walk + Array(repeating: 14, count: 300) + walk)).isEmpty)
        let surging = (0..<300).map { ($0 / 30) % 2 == 0 ? 7.5 : 11.0 }
        #expect(SteadyRunDetector.runs(session(walk + surging + walk)).isEmpty)
    }

    @Test func aLongJogCountsOnceAtMinuteThreeToFour() throws {
        let runs = SteadyRunDetector.runs(session(Array(repeating: 4, count: 60) + Array(repeating: 10, count: 1200)))
        #expect(runs.count == 1)
        #expect(try #require(runs.first).seconds == SteadyRunDetector.maxSeconds)
    }

    /// A run that ends in a GPS gap ends at its last speed: the heart rate is not averaged over the gap.
    @Test func aRunEndsAtItsLastSpeedNotInATrailingGap() throws {
        var record = session(Array(repeating: 4, count: 60) + Array(repeating: 10, count: 230) + Array(repeating: 4, count: 120))
        record.locations.removeAll { $0.time > 260 && $0.time <= 290 }
        let run = try #require(SteadyRunDetector.runs(record).first)
        #expect(run.start == 60)
        #expect(run.seconds == 200)
    }

    @Test func aRunRightAfterRepeatedSprintsIsLeftOut() {
        let record = session(warmUpThenPlay)
        #expect(SteadyRunDetector.runs(record, sprintStarts: [20, 100]).isEmpty)
        #expect(SteadyRunDetector.runs(record, sprintStarts: [20]).count == 1)
    }

    @Test func aSwingingHeartRateOrATestSessionGivesNoRun() {
        var loose = session(warmUpThenPlay)
        for i in loose.heartRates.indices where loose.heartRates[i].time >= 300 && loose.heartRates[i].time < 420 {
            loose.heartRates[i].bpm = i % 2 == 0 ? 125 : 155
        }
        #expect(SteadyRunDetector.runs(loose).isEmpty)

        var test = session(warmUpThenPlay)
        test.fitnessTest = FitnessTestRecord(kind: .submax, start: 0, completedStages: 3)
        #expect(SteadyRunDetector.runs(test).isEmpty)
    }

    @Test func summaryKeepsTheRunsAndOldIndexesStillLoad() throws {
        let record = session(warmUpThenPlay)
        let summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                              context: AnalysisContext(currentYear: 2026)))
        #expect(summary.steadyRuns?.count == 1)
        #expect(summary.analysisVersion == SessionSummary.currentAnalysisVersion)
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(summary)) as! [String: Any]
        json["steadyRuns"] = nil
        json["analysisVersion"] = nil
        json["heartRateAtReferenceSpeed"] = 151.0
        let old = try JSONDecoder().decode(SessionSummary.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.steadyRuns == nil)
        #expect(old.analysisVersion == nil)
    }

    @Test func anArtefactInsideARunLeavesTheSummaryUnchanged() throws {
        let clean = session(warmUpThenPlay)
        var noisy = clean
        let run = try #require(SteadyRunDetector.runs(clean).first)
        noisy.heartRates.append(HeartRateSample(time: run.start + run.seconds - 12, bpm: 252))
        noisy.heartRates.append(HeartRateSample(time: run.start + run.seconds - 11, bpm: 12))
        func summary(_ record: SessionRecord) -> SessionSummary {
            SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                    context: AnalysisContext(currentYear: 2026)))
        }
        #expect(summary(clean).steadyRuns?.count == 1)
        #expect(summary(noisy) == summary(clean))
    }

    @Test func summariesFromAnOlderAnalysisAreRecomputedOnce() throws {
        let store = InMemorySessionStore()
        let library = SessionLibrary(store: store)
        let record = session(warmUpThenPlay)
        var summary = try library.save(record, settings: AppSettings(), now: record.startDate)
        #expect(try !library.reindexIfOutdated(settings: AppSettings(), now: record.startDate))
        summary.analysisVersion = nil
        summary.steadyRuns = nil
        try store.save(record, summary: summary)
        #expect(try library.reindexIfOutdated(settings: AppSettings(), now: record.startDate))
        let updated = try #require(try library.summaries().first)
        #expect(updated.analysisVersion == SessionSummary.currentAnalysisVersion)
        #expect(updated.steadyRuns?.count == 1)
    }

    // MARK: Trend

    let now = Date(timeIntervalSince1970: 1_795_860_000)

    func summary(daysAgo: Double, runs: [(kmh: Double, bpm: Double)], source: FitnessHeartRateSource = .watch) -> SessionSummary {
        var record = SessionRecord(kind: .training, startDate: now.addingTimeInterval(-daysAgo * 86_400))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 3600)]
        var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                              context: AnalysisContext(currentYear: 2026)))
        summary.steadyRuns = runs.enumerated().map {
            SteadyRun(start: 300 + Double($0.offset) * 600, seconds: 200, speedKmh: $0.element.kmh, heartRate: $0.element.bpm, source: source)
        }
        return summary
    }

    @Test func runsAreConvertedToThePlayersReferenceSpeed() throws {
        let sessions = [9.2, 9.4, 9.1, 9.3, 9.6, 10.6].enumerated().map { index, kmh in
            summary(daysAgo: 40 - Double(index) * 5, runs: [(kmh, 100 + 5 * kmh)])
        }
        let trend = try #require(HeartRateAtSpeedTrend.compute(summaries: sessions, now: now))
        #expect(trend.referenceKmh == 9.5)
        #expect(isClose(trend.slope, 5, tolerance: 0.01))
        #expect(trend.points.allSatisfy { isClose($0.bpm, 147.5, tolerance: 0.01) })
        #expect(trend.noiseBpm == HeartRateAtSpeedTrend.defaultNoiseBpm)
    }

    func windows(before: [Double], recent: [Double], source: FitnessHeartRateSource = .watch) -> [SessionSummary] {
        before.enumerated().map { summary(daysAgo: 50 - Double($0.offset) * 3, runs: [(9, $0.element)], source: source) }
            + recent.enumerated().map { summary(daysAgo: 20 - Double($0.offset) * 3, runs: [(9, $0.element)], source: source) }
    }

    @Test func aChangeCountsOnlyBeyondTwiceTheNoise() throws {
        // Default noise 5 bpm with 3 runs a window: 2 × 5 × √(1/3 + 1/3) ≈ 8.2 bpm.
        let small = try #require(HeartRateAtSpeedTrend.compute(summaries: windows(before: [150, 151, 149], recent: [144, 145, 143]), now: now))
        #expect(small.direction == .steady)
        #expect(abs((small.thresholdBpm ?? 0) - 8.16) < 0.01)
        let large = try #require(HeartRateAtSpeedTrend.compute(summaries: windows(before: [150, 151, 149], recent: [140, 141, 139]), now: now))
        #expect(large.direction == .falling)
        let higher = try #require(HeartRateAtSpeedTrend.compute(summaries: windows(before: [140, 141, 139], recent: [150, 151, 149]), now: now))
        #expect(higher.direction == .rising)
    }

    @Test func theNoiseIsThePlayersOwnOnceThereAreEightRuns() throws {
        // A steady player: under 3 bpm of noise, so the 3 % floor decides (4.5 bpm at 150).
        let steady = try #require(HeartRateAtSpeedTrend.compute(
            summaries: windows(before: [150, 151, 150, 151, 150], recent: [145, 146, 145, 146]), now: now))
        #expect(steady.noiseBpm < 3)
        #expect(abs((steady.thresholdBpm ?? 0) - 150.4 * 0.03) < 0.01)
        #expect(steady.direction == .falling)
    }

    @Test func noDirectionWithoutThreeRunsInEachWindow() throws {
        let trend = try #require(HeartRateAtSpeedTrend.compute(summaries: windows(before: [150, 151], recent: [140, 141, 139]), now: now))
        #expect(trend.direction == nil)
        #expect(trend.points.count == 5)
        #expect(HeartRateAtSpeedTrend.compute(summaries: [], now: now) == nil)
    }

    @Test func strapAndWatchRunsAreNeverMixed() throws {
        let strap = windows(before: [150, 151, 149], recent: [140, 141, 139], source: .strap)
        let watch = windows(before: [160, 162, 158], recent: [170, 171, 169], source: .watch)
        let both = try #require(HeartRateAtSpeedTrend.compute(summaries: strap + watch, now: now))
        #expect(both.source == .strap)
        #expect(both.points.count == 6)
        #expect(both.direction == .falling)
        // Too few strap runs: the watch sensor carries the trend on its own.
        let fewStrap = windows(before: [150], recent: [140], source: .strap)
        let fallback = try #require(HeartRateAtSpeedTrend.compute(summaries: fewStrap + watch, now: now))
        #expect(fallback.source == .watch)
        #expect(fallback.direction == .rising)
    }

    @Test func theTrendInWordsInEveryLanguage() throws {
        let trend = try #require(HeartRateAtSpeedTrend.compute(summaries: windows(before: [153, 154, 152, 153], recent: [146, 145, 147, 146]), now: now))
        #expect(trend.direction == .falling)
        let english = try #require(L10n.fitness(.en).steadyTrendText(trend, language: .en))
        #expect(english == "In steady runs at 9 km/h your heart rate averaged 146 bpm over the last 4 weeks, against 153 bpm in the 4 weeks before (8 runs). "
            + "The drop is bigger than your usual variation, so your aerobic fitness has likely improved.")
        for language in AppLanguage.allCases {
            let text = try #require(L10n.fitness(language).steadyTrendText(trend, language: language))
            #expect(text.contains("146") && text.contains("153") && text.contains("9 km/h"), "\(language)")
        }
    }
}
