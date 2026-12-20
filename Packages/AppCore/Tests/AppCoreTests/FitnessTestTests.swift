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

    /// Stage 1 stops 5.1 m past the middle line (65.1 m), so stage 2 starts there: its first turn is
    /// after 20 m, and the second line comes 0.7 s later than from an end line.
    @Test func iftRunsFromTheMiddleLineTurnAfterTwentyMetres() {
        #expect(!IFT3015.startsAtMiddle(stage: 1))
        #expect(IFT3015.startsAtMiddle(stage: 2))
        // 8.5 km/h = 2.361 m/s: 20 m in 8.47 s.
        let times = IFT3015.lineTimes(stage: 2)
        #expect(times.count == 3)
        #expect(isClose(times[0], 8.47, tolerance: 0.01))
        #expect(isClose(times[1], 17.64, tolerance: 0.01))
        #expect(isClose(times[2], 26.11, tolerance: 0.01))
        let middle = (1...IFT3015.maxStage).filter { IFT3015.startsAtMiddle(stage: $0) }
        #expect(middle == [2, 9, 11, 13, 20, 22, 24])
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

    @Test func anArtefactInAStageWindowDoesNotMoveTheStageMean() throws {
        let clean = submaxSession()
        var noisy = clean
        let first = SubmaxProtocol.standard.stageEnd(0) + 30
        noisy.heartRates.append(HeartRateSample(time: first - 12, bpm: 252))
        let expected = try #require(FitnessTestScorer.outcome(clean))
        let outcome = try #require(FitnessTestScorer.outcome(noisy))
        #expect(outcome.stages.map(\.heartRate) == expected.stages.map(\.heartRate))
        #expect(outcome.stages.map(\.heartRateSpread) == expected.stages.map(\.heartRateSpread))
    }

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

    // MARK: Pace-corrected score

    @Test func scoreReadsTheTestsOwnLineAt11() throws {
        // Ran a little fast on every stage; heart rate = 100 + 5 × speed. The old fastest-stage value
        // would be 163 bpm "at 12 km/h"; on the line it is 155 at 11.
        let outcome = FitnessTestOutcome(kind: .submax, stages: [
            SubmaxStageResult(targetKmh: 10, heartRate: 152.5, speedKmh: 10.5),
            SubmaxStageResult(targetKmh: 11, heartRate: 157.5, speedKmh: 11.5),
            SubmaxStageResult(targetKmh: 12, heartRate: 163, speedKmh: 12.6),
        ], complete: true)
        let score = try #require(outcome.score())
        #expect(isClose(score.heartRate, 155, tolerance: 0.01))
        #expect(isClose(score.slope, 5, tolerance: 0.01))
        #expect(!score.lessPrecise)
        #expect(score.stages == 3)
    }

    @Test func oneStageBorrowsASlope() throws {
        let outcome = FitnessTestOutcome(kind: .submax, stages: [
            SubmaxStageResult(targetKmh: 10, heartRate: 150, speedKmh: 8.9),
            SubmaxStageResult(targetKmh: 11, heartRate: 155, speedKmh: 9.8),
            SubmaxStageResult(targetKmh: 12, heartRate: 162, speedKmh: 12.4),
        ], complete: true)
        let byDefault = try #require(outcome.score())
        #expect(isClose(byDefault.heartRate, 155, tolerance: 0.01))
        #expect(byDefault.lessPrecise)
        let ownSlope = try #require(outcome.score(historicalSlope: 8))
        #expect(isClose(ownSlope.heartRate, 150.8, tolerance: 0.01))
    }

    @Test func implausibleSlopeFallsBackToTheBorrowedOne() throws {
        let outcome = FitnessTestOutcome(kind: .submax, stages: [
            SubmaxStageResult(targetKmh: 10, heartRate: 150, speedKmh: 10),
            SubmaxStageResult(targetKmh: 11, heartRate: 150, speedKmh: 11),
            SubmaxStageResult(targetKmh: 12, heartRate: 151, speedKmh: 12),
        ], complete: true)
        let score = try #require(outcome.score())
        #expect(score.lessPrecise)
        #expect(isClose(score.heartRate, (155 + 150 + 146) / 3, tolerance: 0.01))
    }

    @Test func unsteadyOrSparseHeartRateLeavesTheStageOut() throws {
        var record = submaxSession()
        let plan = SubmaxProtocol.standard
        let lastStageEnd = 30 + plan.stageEnd(2)
        // A loose band: the last stage's minute swings between 148 and 176.
        for i in record.heartRates.indices where record.heartRates[i].time >= lastStageEnd - 60 && record.heartRates[i].time < lastStageEnd {
            record.heartRates[i].bpm = i % 2 == 0 ? 148 : 176
        }
        let outcome = try #require(FitnessTestScorer.outcome(record))
        #expect(!outcome.stages[2].comparable)
        #expect(outcome.stages[0].comparable && outcome.stages[1].comparable)

        // One value every 15 s is too few for a stage minute.
        var sparse = submaxSession()
        sparse.heartRates = sparse.heartRates.filter { Int($0.time) % 15 == 0 }
        let thin = try #require(FitnessTestScorer.outcome(sparse))
        #expect(thin.stages.allSatisfy { $0.heartRate == nil })
    }

    @Test func oldStoredStagesStillDecodeAndScore() throws {
        let old = #"{"kind":"submax","stages":[{"targetKmh":10,"heartRate":140,"speedKmh":10},{"targetKmh":11,"heartRate":150,"speedKmh":11}],"complete":false}"#
        let outcome = try JSONDecoder().decode(FitnessTestOutcome.self, from: Data(old.utf8))
        #expect(outcome.stages[0].heartRateSpread == nil)
        #expect(isClose(try #require(outcome.score()).heartRate, 150))
    }

    // MARK: Trend

    func dated(_ days: Int, bpm11: Double, hour: Int = 18, temperature: Double? = nil,
               source: FitnessHeartRateSource? = nil) -> DatedFitnessTest {
        let date = utc.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: hour))!.addingTimeInterval(Double(days) * 86_400)
        let stages = [
            SubmaxStageResult(targetKmh: 10, heartRate: bpm11 - 6, speedKmh: 10),
            SubmaxStageResult(targetKmh: 11, heartRate: bpm11, speedKmh: 11),
            SubmaxStageResult(targetKmh: 12, heartRate: bpm11 + 6, speedKmh: 12),
        ]
        return DatedFitnessTest(date: date, outcome: FitnessTestOutcome(kind: .submax, stages: stages, complete: true,
                                                                        temperatureC: temperature, heartRateSource: source))
    }

    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    @Test func verdictThresholds() {
        let verdicts = [-6, -4.5, -4.4, -3, -2.9, 0, 2.9, 3, 4.4, 4.5].map { FitnessTestTrend.verdict(changePercent: $0) }
        #expect(verdicts == [.fitter, .fitter, .probablyFitter, .probablyFitter, .noClearChange, .noClearChange, .noClearChange,
                             .probablyLessFit, .probablyLessFit, .lessFit])
    }

    @Test func twoTestsGiveThePlainDifference() throws {
        let comparison = try #require(FitnessTestTrend.trend([dated(0, bpm11: 160), dated(42, bpm11: 152)], calendar: utc))
        #expect(comparison.speedKmh == 11)
        #expect(comparison.days == 42)
        #expect(comparison.tests == 2)
        #expect(!comparison.robustLine)
        #expect(isClose(comparison.changePercent, -5))
        #expect(comparison.verdict == .fitter)
        #expect(!comparison.conditionsDiffer)
    }

    @Test func aChangeBetweenThreeAndFourAndAHalfPercentIsProbable() throws {
        let fitter = try #require(FitnessTestTrend.trend([dated(0, bpm11: 160), dated(30, bpm11: 154)], calendar: utc))
        #expect(fitter.verdict == .probablyFitter)
        let within = try #require(FitnessTestTrend.trend([dated(0, bpm11: 160), dated(30, bpm11: 156)], calendar: utc))
        #expect(within.verdict == .noClearChange)
        let higher = try #require(FitnessTestTrend.trend([dated(0, bpm11: 150), dated(30, bpm11: 157)], calendar: utc))
        #expect(higher.verdict == .lessFit)
    }

    @Test func threeTestsOverFourWeeksUseARobustLine() throws {
        // One bad test (140) in the middle barely moves the line.
        let tests = [dated(0, bpm11: 160), dated(14, bpm11: 158), dated(28, bpm11: 140), dated(42, bpm11: 152)]
        for order in TestOrders.of(tests) {
            let comparison = try #require(FitnessTestTrend.trend(order.items, calendar: utc), "\(order.label)")
            #expect(comparison.robustLine, "\(order.label)")
            #expect(comparison.tests == 4, "\(order.label)")
            #expect(abs(comparison.earlierBpm - 160.2) < 0.5, "\(order.label)")
            #expect(abs(comparison.laterBpm - 151.8) < 0.5, "\(order.label)")
            #expect(comparison.verdict == .fitter, "\(order.label)")
        }
    }

    @Test func testsNeedTwoWeeksBetweenThem() {
        #expect(FitnessTestTrend.trend([dated(0, bpm11: 160)], calendar: utc) == nil)
        #expect(FitnessTestTrend.trend([dated(0, bpm11: 160), dated(10, bpm11: 150)], calendar: utc) == nil)
    }

    @Test func theTrendUsesTheLastTwelveWeeks() throws {
        let recent = try #require(FitnessTestTrend.trend([dated(0, bpm11: 170), dated(100, bpm11: 160), dated(120, bpm11: 158)], calendar: utc))
        #expect(recent.tests == 2)
        #expect(recent.days == 20)
        // Two recent tests only 5 days apart: the latest is compared with the last test two weeks or more before it.
        let reachBack = try #require(FitnessTestTrend.trend([dated(0, bpm11: 170), dated(100, bpm11: 160), dated(105, bpm11: 159)], calendar: utc))
        #expect(reachBack.days == 105)
        #expect(reachBack.earlierBpm == 170)
    }

    @Test func strapAndWatchTestsAreNeverCompared() throws {
        let watch = dated(0, bpm11: 160, source: .watch)
        #expect(FitnessTestTrend.trend([watch, dated(28, bpm11: 150, source: .strap)], calendar: utc) == nil)
        let strap = try #require(FitnessTestTrend.trend([watch, dated(28, bpm11: 150, source: .strap), dated(42, bpm11: 148, source: .strap)],
                                                        calendar: utc))
        #expect(strap.source == .strap)
        #expect(strap.tests == 2)
        #expect(strap.otherSourceTests == 1)
        #expect(L10n.fitness(.en).trendNotes(strap).contains(L10n.fitness(.en).trendSources))
        // Tests saved before the source was stored used the watch sensor.
        let old = try #require(FitnessTestTrend.trend([dated(0, bpm11: 160), dated(28, bpm11: 150, source: .watch)], calendar: utc))
        #expect(old.otherSourceTests == 0)
    }

    /// "14 days apart" are calendar days: two tests a fortnight apart, the second an hour earlier in the day.
    @Test func twoWeeksApartCountsCalendarDays() throws {
        let comparison = try #require(FitnessTestTrend.trend([dated(0, bpm11: 168, hour: 19), dated(14, bpm11: 160, hour: 18)],
                                                             calendar: utc))
        #expect(comparison.days == 14)
    }

    @Test func differentConditionsAreFlagged() throws {
        let hour = try #require(FitnessTestTrend.trend([dated(0, bpm11: 168, hour: 8), dated(14, bpm11: 160, hour: 19)], calendar: utc))
        #expect(hour.conditionsDiffer)
        let heat = try #require(FitnessTestTrend.trend([dated(0, bpm11: 168, temperature: 12), dated(14, bpm11: 160, temperature: 25)],
                                                       calendar: utc))
        #expect(heat.conditionsDiffer)
        #expect(L10n.fitness(.en).trendNotes(heat).contains(L10n.fitness(.en).trendConditions))
    }

    @Test func oneStageTestsBorrowThePlayersOwnSlope() {
        var oneStage = dated(60, bpm11: 150)
        oneStage.outcome.stages[0].speedKmh = 8
        oneStage.outcome.stages[1].speedKmh = 9
        let scored = FitnessTestTrend.scored([dated(0, bpm11: 160), dated(30, bpm11: 155), oneStage])
        #expect(scored.count == 3)
        // The two full tests had a slope of 6 bpm per km/h: 156 + 6 × (11 − 12) = 150.
        #expect(isClose(scored[2].score.heartRate, 150))
        #expect(scored[2].score.lessPrecise)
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
        let comparison = try #require(FitnessTestTrend.trend(tests))
        #expect(comparison.speedKmh == 11)
        #expect(comparison.robustLine)
        #expect(comparison.verdict == .fitter)
    }

    // MARK: 30-15 IFT

    func ift(_ days: Int, stage: Int) -> DatedFitnessTest {
        let date = utc.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: 18))!.addingTimeInterval(Double(days) * 86_400)
        return DatedFitnessTest(date: date, outcome: FitnessTestOutcome(kind: .ift3015, viftKmh: IFT3015.vift(lastCompletedStage: stage),
                                                                        lastCompletedStage: stage, complete: true))
    }

    @Test func viftChangeIsCountedInStages() throws {
        #expect(IFTTrend.latest([ift(0, stage: 17)], calendar: utc) == nil)
        let faster = try #require(IFTTrend.latest([ift(42, stage: 19), dated(10, bpm11: 150), ift(0, stage: 17)], calendar: utc))
        #expect(faster.stageChange == 2)
        #expect(faster.kmhChange == 1)
        #expect(faster.days == 42)
        #expect(L10n.fitness(.en).viftChange(faster, language: .en) == "2 stages higher than the previous test 6 weeks earlier: 1 km/h faster.")
        #expect(L10n.fitness(.cs).viftChange(faster, language: .cs) == "O 2 stupně výš než v předchozím testu o 6 týdnů dřív: o 1 km/h rychleji.")
        let slower = try #require(IFTTrend.latest([ift(0, stage: 17), ift(30, stage: 16)], calendar: utc))
        #expect(L10n.fitness(.en).viftChange(slower, language: .en) == "1 stage lower than the previous test 4 weeks earlier: 0.5 km/h slower.")
        let same = try #require(IFTTrend.latest([ift(0, stage: 17), ift(10, stage: 17)], calendar: utc))
        #expect(L10n.fitness(.en).viftChange(same, language: .en) == "The same stage as the previous test 10 days earlier.")
    }

    @Test func viftChangeIsJudgedInStagesAndTheFirstTestJudgesNothing() throws {
        // Two tests: the earlier one is the first, a trial run; nothing is judged, whatever the change.
        let trial = try #require(IFTTrend.latest([ift(0, stage: 12), ift(42, stage: 20)], calendar: utc))
        #expect(trial.grade == nil)
        #expect(L10n.fitness(.en).viftVerdict(trial) == L10n.fitness(.en).viftFamiliarisation)
        // Three tests: the second against the third is judged. One stage is the typical error, 2 a probable change,
        // 3 or more a clear one, in both directions.
        func grade(_ after: Int) throws -> IFTGrade? {
            try #require(IFTTrend.latest([ift(0, stage: 12), ift(30, stage: 14), ift(60, stage: after)], calendar: utc)).grade
        }
        #expect(try grade(14) == .withinError)
        #expect(try grade(15) == .withinError)
        #expect(try grade(13) == .withinError)
        #expect(try grade(16) == .likely)
        #expect(try grade(12) == .likely)
        #expect(try grade(17) == .clear)
        #expect(try grade(10) == .clear)
        #expect(IFTGrade.likelyStages == 2 && IFTGrade.clearStages == 3)
        #expect(IFT3015.stepKmh * Double(IFTGrade.likelyStages) == 1 && IFT3015.stepKmh * Double(IFTGrade.clearStages) == 1.5)
        // Every language has its own sentence for each grade.
        for language in AppLanguage.allCases {
            let s = L10n.fitness(language)
            let words = Set([s.viftWithinError, s.viftLikelyChange, s.viftClearChange, s.viftFamiliarisation, s.viftFirstTest])
            #expect(words.count == 5, "\(language)")
        }
    }

    // MARK: Text

    @Test func trendTextInEveryLanguage() throws {
        let comparison = try #require(FitnessTestTrend.trend([dated(0, bpm11: 158), dated(42, bpm11: 151)], calendar: utc))
        for language in AppLanguage.allCases {
            let text = L10n.fitness(language).trend(comparison, language: language)
            #expect(text.contains("158"))
            #expect(text.contains("151"))
            #expect(text.contains("11 km/h"))
            #expect(text.contains(language == .en ? "4.4 %" : "4,4 %"), "\(language): \(text)")
        }
        let czech = L10n.fitness(.cs).trend(comparison, language: .cs)
        #expect(czech.contains("6 týdnů"))
        let english = L10n.fitness(.en).trend(comparison, language: .en)
        #expect(english == "Heart rate at 11 km/h: 158 → 151 bpm in 6 weeks. 4.4 % lower: probably fitter, but close to the test's own variation. The next test will tell.")
        #expect(L10n.fitness(.en).trendNotes(comparison) == ["Based on 2 tests with the watch sensor."])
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

    // MARK: Heart-rate source (decision Z13)

    @Test func scoredWindowsAreTheMinutesTheResultUses() {
        let submax = FitnessTestRecord(kind: .submax, start: 30, completedStages: 3)
        let all: [ClosedRange<Double>] = [150.0...210.0, 390.0...450.0, 630.0...690.0, 680.0...690.0, 745.0...755.0]
        #expect(FitnessHeartRateSourceRule.scoredWindows(submax) == all)
        let stopped = FitnessTestRecord(kind: .submax, start: 30, completedStages: 2)
        let two: [ClosedRange<Double>] = [150.0...210.0, 390.0...450.0]
        #expect(FitnessHeartRateSourceRule.scoredWindows(stopped) == two)
        let ift = FitnessTestRecord(kind: .ift3015, start: 20, completedStages: 4)
        let run: [ClosedRange<Double>] = [20.0...185.0]
        #expect(FitnessHeartRateSourceRule.scoredWindows(ift) == run)
        #expect(FitnessHeartRateSourceRule.scoredWindows(FitnessTestRecord(kind: .ift3015, start: 20, completedStages: 0)).isEmpty)
    }

    /// The strap dropped out after 400 s: by sample count it was "strap" (400 against 81); the scored minutes are the watch's.
    @Test func theSensorOfTheScoredMinutesNamesTheSource() {
        let windows = FitnessHeartRateSourceRule.scoredWindows(FitnessTestRecord(kind: .submax, start: 30, completedStages: 3))
        let strapThenWatch = (0..<400).map { (time: Double($0), sensor: FitnessHeartRateSource.strap) }
            + stride(from: 400.0, through: 800, by: 5).map { (time: $0, sensor: FitnessHeartRateSource.watch) }
        let mixed = FitnessHeartRateSourceRule.source(strapThenWatch, windows: windows)
        let watch: FitnessHeartRateSource? = .watch, strap: FitnessHeartRateSource? = .strap, none: FitnessHeartRateSource? = nil
        #expect(mixed == watch)
        let strapOnly = FitnessHeartRateSourceRule.source((0...800).map { (time: Double($0), sensor: FitnessHeartRateSource.strap) },
                                                          windows: windows)
        #expect(strapOnly == strap)
        let nothing = FitnessHeartRateSourceRule.source([], windows: windows)
        #expect(nothing == none)
    }

    @Test func withoutScoredSamplesTheWholeTestDecidesAndATieGoesToTheWatch() {
        let watch: FitnessHeartRateSource? = .watch
        let early = (0..<100).map { (time: Double($0), sensor: FitnessHeartRateSource.strap) }
            + stride(from: 100.0, through: 1000, by: 5).map { (time: $0, sensor: FitnessHeartRateSource.watch) }
        let whole = FitnessHeartRateSourceRule.source(early, windows: [])
        #expect(whole == watch)
        let tie = (0..<10).map { (time: Double($0), sensor: FitnessHeartRateSource.strap) }
            + [(time: 10.0, sensor: FitnessHeartRateSource.watch), (time: 15.0, sensor: FitnessHeartRateSource.watch)]
        let even = FitnessHeartRateSourceRule.source(tie, windows: [0.0...20.0])
        #expect(even == watch)
    }
}
