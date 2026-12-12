@testable import AppCore
import Foundation
import Testing

// Edge tests for the load thresholds that had no test one step below, on and one step above the edge (#507).
// Doc references: docs/research/algorithms/IMPLEMENTED_LOAD.md and LOAD.md; code references in the test names' subjects.
//
// | Threshold (doc: comparison)                              | Code                                      | Test here |
// |----------------------------------------------------------|-------------------------------------------|-----------|
// | 4-week load rising: ratio > 1.2 / falling: < 0.8         | `TrainingStatus.risingRatio/fallingRatio` | yes       |
// | HR block moderate x >= 0.6, hard x >= 0.8 (LOAD.md 3.1)  | `BanisterTRIMP.moderateReserve/hardReserve` | yes     |
// | HR gate: gaps < 20 % of the time, <= 2 % above max + 5   | `maxGapShare`, `artifactShare/Margin`     | yes       |
// | HR gate: >= 60 s covered, reserve >= 40 bpm              | `BanisterTRIMP.load` guards               | yes       |
// | HRrest: >= 14 days in the last 30 (LOAD.md 4)            | `LoadCalibration.restingHeartRate`        | yes       |
// | Typical match: >= 60 active min, >= 3 matches            | `MatchReference.learn`                    | yes       |
// | MD+1 top-up: match < 45 min or load < 50 % of typical    | `MatchExposure.isShortAppearance`         | yes       |
// | Hard weekday: >= 10 % above every other weekday          | `TrainingMemory.hardWeekday`              | yes       |
// Already probed elsewhere: hard-day rule (HardDayThresholdTests), intensity class (LoadScenarioTests.intensityClassSweep),
// well above / below the usual week (LoadTrendScenarioTests), fatigue level on the whole percent (FatigueScenarioTests),
// streak limits (HardDaysScenarioTests.restDayCallSweep).
// Not in the app: acute:chronic ratio bands, monotony and strain (IMPLEMENTED_LOAD.md section 8).
struct LoadThresholdTests {
    let now = LoadScenario.now

    // MARK: Four-week load trend

    /// Four sessions in the four weeks before the last four, 1000 AU in all, against `recent` AU in the last four weeks.
    func status(recent: Double) -> TrainingStatus {
        func session(daysBack: Double, load: Double) -> SessionSummary {
            var s = LoadScenario.summary(start: now.addingTimeInterval(-daysBack * 86_400))
            s.load = load
            return s
        }
        let before = [54.0, 45, 40, 35].map { session(daysBack: $0, load: 250) }
        let after = [1.0, 2, 3, 4].map { session(daysBack: $0, load: recent / 4) }
        return TrainingStatus.compute(sessions: before + after, now: now)
    }

    @Test func loadIsRisingOnlyAboveOnePointTwoOfTheEarlierFourWeeks() {
        #expect(status(recent: 1199).load == .steady)
        #expect(status(recent: 1200).load == .steady, "exactly 1.2 is not rising: the docs say more than 20 %")
        #expect(status(recent: 1201).load == .rising)
    }

    @Test func loadIsFallingOnlyBelowZeroPointEightOfTheEarlierFourWeeks() {
        #expect(status(recent: 801).load == .steady)
        #expect(status(recent: 800).load == .steady, "exactly 0.8 is not falling")
        #expect(status(recent: 799).load == .falling)
    }

    // MARK: Heart-rate blocks and quality gate

    func load(_ profile: HeartRateProfile, resting: Double = 60, maximum: Double = 190) -> HeartRateLoad? {
        BanisterTRIMP.load(profile, restingHeartRate: resting, maxHeartRate: maximum)
    }

    /// 60/190 bpm: reserve 130, so x = 0.6 is 138 bpm and x = 0.8 is 164 bpm.
    @Test func moderateStartsAtSixtyPercentOfReserveAndHardAtEighty() throws {
        let blocks = try [137, 138, 164, 163].map { try #require(load(LoadScenario.steady($0, seconds: 600))) }
        #expect(blocks[0].easyMinutes == 10 && blocks[0].moderateMinutes == 0, "137 bpm is x < 0.6")
        #expect(blocks[1].moderateMinutes == 10 && blocks[1].easyMinutes == 0, "138 bpm is x = 0.6: moderate")
        #expect(blocks[3].moderateMinutes == 10 && blocks[3].hardMinutes == 0, "163 bpm is x < 0.8")
        #expect(blocks[2].hardMinutes == 10 && blocks[2].moderateMinutes == 0, "164 bpm is x = 0.8: hard")
    }

    @Test func gapsMustStayUnderTwentyPercentOfTheTime() {
        #expect(load(LoadScenario.steady(150, seconds: 800, gap: 199)) != nil)
        #expect(load(LoadScenario.steady(150, seconds: 800, gap: 200)) == nil, "200 of 1000 s is 20 %: not under")
        #expect(load(LoadScenario.steady(150, seconds: 801, gap: 200)) != nil)
    }

    /// The reading above the maximum counts from maximum + 5 bpm (more than 195), and at most 2 % of the covered time.
    @Test func readingsAboveMaximumPlusFiveMayTakeAtMostTwoPercent() {
        func profile(top: Int, seconds: Int) -> HeartRateProfile {
            var bins = [Int](repeating: 0, count: top - 150 + 1)
            bins[0] = 1000 - seconds
            bins[bins.count - 1] += seconds
            return HeartRateProfile(firstBpm: 150, seconds: bins, gapSeconds: 0, sensor: .strap)
        }
        #expect(load(profile(top: 195, seconds: 500)) != nil, "195 bpm is maximum + 5, not above it")
        #expect(load(profile(top: 196, seconds: 19)) != nil)
        #expect(load(profile(top: 196, seconds: 20)) != nil, "20 of 1000 s is exactly 2 %")
        #expect(load(profile(top: 196, seconds: 21)) == nil)
    }

    @Test func atLeastAMinuteOfHeartRateAndAReserveOf40BpmAreNeeded() {
        #expect(load(LoadScenario.steady(150, seconds: 59)) == nil)
        #expect(load(LoadScenario.steady(150, seconds: 60)) != nil)
        #expect(load(LoadScenario.steady(80, seconds: 600), resting: 60, maximum: 99) == nil, "reserve 39")
        #expect(load(LoadScenario.steady(80, seconds: 600), resting: 60, maximum: 100) != nil, "reserve 40")
        #expect(load(LoadScenario.steady(80, seconds: 600), resting: 60, maximum: 101) != nil)
    }

    // MARK: Learned from the history

    @Test func restingHeartRateNeedsFourteenDaysInTheLastThirty() {
        func days(_ count: Int, extra: TimeInterval? = nil) -> [DailyValue] {
            let recent = (1...count).map { DailyValue(day: now.addingTimeInterval(-Double($0) * 86_400), value: 52) }
            return recent + (extra.map { [DailyValue(day: now.addingTimeInterval(-$0), value: 52)] } ?? [])
        }
        #expect(LoadCalibration.restingHeartRate(days(13), now: now) == nil)
        #expect(LoadCalibration.restingHeartRate(days(14), now: now) == 52)
        let window = 30.0 * 86_400
        #expect(LoadCalibration.restingHeartRate(days(13, extra: window), now: now) == nil, "30 days back to the second is outside")
        #expect(LoadCalibration.restingHeartRate(days(13, extra: window - 1), now: now) == 52)
    }

    @Test func aTypicalMatchNeedsThreeMatchesOfAnHourOrMore() {
        func matches(_ minutes: [Double]) -> MatchReference {
            MatchReference.learn(minutes.enumerated().map { index, minutes in
                var s = LoadScenario.summary(start: now.addingTimeInterval(-Double(index + 1) * 7 * 86_400), kind: .match, effort: 8,
                                             minutes: minutes)
                s.load = 600
                return s
            }, now: now)
        }
        #expect(matches([60, 60, 60]).loadMatches == 3)
        #expect(matches([60, 60, 59.99]).loadMatches == 0, "a match of 59.99 min is too short to count")
        #expect(matches([60, 60]).loadMatches == 0)
        #expect(matches([60, 60, 60]).load == 600)
        #expect(matches([60, 60, 59.99]).load == MatchReference.defaultLoad)
    }

    @Test func aShortAppearanceIsUnder45MinutesOrUnderHalfOfTheTypicalMatch() {
        func exposure(minutes: Double, load: Double?) -> Bool {
            MatchExposure(day: now, minutes: minutes, load: load, typicalLoad: 720).isShortAppearance
        }
        #expect(exposure(minutes: 44.9, load: 720))
        #expect(!exposure(minutes: 45, load: 720), "45 min is not short")
        #expect(!exposure(minutes: 45.1, load: 720))
        #expect(exposure(minutes: 90, load: 359.9))
        #expect(!exposure(minutes: 90, load: 360), "half of the typical match is not under half")
        #expect(!exposure(minutes: 90, load: 360.1))
        #expect(!exposure(minutes: 90, load: nil))
    }

    // MARK: Hard weekday

    /// Two Monday sessions of `best` AU and two Tuesday sessions of 100 AU, the weekdays Mon = 2, Tue = 3.
    func hardWeekday(best: Double) -> Int? {
        let calendar = LoadScenario.calendar()
        func session(daysBack: Double, load: Double) -> SessionLoad {
            LoadScenario.load(end: now.addingTimeInterval(-daysBack * 86_400 + 4 * 3600), load: load, intensity: .moderate)
        }
        let monday = [5.0, 12].map { session(daysBack: $0, load: best) }
        let tuesday = [4.0, 11].map { session(daysBack: $0, load: 100) }
        return TrainingMemory.hardWeekday(monday + tuesday, calendar: calendar)
    }

    /// IMPLEMENTED_LOAD.md section 4: "≥ 10 % above every other weekday". 100 × 1.1 is 110.00000000000001 in floating point.
    @Test func theHardWeekdayIsTenPercentAboveEveryOther() {
        #expect(hardWeekday(best: 109.9) == nil)
        #expect(hardWeekday(best: 110) == 2, "exactly 10 % above counts")
        #expect(hardWeekday(best: 110.1) == 2)
    }
}
