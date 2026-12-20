@testable import AppCore
import Foundation
import Testing

/// Sleep plan, habits and personal patterns of docs/research/algorithms/READINESS.md, sections 3.7–3.9.
struct ReadinessPatternsTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.locale = Locale(identifier: "en_US")
        return c
    }()
    /// Saturday 2026-11-28, 10:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_860_000)
    let r = L10n.readiness(.en)

    func day(_ offset: Int, hour: Int = 0, minute: Int = 0) -> Date {
        let start = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
        return calendar.date(byAdding: .minute, value: hour * 60 + minute, to: start)!
    }

    func session(_ offset: Int, kind: SessionKind = .training, effort: Int = 6, minutes: Double = 60, hour: Int = 18) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: day(offset, hour: hour))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                       context: AnalysisContext(currentYear: 2026)))
    }

    func entry(_ offset: Int, total: Int = 20, quality: Int = 4, alcohol: AlcoholAmount? = nil, stress: Int? = nil,
               ill: Bool? = nil) -> WellnessEntry {
        let rest = total - quality
        let items = (0..<4).map { rest / 4 + ($0 < rest % 4 ? 1 : 0) }
        return WellnessEntry(day: day(offset), fatigue: items[0], sleepQuality: quality, soreness: items[1], stress: items[2],
                             mood: items[3], alcohol: alcohol, outsideStress: stress, ill: ill)
    }

    func night(_ offset: Int, _ hours: Double) -> SleepNight {
        SleepNight(day: day(offset), asleepSeconds: hours * 3600)
    }

    // MARK: Sleep need and bedtime

    @Test func atypicalNightsStayOutOfTheSleepNeed() {
        let good = (1...6).map { night(-$0, 8.0) }
        let atypical = (7...12).map { night(-$0, 6.5) }
        let wellness = (1...12).map { k in
            entry(-k, alcohol: k == 9 || k == 10 ? .threeOrMore : nil, ill: k == 11 || k == 12 ? true : nil)
        }
        let context = ReadinessContext(matches: [PlayedMatch(kickoff: day(-8, hour: 19)), PlayedMatch(kickoff: day(-9, hour: 20))],
                                       wellness: wellness, calendar: calendar)

        let need = SleepPlanner.need(nights: good + atypical, wellness: wellness, today: now, calendar: calendar, context: context)
        let blind = SleepPlanner.need(nights: good + atypical, wellness: wellness.map { var e = $0; e.alcohol = nil; e.ill = nil; return e },
                                      today: now, calendar: calendar)

        #expect(need.hours == 8.0)
        #expect(need.basis == .goodNights(6))
        #expect(blind.hours < 7.5)
    }

    @Test func goodNightsShowTheirMiddleHalf() throws {
        let hours = [7.0, 7.5, 8.0, 8.0, 8.5, 9.0]
        let nights = hours.enumerated().map { night(-$0.offset - 1, $0.element) }
        let wellness = (1...6).map { entry(-$0, quality: 5) }

        let need = SleepPlanner.need(nights: nights, wellness: wellness, today: now, calendar: calendar)
        let range = try #require(need.goodRange)

        #expect(abs(range.lowerBound - 7.625) < 1e-9)
        #expect(abs(range.upperBound - 8.375) < 1e-9)
    }

    func plan(night offset: Int = 0, nights: [SleepNight] = [], wellness: [WellnessEntry] = [], fixtures: [AppCore.Fixture] = [],
              context: ReadinessContext = .none) throws -> BedtimePlan {
        try #require(SleepPlanner.plan(night: day(offset), nights: nights, wellness: wellness, fixtures: fixtures, today: now,
                                       calendar: calendar, context: context))
    }

    @Test func bothNightsBeforeAMatchAreEarlier() throws {
        let match = AppCore.Fixture(kickoff: day(2, hour: 15), opponent: "FK Dubina", isHome: true)
        let plain = try plan()
        let twoBefore = try plan(fixtures: [match])
        let oneBefore = try plan(night: 1, fixtures: [match])

        #expect(twoBefore.bedtime == plain.bedtime.addingTimeInterval(-30 * 60))
        #expect(twoBefore.lines(calendar: calendar, language: .en).contains(r.planBanking(30)))
        #expect(oneBefore.match == match)
    }

    @Test func eveningMatchesPlanTheShortNightAndTheNextEvening() throws {
        let tonight = AppCore.Fixture(kickoff: day(0, hour: 19), opponent: "FK Dubina", isHome: true)
        let plain = try plan(night: 1)
        let matchNight = try plan(fixtures: [tonight])
        let nextEvening = try plan(night: 1, fixtures: [tonight])

        #expect(matchNight.lines(calendar: calendar, language: .en).contains(r.planEveningMatchTonight))
        #expect(nextEvening.afterEveningMatch)
        #expect(nextEvening.bedtime == plain.bedtime.addingTimeInterval(-30 * 60))
        #expect(nextEvening.lines(calendar: calendar, language: .en).contains(r.planAfterEveningMatch(30)))
    }

    @Test func aWeekOfSlightlyShortNightsIsMentioned() throws {
        let nights = [0, -1, -2].map { night($0, 8.2) } + (3...6).map { night(-$0, 7.5) } + (10...14).map { night(-$0, 8.5) }
        let wellness = (10...14).map { entry(-$0, quality: 5) }

        let p = try plan(nights: nights, wellness: wellness)

        #expect(p.need.hours == 8.5)
        #expect(p.shortfallHours < 1.5)
        #expect(p.lines(calendar: calendar, language: .en).contains(r.planWeekDebt("4 h 54 min")))
    }

    @Test func anEarlyKickoffSaysBedEarlierRatherThanWakingEarlier() throws {
        let morning = AppCore.Fixture(kickoff: day(1, hour: 9), opponent: "FK Dubina", isHome: false)
        let p = try plan(fixtures: [morning])
        #expect(p.lines(calendar: calendar, language: .en).contains(r.planEarlyKickoff))
    }

    @Test func caffeineCutOffIsNineHoursBeforeBed() {
        let late = SleepPlanner.caffeineCutoff(bedtime: day(0, hour: 22, minute: 30), calendar: calendar)
        let early = SleepPlanner.caffeineCutoff(bedtime: day(0, hour: 22, minute: 10), calendar: calendar)
        #expect(late.hour == 13 && late.minute == 30)
        #expect(early.hour == 13 && early.minute == 0)
    }

    // MARK: Habits

    func habit(_ kind: HabitPattern.Kind, wellness: [WellnessEntry], nights: [SleepNight] = [], matches: [PlayedMatch] = [],
               hrv: [DailyValue] = [], resting: [DailyValue] = []) -> HabitPattern {
        HabitPatterns.all(wellness: wellness, nights: nights, today: now, calendar: calendar, language: .en, matches: matches,
                          morningHRV: hrv, restingHeartRate: resting).first { $0.kind == kind }!
    }

    @Test func morningsAfterAMatchStayOutOfTheHabits() {
        let matchDays = [-30, -24, -18, -12, -6]
        let plainDrinks = Set([2, 3, 8, 9, 14, 15, 20, 21, 26, 27])
        let wellness = (1...35).map { k in
            entry(-k, alcohol: matchDays.contains(-k - 1) || plainDrinks.contains(k) ? .oneOrTwo : .zero)
        }
        let nights = (1...35).map { night(-$0, 7.5) }

        let alcohol = habit(.alcohol, wellness: wellness, nights: nights, matches: matchDays.map { PlayedMatch(kickoff: day($0, hour: 15)) })

        #expect(!alcohol.afterMatch)
        #expect(alcohol.nightsWith == 10)
        #expect(alcohol.nightsWithout == 20)
    }

    /// Most alcohol follows matches, but the mornings after matches cannot fill both groups yet: the other mornings stay the
    /// pattern and a line says how many mornings after matches there are.
    @Test func whenMostAlcoholFollowsMatchesButTheGroupsAreNotFilledTheOtherMorningsStay() {
        let matchDays = [-30, -24, -18, -12, -6]
        let wellness = (1...35).map { k in entry(-k, alcohol: matchDays.contains(-k - 1) ? .oneOrTwo : .zero) }
        let nights = (1...35).map { night(-$0, 7.5) }

        let alcohol = habit(.alcohol, wellness: wellness, nights: nights, matches: matchDays.map { PlayedMatch(kickoff: day($0, hour: 15)) })

        #expect(!alcohol.afterMatch)
        #expect(!alcohol.hasEnoughData)
        #expect(alcohol.nightsWith == 0)
        #expect(alcohol.text == "Not enough mornings yet: at least 8 with and 8 without (now 0 and 30).")
        #expect(alcohol.lines == ["Not enough mornings after matches yet: at least 8 with alcohol and 8 without (now 5 and 0)."])
    }

    @Test func alcoholIsJudgedOnNextMorningHeartRateWithHRVAsASecondLine() {
        let drinks = Set([3, 7, 11, 15, 19, 23, 27, 31])
        let wellness = (1...34).map { entry(-$0, alcohol: drinks.contains($0) ? .oneOrTwo : .zero) }
        let nights = (1...34).map { night(-$0, drinks.contains($0) ? 7.0 : 7.8) }
        let hrv = (1...80).map { DailyValue(day: day(-$0), value: log(drinks.contains($0) ? 52 : 60 + Double($0 % 3))) }
        let resting = (1...80).map { DailyValue(day: day(-$0), value: drinks.contains($0) ? 56 : 51 + Double($0 % 2)) }

        let alcohol = habit(.alcohol, wellness: wellness, nights: nights, hrv: hrv, resting: resting)

        #expect(alcohol.hasEnoughData)
        #expect(alcohol.metric == .morningHeartRate)
        #expect(alcohol.text.hasPrefix("Next-morning heart rate after alcohol:") && alcohol.text.contains("higher than without (8 mornings and 26 mornings)"))
        #expect(alcohol.lines.contains { $0.hasPrefix("Next-morning HRV after alcohol:") && $0.contains("lower than without (8 mornings and 26 mornings)") })
        #expect(alcohol.lines.last == r.habitContextAlcohol)
    }

    @Test func oneOrTwoAndThreeOrMoreDrinksAreShownApart() {
        let light = Set((0..<8).map { 2 + 3 * $0 }), heavy = Set((0..<8).map { 3 + 3 * $0 })
        let wellness = (1...40).map { k in entry(-k, alcohol: light.contains(k) ? .oneOrTwo : heavy.contains(k) ? .threeOrMore : .zero) }
        let nights = (1...40).map { k in night(-k, light.contains(k) ? 7.5 : heavy.contains(k) ? 6.5 : 8) }

        let alcohol = habit(.alcohol, wellness: wellness, nights: nights)

        #expect(alcohol.lines.contains("Sleep: after 1–2 drinks 7 h 30 min (8 nights), after 3 or more drinks 6 h 30 min (8 nights)."))
    }

    @Test func weekendHabitsAreComparedWithWeekendMornings() {
        let wellness = (1...84).map { k -> WellnessEntry in
            let weekend = calendar.isDateInWeekend(day(-k))
            return entry(-k, alcohol: weekend && k % 3 != 0 ? .oneOrTwo : .zero)
        }
        let nights = (1...84).map { night(-$0, 7.5) }

        let alcohol = habit(.alcohol, wellness: wellness, nights: nights)
        let weekendMornings = (1...84).filter { calendar.isDateInWeekend(day(-$0)) }.count

        #expect(alcohol.lines.contains(r.habitWeekendOnly))
        #expect(alcohol.nightsWith + alcohol.nightsWithout == weekendMornings)
    }

    @Test func stressIsComparedOnTheRestOfTheCheckIn() {
        let wellness = (1...20).map { k in entry(-k, total: k % 2 == 0 ? 14 : 19, stress: k % 2 == 0 ? 1 : 5) }

        let stress = habit(.outsideStress, wellness: wellness)

        #expect(stress.metric == .checkInWithoutStress)
        #expect(stress.hasEnoughData)
        #expect(stress.text.hasPrefix("Check-in without the stress answer: on stressful days"))
    }

    // MARK: Pattern statistics

    // MARK: Personal insights

    /// Weekly matches; the HRV dips 12 % the day after and is close to usual the day after that.
    func hrvSeason(matches matchDays: [Int]) -> PersonalInsightInput {
        let hrv = (0...130).map { k -> DailyValue in
            let offset = -k
            let value = matchDays.contains(offset - 1) ? 55.0 : matchDays.contains(offset - 2) ? 61.0 : 62.0 + Double(k % 3) - 1
            return DailyValue(day: day(offset), value: log(value))
        }
        return PersonalInsightInput(today: now, morningHRV: hrv, sessions: matchDays.map { session($0, kind: .match, effort: 8, minutes: 90, hour: 15) })
    }

    @Test func theHRVRecoveryCurveNeedsEightMatches() throws {
        let eight = PersonalInsights.insight("hrv", hrvSeason(matches: [-64, -57, -50, -43, -36, -29, -22, -15]), calendar: calendar, language: .en)
        let seven = PersonalInsights.insight("hrv", hrvSeason(matches: [-36, -29, -22, -15, -8, -1, -50]), calendar: calendar, language: .en)

        let pattern = try #require(eight?.patterns.first)
        #expect(pattern.text.hasPrefix("The day after matches your HRV is"))
        #expect(pattern.text.contains("back in range by day 2 (8 matches)."))
        #expect(pattern.sampleSize == 8)
        let none = seven?.patterns.isEmpty ?? false
        #expect(none)
    }

    @Test func harderDaysAreFollowedByLowerMornings() throws {
        var sessions: [SessionSummary] = []
        var wellness: [WellnessEntry] = []
        for k in 2...28 {
            let effort = [2, 5, 9][k % 3]
            sessions.append(session(-k, effort: effort))
            wellness.append(entry(-k + 1, total: [21, 20, 17][k % 3]))
        }
        let input = PersonalInsightInput(today: now, wellness: wellness, sessions: sessions)

        let load = try #require(PersonalInsights.insight("load", input, calendar: calendar, language: .en))

        #expect(load.patterns.contains {
            $0.text.hasPrefix("After your hardest third of days your next-morning check-in is 4.0 points lower than after the easiest third (9 and 9 days).")
        })
    }

    @Test func habitualShortSleepIsATrendNotADailyFlag() throws {
        let input = PersonalInsightInput(today: now, sleep: (0..<14).map { night(-$0, 6.6) })

        let sleep = try #require(PersonalInsights.insight("sleep", input, calendar: calendar, language: .en))
        let hint = PersonalInsights.rowHint(component: "sleep", input, calendar: calendar, language: .en) ?? ""
        let sign = ReadinessCalculator.sleep(today: now, nights: input.sleep, calendar: calendar)

        #expect(sleep.watchOut.contains { $0.hasPrefix("Your average over the last 14 nights is 6 h 36 min.") })
        #expect(hint.hasPrefix("Your average over the last 14 nights"))
        #expect(sign.status == .normal)
    }
}
