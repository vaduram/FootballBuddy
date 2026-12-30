@testable import AppCore
import Foundation
import Testing

// Phase C rules from docs/research/algorithms/READINESS.md, sections 3.1–3.5.

private let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()

/// Wednesday 2026-11-25 12:00 UTC
private let now = Date(timeIntervalSince1970: 1_795_608_000)
private let r = L10n.readiness(.en)

private func day(_ offset: Int, hour: Int = 0) -> Date {
    let start = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    return calendar.date(byAdding: .hour, value: hour, to: start)!
}

private func entry(_ offset: Int, _ items: [Int], alcohol: AlcoholAmount? = nil, ill: Bool? = nil) -> WellnessEntry {
    WellnessEntry(day: day(offset), fatigue: items[0], sleepQuality: items[1], soreness: items[2], stress: items[3], mood: items[4],
                  alcohol: alcohol, ill: ill)
}

private func matches(_ offsets: [Int], hour: Int = 15) -> [PlayedMatch] {
    offsets.map { PlayedMatch(kickoff: day($0, hour: hour)) }
}

struct MatchAwareCheckInTests {
    /// Normal days 20–21, the day after a match 15, two days after 18.
    func season(matchDays: [Int]) -> [WellnessEntry] {
        (1...35).map { k -> WellnessEntry in
            let offset = -k
            if matchDays.contains(offset - 1) { return entry(offset, [3, 3, 3, 3, 3]) }
            if matchDays.contains(offset - 2) { return entry(offset, [4, 4, 3, 4, 3]) }
            return entry(offset, k % 2 == 0 ? [4, 4, 4, 4, 4] : [4, 4, 4, 4, 5])
        }
    }

    func judge(_ entries: [WellnessEntry], matches played: [PlayedMatch] = []) -> ReadinessComponent {
        ReadinessCalculator.wellness(today: now, entries: entries,
                                     context: ReadinessContext(matches: played, wellness: entries, calendar: calendar), calendar: calendar)
    }

    @Test func theDayAfterAMatchIsJudgedAgainstEarlierPostMatchMornings() {
        let played = [-29, -22, -15, -8, -1]
        let entries = season(matchDays: played) + [entry(0, [3, 3, 3, 3, 3])]

        let c = judge(entries, matches: matches(played))

        #expect(c.status == .expected)
        #expect(c.findings == [.expectedAfterMatch])
        #expect(c.detail == "Today 15/25. Your usual the day after a match is 13–17: as expected.")
    }

    @Test func aDipBeyondTheUsualPostMatchDipIsOff() {
        let played = [-29, -22, -15, -8, -1]
        let entries = season(matchDays: played) + [entry(0, [2, 2, 2, 3, 2])]

        let c = judge(entries, matches: matches(played))

        #expect(c.status == .deviation)
        #expect(c.findings == [.belowPostMatch])
        #expect(c.detail.hasPrefix("Today 11/25, lower than your usual the day after a match (13–17)."))
    }

    @Test func withFewPostMatchMorningsTheNormalRuleSaysYouPlayed() {
        let played = [-8, -1]
        let entries = season(matchDays: played) + [entry(0, [3, 3, 3, 3, 3])]

        let c = judge(entries, matches: matches(played))

        #expect(c.status == .deviation)
        #expect(c.detail.hasSuffix("You played yesterday."))
    }

    @Test func postMatchMorningsStayOutOfTheUsual() {
        let played = [-29, -22, -15, -8]
        let entries = season(matchDays: played) + [entry(0, [4, 4, 4, 4, 4])]

        let c = judge(entries, matches: matches(played))

        #expect(c.status == .normal)
        #expect(c.detail.hasPrefix("Today 20/25, usually 2"))
    }

    @Test func aConsistentPlayerNeedsTwoPointsNotOne() {
        let history = (1...20).map { entry(-$0, $0 % 2 == 0 ? [4, 4, 4, 4, 4] : [4, 4, 4, 4, 5]) }

        let oneAndAHalf = judge(history + [entry(0, [4, 4, 4, 4, 3])])
        let twoAndAHalf = judge(history + [entry(0, [4, 4, 4, 3, 3])])

        #expect(oneAndAHalf.status == .normal)
        #expect(twoAndAHalf.status == .deviation)
    }

    @Test func identicalAnswersStillAllowADeviation() {
        let history = (1...20).map { entry(-$0, [4, 4, 4, 4, 4]) }

        let c = judge(history + [entry(0, [3, 4, 3, 3, 4])])

        #expect(c.status == .deviation)
    }

    @Test func oneVeryLowAnswerIsOffEvenWithAGoodTotal() {
        let history = (1...20).map { entry(-$0, [4, 4, 4, 4, 4]) }

        let c = judge(history + [entry(0, [5, 5, 1, 5, 5])])

        #expect(c.status == .deviation)
        #expect(c.findings == [.focalItem])
        #expect(c.detail == "Muscle soreness 1/5, usually 4.")
    }

    @Test func illMorningsStayOutOfTheUsual() {
        let history = (1...20).map { entry(-$0, (8...12).contains($0) ? [2, 2, 1, 2, 1] : [4, 4, 4, 4, 4], ill: (8...12).contains($0) ? true : nil) }

        let c = judge(history + [entry(0, [3, 4, 3, 3, 4])])

        #expect(c.status == .deviation)
        #expect(c.detail.hasPrefix("Today 17/25, usually 20."))
    }

    /// Two matches a week leave few ordinary mornings: a filled-in fortnight still has to give a usual.
    @Test func aFortnightWithTwoMatchesAWeekIsEnough() {
        let history = (1...14).map { entry(-$0, [4, 4, 4, 4, 4]) }

        let c = judge(history + [entry(0, [4, 4, 4, 4, 4])], matches: [-4, -7, -11, -14].map { PlayedMatch(kickoff: day($0)) })

        #expect(c.status == .normal)
    }
}

struct HRVSignTests {
    /// 60–64 ms on days −8…−40.
    let usual = (8...40).map { DailyValue(day: day(-$0), value: log(60 + Double($0 % 5))) }

    func judge(_ values: [DailyValue], wellness: [WellnessEntry] = []) -> ReadinessComponent? {
        ReadinessCalculator.hrv(today: now, values: values, context: ReadinessContext(wellness: wellness, calendar: calendar),
                                calendar: calendar)
    }

    @Test func twoVeryLowMorningsAreOffBeforeTheWeekMoves() throws {
        let week = (2...6).map { DailyValue(day: day(-$0), value: log(66)) } + [0, 1].map { DailyValue(day: day(-$0), value: log(50)) }

        let c = try #require(judge(usual + week))

        #expect(c.status == .deviation)
        #expect(c.findings == [.sharpDrop])
        #expect(c.detail.hasPrefix("Today 50 ms and yesterday 50 ms, both well below your usual 60–64 ms."))
    }

    @Test func highHRVIsShownButNotCounted() throws {
        let week = (0..<4).map { DailyValue(day: day(-$0), value: log(75)) }

        let c = try #require(judge(usual + week))

        #expect(c.status == .normal)
        #expect(c.findings == [.aboveUsual])
        #expect(c.detail == "7-day average 75 ms, above your usual 60–64 ms. Not counted as off. 4 measurements this week; reliable from 5.")
    }

    @Test func theBaselineNeedsThreeWeeks() throws {
        let short = (8...21).map { DailyValue(day: day(-$0), value: log(62)) } + (0..<3).map { DailyValue(day: day(-$0), value: log(62)) }

        let c = try #require(judge(short))

        #expect(c.status == .insufficientData)
        #expect(c.detail == "Learning your usual HRV: measurements over 14 of 21 days.")
    }

    @Test func aSteadyBaselineKeepsAThreePercentBand() throws {
        let flat = (8...40).map { DailyValue(day: day(-$0), value: log(60)) }
        let slightlyLow = (0..<5).map { DailyValue(day: day(-$0), value: log(60) - 0.02) }
        let clearlyLow = (0..<5).map { DailyValue(day: day(-$0), value: log(60) - 0.04) }

        let slight = try #require(judge(flat + slightlyLow))
        let clear = try #require(judge(flat + clearlyLow))

        #expect(slight.status == .normal)
        #expect(clear.status == .deviation)
    }

    @Test func illDaysStayOutOfTheBaseline() throws {
        let ill = Set(10...14)
        let values = (8...40).map { DailyValue(day: day(-$0), value: ill.contains($0) ? log(30) : log(60)) }
            + (0..<4).map { DailyValue(day: day(-$0), value: log(57.6)) }
        let wellness = ill.map { entry(-$0, [2, 2, 2, 2, 2], ill: true) }

        let excluded = try #require(judge(values, wellness: wellness))
        let included = try #require(judge(values))

        #expect(excluded.status == .deviation)
        #expect(included.status == .normal)
    }

    @Test func tooFewMeasurementsThisWeekSayWhatIsMissing() throws {
        let c = try #require(judge(usual + [0, 3].map { DailyValue(day: day(-$0), value: log(62)) }))

        #expect(c.status == .insufficientData)
        #expect(c.detail == "Not enough measurements this week (2 of 3); last 62 ms.")
    }
}

struct RestingHeartRateSignTests {
    /// Median 51, spread 1.5: band 48–54, acute line 54.
    let baseline = (8...37).map { DailyValue(day: day(-$0), value: $0 % 2 == 0 ? 50 : 52) }

    func recent(_ values: [Int: Double]) -> [DailyValue] {
        values.map { DailyValue(day: day($0.key), value: $0.value) }
    }

    func judge(_ apple: [DailyValue], strap: [DailyValue] = [], at time: Date = now) -> ReadinessComponent {
        ReadinessCalculator.restingHeartRate(today: time, apple: apple, strap: strap, context: .none, calendar: calendar)
    }

    @Test func twoOfThreeHighDaysAreOffWhileTheWeekLooksNormal() {
        let c = judge(baseline + recent([-6: 51, -5: 51, -4: 51, -3: 51, -2: 56, -1: 56]))

        #expect(c.status == .deviation)
        #expect(c.findings == [.acuteRise])
        #expect(c.detail.hasPrefix("56 bpm, above your usual 48–54 on 2 of the last 3 days."))
    }

    /// The sentence quotes a high day, not a normal latest value.
    @Test func theAcuteRiseQuotesTheHighestHighDay() {
        let c = judge(baseline + recent([-5: 51, -4: 51, -3: 51, -2: 57, -1: 56, 0: 50]), at: day(0, hour: 15))

        #expect(c.findings.contains(.acuteRise))
        #expect(c.detail.hasPrefix("57 bpm, above your usual 48–54 on 2 of the last 3 days."))
    }

    @Test func oneHighDayIsNoise() {
        let c = judge(baseline + recent([-6: 51, -5: 51, -4: 51, -3: 51, -2: 51, -1: 58]))
        #expect(c.status == .normal)
    }

    @Test func todaysAppleValueCountsOnlyFromTwoPM() {
        let values = baseline + recent([-6: 51, -5: 51, -4: 51, -3: 51, -2: 51, -1: 60, 0: 60])

        let morning = judge(values, at: day(0, hour: 10))
        let afternoon = judge(values, at: day(0, hour: 15))

        #expect(morning.status == .normal)
        #expect(afternoon.status == .deviation)
        #expect(afternoon.findings.contains(.acuteRise))
    }

    @Test func aSteadyBaselineNeedsThreeBeatsForTheWeek() {
        let flat = (8...37).map { DailyValue(day: day(-$0), value: 50) }

        let slight = judge(flat + recent([-6: 52, -5: 53, -4: 52, -3: 53, -2: 52, -1: 53]))
        let clear = judge(flat + recent([-6: 54, -5: 54, -4: 54, -3: 54, -2: 54, -1: 54]))

        #expect(slight.status == .normal)
        #expect(clear.status == .deviation)
        #expect(clear.findings.contains(.sustainedRise))
    }

    @Test func aLowRestingHeartRateIsNeverOff() {
        let c = judge(baseline + recent([-6: 44, -5: 44, -4: 44, -3: 44, -2: 44, -1: 44]))
        #expect(c.status == .normal)
    }

    @Test func strapUsersAreJudgedOnTheirMorningHeartRate() {
        let apple = baseline + recent([-6: 60, -5: 60, -4: 60, -3: 60, -2: 60, -1: 60])
        let strap = (8...37).map { DailyValue(day: day(-$0), value: 46) } + (0...3).map { DailyValue(day: day(-$0), value: 46) }

        let withStrap = judge(apple, strap: strap)
        let learningStrap = judge(apple, strap: Array(strap.suffix(5)))

        #expect(withStrap.status == .normal)
        #expect(withStrap.detail.hasSuffix("From your morning strap measurement."))
        #expect(learningStrap.status == .deviation)
        #expect(!learningStrap.detail.contains("strap"))
    }
}

struct SleepSignTests {
    func nights(_ hours: [Int: Double]) -> [SleepNight] {
        hours.map { SleepNight(day: day($0.key), asleepSeconds: $0.value * 3600) }
    }

    func judge(_ nights: [SleepNight], wellness: [WellnessEntry] = [], matches played: [PlayedMatch] = []) -> ReadinessComponent {
        ReadinessCalculator.sleep(today: now, nights: nights, wellness: wellness,
                                  context: ReadinessContext(matches: played, wellness: wellness, calendar: calendar), calendar: calendar)
    }

    @Test func sixAndAHalfHoursAloneIsNotOff() {
        let c = judge(nights([-2: 8, -1: 8, 0: 6.5]))
        #expect(c.status == .normal)
    }

    @Test func sixHoursOrLessIsOff() {
        let c = judge(nights([-2: 8, -1: 8, 0: 5.8]))

        #expect(c.status == .deviation)
        #expect(c.findings.contains(.shortNight))
        #expect(c.detail.hasPrefix("Last night 5 h 48 min. Nights of 6 hours or less lower performance"))
    }

    @Test func belowUsualNeedsUnderSevenHours() {
        var usual = [Int: Double]()
        for k in 1...20 { usual[-k] = 8.5 }
        var long = [Int: Double]()
        for k in 1...20 { long[-k] = 9 }

        let short = judge(nights(usual.merging([0: 6.8]) { a, _ in a }))
        let longSleeper = judge(nights(long.merging([0: 7.5]) { a, _ in a }))

        #expect(short.status == .deviation)
        #expect(short.findings.contains(.belowUsual))
        #expect(longSleeper.status == .normal)
    }

    @Test func threeNightsShortOfTheNeedAddUp() {
        var hours = [Int: Double]()
        for k in 3...12 { hours[-k] = 8 }
        hours[-2] = 6.9; hours[-1] = 6.9; hours[0] = 6.9

        let c = judge(nights(hours))

        #expect(c.status == .deviation)
        #expect(c.findings == [.sleepDebt])
        #expect(c.detail == "Last night 6 h 54 min. The last 3 nights were 3 h 18 min short of your need of about 8 h 0 min.")
    }

    @Test func aShortNightAfterAnEveningMatchIsExpectedWhenItIsUsual() {
        let evenings = [-29, -22, -15, -1]
        var hours = [Int: Double]()
        for k in 1...30 { hours[-k] = 7.8 }
        for m in evenings where m < -1 { hours[m + 1] = 5.8 }
        hours[0] = 5.7

        let usual = judge(nights(hours), matches: matches(evenings, hour: 19))
        let firstTimes = judge(nights(hours), matches: matches([-15, -1], hour: 19))

        #expect(usual.status == .expected)
        #expect(usual.detail.hasPrefix("Last night 5 h 42 min: after evening matches your nights are usually"))
        #expect(firstTimes.status == .deviation)
    }

    /// Decision Z2 (4 Dec 2026): the evening match explains last night, not the two nights before it.
    @Test func anEveningMatchDoesNotHideTheSleepDebt() {
        let evenings = [-29, -22, -15, -1]
        var hours = [Int: Double]()
        for k in 1...30 { hours[-k] = 7.8 }
        for m in evenings where m < -1 { hours[m + 1] = 5.8 }
        hours[-2] = 6.6; hours[-1] = 6.6
        hours[0] = 5.7

        let c = judge(nights(hours), matches: matches(evenings, hour: 19))

        #expect(c.status == .deviation)
        #expect(c.findings == [.expectedAfterMatch, .sleepDebt])
        #expect(c.detail == "Last night 5 h 42 min: after evening matches your nights are usually 5 h 28 min–6 h 8 min, so this is as expected. The last 3 nights were still 4 h 30 min short of your need of about 7 h 48 min.")
    }
}

struct ReadinessLightTests {
    @Test func withoutACheckInTheLightIsProvisional() {
        let input = ReadinessInput(now: now, sleep: [SleepNight(day: day(0), asleepSeconds: 8 * 3600)])

        let readiness = ReadinessCalculator.evaluate(input, calendar: calendar, language: .en)

        #expect(readiness.level == .green)
        #expect(readiness.provisional)
        #expect(readiness.notes == [r.provisional, "Based on 1 of 3 signs."])
    }

    @Test func anIllDayRestsWhateverTheSignsSay() {
        let wellness = (1...20).map { entry(-$0, [4, 4, 4, 4, 4]) } + [entry(0, [4, 4, 4, 4, 4], ill: true)]
        let input = ReadinessInput(now: now, wellness: wellness)

        let readiness = ReadinessCalculator.evaluate(input, calendar: calendar, language: .en)
        let advice = DayPlanner.advise(DayContext(today: now, lastMatch: nil, nextMatch: now, readiness: readiness,
                                                  lastNightHours: nil, load: LoadTrend(lastSevenDays: 0, usual: nil)),
                                       calendar: calendar, language: .en)

        #expect(readiness.ill)
        #expect(readiness.level == .red)
        let first = readiness.notes.first ?? ""
        #expect(first == r.illRest)
        #expect(advice.type == .recovery)
        #expect(advice.reasons == [r.reasonIll])
    }

    @Test func severalSignsOffNameOneLikelyCause() {
        let wellness = (1...20).map { entry(-$0, [4, 4, 4, 4, 4]) } + [entry(0, [3, 3, 3, 3, 2], alcohol: .threeOrMore)]
        let input = ReadinessInput(now: now, wellness: wellness, sleep: [SleepNight(day: day(0), asleepSeconds: 5.5 * 3600)])

        let readiness = ReadinessCalculator.evaluate(input, calendar: calendar, language: .en)

        #expect(readiness.level == .red)
        #expect(!readiness.provisional)
        #expect(readiness.notes.contains("Check-in and sleep are off, most likely for one shared reason: 3 or more drinks yesterday."))
    }

    @Test func aSignOffForDaysSaysSo() {
        let usual = (8...40).map { DailyValue(day: day(-$0), value: log(60 + Double($0 % 5))) }
        let low = (0...3).map { DailyValue(day: day(-$0), value: log(45)) }
        let input = ReadinessInput(now: now, morningHRV: usual + low)

        let readiness = ReadinessCalculator.evaluate(input, calendar: calendar, language: .en)

        #expect(readiness.level == .orange)
        #expect(readiness.notes.contains("HRV off for 4 days in a row."))
    }

    @Test func expectedCountsAsNormal() {
        let expected = ReadinessComponent(id: "wellness", title: "", status: .expected, detail: "")
        let off = ReadinessComponent(id: "sleep", title: "", status: .deviation, detail: "")

        #expect(ReadinessCalculator.readiness([expected]).level == .green)
        #expect(ReadinessCalculator.readiness([expected, off]).level == .orange)
    }

    @Test func playedMatchesComeFromRecordingsAndPastFixtures() {
        var record = SessionRecord(kind: .match, startDate: day(-3, hour: 19))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 5400)]
        let session = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                               context: AnalysisContext(currentYear: 2026)))
        let fixtures = [AppCore.Fixture(kickoff: day(-10, hour: 15), opponent: "A", isHome: true),
                        AppCore.Fixture(kickoff: day(-3, hour: 19), opponent: "B", isHome: false),
                        AppCore.Fixture(kickoff: day(2, hour: 15), opponent: "C", isHome: true)]

        let played = PlayedMatch.from(sessions: [session], fixtures: fixtures, now: now, calendar: calendar)
        let context = ReadinessContext(matches: played, calendar: calendar)

        #expect(played.count == 2)
        #expect(context.eveningMatchDays == [day(-3)])
        let one: Int? = 1, two: Int? = 2
        let dayAfter = context.daysAfterMatch(day(-2), calendar: calendar)
        let twoDaysAfter = context.daysAfterMatch(day(-8), calendar: calendar)
        #expect(dayAfter == one)
        #expect(twoDaysAfter == two)
    }
}

struct HRVRecordingTests {
    func alternating(_ count: Int) -> [Double] {
        (0..<count).map { $0 % 2 == 0 ? 0.98 : 1.02 }
    }

    @Test func aCleanRecordingAnalysesTheLastNinetySeconds() throws {
        guard case .ok(let m) = HRVRecording.analyse(alternating(120)) else {
            Issue.record("expected a measurement")
            return
        }
        #expect(abs(m.rmssd - 40) < 0.01)
        #expect(abs(m.heartRate - 60) < 0.01)
        #expect(abs(m.analysedSeconds - 90) < 0.01)
        #expect(m.retained == 1)
    }

    @Test func artefactsInTheFirstThirtySecondsDoNotCount() {
        let rr = Array(repeating: 1.5, count: 20) + alternating(90)
        let result = HRVRecording.analyse(rr)
        let ok: Bool = if case .ok = result { true } else { false }
        #expect(ok)
    }

    @Test func tooManyRejectedBeatsAskForARepeat() {
        let rr = (0..<120).map { $0 % 4 == 3 ? 1.5 : 1.0 }
        let result = HRVRecording.analyse(rr)
        let noisy: Bool = if case .noisy(let retained, _) = result { retained < 0.8 } else { false }
        #expect(noisy)
    }

    @Test func lessThanAMinuteOfCleanDataIsTooLittle() {
        let result = HRVRecording.analyse(Array(repeating: 1.0, count: 70))
        let noisy: Bool = if case .noisy = result { true } else { false }
        #expect(noisy)
        #expect(HRVRecording.analyse([]) == .noIntervals)
    }

    @Test func aMeasurementLongAfterWakingGetsANote() {
        let woke = day(0, hour: 7)
        let late = HRVRecording.minutesLate(measuredAt: woke.addingTimeInterval(75 * 60), wokeAt: woke)
        let onTime = HRVRecording.minutesLate(measuredAt: woke.addingTimeInterval(20 * 60), wokeAt: woke)
        let seventyFive: Int? = 75
        #expect(late == seventyFive)
        let noNote = onTime == nil
        #expect(noNote)
    }
}
