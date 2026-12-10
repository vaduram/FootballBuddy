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

/// The match-to-match trends of fast running and sprints (FITNESS.md §2.6–2.7) and the heart rate
/// at speed from steady runs (§2.2 Tier A) across many values, with the sentences that report them.
struct RunningTrendScenarioTests {
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    /// One analysed empty session, copied and filled in: analysing a session per value would make the sweeps slow.
    static let template: SessionSummary = {
        let record = SessionRecord(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_608_000))
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
    }()

    func blank(_ daysAgo: Double, kind: SessionKind) -> SessionSummary {
        var s = Self.template
        s.id = UUID()
        s.kind = kind
        s.startDate = now.addingTimeInterval(-daysAgo * 86_400)
        return s
    }

    func match(_ daysAgo: Double, hsrPer90: Double, sprintsPer90: Double = 6, minutes: Double = 90,
               kind: SessionKind = .match) -> SessionSummary {
        var s = blank(daysAgo, kind: kind)
        s.activeSeconds = minutes * 60
        // A recorded match: 100 m a minute of GPS distance (a match without GPS is left out).
        s.meters = minutes * 100
        s.highSpeedMeters = hsrPer90 * minutes / 90
        s.standardHighSpeedMeters = s.highSpeedMeters
        s.sprints = Int((sprintsPer90 * minutes / 90).rounded())
        s.standardSprints = s.sprints
        s.speedThresholds = .standard
        return s
    }

    func rank(_ verdict: RunningTrend.Verdict?) -> Int {
        switch verdict {
        case .down?: 0
        case .steady?: 1
        case .up?: 2
        case nil: -1
        }
    }

    // MARK: Fast running and sprints across matches

    @Test func theTrendUsesQualifyingMatchesAndItsOwnThreshold() throws {
        var values = SeededValues(seed: 41)
        for _ in 0..<400 {
            var summaries: [SessionSummary] = []
            var qualifying: [(daysAgo: Double, value: Double)] = []
            for index in 0..<values.int(0...16) {
                let daysAgo = Double(index) * 6 + values.double(0...5)
                let kind: SessionKind = values.int(0...5) == 0 ? .training : .match
                let shortAppearance = values.int(0...5) == 0
                let minutes = shortAppearance ? values.double(5...29.9) : values.double(30...95)
                let hsr = values.double(0...900)
                summaries.append(match(daysAgo, hsrPer90: hsr, minutes: minutes, kind: kind))
                if kind == .match && !shortAppearance { qualifying.append((daysAgo, hsr)) }
            }
            let trend = RunningTrendCalculator.trend(.highSpeed, summaries: summaries)
            guard !qualifying.isEmpty else {
                #expect(trend == nil)
                continue
            }
            let t = try #require(trend)
            let latest = qualifying.sorted { $0.daysAgo < $1.daysAgo }.map(\.value)
            let recent = Array(latest.prefix(4))
            #expect(t.matches == qualifying.count)
            #expect(isClose(t.recentMean, recent.reduce(0, +) / Double(recent.count), tolerance: 1e-6))
            #expect(isClose(t.recentLow, recent.min()!, tolerance: 1e-6))
            #expect(isClose(t.recentHigh, recent.max()!, tolerance: 1e-6))
            if qualifying.count < RunningTrendCalculator.ownVariationMatches {
                #expect(isClose(t.thresholdPercent, 2 * 0.20 * 0.5.squareRoot() * 100))
                #expect(!t.ownVariation)
            } else {
                #expect(t.thresholdPercent >= 2 * RunningTrendCalculator.minimumVariation * 0.5.squareRoot() * 100 - 1e-9)
            }
            guard qualifying.count >= 8 else {
                #expect(t.verdict == nil)
                continue
            }
            let verdict = try #require(t.verdict)
            let before = latest[4..<8].reduce(0, +) / 4
            let previous = try #require(t.previousMean)
            #expect(isClose(previous, before, tolerance: 1e-6))
            if before > 0 {
                let change = try #require(t.changePercent)
                #expect(isClose(change, (t.recentMean - before) / before * 100, tolerance: 1e-6))
                switch verdict {
                case .up: #expect(change > t.thresholdPercent)
                case .down: #expect(change < -t.thresholdPercent)
                case .steady: #expect(abs(change) <= t.thresholdPercent)
                }
            } else {
                #expect(verdict == .steady)
            }
        }
    }

    /// "x % more than the 4 before, beyond match-to-match noise (y %)": x is always above y.
    @Test func aRealChangeIsShownLargerThanTheNoiseItBeats() throws {
        var values = SeededValues(seed: 42)
        var checked = 0
        for _ in 0..<600 {
            let base = values.double(200...700)
            let shift = values.double(-0.6...0.8)
            let older = (0..<4).map { _ in base * values.double(0.9...1.1) }
            let newer = (0..<4).map { _ in base * (1 + shift) * values.double(0.9...1.1) }
            let summaries = (newer + older).enumerated().map { index, hsr in match(Double(index * 7 + 1), hsrPer90: hsr) }
            let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: summaries))
            let verdict = try #require(trend.verdict)
            guard verdict != .steady else { continue }
            checked += 1
            for language in AppLanguage.allCases {
                let text = L10n.metrics(language).trendText(trend, language: language)
                let numbers = text.split { !$0.isNumber }.compactMap { Int($0) }
                // The two percentages are the last two numbers before the advice about position and tactics.
                let percentages = text.components(separatedBy: " %").dropLast().compactMap { part in
                    Int(String(part.reversed().prefix { $0.isNumber }.reversed()))
                }
                #expect(percentages.count == 2, "\(language): \(text)")
                if percentages.count == 2 {
                    #expect(percentages[0] > percentages[1], "\(language): \(text)")
                    #expect(Double(percentages[0]) >= abs(trend.changePercent ?? 0) - 0.5, "\(language): \(text)")
                    #expect(Double(percentages[0]) < abs(trend.changePercent ?? 0) + 1.5, "\(language): \(text)")
                }
                #expect(numbers.contains(Int(trend.recentMean.rounded())), "\(language): \(text)")
            }
        }
        #expect(checked > 100)
    }

    @Test func boundaryChangeIsNotShownEqualToTheNoise() throws {
        // Default CV for the first 6 matches is replaced from 6 on; build 8 matches whose own CV is low
        // so the floor of 10 % applies: threshold 2 · 0.10 · √0.5 = 14.14 %.
        let older = [400.0, 400, 400, 400]
        let newer = Array(repeating: 400 * 1.1420, count: 4)
        let summaries = (newer + older).enumerated().map { index, hsr in match(Double(index * 7 + 1), hsrPer90: hsr) }
        let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: summaries))
        #expect(isClose(trend.thresholdPercent, 14.142, tolerance: 0.001))
        #expect(trend.verdict == .up)
        let text = L10n.metrics(.en).trendText(trend, language: .en)
        #expect(!text.contains("14 % more than the 4 before, beyond match-to-match noise (14 %)"), "\(text)")
    }

    /// Adding the same amount to each of the last 4 matches never moves the verdict down.
    @Test func moreFastRunningNeverGivesAWorseVerdict() throws {
        var values = SeededValues(seed: 43)
        for _ in 0..<100 {
            let count = values.int(8...14)
            let base = (0..<count).map { _ in values.double(150...700) }
            var previous = -1
            for add in stride(from: 0.0, through: 600, by: 40) {
                let hsr = base.enumerated().map { index, value in index < 4 ? value + add : value }
                let summaries = hsr.enumerated().map { index, value in match(Double(index * 7 + 1), hsrPer90: value) }
                let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: summaries))
                let now = rank(trend.verdict)
                #expect(now >= previous, "add \(add): \(String(describing: trend.verdict))")
                previous = now
            }
        }
    }

    @Test func sprintCountsUseTheirOwnNoiseAndQuoteOneDecimal() throws {
        let summaries = (0..<8).map { index in match(Double(index * 7 + 1), hsrPer90: 400, sprintsPer90: index < 4 ? 6 : 6) }
        let trend = try #require(RunningTrendCalculator.trend(.sprints, summaries: summaries))
        #expect(trend.verdict == .steady)
        for language in AppLanguage.allCases {
            let text = L10n.metrics(language).trendText(trend, language: language)
            #expect(text.contains(Format.number(6, digits: 1, language: language)), "\(language): \(text)")
        }
        let few = try #require(RunningTrendCalculator.trend(.sprints, summaries: Array(summaries.prefix(3))))
        #expect(isClose(few.thresholdPercent, 2 * 0.30 * 0.5.squareRoot() * 100))
        for language in AppLanguage.allCases {
            let text = L10n.metrics(language).trendText(few, language: language)
            #expect(text.contains("8") && text.contains("3"), "\(language): \(text)")
        }
    }

    // MARK: Heart rate at speed

    func steadySummary(_ daysAgo: Double, runs: [SteadyRun]) -> SessionSummary {
        var s = blank(daysAgo, kind: .training)
        s.steadyRuns = runs
        return s
    }

    fileprivate func randomSummaries(_ values: inout SeededValues, recentShift: Double = 0) -> [SessionSummary] {
        let intercept = values.double(60...100), slope = values.double(3...9)
        let noise = values.double(0.5...8)
        return (0..<values.int(0...30)).map { _ in
            let daysAgo = values.double(0.01...100)
            let speed = values.double(7...13)
            let source: FitnessHeartRateSource = values.int(0...3) == 0 ? .strap : .watch
            let bpm = intercept + slope * speed + values.double(-noise...noise) + (daysAgo < 28 ? recentShift : 0)
            return steadySummary(daysAgo, runs: [SteadyRun(start: 0, seconds: 200, speedKmh: speed, heartRate: bpm, source: source)])
        }
    }

    @Test func heartRateAtSpeedNeverMixesSensorsAndCallsAChangeOnlyBeyondItsThreshold() throws {
        var values = SeededValues(seed: 44)
        for _ in 0..<400 {
            let summaries = randomSummaries(&values)
            guard let trend = HeartRateAtSpeedTrend.compute(summaries: summaries, now: now) else {
                let inHistory = summaries.filter { now.timeIntervalSince($0.startDate) < 84 * 86_400 }
                #expect(inHistory.isEmpty)
                continue
            }
            let used = summaries.flatMap { $0.steadyRuns ?? [] }.filter { $0.source == trend.source }
            #expect(!used.isEmpty)
            #expect(HeartRateAtSpeedTrend.plausibleSlope.contains(trend.slope))
            #expect(trend.referenceKmh * 2 == (trend.referenceKmh * 2).rounded())
            #expect(trend.referenceKmh >= 7 && trend.referenceKmh <= 13)
            #expect(zip(trend.points, trend.points.dropFirst()).allSatisfy { $0.date <= $1.date })
            #expect(trend.points.allSatisfy { now.timeIntervalSince($0.date) < 84 * 86_400 })
            if trend.points.count < HeartRateAtSpeedTrend.minRunsForNoise {
                #expect(trend.noiseBpm == HeartRateAtSpeedTrend.defaultNoiseBpm)
            }
            guard let direction = trend.direction else {
                #expect(trend.recentCount < 3 || trend.previousCount < 3)
                continue
            }
            #expect(trend.recentCount >= 3 && trend.previousCount >= 3)
            let recent = try #require(trend.recentMean), previous = try #require(trend.previousMean)
            let threshold = try #require(trend.thresholdBpm)
            #expect(threshold >= previous * 0.03 - 1e-9)
            #expect(threshold >= 2 * trend.noiseBpm * (1 / Double(trend.recentCount) + 1 / Double(trend.previousCount)).squareRoot() - 1e-9)
            switch direction {
            case .falling: #expect(recent - previous <= -threshold)
            case .rising: #expect(recent - previous >= threshold)
            case .steady: #expect(abs(recent - previous) < threshold)
            }
        }
    }

    /// The strap wins whenever it has 3 runs in both 4-week windows.
    @Test func theStrapWinsWhenItHasEnoughRuns() throws {
        func run(_ source: FitnessHeartRateSource, _ bpm: Double) -> [SteadyRun] {
            [SteadyRun(start: 0, seconds: 200, speedKmh: 10, heartRate: bpm, source: source)]
        }
        var summaries: [SessionSummary] = []
        for day in [2.0, 9, 16, 33, 40, 47] { summaries.append(steadySummary(day, runs: run(.strap, 150))) }
        for day in stride(from: 1.0, through: 55, by: 3) { summaries.append(steadySummary(day, runs: run(.watch, 160))) }
        let trend = try #require(HeartRateAtSpeedTrend.compute(summaries: summaries, now: now))
        #expect(trend.source == .strap)
        #expect(trend.points.allSatisfy { $0.bpm == 150 })
        let watchOnly = try #require(HeartRateAtSpeedTrend.compute(summaries: summaries.filter { $0.steadyRuns?.first?.source == .watch }, now: now))
        #expect(watchOnly.source == .watch)
    }

    /// A lower heart rate in the last 4 weeks never turns the verdict towards "higher", and a higher one never towards "lower".
    @Test func aLowerRecentHeartRateNeverReadsAsLessFit() throws {
        func rank(_ direction: TrainingStatus.Direction?) -> Int {
            switch direction {
            case .falling?: 0
            case .steady?: 1
            case .rising?: 2
            case nil: -1
            }
        }
        var compared = 0
        for seed in 0..<80 {
            var previous: Int?
            for shift in stride(from: 20.0, through: -20, by: -2) {
                var values = SeededValues(seed: 1000 + UInt64(seed))
                let summaries = randomSummaries(&values, recentShift: shift)
                let trend = HeartRateAtSpeedTrend.compute(summaries: summaries, now: now)
                let now = rank(trend?.direction)
                if let previous, now >= 0, previous >= 0 {
                    compared += 1
                    #expect(now <= previous, "seed \(seed) shift \(shift)")
                }
                previous = now
            }
        }
        #expect(compared > 200, "the generator no longer gives comparable verdicts")
    }

    @Test func steadyRunSentenceQuotesItsNumbersInEveryLanguage() throws {
        var values = SeededValues(seed: 45)
        var checked = 0
        for _ in 0..<400 {
            let summaries = randomSummaries(&values, recentShift: values.double(-12...12))
            guard let trend = HeartRateAtSpeedTrend.compute(summaries: summaries, now: now), let direction = trend.direction,
                  let recent = trend.recentMean, let previous = trend.previousMean, let threshold = trend.thresholdBpm else { continue }
            checked += 1
            for language in AppLanguage.allCases {
                let s = L10n.fitness(language)
                let text = try #require(s.steadyTrendText(trend, language: language))
                #expect(text.contains(FitnessStrings.kmh(trend.referenceKmh, language: language)), "\(language): \(text)")
                #expect(text.contains("\(Int(recent.rounded()))") && text.contains("\(Int(previous.rounded()))"), "\(language): \(text)")
                #expect(text.contains("\(trend.recentCount + trend.previousCount)"), "\(language): \(text)")
                switch direction {
                case .falling: #expect(text.hasSuffix(s.steadyLower))
                case .rising: #expect(text.hasSuffix(s.steadyHigher))
                case .steady:
                    // "Within your usual variation (±n bpm)": the shown difference never exceeds the shown n.
                    let shownDifference = abs(Int(recent.rounded()) - Int(previous.rounded()))
                    let quoted = text.components(separatedBy: "±").last.map { String($0.prefix { $0.isNumber }) }.flatMap { Int($0) }
                    let n = try #require(quoted, "\(language): \(text)")
                    #expect(shownDifference <= n, "\(language): \(text)")
                    #expect(Double(n) >= threshold && Double(n) < threshold + 1, "\(language): \(text)")
                }
            }
        }
        #expect(checked > 50)
    }

    // MARK: Steady runs in a recording

    fileprivate func jog(seconds: Int, kmh: Double, bpm: Double, heartEvery: Int, noise: Double, values: inout SeededValues) -> SessionRecord {
        let speeds = Array(repeating: 4.0, count: 60) + Array(repeating: kmh, count: seconds) + Array(repeating: 4.0, count: 60)
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_790_000_000))
        record.locations = Fixture.run(speeds: speeds.map { $0 / 3.6 })
        for second in stride(from: 0, to: speeds.count, by: heartEvery) {
            let inRun = second >= 60 && second < 60 + seconds
            record.heartRates.append(HeartRateSample(time: Double(second), bpm: (inRun ? bpm : 100) + values.double(-noise...noise)))
        }
        record.intervals = [ActiveInterval(period: 0, start: 0, end: Double(speeds.count))]
        return record
    }

    @Test func aSteadyJogGivesOneRunWithItsOwnSpeedAndHeartRate() throws {
        var values = SeededValues(seed: 46)
        for _ in 0..<40 {
            let seconds = values.int(120...600)
            let kmh = values.double(5.5...14.5)
            let bpm = values.double(120...170)
            let every = values.int(0...1) == 0 ? 1 : 5
            let record = jog(seconds: seconds, kmh: kmh, bpm: bpm, heartEvery: every, noise: 3, values: &values)
            let runs = SteadyRunDetector.runs(record)
            let qualifies = seconds >= 182 && kmh >= 7.2 && kmh <= 12.8
            let impossible = seconds < 178 || kmh < 6.8 || kmh > 13.2
            if qualifies {
                #expect(runs.count == 1, "\(seconds) s at \(kmh)")
                let run = try #require(runs.first)
                #expect(abs(run.speedKmh - kmh) < 0.3)
                #expect(abs(run.heartRate - bpm) < 3)
                #expect(run.seconds >= SteadyRunDetector.minSeconds && run.seconds <= SteadyRunDetector.maxSeconds)
                #expect(run.source == (every == 1 ? .strap : .watch))
            } else if impossible {
                #expect(runs.isEmpty, "\(seconds) s at \(kmh)")
            }
        }
    }

    @Test func aTestSessionOrAJogRightAfterRepeatedSprintsGivesNoRun() {
        var values = SeededValues(seed: 47)
        var record = jog(seconds: 300, kmh: 10, bpm: 150, heartEvery: 5, noise: 1, values: &values)
        #expect(SteadyRunDetector.runs(record).count == 1)
        #expect(SteadyRunDetector.runs(record, sprintStarts: [-200, -100]).isEmpty)
        #expect(SteadyRunDetector.runs(record, sprintStarts: [-700, -600]).count == 1)
        #expect(SteadyRunDetector.runs(record, sprintStarts: [-400, 0]).count == 1)
        record.fitnessTest = FitnessTestRecord(kind: .submax, start: 0, completedStages: 3)
        #expect(SteadyRunDetector.runs(record).isEmpty)
    }
}
