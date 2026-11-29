@testable import AppCore
import Foundation
import Testing

/// SplitMix64 with a fixed seed: every sweep below sees the same values on every run.
private struct SeededValues {
    var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func double(_ range: ClosedRange<Double>) -> Double {
        range.lowerBound + Double(next() >> 11) / Double(UInt64(1) << 53) * (range.upperBound - range.lowerBound)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.count))
    }
}

/// The submax test and the 30-15 IFT across many values: scoring, the trend verdict and the
/// sentences the player reads (docs/research/algorithms/FITNESS.md §2.1).
struct FitnessTestScenarioTests {
    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    var prague: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }

    func outcome(_ stages: [SubmaxStageResult], source: FitnessHeartRateSource? = nil) -> FitnessTestOutcome {
        FitnessTestOutcome(kind: .submax, stages: stages, complete: true, heartRateSource: source)
    }

    /// A test whose pace-corrected heart rate at 11 km/h is `bpm11`, on a line of 6 bpm per km/h.
    func test(_ date: Date, bpm11: Double, source: FitnessHeartRateSource? = nil) -> DatedFitnessTest {
        DatedFitnessTest(date: date, outcome: outcome([10.0, 11, 12].map {
            SubmaxStageResult(targetKmh: $0, heartRate: bpm11 + 6 * ($0 - 11), speedKmh: $0)
        }, source: source))
    }

    func day(_ days: Int, hour: Int = 18) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: hour))!.addingTimeInterval(Double(days) * 86_400)
    }

    /// The percentage the sentence shows, read from the English text ("4.4 % lower …").
    func shownPercent(_ text: String) -> Double? {
        guard let range = text.range(of: " %") else { return nil }
        let number = text[..<range.lowerBound].reversed().prefix { $0.isNumber || $0 == "." }
        return Double(String(number.reversed()))
    }

    // MARK: Score

    @Test func scoreReadsAnyPlausibleLineAtElevenKmhWhateverThePaceError() throws {
        var values = SeededValues(seed: 11)
        for _ in 0..<300 {
            let intercept = values.double(40...120), slope = values.double(2.1...11.9)
            let stages = [10.0, 11, 12].map { target -> SubmaxStageResult in
                let speed = target + values.double(-0.69...0.69)
                return SubmaxStageResult(targetKmh: target, heartRate: intercept + slope * speed, speedKmh: speed,
                                         heartRateSpread: values.double(0...8))
            }
            let score = try #require(outcome(stages).score())
            #expect(isClose(score.heartRate, intercept + 11 * slope, tolerance: 1e-6))
            #expect(isClose(score.slope, slope, tolerance: 1e-6))
            #expect(!score.lessPrecise)
            #expect(score.stages == 3)
        }
    }

    /// Off pace (more than 0.7 km/h), unsteady (SD over 8 bpm) or without heart rate: never in the score.
    @Test func onlyComparableStagesEnterTheScore() {
        var values = SeededValues(seed: 12)
        for _ in 0..<400 {
            let intercept = values.double(60...110), slope = values.double(3...10)
            var valid: [(speed: Double, bpm: Double)] = []
            let stages = [10.0, 11, 12].map { target -> SubmaxStageResult in
                let kind = values.int(0...3)
                let onPace = target + values.double(-0.7...0.7)
                let bpm = intercept + slope * onPace
                switch kind {
                case 0:
                    valid.append((onPace, bpm))
                    return SubmaxStageResult(targetKmh: target, heartRate: bpm, speedKmh: onPace, heartRateSpread: 3)
                case 1:
                    let off = target + (values.int(0...1) == 0 ? -1 : 1) * values.double(0.71...3)
                    return SubmaxStageResult(targetKmh: target, heartRate: intercept + slope * off, speedKmh: off)
                case 2:
                    return SubmaxStageResult(targetKmh: target, heartRate: bpm, speedKmh: onPace, heartRateSpread: values.double(8.01...25))
                default:
                    return SubmaxStageResult(targetKmh: target, heartRate: nil, speedKmh: onPace)
                }
            }
            let score = outcome(stages).score()
            guard let first = valid.first else {
                #expect(score == nil)
                continue
            }
            guard let score else {
                Issue.record("No score from \(valid.count) valid stages")
                continue
            }
            #expect(score.stages == valid.count)
            if valid.count >= 2 {
                #expect(!score.lessPrecise)
                #expect(isClose(score.heartRate, intercept + 11 * slope, tolerance: 1e-6))
            } else {
                #expect(score.lessPrecise)
                #expect(score.slope == SubmaxScore.defaultSlope)
                #expect(isClose(score.heartRate, first.bpm + SubmaxScore.defaultSlope * (11 - first.speed), tolerance: 1e-9))
            }
        }
    }

    @Test func aLineOutsideTwoToTwelveBpmPerKmhBorrowsTheSlope() throws {
        var values = SeededValues(seed: 13)
        for _ in 0..<200 {
            let slope = values.int(0...1) == 0 ? values.double(-8...1.99) : values.double(12.01...30)
            let speeds = [10.0, 11, 12].map { $0 + values.double(-0.5...0.5) }
            let stages = zip([10.0, 11, 12], speeds).map { SubmaxStageResult(targetKmh: $0, heartRate: 150 + slope * ($1 - 11), speedKmh: $1) }
            let borrowed = values.double(3...9)
            let score = try #require(outcome(stages).score(historicalSlope: borrowed))
            let expected = speeds.map { 150 + slope * ($0 - 11) + borrowed * (11 - $0) }.reduce(0, +) / 3
            #expect(score.lessPrecise)
            #expect(score.slope == borrowed)
            #expect(isClose(score.heartRate, expected, tolerance: 1e-9))
        }
    }

    /// The same run with every heart rate d bpm higher scores exactly d bpm higher, on either path.
    @Test func aHigherHeartRateAtTheSamePaceScoresHigherByTheSameAmount() throws {
        var values = SeededValues(seed: 14)
        for _ in 0..<200 {
            let count = values.int(1...3)
            let slope = values.double(-2...14)
            let base = (0..<count).map { index -> SubmaxStageResult in
                let target = [10.0, 11, 12][index]
                let speed = target + values.double(-0.6...0.6)
                return SubmaxStageResult(targetKmh: target, heartRate: 140 + slope * (speed - 11), speedKmh: speed)
            }
            let shift = values.double(0...30)
            let raised = base.map { stage in
                var s = stage
                s.heartRate = stage.heartRate.map { $0 + shift }
                return s
            }
            let before = try #require(outcome(base).score())
            let after = try #require(outcome(raised).score())
            #expect(isClose(after.heartRate - before.heartRate, shift, tolerance: 1e-6))
            #expect(after.lessPrecise == before.lessPrecise)
        }
    }

    /// A test with one usable stage borrows the median slope of the earlier full tests, from the second one on.
    @Test func oneStageTestsBorrowTheMedianOfEarlierSlopes() throws {
        let slopes = [4.0, 9.0, 6.0]
        var tests = slopes.enumerated().map { index, slope in
            DatedFitnessTest(date: day(index * 21), outcome: outcome([10.0, 11, 12].map {
                SubmaxStageResult(targetKmh: $0, heartRate: 150 + slope * ($0 - 11), speedKmh: $0)
            }))
        }
        tests.append(DatedFitnessTest(date: day(70), outcome: outcome([SubmaxStageResult(targetKmh: 12, heartRate: 160, speedKmh: 12)])))
        let scored = FitnessTestTrend.scored(tests)
        let last = try #require(scored.last)
        #expect(last.score.lessPrecise)
        #expect(last.score.slope == 6)
        #expect(isClose(last.score.heartRate, 154))
    }

    // MARK: From the recording

    /// The watch's recording of a test: 1 Hz GPS at each stage's pace (with an error), heart rate
    /// every `heartRateEvery` seconds with seeded noise, standing still in the breaks.
    fileprivate func recordedTest(intercept: Double, slope: Double, paceErrors: [Double], heartRateEvery: Int, noise: Double,
                      completed: Int, values: inout SeededValues) -> SessionRecord {
        let plan = SubmaxProtocol.standard
        let offset = 20.0
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_800_000_000))
        var meters = 0.0
        let end = offset + plan.totalSeconds
        for second in 0...Int(end) {
            let t = Double(second)
            var kmh = 0.0
            var bpm = 95.0
            if case .stage(let index, _, _) = plan.phase(at: t - offset), t >= offset, index < completed {
                kmh = plan.speedsKmh[index] + paceErrors[index]
                bpm = intercept + slope * kmh
            }
            record.locations.append(LocationSample(time: t, coordinate: Fixture.north(meters), horizontalAccuracy: 5))
            meters += kmh / 3.6
            if second % heartRateEvery == 0 {
                record.heartRates.append(HeartRateSample(time: t, bpm: bpm + values.double(-noise...noise)))
            }
        }
        record.intervals = [ActiveInterval(period: 0, start: 0, end: end)]
        record.fitnessTest = FitnessTestRecord(kind: .submax, start: offset, completedStages: completed,
                                               heartRateSource: heartRateEvery == 1 ? .strap : .watch)
        return record
    }

    @Test func recordedTestsScoreTheHeartRateTheyWereRecordedWith() throws {
        var values = SeededValues(seed: 15)
        for _ in 0..<12 {
            let intercept = values.double(70...110), slope = values.double(3...9)
            let errors = (0..<3).map { _ in values.double(-0.5...0.5) }
            let every = values.int(0...1) == 0 ? 1 : 5
            let record = recordedTest(intercept: intercept, slope: slope, paceErrors: errors, heartRateEvery: every, noise: 2,
                                      completed: 3, values: &values)
            let result = try #require(FitnessTestScorer.outcome(record))
            #expect(result.complete)
            #expect(result.stages.allSatisfy { $0.comparable })
            for (stage, error) in zip(result.stages, errors) {
                let speed = try #require(stage.speedKmh)
                #expect(abs(speed - (stage.targetKmh + error)) < 0.15, "GPS speed \(speed) for \(stage.targetKmh + error)")
            }
            let score = try #require(result.score())
            // Uniform noise of ±2 bpm over 12–60 values per stage: the line moves by a bpm at most.
            #expect(abs(score.heartRate - (intercept + 11 * slope)) < 1.5, "\(score.heartRate) vs \(intercept + 11 * slope)")
            #expect(!score.lessPrecise)
            let drop = try #require(result.recoveryDrop)
            #expect(drop > 0)
        }
    }

    @Test func stoppingEarlyKeepsWhatWasRunAndNeverInventsAScore() throws {
        var values = SeededValues(seed: 16)
        for completed in 0...3 {
            let record = recordedTest(intercept: 90, slope: 5, paceErrors: [0, 0, 0], heartRateEvery: 5, noise: 0,
                                      completed: completed, values: &values)
            let result = try #require(FitnessTestScorer.outcome(record))
            #expect(result.stages.count == completed)
            #expect(result.complete == (completed == 3))
            #expect((result.recoveryDrop != nil) == (completed == 3))
            let score = result.score()
            if completed == 0 {
                #expect(score == nil)
            } else {
                let s = try #require(score)
                #expect(s.lessPrecise == (completed == 1))
                #expect(isClose(s.heartRate, 145, tolerance: 1e-6))
            }
        }
    }

    // MARK: Protocol timing

    @Test func everyMomentOfTheSubmaxProtocolHasOneConsistentPhase() {
        let plan = SubmaxProtocol.standard
        var t = -5.0
        while t < plan.totalSeconds + 5 {
            switch plan.phase(at: t) {
            case let .stage(index, elapsed, remaining):
                #expect(isClose(elapsed + remaining, plan.stageSeconds))
                #expect(elapsed >= 0 && remaining > 0)
                #expect(index >= 0 && index < plan.speedsKmh.count)
                #expect(plan.isCapturing(at: t) == (remaining <= plan.captureSeconds))
            case let .rest(next, remaining):
                #expect(next >= 1 && next < plan.speedsKmh.count)
                #expect(remaining > 0 && remaining <= plan.restSeconds)
                #expect(!plan.isCapturing(at: t))
            case let .recovery(remaining):
                #expect(t >= plan.runSeconds)
                #expect(remaining > 0 && remaining <= plan.recoverySeconds)
            case .done:
                #expect(t >= plan.totalSeconds)
            }
            t += 0.37
        }
    }

    /// The watch asks for the cues between its previous and its current tick: however late or
    /// uneven the ticks, every beep comes exactly once and in order.
    @Test func iftCuesNeverSkipOrRepeatABeepWhateverTheTicks() {
        let end = IFT3015.stageStart(IFT3015.maxStage) + IFT3015.stageSeconds + 5
        let all = IFT3015.cues(from: -0.001, to: end)
        var values = SeededValues(seed: 17)
        for round in 0..<6 {
            var collected: [IFTCue] = []
            var previous = -0.001
            while previous < end {
                let step = round == 0 ? 1.0 : values.int(0...20) == 0 ? values.double(5...60) : values.double(0.01...1.5)
                let now = min(end, previous + step)
                collected += IFT3015.cues(from: previous, to: now)
                previous = now
            }
            #expect(collected == all)
        }
        let starts = all.filter { if case .start = $0 { return true } else { return false } }
        #expect(starts.count == IFT3015.maxStage)
    }

    @Test func viftRisesHalfAKmhPerStageAndStopsAtTheLastStage() {
        var previous: Double?
        for stage in 1...30 {
            let vift = IFT3015.vift(lastCompletedStage: stage) ?? 0
            #expect(vift == 8 + 0.5 * Double(min(stage, IFT3015.maxStage) - 1))
            if let previous { #expect(vift >= previous) }
            previous = vift
        }
        let none = IFT3015.vift(lastCompletedStage: 0)
        #expect(none == nil)
    }

    // MARK: Trend

    @Test func theVerdictNeverGetsBetterAsTheHeartRateRises() {
        func rank(_ verdict: FitnessTrendVerdict) -> Int {
            switch verdict {
            case .fitter: 0
            case .probablyFitter: 1
            case .noClearChange: 2
            case .probablyLessFit: 3
            case .lessFit: 4
            }
        }
        var previous = 0
        for step in -2000...2000 {
            let change = Double(step) / 100
            let verdict = FitnessTestTrend.verdict(changePercent: change)
            #expect(rank(verdict) >= previous)
            previous = rank(verdict)
            switch verdict {
            case .fitter: #expect(change <= -4.5)
            case .probablyFitter: #expect(change > -4.5 && change <= -3)
            case .noClearChange: #expect(abs(change) < 3)
            case .probablyLessFit: #expect(change >= 3 && change < 4.5)
            case .lessFit: #expect(change >= 4.5)
            }
        }
    }

    @Test func twoTestsQuoteTheirOwnValuesAndTheVerdictOfTheirDifference() throws {
        var values = SeededValues(seed: 18)
        for _ in 0..<300 {
            let earlier = values.double(120...190)
            let later = earlier * values.double(0.88...1.12)
            let days = values.int(14...84)
            let comparison = try #require(FitnessTestTrend.trend([test(day(0), bpm11: earlier), test(day(days), bpm11: later)],
                                                                 calendar: utc))
            #expect(!comparison.robustLine)
            #expect(comparison.days == days)
            #expect(isClose(comparison.earlierBpm, earlier, tolerance: 1e-9))
            #expect(isClose(comparison.laterBpm, later, tolerance: 1e-9))
            #expect(comparison.verdict == FitnessTestTrend.verdict(changePercent: (later - earlier) / earlier * 100))
            let text = L10n.fitness(.en).trend(comparison, language: .en)
            #expect(text.contains("\(Int(earlier.rounded())) → \(Int(later.rounded())) bpm"), "\(text)")
        }
    }

    /// The explanation says a change counts from 4.5 % and 3–4.5 % is probable, so the sentence
    /// never shows "4.5 %" beside "probably" or "3.0 %" beside "no clear change".
    @Test func theShownPercentSitsInTheBandOfTheVerdict() throws {
        let coarse = (0...120).map { -6 + Double($0) / 10 }
        let nearThresholds = [-4.5, -3, 3, 4.5].flatMap { edge in (-40...40).map { edge + Double($0) / 200 } }
        for change in coarse + nearThresholds {
            let later = 160 * (1 + change / 100)
            let comparison = try #require(FitnessTestTrend.trend([test(day(0), bpm11: 160), test(day(28), bpm11: later)], calendar: utc))
            let text = L10n.fitness(.en).trend(comparison, language: .en)
            let shown = try #require(shownPercent(text), "\(text)")
            switch comparison.verdict {
            case .fitter, .lessFit: #expect(shown >= FitnessTestTrend.changePercent, "\(change): \(text)")
            case .probablyFitter, .probablyLessFit:
                #expect(shown >= FitnessTestTrend.probablePercent && shown < FitnessTestTrend.changePercent, "\(change): \(text)")
            case .noClearChange: #expect(shown < FitnessTestTrend.probablePercent, "\(change): \(text)")
            }
            #expect(abs(shown - abs(comparison.changePercent)) <= 0.1 + 1e-9, "\(change): \(text)")
        }
    }

    @Test func everyLanguageQuotesTheSameNumbers() throws {
        var values = SeededValues(seed: 19)
        for _ in 0..<40 {
            let earlier = values.double(130...180)
            let comparison = try #require(FitnessTestTrend.trend(
                [test(day(0), bpm11: earlier), test(day(values.int(14...84)), bpm11: earlier * values.double(0.9...1.1))], calendar: utc))
            let english = L10n.fitness(.en).trend(comparison, language: .en)
            let shown = try #require(shownPercent(english))
            for language in AppLanguage.allCases {
                let text = L10n.fitness(language).trend(comparison, language: language)
                #expect(text.contains("\(Int(comparison.earlierBpm.rounded()))"), "\(language): \(text)")
                #expect(text.contains("\(Int(comparison.laterBpm.rounded()))"), "\(language): \(text)")
                #expect(text.contains(FitnessStrings.percent(shown, language: language)), "\(language): \(text)")
                #expect(text.contains(FitnessStrings.kmh(11, language: language)), "\(language): \(text)")
            }
        }
    }

    /// Five tests on a straight line with one bad test in the middle: Theil–Sen gives the line's verdict.
    @Test func oneBadTestInTheMiddleCannotTurnTheVerdict() throws {
        var values = SeededValues(seed: 20)
        for _ in 0..<150 {
            let start = values.double(140...180), perDay = values.double(-0.25...0.25)
            let days = [0, 14, 28, 42, 56]
            let bad = values.int(1...3)
            let tests = days.enumerated().map { index, d in
                test(day(d), bpm11: start + perDay * Double(d) + (index == bad ? values.double(-25...25) : 0))
            }
            let comparison = try #require(FitnessTestTrend.trend(tests, calendar: utc))
            let truth = (perDay * 56) / start * 100
            #expect(comparison.robustLine)
            #expect(isClose(comparison.earlierBpm, start, tolerance: 1e-6))
            #expect(isClose(comparison.changePercent, truth, tolerance: 1e-6))
            #expect(comparison.verdict == FitnessTestTrend.verdict(changePercent: truth))
        }
    }

    @Test func strapAndWatchSensorTestsAreNeverCompared() throws {
        var values = SeededValues(seed: 21)
        for _ in 0..<100 {
            let sources = (0..<5).map { _ in values.int(0...1) == 0 ? FitnessHeartRateSource.strap : .watch }
            let tests = sources.enumerated().map { index, source in
                test(day(index * 15), bpm11: values.double(140...170), source: source)
            }
            let latestSource = sources[4]
            let same = sources.filter { $0 == latestSource }.count
            let comparison = FitnessTestTrend.trend(tests, calendar: utc)
            if let comparison {
                #expect(comparison.source == latestSource)
                #expect(comparison.tests <= same)
                #expect(comparison.otherSourceTests == 5 - same)
                let notes = L10n.fitness(.en).trendNotes(comparison)
                #expect(notes.contains(L10n.fitness(.en).trendSources) == (same < 5))
            } else {
                #expect(same == 1)
            }
        }
    }

    /// Spacing counts calendar days in the player's time zone, across both daylight-saving changes in Prague.
    @Test func twoWeeksApartAcrossDaylightSavingInPrague() throws {
        func local(_ month: Int, _ dayOfMonth: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            prague.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth, hour: hour, minute: minute))!
        }
        // Clocks go forward on 29 March and back on 25 October 2026.
        let spring = try #require(FitnessTestTrend.trend([test(local(3, 15, 18), bpm11: 160), test(local(3, 29, 18), bpm11: 150)],
                                                         calendar: prague))
        #expect(spring.days == 14)
        #expect(!spring.conditionsDiffer)
        let autumn = try #require(FitnessTestTrend.trend([test(local(10, 11, 18), bpm11: 160), test(local(10, 25, 18), bpm11: 150)],
                                                         calendar: prague))
        #expect(autumn.days == 14)
        #expect(!autumn.conditionsDiffer)
        let thirteen = FitnessTestTrend.trend([test(local(3, 16, 7), bpm11: 160), test(local(3, 29, 23, 30), bpm11: 150)], calendar: prague)
        #expect(thirteen == nil)
        // 23:30 to 00:30 thirteen days later is 14 calendar days, as the spec counts them.
        let lateEarly = try #require(FitnessTestTrend.trend([test(local(10, 11, 23, 30), bpm11: 160), test(local(10, 25, 0, 30), bpm11: 150)],
                                                            calendar: prague))
        #expect(lateEarly.days == 14)
        // One hour apart on the clock, across midnight: the same time of day.
        #expect(!lateEarly.conditionsDiffer)
    }

    // MARK: 30-15 IFT trend

    @Test func viftChangeTextMatchesTheStagesInEveryLanguage() throws {
        var values = SeededValues(seed: 22)
        for _ in 0..<60 {
            let before = values.int(1...IFT3015.maxStage), after = values.int(1...IFT3015.maxStage)
            let gap = values.int(1...120)
            let tests = [(0, before), (gap, after)].map { offset, stage in
                DatedFitnessTest(date: day(offset), outcome: FitnessTestOutcome(kind: .ift3015, viftKmh: IFT3015.vift(lastCompletedStage: stage),
                                                                                lastCompletedStage: stage, complete: true))
            }
            let comparison = try #require(IFTTrend.latest(tests, calendar: utc))
            #expect(comparison.stageChange == after - before)
            #expect(isClose(comparison.latestKmh - comparison.previousKmh, comparison.kmhChange))
            for language in AppLanguage.allCases {
                let s = L10n.fitness(language)
                let text = s.viftChange(comparison, language: language)
                #expect(text.contains(s.period(gap)), "\(language): \(text)")
                if after != before {
                    #expect(text.contains("\(abs(after - before))"), "\(language): \(text)")
                    #expect(text.contains(FitnessStrings.kmh(abs(Double(after - before)) * 0.5, language: language)), "\(language): \(text)")
                }
            }
        }
    }
}
