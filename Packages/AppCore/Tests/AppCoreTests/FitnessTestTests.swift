import AppCore
import Foundation
import Testing

struct FitnessTestTests {
    /// A submax test as the watch records it: 1 Hz GPS running north at each stage's speed,
    /// standing still in the breaks, heart rate every 5 s.
    func submaxSession(speeds: [Double] = [10, 11, 12], stageBpm: [Double] = [140, 150, 160], completed: Int = 3,
                       recoveryBpm: Double = 130, startOffset: Double = 30) -> SessionRecord {
        let plan = SubmaxProtocol.standard
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_800_000_000))
        var meters = 0.0
        let end = startOffset + plan.totalSeconds
        for second in 0...Int(end) {
            let t = Double(second)
            var bpm = 100.0
            var kmh = 0.0
            switch plan.phase(at: t - startOffset) {
            case .stage(let index, _, _) where t >= startOffset && index < completed:
                kmh = speeds[index]
                bpm = stageBpm[index]
            case .recovery, .done:
                bpm = recoveryBpm
            default:
                break
            }
            record.locations.append(LocationSample(time: t, coordinate: Fixture.north(meters), horizontalAccuracy: 5))
            meters += kmh / 3.6
            if second % 5 == 0 {
                record.heartRates.append(HeartRateSample(time: t, bpm: bpm))
            }
        }
        record.intervals = [ActiveInterval(period: 0, start: 0, end: end)]
        record.fitnessTest = FitnessTestRecord(kind: .submax, start: startOffset, completedStages: completed)
        return record
    }

    // MARK: Protocol

    @Test func submaxPhasesFollowTheProtocol() {
        let plan = SubmaxProtocol.standard
        #expect(plan.runSeconds == 660)
        #expect(plan.totalSeconds == 720)
        #expect(plan.phase(at: 0) == .stage(index: 0, elapsed: 0, remaining: 180))
        #expect(plan.phase(at: 190) == .rest(next: 1, remaining: 50))
        #expect(plan.phase(at: 245) == .stage(index: 1, elapsed: 5, remaining: 175))
        #expect(plan.phase(at: 659) == .stage(index: 2, elapsed: 179, remaining: 1))
        #expect(plan.phase(at: 700) == .recovery(remaining: 20))
        #expect(plan.phase(at: 720) == .done)
    }

    @Test func heartRateIsCapturedInTheLastMinuteOfEachStage() {
        let plan = SubmaxProtocol.standard
        #expect(!plan.isCapturing(at: 100))
        #expect(plan.isCapturing(at: 130))
        #expect(!plan.isCapturing(at: 200))
        #expect(plan.isCapturing(at: 600))
    }

    @Test func paceGuidanceUsesTheSpeedOverTheLastSeconds() {
        let fixes = Fixture.run(speeds: Array(repeating: 11 / 3.6, count: 20))
        let speed = PaceGuide.speedKmh(fixes, now: 19)
        let measured = speed ?? 0
        #expect(abs(measured - 11) < 0.2)
        #expect(PaceGuide.guidance(speedKmh: speed, targetKmh: 11) == .onPace)
        #expect(PaceGuide.guidance(speedKmh: speed, targetKmh: 12) == .tooSlow)
        #expect(PaceGuide.guidance(speedKmh: speed, targetKmh: 10) == .tooFast)
        #expect(PaceGuide.guidance(speedKmh: nil, targetKmh: 10) == .noSignal)
    }

    @Test func noPaceWithoutEnoughFixes() {
        let fixes = Fixture.run(speeds: [3, 3])
        let speed = PaceGuide.speedKmh(fixes, now: 2)
        #expect(speed == nil)
    }

    // MARK: 30-15 IFT

    @Test func iftSpeedsAndVIFT() {
        #expect(IFT3015.speedKmh(stage: 1) == 8)
        #expect(IFT3015.speedKmh(stage: 2) == 8.5)
        #expect(IFT3015.speedKmh(stage: 21) == 18)
        let vift = IFT3015.vift(lastCompletedStage: 20)
        #expect(vift == 17.5)
        let none = IFT3015.vift(lastCompletedStage: 0)
        #expect(none == nil)
    }

    @Test func iftLineBeepsAllowForTurns() {
        // 8 km/h = 2.22 m/s: 20 m in 9 s, 40 m in 18 s, 60 m in 27 s + 0.7 s for the turn.
        let times = IFT3015.lineTimes(stage: 1)
        #expect(times.count == 3)
        #expect(isClose(times[0], 9, tolerance: 0.01))
        #expect(isClose(times[1], 18, tolerance: 0.01))
        #expect(isClose(times[2], 27.7, tolerance: 0.01))
        // Faster stages fit more lines into the 30 s run, never one past its end.
        let fast = IFT3015.lineTimes(stage: 21)
        #expect(fast.count > times.count)
        #expect(fast.allSatisfy { $0 < IFT3015.runSeconds })
    }

    @Test func iftPhasesAlternateRunAndRecovery() {
        #expect(IFT3015.phase(at: 10) == .run(stage: 1, elapsed: 10, remaining: 20))
        #expect(IFT3015.phase(at: 35) == .recover(next: 2, remaining: 10))
        #expect(IFT3015.phase(at: 45) == .run(stage: 2, elapsed: 0, remaining: 30))
    }

    @Test func iftCuesFireOncePerTickRange() {
        let first = IFT3015.cues(from: -1, to: 0)
        #expect(first == [.start(stage: 1)])
        let stop = IFT3015.cues(from: 29.5, to: 30)
        #expect(stop == [.stop(stage: 1)])
        let ready = IFT3015.cues(from: 41.5, to: 42.5)
        #expect(ready == [.getReady(stage: 2)])
        // A late tick covering several cues still delivers each one, in order.
        let late = IFT3015.cues(from: 8, to: 19)
        #expect(late == [.line, .line])
        let none = IFT3015.cues(from: 31, to: 40)
        #expect(none.isEmpty)
    }

    // MARK: Scoring

    @Test func scoresHeartRateAtEachSpeedAndRecovery() throws {
        let outcome = try #require(FitnessTestScorer.outcome(submaxSession()))
        #expect(outcome.kind == .submax)
        #expect(outcome.complete)
        #expect(outcome.stages.map(\.targetKmh) == [10, 11, 12])
        for (stage, bpm) in zip(outcome.stages, [140.0, 150, 160]) {
            let heartRate = try #require(stage.heartRate)
            let speed = try #require(stage.speedKmh)
            #expect(isClose(heartRate, bpm))
            #expect(abs(speed - stage.targetKmh) < 0.3)
            #expect(stage.onPace)
        }
        let drop = try #require(outcome.recoveryDrop)
        #expect(isClose(drop, 30))
        #expect(outcome.keyStage?.targetKmh == 12)
    }

    @Test func offPaceStageDoesNotCount() throws {
        // The player ran the third stage at 10.5 instead of 12 km/h.
        let outcome = try #require(FitnessTestScorer.outcome(submaxSession(speeds: [10, 11, 10.5])))
        #expect(!outcome.stages[2].onPace)
        #expect(outcome.keyStage?.targetKmh == 11)
    }

    @Test func stoppedEarlyKeepsOnlyFinishedStages() throws {
        let outcome = try #require(FitnessTestScorer.outcome(submaxSession(completed: 2)))
        #expect(!outcome.complete)
        #expect(outcome.stages.count == 2)
        let drop = outcome.recoveryDrop
        #expect(drop == nil)
    }

    @Test func ordinarySessionHasNoTestOutcome() {
        var record = submaxSession()
        record.fitnessTest = nil
        #expect(FitnessTestScorer.outcome(record) == nil)
    }

    @Test func iftOutcomeIsTheLastCompletedStage() throws {
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 0))
        record.fitnessTest = FitnessTestRecord(kind: .ift3015, start: 0, completedStages: 19)
        let outcome = try #require(FitnessTestScorer.outcome(record))
        let vift = try #require(outcome.viftKmh)
        #expect(isClose(vift, 17))
        #expect(outcome.lastCompletedStage == 19)
    }

    @Test func summaryCarriesTheOutcome() throws {
        let record = submaxSession()
        let summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026)))
        let outcome = try #require(summary.fitnessTest)
        #expect(outcome.stages.count == 3)
    }

    @Test func outcomeSurvivesTheTransferCodec() throws {
        var record = submaxSession()
        record.details.temperatureC = 14
        let decoded = try SessionCodec.decode(SessionCodec.encodeForTransfer(record))
        #expect(decoded.fitnessTest == record.fitnessTest)
        let temperature = decoded.details.temperatureC
        #expect(temperature == 14)
    }

    // MARK: Trend

    func dated(_ days: Int, bpm12: Double, hour: Int = 18, temperature: Double? = nil) -> DatedFitnessTest {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 9, day: 1 + days, hour: hour))!
        let stages = [
            SubmaxStageResult(targetKmh: 10, heartRate: bpm12 - 20, speedKmh: 10),
            SubmaxStageResult(targetKmh: 11, heartRate: bpm12 - 10, speedKmh: 11),
            SubmaxStageResult(targetKmh: 12, heartRate: bpm12, speedKmh: 12),
        ]
        return DatedFitnessTest(date: date, outcome: FitnessTestOutcome(kind: .submax, stages: stages, complete: true,
                                                                        temperatureC: temperature))
    }

    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    @Test func lowerHeartRateBeyondNoiseIsFitter() throws {
        let comparison = try #require(FitnessTestTrend.compare(dated(0, bpm12: 168), dated(42, bpm12: 161), calendar: utc))
        #expect(comparison.speedKmh == 12)
        #expect(comparison.days == 42)
        #expect(comparison.verdict == .fitter)
        #expect(!comparison.conditionsDiffer)
    }

    @Test func smallChangeIsWithinNoise() throws {
        // 168 → 163 is −3.0 %: inside the 3.5 % the test varies between days.
        let comparison = try #require(FitnessTestTrend.compare(dated(0, bpm12: 168), dated(42, bpm12: 163), calendar: utc))
        #expect(comparison.verdict == .withinNoise)
    }

    @Test func higherHeartRateBeyondNoiseIsLessFit() throws {
        let comparison = try #require(FitnessTestTrend.compare(dated(0, bpm12: 160), dated(21, bpm12: 168), calendar: utc))
        #expect(comparison.verdict == .lessFit)
    }

    @Test func differentConditionsAreFlagged() throws {
        let hour = try #require(FitnessTestTrend.compare(dated(0, bpm12: 168, hour: 8), dated(14, bpm12: 160, hour: 19), calendar: utc))
        #expect(hour.conditionsDiffer)
        let heat = try #require(FitnessTestTrend.compare(dated(0, bpm12: 168, temperature: 12), dated(14, bpm12: 160, temperature: 25),
                                                         calendar: utc))
        #expect(heat.conditionsDiffer)
    }

    @Test func trendFallsBackToASpeedBothRanOnPace() throws {
        var later = dated(28, bpm12: 165)
        later.outcome.stages[2].speedKmh = 10.9
        let comparison = try #require(FitnessTestTrend.compare(dated(0, bpm12: 170), later, calendar: utc))
        #expect(comparison.speedKmh == 11)
    }

    @Test func sinceFirstNeedsTwoComparableTests() throws {
        let single = FitnessTestTrend.sinceFirst([dated(0, bpm12: 168)], calendar: utc)
        #expect(single == nil)
        let comparison = try #require(FitnessTestTrend.sinceFirst([dated(42, bpm12: 160), dated(0, bpm12: 168), dated(20, bpm12: 165)],
                                                                  calendar: utc))
        #expect(comparison.earlierBpm == 168)
        #expect(comparison.laterBpm == 160)
    }

    @Test func demoTestsShowAFitterTrend() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let tests = DemoData.fitnessTests(now: now).compactMap { record in
            FitnessTestScorer.outcome(record).map { DatedFitnessTest(date: record.startDate, outcome: $0) }
        }
        #expect(tests.count == 4)
        for test in tests where test.outcome.kind == .submax {
            let comparable = test.outcome.stages.filter { $0.comparable }.count
            #expect(comparable == 3)
        }
        let comparison = try #require(FitnessTestTrend.sinceFirst(tests))
        #expect(comparison.speedKmh == 12)
        #expect(comparison.verdict == .fitter)
    }

    // MARK: Text

    @Test func trendTextInEveryLanguage() throws {
        let comparison = try #require(FitnessTestTrend.compare(dated(0, bpm12: 168), dated(42, bpm12: 161), calendar: utc))
        for language in AppLanguage.allCases {
            let text = L10n.fitness(language).trend(comparison, language: language)
            #expect(text.contains("168"))
            #expect(text.contains("161"))
            #expect(text.contains("12 km/h"))
        }
        let czech = L10n.fitness(.cs).trend(comparison, language: .cs)
        #expect(czech.contains("6 týdnů"))
        let english = L10n.fitness(.en).trend(comparison, language: .en)
        #expect(english.contains("6 weeks"))
    }

    @Test func speedsUseTheLanguageDecimalMark() {
        #expect(FitnessStrings.kmh(10, language: .en) == "10 km/h")
        #expect(FitnessStrings.kmh(10.5, language: .en) == "10.5 km/h")
        #expect(FitnessStrings.kmh(10.5, language: .cs) == "10,5 km/h")
    }

    @Test func plurals() {
        #expect(L10n.fitness(.cs).period(3) == "3 dny")
        #expect(L10n.fitness(.cs).period(10) == "10 dní")
        #expect(L10n.fitness(.cs).period(21) == "3 týdny")
        #expect(L10n.fitness(.pl).period(35) == "5 tygodni")
        #expect(L10n.fitness(.en).period(1) == "1 day")
    }
}
