@testable import AppCore
import Foundation
import Testing

// Edge tests for the readiness and sleep thresholds, each one step below, on and one step above its edge (#507).
// Doc: docs/research/algorithms/IMPLEMENTED_READINESS.md sections 2 and 3 (comparison as the doc states it).
//
// | Threshold (doc)                                              | Code                                            |
// |--------------------------------------------------------------|-------------------------------------------------|
// | check-in off: total <= mean - max(1 SD, 2 points)            | `wellnessDropMargin`, `wellness` (`<=`)         |
// | check-in focal item: answer <= 2 and >= 2 under its median   | `wellnessLowItem`, `wellnessMinimumDrop`        |
// | check-in baseline: >= 10 entries over >= 14 days             | `wellnessMinEntries`, `wellnessMinSpanDays`     |
// | post-match range: >= 3 earlier matches, total >= mean - max(SD, 2) | `postMatchMinMatches`, `wellness`        |
// | resting HR acute: > median + max(2 spreads, 3 bpm), 2 of 3  | `restingAcuteSD/Hits/Days`, `restingVerdict`    |
// | resting HR sustained: 7-day mean > median + max(1 spread, 3)| `restingBand`                                   |
// | resting HR: >= 3 values in 7 days, >= 14 in the baseline     | `restingRecentMin`, `restingBaselineMin`        |
// | Apple resting HR of today counts from 14:00                  | `appleRestingTodayHour`                         |
// | HRV low: 7-day mean < mean - max(0.5 SD, 0.03)               | `hrvBandSD/Floor`, `hrvVerdict`                 |
// | HRV sharp drop: today and yesterday < mean - max(1 SD, 0.06)| `hrvAcuteSD/Floor`, `hrvVerdict`                |
// | HRV: >= 3 values in 7 days, baseline >= 14 values over >= 21 days | `hrvRecentMin`, `hrvBaselineMin/SpanDays` |
// | sleep debt: 3 nights, shortfall >= 3 h                       | `debtNights`, `debtHours`                       |
// | a night is >= 3 h                                            | `SleepPlanner.shortestCountedHours`             |
// | evening match: kickoff >= 18:00; >= 3 earlier nights; night >= mean - max(SD, 20 min) | `eveningKickoffHour`, `eveningMatchMinNights`, `sleepVerdict` |
// Already probed elsewhere: short night <= 6 h and below usual (DayPlanningTests, MetricFollowupTests), light 0 / 1 / 2+ signs
// (ReadinessTests.levelsCountDeviations), score bands (ReadinessScoreTests.bandsAreTheResearchBands), hard-day rule
// (HardDayThresholdTests), well above / below the usual load (LoadTrendScenarioTests).

private let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()

/// Wednesday 2026-11-25 12:00 UTC
private let now = Date(timeIntervalSince1970: 1_795_608_000)

private func day(_ offset: Int, hour: Int = 0, minute: Int = 0) -> Date {
    let start = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    return calendar.date(byAdding: .minute, value: hour * 60 + minute, to: start)!
}

private func entry(_ offset: Int, _ items: [Int]) -> WellnessEntry {
    WellnessEntry(day: day(offset), fatigue: items[0], sleepQuality: items[1], soreness: items[2], stress: items[3], mood: items[4])
}

struct CheckInThresholdTests {
    func judge(_ entries: [WellnessEntry], played: [Int] = []) -> ReadinessComponent {
        let matches = played.map { PlayedMatch(kickoff: day($0, hour: 15)) }
        return ReadinessCalculator.wellness(today: now, entries: entries,
                                            context: ReadinessContext(matches: matches, wellness: entries, calendar: calendar),
                                            calendar: calendar, language: .en)
    }

    /// 20 days of 20/25 (SD 0): the drop that counts is the 2-point floor.
    let flat = (1...20).map { entry(-$0, [4, 4, 4, 4, 4]) }

    @Test func theDropMarginIsTheLargerOfOneSDAndTwoPoints() {
        #expect(ReadinessCalculator.wellnessDropMargin(0) == 2)
        #expect(ReadinessCalculator.wellnessDropMargin(1.99) == 2)
        #expect(ReadinessCalculator.wellnessDropMargin(2) == 2)
        #expect(ReadinessCalculator.wellnessDropMargin(2.01) == 2.01)
    }

    @Test func aTotalTwoPointsUnderTheUsualIsOffButOnePointIsNot() {
        #expect(judge(flat + [entry(0, [4, 4, 4, 4, 3])]).status == .normal, "19 against 20")
        #expect(judge(flat + [entry(0, [4, 4, 4, 3, 3])]).status == .deviation, "18 against 20: total <= mean - 2")
        #expect(judge(flat + [entry(0, [4, 4, 3, 3, 3])]).status == .deviation, "17 against 20")
    }

    /// 14 mornings of 17 and 14 of 23: mean 20, SD 3.06, so 17 is inside the margin and 16 is under it.
    @Test func theMarginGrowsWithTheSpreadOfTheCheckIns() {
        let spread = (1...28).map { entry(-$0, $0 % 2 == 0 ? [3, 3, 3, 4, 4] : [5, 5, 5, 4, 4]) }
        #expect(judge(spread + [entry(0, [3, 3, 3, 4, 4])]).status == .normal, "17")
        #expect(judge(spread + [entry(0, [3, 3, 3, 3, 4])]).status == .deviation, "16")
    }

    /// An answer of 2 or less that is at least 2 under that answer's usual (median) is off on its own; the other answers are 5.
    func focal(usual: Int, answer: Int) -> ReadinessComponent {
        let history = (1...20).map { entry(-$0, [usual, 3, 3, 3, 3]) }
        return judge(history + [entry(0, [answer, 5, 5, 5, 5])])
    }

    @Test func aSingleLowAnswerNeedsToBeTwoOrLessAndTwoUnderItsUsual() {
        #expect(focal(usual: 4, answer: 2).findings == [.focalItem], "2 against 4")
        #expect(focal(usual: 3, answer: 2).status == .normal, "2 against 3 is one point")
        #expect(focal(usual: 5, answer: 3).status == .normal, "3 is not a low answer even 2 under a usual of 5")
        #expect(focal(usual: 3, answer: 1).findings == [.focalItem], "1 against 3")
    }

    @Test func theUsualNeedsTenCheckInsOverFourteenDays() {
        func status(days: [Int]) -> ComponentStatus {
            judge(days.map { entry($0, [4, 4, 4, 4, 4]) } + [entry(0, [4, 4, 4, 4, 4])]).status
        }
        #expect(status(days: Array(-8 ... -1) + [-14]) == .insufficientData, "9 entries over 14 days")
        #expect(status(days: Array(-9 ... -1) + [-13]) == .insufficientData, "10 entries over 13 days")
        #expect(status(days: Array(-9 ... -1) + [-14]) == .normal, "10 entries over 14 days")
    }

    /// Three earlier mornings after a match (15 each) give the range 13 and up; two earlier ones leave the normal rule.
    func afterMatch(played: [Int], items: [Int]) -> ReadinessComponent {
        let history = (1...28).map { k -> WellnessEntry in
            played.contains(-k - 1) ? entry(-k, [3, 3, 3, 3, 3]) : entry(-k, [4, 4, 4, 4, 4])
        }
        return judge(history + [entry(0, items)], played: played)
    }

    @Test func thePostMatchRangeNeedsThreeEarlierMatchesAndEndsTwoPointsUnderTheirMean() {
        let three = [-22, -15, -8, -1]
        #expect(afterMatch(played: three, items: [3, 3, 3, 3, 3]).status == .expected, "15, the usual")
        #expect(afterMatch(played: three, items: [3, 3, 3, 2, 2]).status == .expected, "13 is mean - 2: on the line")
        #expect(afterMatch(played: three, items: [3, 3, 2, 2, 2]).status == .deviation, "12 is under the range")
        let two = [-15, -8, -1]
        #expect(afterMatch(played: two, items: [3, 3, 3, 2, 2]).status == .deviation, "with two earlier matches 13 is just low")
    }
}

struct RestingHeartRateThresholdTests {
    /// Days −8…−37 alternating 50 and 52: median 51, spread 1.48, so the acute line and the sustained line are both 54.
    let busy = (8...37).map { DailyValue(day: day(-$0), value: $0 % 2 == 0 ? 50 : 52) }
    /// Flat 50: spread 0, so both lines are 53.
    let flat = (8...37).map { DailyValue(day: day(-$0), value: 50) }

    func values(_ days: [Int: Double]) -> [DailyValue] { days.map { DailyValue(day: day($0.key), value: $0.value) } }

    func judge(_ values: [DailyValue], at time: Date = now) -> ReadinessComponent {
        ReadinessCalculator.restingHeartRate(today: time, apple: values, strap: [], context: .none, calendar: calendar, language: .en)
    }

    @Test func theAcuteLineIsTheMedianPlusThreeBpmAndNeedsMoreThanThat() {
        for (value, off) in [(53.9, false), (54.0, false), (54.1, true)] {
            let c = judge(busy + values([-6: 51, -5: 51, -4: 51, -3: 51, -2: value, -1: value]))
            #expect((c.findings == [.acuteRise]) == off, "two days at \(value) against 54")
            #expect((c.status == .deviation) == off)
        }
    }

    @Test func twoHighDaysCountWithinTheLastThreeDaysOnly() {
        let within = judge(busy + values([-6: 51, -5: 51, -4: 51, -3: 54.1, -2: 51, -1: 54.1]))
        let outside = judge(busy + values([-6: 51, -5: 51, -4: 54.1, -3: 51, -2: 51, -1: 54.1]))
        #expect(within.findings == [.acuteRise], "days −3 and −1 are two of the last three")
        #expect(outside.status == .normal, "days −4 and −1 are three apart")
    }

    @Test func theSevenDayMeanIsOffOnlyAboveTheMedianPlusThreeBpm() {
        for (value, off) in [(52.9, false), (53.0, false), (53.1, true)] {
            let c = judge(flat + values([-6: value, -5: value, -4: value, -3: value, -2: value, -1: value]))
            #expect(c.findings.contains(.sustainedRise) == off, "a week at \(value) against 53")
        }
    }

    @Test func aVerdictNeedsThreeValuesThisWeekAndFourteenInTheBaseline() {
        let week = values([-3: 51, -2: 51, -1: 51])
        #expect(judge(busy + values([-2: 51, -1: 51])).status == .insufficientData)
        #expect(judge(busy + week).status == .normal)
        #expect(judge(Array(busy.prefix(13)) + week).status == .insufficientData, "13 baseline values")
        #expect(judge(Array(busy.prefix(14)) + week).status == .normal, "14 baseline values")
    }

    @Test func todaysAppleValueCountsFromTwoPMOnTheMinute() {
        let week = busy + values([-6: 51, -5: 51, -4: 51, -3: 51, -2: 51, -1: 60, 0: 60])
        #expect(judge(week, at: day(0, hour: 13, minute: 59)).status == .normal)
        #expect(judge(week, at: day(0, hour: 14)).status == .deviation)
        #expect(judge(week, at: day(0, hour: 14, minute: 1)).status == .deviation)
    }
}

struct HRVThresholdTests {
    /// lnRMSSD 4.0 on days −8…−40: SD 0, so the band is the 0.03 floor and the sharp-drop line is the 0.06 floor.
    let usual = (8...40).map { DailyValue(day: day(-$0), value: 4.0) }

    func judge(_ values: [DailyValue]) -> ReadinessComponent? {
        ReadinessCalculator.hrv(today: now, values: values, context: .none, calendar: calendar, language: .en)
    }

    func week(_ days: [Int: Double]) -> [DailyValue] { days.map { DailyValue(day: day($0.key), value: $0.value) } }

    @Test func theWeekIsLowOnlyBelowTheMeanMinusThreeHundredthsOfALn() {
        let line = 4.0 - 0.03
        for (value, off) in [(line + 0.0001, false), (line, false), (line - 0.0001, true)] {
            let c = judge(usual + week([0: value, -1: value, -2: value, -3: value]))
            #expect(c?.findings.contains(.belowUsual) == off, "a week at \(value) against \(line)")
        }
    }

    @Test func aSharpDropIsTodayAndYesterdayBelowTheMeanMinusSixHundredthsOfALn() {
        let line = 4.0 - 0.06
        func drop(today: Double, yesterday: Double) -> Bool {
            let c = judge(usual + week([0: today, -1: yesterday, -2: 4, -3: 4, -4: 4, -5: 4, -6: 4]))
            return c?.findings.contains(.sharpDrop) == true
        }
        #expect(!drop(today: line + 0.0001, yesterday: line + 0.0001))
        #expect(!drop(today: line, yesterday: line), "on the line is not below it")
        #expect(drop(today: line - 0.0001, yesterday: line - 0.0001))
        #expect(!drop(today: line - 0.0001, yesterday: line), "both days have to be below")
        #expect(!drop(today: line, yesterday: line - 0.0001))
    }

    @Test func aWeekNeedsThreeValues() {
        #expect(judge(usual + week([0: 4, -1: 4]))?.status == .insufficientData)
        #expect(judge(usual + week([0: 4, -1: 4, -2: 4]))?.status == .normal)
    }

    @Test func theBaselineNeedsFourteenValuesOverTwentyOneDays() {
        let recent = week([0: 4, -1: 4, -2: 4])
        func status(_ days: [Int]) -> ComponentStatus? {
            judge(days.map { DailyValue(day: day(-$0), value: 4.0) } + recent)?.status
        }
        let thirteenOver28 = Array(8...19) + [35]
        #expect(status(thirteenOver28) == .insufficientData, "13 values")
        #expect(status(Array(8...20) + [27]) == .insufficientData, "14 values over 20 days")
        #expect(status(Array(8...20) + [28]) == .normal, "14 values over 21 days")
    }
}

struct SleepThresholdTests {
    func nights(_ seconds: [Int: Double]) -> [SleepNight] {
        seconds.map { SleepNight(day: day($0.key), asleepSeconds: $0.value) }
    }

    func judge(_ nights: [SleepNight], played: [PlayedMatch] = []) -> ReadinessComponent {
        ReadinessCalculator.sleep(today: now, nights: nights, wellness: [],
                                  context: ReadinessContext(matches: played, calendar: calendar), calendar: calendar, language: .en)
    }

    let hour = 3600.0

    /// With under 7 nights the need is 8 h, so three nights of 7 h are exactly 3 h short.
    @Test func threeHoursShortOverThreeNightsIsDebt() {
        let on = judge(nights([0: 7 * hour, -1: 7 * hour, -2: 7 * hour]))
        let under = judge(nights([0: 7 * hour + 60, -1: 7 * hour, -2: 7 * hour]))
        let over = judge(nights([0: 7 * hour - 60, -1: 7 * hour, -2: 7 * hour]))
        #expect(on.findings == [.sleepDebt], "exactly 3 h short")
        #expect(under.status == .normal, "2 h 59 min short")
        #expect(over.findings == [.sleepDebt])
    }

    @Test func onlyTheLastThreeNightsAddUpToTheDebt() {
        #expect(judge(nights([0: 8 * hour, -1: 8 * hour, -2: 8 * hour, -3: 3 * hour])).status == .normal, "the fourth night back is left out")
        #expect(judge(nights([0: 8 * hour, -1: 8 * hour, -2: 5 * hour, -3: 8 * hour])).findings == [.sleepDebt], "the third counts")
    }

    @Test func aNightIsThreeHoursOrMore() {
        for (seconds, counts) in [(3 * hour - 1, false), (3 * hour, true), (3 * hour + 1, true)] {
            #expect(SleepNight(day: day(0), asleepSeconds: seconds).countsAsNight == counts, "\(seconds) s")
        }
    }

    @Test func aKickoffFromSixInTheEveningIsAnEveningMatch() {
        func evening(_ hour: Int, _ minute: Int) -> Bool {
            !ReadinessContext(matches: [PlayedMatch(kickoff: day(-1, hour: hour, minute: minute))], calendar: calendar)
                .eveningMatchDays.isEmpty
        }
        #expect(!evening(17, 59))
        #expect(evening(18, 0))
        #expect(evening(18, 1))
    }

    /// Nights of 7.8 h, except 6 h after three earlier evening matches: the usual after such a match is 6 h ± 20 min.
    func afterEveningMatch(earlier: [Int], night: Double) -> ReadinessComponent {
        var hours = [Int: Double]()
        for k in 1...30 { hours[-k] = 7.8 * hour }
        for match in earlier { hours[match + 1] = 6 * hour }
        hours[0] = night
        let played = (earlier + [-1]).map { PlayedMatch(kickoff: day($0, hour: 19)) }
        return judge(nights(hours), played: played)
    }

    @Test func aShortNightAfterAnEveningMatchIsExpectedFromTwentyMinutesUnderTheUsual() {
        let three = [-29, -22, -15]
        #expect(afterEveningMatch(earlier: three, night: 5 * hour + 41 * 60).status == .expected, "5 h 41 min, 19 min under")
        #expect(afterEveningMatch(earlier: three, night: 5 * hour + 40 * 60).status == .expected, "5 h 40 min, 20 min under")
        #expect(afterEveningMatch(earlier: three, night: 5 * hour + 39 * 60).status == .deviation, "5 h 39 min, 21 min under")
    }

    @Test func theEveningMatchUsualNeedsThreeEarlierNights() {
        #expect(afterEveningMatch(earlier: [-22, -15], night: 6 * hour - 600).status == .deviation)
        #expect(afterEveningMatch(earlier: [-29, -22, -15], night: 6 * hour - 600).status == .expected)
    }
}
