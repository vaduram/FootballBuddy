@testable import AppCore
import Foundation
import Testing

struct RunningTrendTests {
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    /// `daysAgo` orders the matches; `hsr` metres in 90 minutes unless `minutes` says otherwise.
    func match(_ daysAgo: Double, hsr: Double, sprints: Int = 5, minutes: Double = 90, kind: SessionKind = .match,
               personal: SpeedThresholds? = nil) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: now.addingTimeInterval(-daysAgo * 86_400))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = minutes * 60
        // A recorded match: 100 m a minute of GPS distance (a match without GPS is left out).
        s.meters = minutes * 100
        s.highSpeedMeters = hsr
        s.standardHighSpeedMeters = personal == nil ? hsr : hsr / 2
        s.sprints = sprints
        s.standardSprints = personal == nil ? sprints : 0
        s.speedThresholds = personal ?? .standard
        return s
    }

    @Test func noMatchesNoTrend() {
        #expect(RunningTrendCalculator.trend(.highSpeed, summaries: []) == nil)
    }

    @Test func fewerThanEightMatchesShowTheRecentRangeOnly() throws {
        let summaries = [match(1, hsr: 400), match(8, hsr: 300), match(15, hsr: 500)]
        let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: summaries))
        #expect(trend.matches == 3)
        #expect(isClose(trend.recentMean, 400))
        #expect(trend.recentLow == 300)
        #expect(trend.recentHigh == 500)
        #expect(trend.verdict == nil)
        // Default CV 30 % → 2 · 0.3 · √0.5 ≈ 42 %.
        #expect(isClose(trend.thresholdPercent, 42.43, tolerance: 0.01))
        let sprints = try #require(RunningTrendCalculator.trend(.sprints, summaries: summaries))
        #expect(isClose(sprints.thresholdPercent, trend.thresholdPercent))
    }

    @Test func theDefaultNoiseOfHighSpeedRunningIs30Percent() {
        #expect(RunningTrendCalculator.defaultVariation(.highSpeed) == 0.30)
        #expect(RunningTrendCalculator.defaultVariation(.sprints) == 0.30)
    }

    /// A relative change from nothing has no size: no "0 % more" line.
    @Test func sprintsAfterFourMatchesWithoutAnyAreNotAPercentRise() throws {
        let older = [5.0, 6, 7, 8].map { match($0 * 7, hsr: 400, sprints: 0) }
        let recent = zip([1.0, 2, 3, 4], [1, 0, 0, 0]).map { match($0 * 7, hsr: 400, sprints: $1) }
        let trend = try #require(RunningTrendCalculator.trend(.sprints, summaries: older + recent))

        #expect(trend.verdict == .steady)
    }

    @Test func aChangeInsideTheNoiseIsSteady() throws {
        let older = zip([5.0, 6, 7, 8], [350.0, 450, 380, 420]).map { match($0 * 7, hsr: $1) }
        let recent = zip([1.0, 2, 3, 4], [400.0, 520, 430, 490]).map { match($0 * 7, hsr: $1) }
        let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: older + recent))
        // Within-window SD ≈ 50 m on a mean of 430 m: CV ≈ 11.6 %, so a real change needs ≈ 16 %.
        #expect(trend.verdict == .steady)
        #expect(isClose(trend.changePercent ?? 0, 15))
        #expect(trend.ownVariation)
    }

    @Test func nearIdenticalMatchesDoNotMakeTheRuleTooStrict() throws {
        let summaries = [1.0, 2, 3, 4].map { match($0 * 7, hsr: 460) } + [5.0, 6, 7, 8].map { match($0 * 7, hsr: 420) }
        let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: summaries))
        // CV floor 10 % → threshold ≈ 14 %; +9.5 % stays steady.
        #expect(isClose(trend.thresholdPercent, 14.14, tolerance: 0.01))
        #expect(trend.verdict == .steady)
    }

    @Test func aChangeBeyondTheNoiseCounts() throws {
        let older = [8.0, 9, 10, 11].map { match($0 * 7, hsr: 300) }
        let recent = [1.0, 2, 3, 4].map { match($0 * 7, hsr: 600) }
        let down = [8.0, 9, 10, 11].map { match($0 * 7, hsr: 600) } + [1.0, 2, 3, 4].map { match($0 * 7, hsr: 300) }
        let up = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: older + recent))
        let fell = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: down))
        #expect(up.verdict == .up)
        #expect(fell.verdict == .down)
    }

    @Test func shortAppearancesAndTrainingsAreLeftOut() throws {
        let summaries = [match(1, hsr: 100, minutes: 20), match(2, hsr: 900, kind: .training), match(3, hsr: 450, minutes: 45)]
        let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: summaries))
        #expect(trend.matches == 1)
        // 450 m in 45 min = 900 m per 90.
        #expect(isClose(trend.recentMean, 900))
    }

    @Test func theSentenceSaysWhetherTheChangeIsReal() throws {
        let strings = L10n.metrics(.en)
        let learning = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: [match(1, hsr: 400)]))
        #expect(strings.trendText(learning, language: .en) == "A trend needs 8 matches of at least 30 minutes (1 so far).")
        let up = try #require(RunningTrendCalculator.trend(.highSpeed, summaries:
            [8.0, 9, 10, 11].map { match($0 * 7, hsr: 300) } + [1.0, 2, 3, 4].map { match($0 * 7, hsr: 600) }))
        let text = strings.trendText(up, language: .en)
        #expect(text.hasPrefix("Last 4 matches: 600 m per 90 minutes, 100 % more than the 4 before"))
        let czech = L10n.metrics(.cs).trendText(up, language: .cs)
        #expect(czech.contains("o 100 % víc"))
    }

    /// Matches 9-20 from before a test moved the zones must not feed the player's own variation.
    @Test func ownVariationIgnoresOlderMatchesFromOtherZones() throws {
        let zones = SpeedThresholds.personal(mssKmh: 28, masKmh: 16)
        let hsr: [Double] = [1500, 1600, 1450, 1550, 1500, 1580, 1470, 1520, 1510, 1490]
        let recent = hsr.enumerated().map { match(Double($0.offset + 1) * 7, hsr: $0.element, personal: zones) }
        let older = (11...20).map { match(Double($0) * 7, hsr: 500, personal: nil) }

        let alone = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: recent))
        let mixed = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: recent + older))

        #expect(mixed.personalZones)
        #expect(isClose(mixed.thresholdPercent, alone.thresholdPercent))
    }

    @Test func personalValuesOnlyWhenEveryMatchUsedTheSameZones() throws {
        let zones = SpeedThresholds.personal(mssKmh: 28, masKmh: 16)
        let same = (1...3).map { match(Double($0), hsr: 600, sprints: 6, personal: zones) }
        let mixed = same + [match(4, hsr: 600, sprints: 6)]
        let personal = try #require(RunningTrendCalculator.trend(.sprints, summaries: same))
        let standard = try #require(RunningTrendCalculator.trend(.sprints, summaries: mixed))
        #expect(personal.personalZones)
        #expect(isClose(personal.recentMean, 6))
        #expect(!standard.personalZones)
        // Three matches with 0 standard sprints and one with 6.
        #expect(isClose(standard.recentMean, 1.5))
    }
}

struct RunningTrendBandTests {
    private func trend(recent: Double, verdict: RunningTrend.Verdict?) -> RunningTrend {
        RunningTrend(metric: .sprints, personalZones: false, matches: 8, recentMean: recent, recentLow: recent, recentHigh: recent,
                     previousMean: 10, changePercent: (recent - 10) * 10, thresholdPercent: 40, ownVariation: false, verdict: verdict)
    }

    @Test func theDotSitsInTheBandOrOutsideItAsTheVerdictSays() throws {
        let steady = try #require(trend(recent: 10, verdict: .steady).band)
        #expect(steady.value > steady.low && steady.value < steady.high)
        let down = try #require(trend(recent: 1, verdict: .down).band)
        #expect(down.value < down.low && down.value >= 0)
        let up = try #require(trend(recent: 30, verdict: .up).band)
        #expect(up.value > up.high && up.value <= 1)
        #expect(trend(recent: 10, verdict: nil).band == nil)
    }
}
