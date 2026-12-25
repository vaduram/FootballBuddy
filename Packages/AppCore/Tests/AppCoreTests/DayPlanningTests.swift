@testable import AppCore
import Foundation
import Testing

/// Target load, sleep need and bedtime, training status and the habit diary
/// (docs/research/DAY_PLANNING.md).
struct DayPlanningTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        // Saturday and Sunday are the weekend whatever the machine's region.
        c.locale = Locale(identifier: "en_US")
        return c
    }()
    /// Saturday 2026-11-28, 10:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_860_000)

    func day(_ offset: Int, hour: Int = 0, minute: Int = 0) -> Date {
        let start = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
        return calendar.date(byAdding: .minute, value: hour * 60 + minute, to: start)!
    }

    func session(_ offset: Int, kind: SessionKind = .training, effort: Int? = 6, minutes: Double = 60,
                 hour: Int = 8, steadyRunBpm: Double? = nil) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: day(offset, hour: hour))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                              context: AnalysisContext(currentYear: 2026)))
        summary.steadyRuns = steadyRunBpm.map { [SteadyRun(start: 600, seconds: 200, speedKmh: 9, heartRate: $0, source: .watch)] }
        return summary
    }

    func plan(_ type: TrainingType, readiness: ReadinessLevel = .green, sessions: [SessionSummary] = [],
              matchDays: [Date] = []) throws -> LoadTarget {
        try #require(TargetLoad.plan(for: type, readiness: readiness, sessions: sessions, matchDays: matchDays,
                                     now: now, calendar: calendar))
    }

    // MARK: Target load (#110)

    @Test func typicalSessionUntilThreeAreRated() throws {
        let target = try plan(.main, sessions: [session(-3), session(-5, effort: nil)])
        #expect(target.basis == .typical)
        #expect(target.low == 450)
        #expect(target.high == 560)
        #expect(target.minutes == 70)
        #expect(target.effort == 7...8)
        #expect(target.headline(language: .en) == "Load today 450–560")
        #expect(target.hint(language: .en) == "for example 70 min at effort 7–8")
        #expect(target.hint(language: .cs) == "třeba 70 min při námaze 7–8")
    }

    @Test func usualSessionScalesEveryDayType() throws {
        let history = (1...6).map { session(-$0 * 3, effort: 6, minutes: 60) }
        let moderate = try plan(.moderate, sessions: history)
        #expect(moderate.basis == .usualSession(sessions: 6))
        #expect(moderate.low == 270)
        #expect(moderate.high == 360)
        #expect(moderate.minutes == 55)

        let main = try plan(.main, sessions: history)
        let light = try plan(.light, sessions: history)
        let activation = try plan(.activation, sessions: history)
        let recovery = try plan(.recovery, sessions: history)
        #expect(main.low >= moderate.high)
        #expect(light.high < moderate.low)
        #expect(activation.high < light.high)
        #expect(recovery.low == 0)
        #expect(recovery.minutes <= 30)
        #expect(recovery.headline(language: .en) == "Rest, or load up to 50")
    }

    @Test func ownSessionsOnTheSameKindOfDayNarrowTheRange() throws {
        // Matches every Saturday; sessions two days before them are easier than the others.
        let matchDays = [-2, -9, -16, -23, -30].map { day($0, hour: 15) }
        let beforeMatch = [-4, -11, -18, -25].map { session($0, effort: 5, minutes: 60) }
        let others = [-6, -13, -20, -27].map { session($0, effort: 7, minutes: 60) }
        let target = try plan(.moderate, sessions: beforeMatch + others, matchDays: matchDays)
        #expect(target.basis == .sameKindOfDay(sessions: 4))
        #expect(target.low == 270)
        #expect(target.high < 360)
        #expect(target.basisLines(language: .en) == ["From your usual load on this kind of day (4 sessions)."])
    }

    @Test func pastDaysGetThePlannersScheduleTypes() {
        let matches = Set([day(0), day(-7)])
        #expect(TargetLoad.dayType(of: day(-6), matchDays: matches, calendar: calendar) == .recovery)
        #expect(TargetLoad.dayType(of: day(-1), matchDays: matches, calendar: calendar) == .activation)
        #expect(TargetLoad.dayType(of: day(-5), matchDays: matches, calendar: calendar) == .light)
        #expect(TargetLoad.dayType(of: day(-2), matchDays: matches, calendar: calendar) == .moderate)
        #expect(TargetLoad.dayType(of: day(-4), matchDays: matches, calendar: calendar) == .main)
        #expect(TargetLoad.dayType(of: day(-7, hour: 9), matchDays: matches, calendar: calendar) == nil)
    }

    @Test func severalSignsOffKeepOnlyTheLowerHalf() throws {
        let target = try plan(.main, readiness: .red)
        #expect(target.lowered)
        #expect(target.low == 450)
        #expect(target.high == 510)
        #expect(target.basisLines(language: .en).last == "Several signs are off your usual, so only the lower half.")
    }

    @Test func noTargetOnMatchDaysOrAfterAMatchToday() {
        let matchDay = TargetLoad.plan(for: .matchDay, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar)
        let afterMatch = TargetLoad.plan(for: .recovery, readiness: .green, sessions: [session(0, kind: .match, effort: 8, hour: 9)],
                                         matchDays: [], now: now, calendar: calendar)
        #expect(matchDay == nil)
        #expect(afterMatch == nil)
    }

    @Test func todaysSessionIsComparedWithTheTarget() throws {
        let target = try plan(.main)
        func outcome(_ sessions: [SessionSummary]) -> LoadOutcome? {
            TargetLoad.outcome(target, sessions: sessions, now: now, calendar: calendar)
        }
        let none = outcome([session(-1, effort: 7)])
        let under = outcome([session(0, effort: 7, minutes: 60)])
        let hit = outcome([session(0, effort: 7, minutes: 75)])
        let over = outcome([session(0, effort: 7, minutes: 90)])
        let unrated = outcome([session(0, effort: nil)])
        #expect(none == nil)
        #expect(under == .under(420))
        #expect(hit == .onTarget(525))
        #expect(over == .over(630))
        #expect(unrated == .needsEffort)
        #expect(LoadOutcome.onTarget(525).text(language: .en) == "Today's load 525: on target.")
        #expect(LoadOutcome.over(630).text(language: .cs) == "Dnešní zátěž 630: nad dnešním cílem.")
    }

    // MARK: Sleep need and bedtime (#111)

    func nights(_ hours: [Double], wakeWorkday: Int? = nil, wakeWeekend: Int? = nil) -> [SleepNight] {
        hours.enumerated().map { index, hours in
            let night = day(-index)
            let wake = calendar.isDateInWeekend(night) ? wakeWeekend : wakeWorkday
            return SleepNight(day: night, asleepSeconds: hours * 3600,
                              endedAt: wake.map { calendar.date(byAdding: .minute, value: $0, to: night)! })
        }
    }

    func checkIns(_ quality: [Int]) -> [WellnessEntry] {
        quality.enumerated().map { WellnessEntry(day: day(-$0), fatigue: 4, sleepQuality: $1, soreness: 4, stress: 4, mood: 4) }
    }

    @Test func sleepNeedIsTheMedianOfGoodNights() {
        let hours = (0..<20).map { $0 % 2 == 0 ? 8.0 : 6.5 }
        let quality = (0..<20).map { $0 % 2 == 0 ? 4 : 2 }
        let need = SleepPlanner.need(nights: nights(hours), wellness: checkIns(quality), today: now, calendar: calendar)
        #expect(need.hours == 8.0)
        #expect(need.basis == .goodNights(10))
        #expect(!need.raisedToFloor)
    }

    @Test func sleepNeedNeverDropsUnderSevenHours() {
        let need = SleepPlanner.need(nights: nights(Array(repeating: 6.5, count: 8)), wellness: checkIns(Array(repeating: 5, count: 8)),
                                     today: now, calendar: calendar)
        #expect(need.hours == 7.0)
        #expect(need.raisedToFloor)
    }

    @Test func sleepNeedFallsBackToAllNightsThenToEightHours() {
        let all = SleepPlanner.need(nights: nights(Array(repeating: 7.6, count: 10)), wellness: [], today: now, calendar: calendar)
        let none = SleepPlanner.need(nights: nights([7.0, 7.2, 7.4]), wellness: [], today: now, calendar: calendar)
        #expect(all.hours == 7.6)
        #expect(all.basis == .allNights(10))
        #expect(none.hours == 8.0)
        #expect(none.basis == .typical)
    }

    func bedtime(night offset: Int = 0, nights: [SleepNight] = [], wellness: [WellnessEntry] = [],
                 fixtures: [AppCore.Fixture] = []) throws -> BedtimePlan {
        try #require(SleepPlanner.plan(night: day(offset), nights: nights, wellness: wellness, fixtures: fixtures,
                                       today: now, calendar: calendar))
    }

    @Test func bedtimeLeavesTheNeedPlusTimeToFallAsleep() throws {
        let plan = try bedtime()
        #expect(plan.wake == day(1, hour: 7))
        #expect(plan.bedtime == day(0, hour: 22, minute: 45))
        #expect(plan.wakeBasis == .typical)
        #expect(plan.headline(calendar: calendar, language: .en) == "In bed by " + ScheduleFormat.time(minutes: 22 * 60 + 45, language: .en))
        #expect(plan.headline(calendar: calendar, language: .cs) == "V posteli do 22:45")
        #expect(plan.headline(calendar: calendar, language: .fr) == "Au lit avant 22:45")
        #expect(plan.lines(calendar: calendar, language: .en) == ["8 h 0 min of sleep before you wake at " + ScheduleFormat.time(minutes: 7 * 60, language: .en)])
    }

    @Test func belowUsualJudgesTheMinutesTheSentenceShows() {
        let r = ReadinessCalculator.self
        #expect(!r.isBelowUsualNight(6.994, median: 8.17))
        #expect(r.isBelowUsualNight(6.9, median: 8.17))
        #expect(!r.isBelowUsualNight(7.0, median: 9.0))
        #expect(!r.isBelowUsualNight(6.0, median: 6.9))
        #expect(!r.isBelowUsualNight(6.5, median: 7.5))
        #expect(r.isBelowUsualNight(6.49, median: 7.5))
    }

    @Test func aFragmentUnderThreeHoursIsNoNightForTheDebt() throws {
        var hours = [7.0, 1.5, 7.0] + Array(repeating: 8.0, count: 10)
        let withFragment = try bedtime(nights: nights(hours), wellness: checkIns(Array(repeating: 4, count: 13)))
        hours[1] = 7.0
        let full = try bedtime(nights: nights(hours), wellness: checkIns(Array(repeating: 4, count: 13)))
        #expect(withFragment.shortfallHours == 2.0)
        #expect(full.shortfallHours == 3.0)
    }

    @Test func theDebtIsTheSameBeforeAndAfterMidnight() throws {
        let history = nights([7.5, 7.5, 7.4] + Array(repeating: 8.0, count: 10), wakeWorkday: 7 * 60, wakeWeekend: 7 * 60)
        let wellness = checkIns(Array(repeating: 4, count: 13))
        let late = try #require(SleepPlanner.plan(night: day(0), nights: history, wellness: wellness, fixtures: [],
                                                  today: day(0, hour: 23, minute: 55), calendar: calendar))
        let early = try #require(SleepPlanner.plan(night: day(0), nights: history, wellness: wellness, fixtures: [],
                                                   today: day(1, hour: 0, minute: 5), calendar: calendar))
        #expect(abs(late.shortfallHours - 1.6) < 1e-9)
        #expect(abs(early.shortfallHours - late.shortfallHours) < 1e-9)
    }

    @Test func matchTomorrowMeansHalfAnHourEarlier() throws {
        let afternoon = AppCore.Fixture(kickoff: day(1, hour: 15), opponent: "FK Dubina", isHome: true)
        let plan = try bedtime(fixtures: [afternoon])
        #expect(plan.bedtime == day(0, hour: 22, minute: 15))
        #expect(!plan.wakeFromKickoff)
        #expect(plan.lines(calendar: calendar, language: .en).contains("Match tomorrow at " + ScheduleFormat.time(minutes: 15 * 60, language: .en) + " against FK Dubina: 30 minutes earlier tonight."))
        #expect(plan.reminderBody(calendar: calendar, language: .en) == "Match tomorrow: in bed by " + ScheduleFormat.time(minutes: 22 * 60 + 15, language: .en) + ".")
    }

    @Test func earlyKickoffMovesTheWakeUp() throws {
        let morning = AppCore.Fixture(kickoff: day(1, hour: 9), opponent: "FK Dubina", isHome: false)
        let plan = try bedtime(fixtures: [morning])
        #expect(plan.wake == day(1, hour: 6))
        #expect(plan.bedtime == day(0, hour: 21, minute: 15))
        #expect(plan.wakeFromKickoff)
    }

    @Test func wakeUpFollowsTheSameKindOfMorning() throws {
        let history = nights(Array(repeating: 7.5, count: 28), wakeWorkday: 6 * 60 + 30, wakeWeekend: 8 * 60 + 30)
        let saturday = try bedtime(night: 0, nights: history)
        let sunday = try bedtime(night: 1, nights: history)
        #expect(saturday.wake == day(1, hour: 8, minute: 30))
        #expect(sunday.wake == day(2, hour: 6, minute: 30))
        #expect(saturday.wakeBasis == .usual(mornings: 8))
    }

    @Test func shortNightsAreMentioned() throws {
        let hours = [7.0, 7.0, 7.0] + Array(repeating: 8.0, count: 10)
        let plan = try bedtime(nights: nights(hours), wellness: checkIns(Array(repeating: 4, count: 13)))
        #expect(plan.need.hours == 8.0)
        #expect(plan.shortfallHours == 3.0)
        #expect(plan.lines(calendar: calendar, language: .en).last
            == "The last 3 nights were 3 h 0 min short of your need: an earlier night helps you catch up.")
    }

    @Test func remindersHalfAnHourBeforeBedtimeOnlyInTheFuture() {
        let plans = SleepPlanner.plans(from: now, days: 3, nights: [], wellness: [], fixtures: [], calendar: calendar)
        let reminders = SleepPlanner.reminderDates(plans, now: now)
        #expect(plans.count == 3)
        #expect(reminders.map(\.date) == [day(0, hour: 22, minute: 15), day(1, hour: 22, minute: 15), day(2, hour: 22, minute: 15)])
        let late = SleepPlanner.reminderDates(plans, now: day(0, hour: 23))
        #expect(late.count == 2)
    }

    // MARK: Training status (#113)

    @Test func statusWaitsForEightWeeksOfHistory() {
        let status = TrainingStatus.compute(sessions: (0..<6).map { session(-$0 * 3) }, now: now)
        #expect(status.load == nil)
        #expect(status.headline(language: .en) == "Last 4 weeks: 1.5 sessions a week, the trend appears after 8 weeks of sessions.")
    }

    @Test func loadAndFitnessAreDescribedInOneSentence() {
        let before = (0..<8).map { session(-30 - $0 * 3, effort: 5, minutes: 60, steadyRunBpm: [160, 158, 162][$0 % 3]) }
        let recent = (0..<12).map { session(-1 - $0 * 2, effort: 5, minutes: 60, steadyRunBpm: $0 < 4 ? [150, 152, 151, 149][$0] : nil) }
        let status = TrainingStatus.compute(sessions: before + recent + [session(-55, effort: 5)], now: now)
        #expect(status.load == .rising)
        #expect(status.fitness == .falling)
        #expect(status.headline(language: .en) == "Last 4 weeks: load rising, heart rate at 9 km/h lower, 3.0 sessions a week.")
        #expect(status.headline(language: .cs) == "Poslední 4 týdny: zátěž roste, tep při 9 km/h nižší, 3,0 jednotky týdně.")
        #expect(status.details(language: .en).last == "In steady runs at 9 km/h your heart rate averaged 151 bpm over the last 4 weeks, "
            + "against 160 bpm in the 4 weeks before (12 runs). The drop is bigger than your usual variation, so your aerobic fitness has likely improved.")
    }

    @Test func similarWeeksReadAsSteady() {
        let sessions = (0..<16).map { session(-1 - $0 * 3, effort: 6) } + [session(-55)]
        let status = TrainingStatus.compute(sessions: sessions, now: now)
        #expect(status.load == .steady)
        #expect(status.fitness == nil)
    }

    @Test func fewerSessionsReadAsFalling() {
        let before = (0..<12).map { session(-29 - $0 * 2, effort: 6) }
        let recent = (0..<4).map { session(-2 - $0 * 7, effort: 6) }
        let status = TrainingStatus.compute(sessions: before + recent + [session(-55)], now: now)
        #expect(status.load == .falling)
    }

    // MARK: Habit diary (#112)

    func habitEntries(_ count: Int, alcohol: (Int) -> AlcoholAmount? = { _ in nil }, caffeine: (Int) -> Bool? = { _ in nil },
                      stress: (Int) -> Int? = { _ in nil }, quality: (Int) -> Int = { _ in 4 }) -> [WellnessEntry] {
        (0..<count).map {
            WellnessEntry(day: day(-$0), fatigue: 4, sleepQuality: quality($0), soreness: 4, stress: 4, mood: 4,
                          alcohol: alcohol($0), lateCaffeine: caffeine($0), outsideStress: stress($0))
        }
    }

    func pattern(_ kind: HabitPattern.Kind, _ entries: [WellnessEntry], _ nights: [SleepNight],
                 language: AppLanguage = .en) -> HabitPattern {
        HabitPatterns.all(wellness: entries, nights: nights, today: now, calendar: calendar, language: language)
            .first { $0.kind == kind }!
    }

    @Test func alcoholEveningsAreComparedWithTheirNights() {
        let entries = habitEntries(20, alcohol: { $0 < 8 ? .oneOrTwo : .zero })
        let sleep = nights((0..<20).map { $0 < 8 ? 6.8 : 7.8 })
        let alcohol = pattern(.alcohol, entries, sleep)
        #expect(alcohol.metric == .sleepHours)
        #expect(alcohol.nightsWith == 8)
        #expect(alcohol.nightsWithout == 12)
        #expect(alcohol.text == "Sleep: after alcohol 6 h 48 min (8 nights), without 7 h 48 min (12 nights).")
        let czech = pattern(.alcohol, entries, sleep, language: .cs)
        #expect(czech.text == "Spánek: po alkoholu 6 h 48 min (8 nocí), bez něj 7 h 48 min (12 nocí).")
    }

    @Test func aFragmentUnderThreeHoursIsNoNightForTheHabits() {
        let entries = habitEntries(20, alcohol: { $0 < 8 ? .oneOrTwo : .zero })
        var hours = (0..<20).map { $0 < 8 ? 6.8 : 7.8 }
        let before = pattern(.alcohol, entries, nights(hours))
        hours[2] = 1.5
        let after = pattern(.alcohol, entries, nights(hours))
        #expect(before.metric == .sleepHours)
        #expect(after.metric == .sleepQuality)
    }

    @Test func tooFewNightsSayHowManyAreMissing() {
        let entries = habitEntries(12, alcohol: { $0 < 2 ? .threeOrMore : .zero })
        let alcohol = pattern(.alcohol, entries, nights(Array(repeating: 7.5, count: 12)))
        #expect(!alcohol.hasEnoughData)
        #expect(alcohol.text == "Not enough mornings yet: at least 8 with and 8 without (now 2 and 10).")
    }

    @Test func withoutTheWatchTheCheckInSleepQualityIsCompared() {
        let entries = habitEntries(16, caffeine: { $0 < 8 }, quality: { $0 < 8 ? 3 : 4 })
        let caffeine = pattern(.lateCaffeine, entries, [])
        #expect(caffeine.metric == .sleepQuality)
        #expect(caffeine.text == "Sleep quality: after late caffeine 3.0 of 5 (8 nights), without 4.0 of 5 (8 nights).")
    }

    @Test func smallDifferencesAreCalledNoClearDifference() {
        let entries = habitEntries(16, caffeine: { $0 % 2 == 0 })
        let caffeine = pattern(.lateCaffeine, entries, nights((0..<16).map { $0 % 2 == 0 ? 7.4 : 7.5 }))
        #expect(caffeine.text.hasSuffix("No clear difference in your data so far."))
        #expect(caffeine.verdict == "No clear difference in your data so far.")
    }

    @Test func middleStressScoresAreLeftOut() {
        let entries = habitEntries(15, stress: { [1, 2, 3, 4, 5][$0 % 5] })
        let stress = pattern(.outsideStress, entries, nights(Array(repeating: 7.5, count: 15)))
        #expect(stress.nightsWith == 6)
        #expect(stress.nightsWithout == 6)
    }

    @Test func habitAnswersAreOptionalInSavedData() throws {
        let plain = WellnessEntry(day: day(0), fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4, mood: 4)
        let json = try #require(String(data: JSONEncoder().encode(plain), encoding: .utf8))
        #expect(!json.contains("alcohol"))
        #expect(!json.contains("lateCaffeine"))

        let full = WellnessEntry(day: day(0), fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4, mood: 4,
                                 alcohol: .threeOrMore, lateCaffeine: true, outsideStress: 2)
        let decoded = try JSONDecoder().decode(WellnessEntry.self, from: JSONEncoder().encode(full))
        #expect(decoded == full)

        let settings = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(!settings.habitQuestions)
        #expect(!settings.bedtimeReminder)
    }

    // MARK: Every language

    @Test func everyLanguageWritesEveryTextWithoutRiskOrJudgement() throws {
        let moralising: [AppLanguage: [String]] = [
            .en: ["should", "avoid", "bad", "too much", "stop "],
            .cs: ["měl bys", "měla bys", "vyhni", "špatn", "příliš", "přestaň"],
            .de: ["solltest", "vermeide", "schlecht", "zu viel"],
            .fr: ["devrais", "évite", "mauvais", "trop"],
            .es: ["deberías", "evita", "malo", "demasiado"],
            .pl: ["powinieneś", "powinnaś", "unikaj", "zły", "za dużo"],
        ]
        let risk = ["risk", "riziko", "risiko", "risque", "riesgo", "ryzyko"]
        let entries = habitEntries(20, alcohol: { $0 < 8 ? .oneOrTwo : .zero }, caffeine: { $0 < 8 }, stress: { $0 % 5 + 1 })
        let sleep = nights((0..<20).map { $0 < 8 ? 6.8 : 7.8 })
        let statusSessions = (0..<8).map { session(-30 - $0 * 3, steadyRunBpm: 160) } + (0..<12).map { session(-1 - $0 * 2, steadyRunBpm: 150) }
        let match = AppCore.Fixture(kickoff: day(1, hour: 9), opponent: "FK Dubina", isHome: true)

        for language in AppLanguage.allCases {
            let s = L10n.plan(language)
            let target = try #require(TargetLoad.plan(for: .main, readiness: .red, sessions: [], matchDays: [], now: now, calendar: calendar))
            let recovery = try #require(TargetLoad.plan(for: .recovery, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar))
            let outcomes = [LoadOutcome.under(1), .onTarget(1), .over(1), .needsEffort].map { $0.text(language: language) }
            let plan = try #require(SleepPlanner.plan(night: now, nights: nights(Array(repeating: 6.0, count: 10)), wellness: [],
                                                      fixtures: [match], today: now, calendar: calendar))
            let status = TrainingStatus.compute(sessions: statusSessions, now: now)
            let patterns = HabitPatterns.all(wellness: entries, nights: sleep, today: now, calendar: calendar, language: language)
            let enough = patterns.allSatisfy { $0.hasEnoughData }
            #expect(enough, "\(language)")

            var planText: [String] = [target.headline(language: language), target.hint(language: language),
                                      recovery.headline(language: language), recovery.hint(language: language)]
            planText += target.basisLines(language: language)
            planText += outcomes
            planText += [plan.headline(calendar: calendar, language: language), plan.reminderBody(calendar: calendar, language: language),
                         s.reminderTitle]
            planText += plan.lines(calendar: calendar, language: language)
            planText += plan.basisLines(language: language)
            planText += [status.headline(language: language), s.statusNote]
            planText += status.details(language: language)
            var habitText: [String] = patterns.flatMap { [$0.title, $0.text] }
            habitText.append(s.habitNote)
            for text in planText + habitText {
                #expect(!text.isEmpty, "\(language)")
            }
            let all = (planText + habitText).joined(separator: " ").lowercased()
            for phrase in (forbiddenClaimPhrases[language] ?? []) + risk {
                #expect(!all.contains(phrase), "\(language) says \"\(phrase)\"")
            }
            let habits = habitText.joined(separator: " ").lowercased()
            for phrase in moralising[language] ?? [] {
                #expect(!habits.contains(phrase), "\(language) habits say \"\(phrase)\"")
            }
        }
    }

    // MARK: Demo data

    @Test(arguments: TestClocks.days)
    func demoDataShowsEveryNewCard(_ clock: ClockCase) throws {
        let now = clock.now
        let local = clock.calendar
        let wellness = DemoData.wellness(now: now, calendar: local)
        let nights = DemoData.sleepNights(now: now, calendar: local)
        let patterns = HabitPatterns.all(wellness: wellness, nights: nights, today: now, calendar: local, language: .en)
        let alcohol = try #require(patterns.first { $0.kind == .alcohol })
        #expect(alcohol.metric == .sleepHours)
        let with = try #require(alcohol.valueWith)
        let without = try #require(alcohol.valueWithout)
        #expect(with < without)
        let enough = patterns.filter { $0.hasEnoughData }.count
        #expect(enough >= 2)

        let plan = try #require(SleepPlanner.plan(night: now, nights: nights, wellness: wellness,
                                                  fixtures: DemoData.fixtures(now: now, calendar: local), today: now, calendar: local))
        let usualWake: Bool = if case .usual = plan.wakeBasis { true } else { false }
        #expect(usualWake)
        if case .typical = plan.need.basis { Issue.record("demo sleep need should be personal") }
    }
}
