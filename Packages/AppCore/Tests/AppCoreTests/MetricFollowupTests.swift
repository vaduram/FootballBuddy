@testable import AppCore
import Foundation
import Testing

/// Follow-ups to the metric scenario sweeps (#257–#261): sentences that must agree with the numbers they quote and
/// with the rule that produced them, in every language.
struct MetricFollowupTests {
    let calendar = AdviceWorld.calendar
    let now = AdviceWorld.now

    func day(_ offset: Int, hour: Int = 0) -> Date { AdviceWorld.day(offset, hour: hour) }

    func memory(loads: [SessionLoad]) -> TrainingMemory {
        var memory = AdviceWorld.memory(streak: 0, fatigueIndex: 0)
        memory.loads = loads
        return memory
    }

    // MARK: Week budget in a sharpen or ease-in week (TargetLoad)

    /// Wednesday with 900 done since Monday: 900 + 1.25 × 450 = 1463 against 1.3 × 1500 × factor. Under 1.0 the
    /// limit sits below the usual week, so the sentence has to quote the limit, never "against your usual 1500".
    @Test func reducedPlanWeekQuotesTheLimitNotTheUsualWeek() throws {
        let loads = [LoadScenario.load(end: day(-2, hour: 19), load: 450, intensity: .moderate),
                     LoadScenario.load(end: day(-1, hour: 19), load: 450, intensity: .moderate)]
        for focus in [PlanFocus.sharpen, .easeIn] {
            let factor = WeeklyBudget.planFactor(focus)
            let context = TargetContext(memory: memory(loads: loads), usualWeek: 1500, planFactor: factor)
            let target = try #require(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now,
                                                      calendar: calendar, context: context))
            let budget = try #require(target.budget)
            #expect(budget.lowered)
            let limit = Int(budget.limit.rounded()), projected = Int(budget.projected.rounded())
            #expect(projected == 1463 && limit == Int((1.3 * 1500 * factor).rounded()))
            for language in AppLanguage.allCases {
                let line = try #require(target.basisLines(language: language).last)
                #expect(line == L10n.planning(language).budgetOverPlan(projected, limit), "\(focus) \(language): \(line)")
                #expect(!line.contains("1500"), "\(focus) \(language): \(line)")
            }
        }
    }

    @Test func ordinaryWeekStillQuotesTheUsualWeek() throws {
        let loads = [LoadScenario.load(end: day(-2, hour: 19), load: 900, intensity: .hard),
                     LoadScenario.load(end: day(-1, hour: 19), load: 900, intensity: .hard)]
        let context = TargetContext(memory: memory(loads: loads), usualWeek: 1500, planFactor: 1)
        let target = try #require(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now,
                                                  calendar: calendar, context: context))
        let budget = try #require(target.budget)
        #expect(budget.lowered && !budget.planGoal)
        #expect(target.basisLines(language: .en).last == L10n.load(.en).budgetLowered(Int(budget.projected.rounded()), 1500))
    }

    // MARK: "Room for your hardest session" only on a main day (DayPlanner)

    func advice(toMatch: Int, readiness: ReadinessLevel = .green, nightHours: Double? = nil,
                load: LoadTrend = LoadTrend(lastSevenDays: 1000, usual: 1000), language: AppLanguage) -> TrainingAdvice {
        let c = DayContext(today: now, lastMatch: day(-6, hour: 15), nextMatch: day(toMatch, hour: 15),
                           readiness: AdviceWorld.readiness(readiness), lastNightHours: nightHours, load: load)
        return DayPlanner.advise(c, calendar: calendar, language: language)
    }

    @Test func roomForTheHardestSessionGoesWhenALaterStepLowersTheDay() {
        for language in AppLanguage.allCases {
            let room = L10n.strings(language).reasonMatchInDays(4, "")
            let plain = L10n.load(language).reasonMatchInDaysPlain(4, "")
            let main = advice(toMatch: 4, language: language)
            #expect(main.type == .main && main.reasons.contains(room), "\(language): \(main.reasons)")
            let lowered = [advice(toMatch: 4, load: LoadTrend(lastSevenDays: 1500, usual: 1000), language: language),
                           advice(toMatch: 4, readiness: .orange, language: language),
                           advice(toMatch: 4, readiness: .red, language: language),
                           advice(toMatch: 4, nightHours: 5, language: language)]
            for advice in lowered {
                #expect(advice.type != .main)
                #expect(!advice.reasons.contains(room), "\(language) \(advice.type): \(advice.reasons)")
                #expect(advice.reasons.contains(plain), "\(language) \(advice.type): \(advice.reasons)")
            }
        }
    }

    @Test func painStepDownAlsoDropsTheRoomForTheHardestSession() {
        let pain = AdviceWorld.pain(2)
        let main = advice(toMatch: 4, language: .en)
        let adjusted = pain.adjust(main, now: now, calendar: calendar, language: .en)
        #expect(main.type == .main && adjusted.type != .main)
        #expect(!adjusted.reasons.contains(L10n.strings(.en).reasonMatchInDays(4, "")), "\(adjusted.reasons)")
    }

    // MARK: Hard-day texts (LoadStrings)

    func manyHardDaysMemory() -> TrainingMemory {
        var memory = AdviceWorld.memory(streak: 0, fatigueIndex: 0)
        memory.hardDays.lastSevenDays = 5
        memory.hardDays.usualPerWeek = 2
        return memory
    }

    /// "even if the load looks normal" only when the load card does not say well above; without a usual week it says neither.
    @Test func manyHardDaysLineFitsTheLoadBesideIt() throws {
        let m = manyHardDaysMemory()
        let cases: [(LoadTrend, KeyPath<LoadStrings, @Sendable (Int, String) -> String>)] = [
            (LoadTrend(lastSevenDays: 2000, usual: 1000), \.manyHardDaysLoadHigh),
            (LoadTrend(lastSevenDays: 1300, usual: 1000), \.manyHardDays),
            (LoadTrend(lastSevenDays: 500, usual: 1000), \.manyHardDays),
            (LoadTrend(lastSevenDays: 500, usual: nil), \.manyHardDaysPlain),
        ]
        for language in AppLanguage.allCases {
            let l = L10n.load(language)
            for (load, key) in cases {
                let lines = m.ledgerLines(load: load, language: language)
                #expect(lines.contains(l[keyPath: key](5, "2")), "\(language) \(load): \(lines)")
            }
            let high = m.ledgerLines(load: LoadTrend(lastSevenDays: 2000, usual: 1000), language: language)
            #expect(!high.contains(l.manyHardDays(5, "2")))
        }
        #expect(!m.ledgerLines(load: LoadTrend(lastSevenDays: 2000, usual: 1000), language: .en).joined().contains("looks normal"))
    }

    /// The guide quotes the player's own limits (1–4 with a personal fit), never a fixed "two" and "three".
    @Test func dayAdviceAndHardDayGuideQuoteThePersonalLimits() throws {
        for limits in [StreakLimits(light: 1, recovery: 2), StreakLimits(light: 3, recovery: 4), .typical] {
            for language in AppLanguage.allCases {
                let guide = MetricGuide.all(in: language, limits: limits)
                let advice = try #require(guide.first { $0.id == "dayAdvice" })
                let hardDays = try #require(guide.first { $0.id == "hardDays" })
                let addendum = L10n.load(language).dayAdviceAddendum(limits.light, limits.recovery)
                #expect(advice.howItWorks.contains(addendum), "\(language)")
                for text in [addendum, hardDays.howItWorks] {
                    #expect(text.contains("\(limits.light)") && text.contains("\(limits.recovery)"), "\(language) \(limits): \(text)")
                }
                let otherDigits = Set("0123456789").subtracting("\(limits.light)\(limits.recovery)")
                #expect(!addendum.contains { otherDigits.contains($0) }, "\(language) \(limits): \(addendum)")
            }
            let english = MetricGuide.all(in: .en, limits: limits).first { $0.id == "dayAdvice" }?.howItWorks ?? ""
            #expect(!english.contains("Two hard days") && !english.contains("three, or more"))
        }
    }

    // MARK: One short-night rule (readiness, day advice, week plan, library, guide)

    static let seasoned = WorkoutProgress(level: 1, levels: 3, exposures: 6, lastDone: nil, step: .start, phase: .standard, deloadWeek: false)

    /// The sign, the day advice, the week plan and the library agree on the minutes the sentence shows: 5:59:50 and
    /// 6:00:29 are both "6 h 0 min" and both short; 6:00:31 is "6 h 1 min" and short nowhere.
    @Test func everyRuleCallsTheSameNightsShort() throws {
        let usual = (1...20).map { SleepNight(day: day(-$0), asleepSeconds: 7.5 * 3600) }
        let fourByFour = WorkoutCatalog.workout(.fourByFour)
        let edges: [Double] = [21_590, 21_580, 21_600, 21_620, 21_629, 21_631, 23_400, 18_000]
        for seconds in edges {
            let hours = seconds / 3600
            let sign = ReadinessCalculator.sleep(today: now, nights: usual + [SleepNight(day: day(0), asleepSeconds: seconds)],
                                                 calendar: calendar)
            let short = sign.findings.contains(.shortNight)
            #expect(short == ReadinessCalculator.isShortNight(hours), "\(seconds) s")
            let shown = ReadinessCalculator.hoursText(hours, language: .en)
            let advice = self.advice(toMatch: 4, nightHours: hours, language: .en)
            let reason = L10n.strings(.en).reasonShortNight(shown)
            #expect(advice.reasons.contains(reason) == short, "\(seconds) s: \(advice.reasons)")
            if short { #expect(advice.type == .light) }
            let c = WorkoutDayContext(day: now, daysToMatch: 5, daysSinceMatch: 5, readiness: .green, lastNightHours: hours)
            let blocked = WorkoutRules.evaluate(fourByFour, on: c, progress: Self.seasoned).block == .shortNight
            #expect(blocked == short, "\(seconds) s")
            let week = ActivitySuggester.week(ActivityPlanContext(today: now, schedule: WeeklySchedule(sessions: []), fixtures: [],
                                                                  recordedMatches: [], manualNextMatch: nil, available: Set(ActivityKind.allCases),
                                                                  readiness: .green, lastNightHours: hours, loadWellAbove: false, log: []),
                                              calendar: calendar, language: .en)
            let today = try #require(week.first)
            let hardToday = today.suggestions.contains { $0.kind == .gymStrength || $0.kind == .intervals }
            if short { #expect(!hardToday, "\(seconds) s: \(today.suggestions.map(\.kind))") }
        }
    }

    @Test func theGuideSaysSixHoursOrLess() throws {
        for language in AppLanguage.allCases {
            let guide = MetricGuide.all(in: language)
            let sleep = try #require(guide.first { $0.id == "sleep" }), advice = try #require(guide.first { $0.id == "dayAdvice" })
            let phrase: String = switch language {
            case .en: "6 hours or less"
            case .cs: "6 hodin a méně"
            case .de: "6 Stunden oder weniger"
            case .fr: "6 heures ou moins"
            case .es: "6 horas o menos"
            case .pl: "6 godzin lub krócej"
            }
            #expect(sleep.howItWorks.contains(phrase), "\(language): \(sleep.howItWorks)")
            #expect(advice.howItWorks.contains(phrase), "\(language): \(advice.howItWorks)")
        }
        #expect(!MetricGuide.all(in: .en).contains { $0.howItWorks.contains("under 6 hours") })
    }

    // MARK: A nap or fragment is not last night (READINESS 3 h rule)

    @Test func aFortyMinuteFragmentIsNoNight() throws {
        let usual = (1...20).map { SleepNight(day: day(-$0), asleepSeconds: 7.5 * 3600) }
        for minutes in [0.0, 40, 179] {
            let nights = usual + [SleepNight(day: day(0), asleepSeconds: minutes * 60)]
            let sign = ReadinessCalculator.sleep(today: now, nights: nights, wellness: [], context: .none, calendar: calendar, language: .en)
            #expect(sign.status == .insufficientData && sign.findings.isEmpty, "\(minutes) min: \(sign.detail)")
            #expect(sign.detail == L10n.strings(.en).sleepMissing)
            #expect(ReadinessCalculator.lastNightHours(nights, on: now, calendar: calendar) == nil)
            #expect(!ReadinessCalculator.isShortNight(minutes / 60))
            let advice = self.advice(toMatch: 4, nightHours: minutes / 60, language: .en)
            #expect(advice.type == .main && !advice.reasons.contains { $0.hasPrefix("Short night") }, "\(advice.reasons)")
            let series = RecoveryTrends.sleep(today: now, nights: nights, calendar: calendar)
            #expect(!series.points.contains { calendar.isDate($0.day, inSameDayAs: now) })
        }
        let three = usual + [SleepNight(day: day(0), asleepSeconds: 3 * 3600)]
        let sign = ReadinessCalculator.sleep(today: now, nights: three, calendar: calendar)
        #expect(sign.findings.contains(.shortNight))
    }

    /// Fragments on earlier days count as missing nights in the usual night and in the debt, as they do for the need.
    @Test func fragmentsStayOutOfTheUsualNightAndTheDebt() {
        let usual = (4...20).map { SleepNight(day: day(-$0), asleepSeconds: 7.5 * 3600) }
        let fragments = (1...3).map { SleepNight(day: day(-$0), asleepSeconds: 30 * 60) }
        let nights = usual + fragments + [SleepNight(day: day(0), asleepSeconds: 7.4 * 3600)]
        let verdict = ReadinessCalculator.sleepVerdict(day: calendar.startOfDay(for: now), nights: nights, wellness: [], context: .none,
                                                       calendar: calendar)
        #expect(verdict.median == 7.5)
        #expect(!verdict.findings.contains(.sleepDebt), "\(verdict.debt)")
    }

    // MARK: The library blocks hard work at the planner's own streak limit (WorkoutRules)

    @Test func theLibraryUsesThePersonalHardDayLimit() {
        let intervals = WorkoutCatalog.workout(.fourByFour)
        for limit in 1...3 {
            for streak in 0...4 {
                let c = WorkoutDayContext(day: now, daysToMatch: 5, daysSinceMatch: 5, readiness: .green, hardDayStreak: streak,
                                          hardStreakLimit: limit)
                let blocked = WorkoutRules.evaluate(intervals, on: c, progress: Self.seasoned).block == .hardStreak(streak)
                #expect(blocked == (streak >= limit), "limit \(limit), streak \(streak)")
            }
            var memory = AdviceWorld.memory(streak: limit, fatigueIndex: 0)
            memory.limits = StreakLimits(light: limit, recovery: limit + 1)
            let planner = WorkoutPlanner(today: now, calendar: calendar, matchDays: [day(5)], schedule: WeeklySchedule(sessions: []),
                                         readiness: .green, hardDayStreak: memory.hardDays.streak, hardStreakLimit: memory.limits.light)
            #expect(planner.context(0).hardStreakLimit == limit)
            // The day advice caps the same streak at light: the library offers nothing hard either.
            let call = RestDayCall.decide(memory, readiness: AdviceWorld.readiness(.green))
            #expect(call?.ceiling == .light)
            #expect(!WorkoutRules.evaluate(intervals, on: planner.context(0), progress: Self.seasoned).isAllowed)
        }
        // Three hard days with a personal limit of 3: the planner allows a normal day, so the library does too.
        let c = WorkoutDayContext(day: now, daysToMatch: 5, daysSinceMatch: 5, readiness: .green, hardDayStreak: 2, hardStreakLimit: 3)
        #expect(WorkoutRules.evaluate(intervals, on: c, progress: Self.seasoned).isAllowed)
    }

    // MARK: Add-back respects R8 and gives way to the taper

    static let addBack = TrainingAdjustment(step: .none, causes: [], addBack: true)

    /// PLANNING.md R8: pre-season weeks 1–2 are an aerobic base without intervals; work that comes back after two
    /// lighter weeks adds a conditioning session there, not intervals. From the build week on it may.
    @Test func addBackKeepsIntervalsOutOfThePreseasonBaseWeeks() {
        let monday = AdviceWorld.day(-2)
        for weeks in [4, 5, 6] {
            let plan = TrainingPlan(kind: .preseason, start: monday, weeks: weeks)
            for index in 0..<weeks {
                let today = calendar.date(byAdding: .day, value: 7 * index + 1, to: monday)!
                let plain = TrainingPlanner.snapshot(plan, today: today, teamPerWeek: 2, readiness: .green, loadWellAbove: false, log: [],
                                                     calendar: calendar, language: .en)
                let back = TrainingPlanner.snapshot(plan, today: today, teamPerWeek: 2, readiness: .green, loadWellAbove: false, log: [],
                                                    calendar: calendar, language: .en, adjustment: Self.addBack)
                if back.week.focus == .base {
                    #expect(!back.target.intervals, "\(weeks) weeks, week \(index + 1)")
                    #expect(back.target.conditioning >= plain.target.conditioning)
                } else if plain.week.focus == .build {
                    #expect(back.target.intervals, "\(weeks) weeks, week \(index + 1)")
                }
            }
        }
        #expect(Self.addBack.apply(.unplanned(teamPerWeek: 2)).intervals)
    }

    /// Before an important match the day advice says the taper, never also "today can be a harder session again".
    @Test func theTaperWinsOverAddBack() {
        for language in AppLanguage.allCases {
            let p = L10n.planning(language)
            for toMatch in 3...9 {
                for important in [false, true] {
                    var c = DayContext(today: now, lastMatch: day(-6, hour: 15), nextMatch: day(toMatch, hour: 15),
                                       readiness: AdviceWorld.readiness(.green), lastNightHours: 8,
                                       load: LoadTrend(lastSevenDays: 400, usual: 1000))
                    c.schedule = WeeklySchedule(sessions: [TeamSession(weekday: calendar.component(.weekday, from: day(1)), startMinutes: 18 * 60)])
                    c.nextMatchImportant = important
                    c.adjustment = Self.addBack
                    let advice = DayPlanner.advise(c, calendar: calendar, language: language)
                    let taper = advice.reasons.contains(p.reasonTaper(toMatch, ""))
                    let back = advice.reasons.contains(p.reasonAddBack)
                    #expect(!(taper && back), "\(language) MD-\(toMatch): \(advice.reasons)")
                    #expect(taper == (important && toMatch <= MatchTaper.windowDays))
                    if taper { #expect(advice.type != .main) }
                    if !important { #expect(back == (toMatch >= 3), "\(language) MD-\(toMatch): \(advice.reasons)") }
                }
            }
        }
        let tapered = Self.addBack.respectingTaper(daysToImportantMatch: 5)
        #expect(!tapered.addBack)
        #expect(Self.addBack.respectingTaper(daysToImportantMatch: 8).addBack)
        #expect(Self.addBack.respectingTaper(daysToImportantMatch: nil).addBack)
    }

    // MARK: Under-load compares like with like (LOAD.md 3.2, 3.7)

    /// Three sessions a week of 400 for five weeks, only one of them rated; now two sessions in 14 days. The load card's
    /// usual week counts the rated one (400), but the 14 days and the usual must both count rated and estimated
    /// sessions, or six sessions a fortnight dropping to two would not read as under-load.
    @Test func underLoadCountsEstimatedSessionsOnBothSides() {
        func session(_ offset: Int, rated: Bool) -> SessionLoad {
            LoadScenario.load(end: day(offset, hour: 19), load: 400, intensity: .moderate, source: rated ? .rated : .duration,
                              effort: rated ? 5 : nil)
        }
        var before: [SessionLoad] = []
        for week in 0..<5 {
            let monday = -38 + 7 * week
            before += [session(monday, rated: true), session(monday + 2, rated: false), session(monday + 4, rated: false)]
        }
        let older = before.filter { $0.start < day(-13) }
        let recent = [session(-10, rated: true), session(-3, rated: true)]
        let ratedUsual = older.filter { $0.start >= day(-34) && $0.start < day(-6) && $0.source == .rated }.reduce(0) { $0 + $1.load } / 4
        let card = LoadTrend(lastSevenDays: 400, usual: ratedUsual)
        #expect(ratedUsual > 0 && !TrainingAdjustment.underLoaded(older + recent, usualWeek: ratedUsual, now: now, calendar: calendar))
        #expect(TrainingAdjustment.underLoaded(older + recent, trend: card, now: now, calendar: calendar))
        // The same history kept up: not under-loaded, whether the sessions are rated or not.
        let kept = older + [-13, -11, -9, -6, -4, -2].map { session($0, rated: $0 % 2 == 0) }
        #expect(!TrainingAdjustment.underLoaded(kept, trend: card, now: now, calendar: calendar))
        // No usual week on the load card yet: never under-loaded.
        #expect(!TrainingAdjustment.underLoaded(older + recent, trend: LoadTrend(lastSevenDays: 400, usual: nil), now: now, calendar: calendar))
    }

    // MARK: After a break the load card pauses the comparison (LOAD.md 3.2)

    func trainingWeek(_ offsets: [Int], effort: Int? = 6) -> [SessionSummary] {
        offsets.map { LoadScenario.summary(start: day($0, hour: 18), effort: effort, minutes: 75) }
    }

    /// Three sessions a week for months, a two-week holiday, then the first normal week back: the usual week is pulled
    /// down by the gap, so without the pause it would read "well above". For 14 days after the return the card shows the
    /// numbers and says why, and nothing acts on the ratio.
    @Test func aHolidayDoesNotMakeTheFirstWeekBackHeavy() throws {
        let before = stride(from: -90, through: -21, by: 1).filter { [1, 3, 5].contains(($0 + 91) % 7) }
        let back = [-6, -4, -2, 0]
        let sessions = trainingWeek(before + back)
        let trend = ReadinessCalculator.loadTrend(sessions, now: now, calendar: calendar)
        let usual = try #require(trend.usual)
        #expect(trend.lastSevenDays / usual > 1.3, "the gap pulls the usual down: \(trend.lastSevenDays) vs \(usual)")
        let lastBefore = before.max()!
        let gap = back.min()! - lastBefore - 1
        #expect(trend.pause == .afterBreak(days: gap, daysLeft: 14 - 6))
        #expect(trend.ratio == nil && !trend.isWellAbove && trend.comparableUsual == nil)
        for language in AppLanguage.allCases {
            let text = try #require(trend.pauseSentence(language: language))
            #expect(text.contains("\(gap)") && text.contains("8"), "\(language): \(text)")
        }
        // The day advice does not step down for the load, and the insight says the comparison pauses.
        let advice = self.advice(toMatch: 4, load: trend, language: .en)
        #expect(!advice.reasons.contains(L10n.strings(.en).reasonLoadWellAbove))
        let insight = try #require(PersonalInsights.insight("load", PersonalInsightInput(today: now, sessions: sessions), calendar: calendar, language: .en))
        #expect(insight.headline == L10n.insights(.en).ldPaused)
        #expect(insight.meaning.contains(trend.pauseSentence(language: .en)!))
        // 14 days after the return the comparison is back.
        let later = trainingWeek(before + back + [2, 4, 6, 7, 9])
        let laterTrend = ReadinessCalculator.loadTrend(later, now: day(8, hour: 10), calendar: calendar)
        #expect(laterTrend.pause == nil && laterTrend.ratio != nil)
    }

    @Test func aGapUnderTenDaysDoesNotPause() {
        let before = stride(from: -60, through: -12, by: 2).map { $0 }
        let trend = ReadinessCalculator.loadTrend(trainingWeek(before + [-2, 0]), now: now, calendar: calendar)
        #expect(trend.pause == nil)
    }

    /// Three sessions a week for months, then nothing for 13 days while the usual weeks still hold training. Compared,
    /// the empty last 7 days read "lighter than usual" and the two weeks under the usual load would bring a harder
    /// session back in the middle of the break. The running break pauses the comparison as the return after it does.
    @Test func aBreakStillRunningPausesTheComparison() throws {
        let before = stride(from: -90, through: -13, by: 1).filter { [1, 3, 5].contains(($0 + 91) % 7) }
        #expect(before.max() == -13)
        let sessions = trainingWeek(before)
        let loads = before.map { LoadScenario.load(end: day($0, hour: 19), load: 450, intensity: .moderate, minutes: 75) }
        let trend = ReadinessCalculator.loadTrend(sessions, now: now, calendar: calendar)
        let usual = try #require(trend.usual)
        #expect(usual > 0)
        #expect(TrainingAdjustment.underLoaded(loads, usualWeek: usual, now: now, calendar: calendar), "compared, it is under-loaded")

        #expect(trend.pause == .onBreak(days: 13))
        #expect(trend.ratio == nil && !trend.isWellBelow && trend.comparableUsual == nil)
        let underLoaded = TrainingAdjustment.underLoaded(loads, trend: trend, now: now, calendar: calendar)
        #expect(!underLoaded)
        #expect(!TrainingAdjustment.decide(readiness: .green, loadWellAbove: trend.isWellAbove, underLoaded: underLoaded).addBack)
        for language in AppLanguage.allCases {
            let text = try #require(trend.pauseSentence(language: language))
            #expect(text == L10n.insights(language).ldOnBreak(13), "\(language): \(text)")
        }
        let insight = try #require(PersonalInsights.insight("load", PersonalInsightInput(today: now, sessions: sessions), calendar: calendar,
                                                            language: .en))
        #expect(insight.headline == L10n.insights(.en).ldPaused)
    }

    /// The running break starts on the morning a session would come back "after 10 days without a session", so the card
    /// never says "lighter than usual" in the morning and "back after a break" once that day's session is in.
    @Test func aRunningBreakPausesFromTheDayAReturnWouldCountAsOne() {
        for last in [10, 11] {
            let history = trainingWeek(Array(stride(from: -last - 70, through: -last, by: 2)))
            let idle = ReadinessCalculator.loadTrend(history, now: now, calendar: calendar)
            let back = ReadinessCalculator.loadTrend(history + trainingWeek([0]), now: now, calendar: calendar)
            if last == 10 {
                #expect(idle.pause == nil && back.pause == nil, "\(String(describing: idle.pause)) \(String(describing: back.pause))")
            } else {
                #expect(idle.pause == .onBreak(days: 11))
                #expect(back.pause == .afterBreak(days: 10, daysLeft: 14))
            }
        }
        // Gone again after one session back: the break that runs now, not "the comparison returns in 2 days".
        let again = trainingWeek(Array(stride(from: -90, through: -40, by: 2)) + [-12])
        #expect(ReadinessCalculator.loadTrend(again, now: now, calendar: calendar).pause == .onBreak(days: 12))
    }

    /// Decision Z7 (4 Dec 2026): any logged session ends a break, an extra without a rating included; a skipped one does not.
    @Test func aLoggedExtraEndsTheBreak() {
        let before = stride(from: -90, through: -13, by: 1).filter { [1, 3, 5].contains(($0 + 91) % 7) }
        let sessions = trainingWeek(before)
        func trend(_ extras: [ActivityLogEntry]) -> LoadTrend {
            ReadinessCalculator.loadTrend(sessions, calibration: LoadCalibration(), extras: extras, now: now, calendar: calendar)
        }
        #expect(trend([]).pause == .onBreak(days: 13))
        let gym = ActivityLogEntry(day: day(-2, hour: 18), kind: .gymStrength, done: true)
        #expect(trend([gym]).pause == .afterBreak(days: 10, daysLeft: 12))
        let skipped = ActivityLogEntry(day: day(-2, hour: 18), kind: .gymStrength, done: false)
        #expect(trend([skipped]).pause == .onBreak(days: 13))
        let ride = ActivityLogEntry(day: day(-2, hour: 18), kind: .cycling, done: true, minutes: 60, effort: 4)
        let rated = trend([ride])
        #expect(rated.pause == .afterBreak(days: 10, daysLeft: 12))
        #expect(rated.lastSevenDays == 240)
    }

    /// Days 8–35 without a rated session while older history exists: not "learning, 1 more week".
    @Test func anEmptyUsualWindowWithOldHistoryIsNotLearning() throws {
        let old = trainingWeek(stride(from: -80, through: -40, by: 2).map { $0 })
        // Only unrated sessions in the usual weeks: rate them to compare.
        let unrated = old + trainingWeek([-30, -25, -20, -15, -10], effort: nil) + trainingWeek([-3, -1])
        let a = ReadinessCalculator.loadTrend(unrated, now: now, calendar: calendar)
        #expect(a.pause == .unratedUsual && a.learningWeeksLeft == nil)
        #expect(a.pauseSentence(language: .en) == L10n.insights(.en).ldUnratedUsual)
        // Nothing at all since: the break is still running.
        let idle = ReadinessCalculator.loadTrend(old, now: now, calendar: calendar)
        #expect(idle.pause == .onBreak(days: 40))
        // Back this week after it: the break pause, not learning.
        let returned = ReadinessCalculator.loadTrend(old + trainingWeek([-3, -1]), now: now, calendar: calendar)
        #expect(returned.pause == .afterBreak(days: 36, daysLeft: 11))
        for sessions in [unrated, old, old + trainingWeek([-3, -1])] {
            let insight = try #require(PersonalInsights.insight("load", PersonalInsightInput(today: now, sessions: sessions), calendar: calendar,
                                                                language: .en))
            #expect(insight.headline == L10n.insights(.en).ldPaused, "\(insight.headline)")
            #expect(!insight.improve.contains { $0.hasPrefix("Your usual week appears") })
        }
        // A real beginner still learns, with the weeks the code needs.
        let beginner = ReadinessCalculator.loadTrend(trainingWeek([-9, -5, -1]), now: now, calendar: calendar)
        #expect(beginner.usual == nil && beginner.pause == nil && beginner.learningWeeksLeft == 3)
        let almost = ReadinessCalculator.loadTrend(trainingWeek([-27, -1]), now: now, calendar: calendar)
        #expect(almost.usual == nil && almost.learningWeeksLeft == 1)
    }

    // MARK: Texts that quote the code's own numbers

    @Test func lowFrameRateQuotesTheFrameRateTheAnalysisNeeds() {
        let needed = Int(TechniqueAnalyzer.minimumFPS)
        #expect(needed == 100)
        for language in AppLanguage.allCases {
            let text = L10n.technique(language).notice(SprintTechnique(notice: .lowFrameRate, analysedFPS: 60), recordedFPS: 60) ?? ""
            #expect(text.contains("\(needed)") && !text.contains("120"), "\(language): \(text)")
        }
    }

    /// The pattern groups days (two sessions on one day are one day), so the counts it quotes are days.
    @Test func loadToNextMorningCountsDays() throws {
        var sessions: [SessionSummary] = []
        var wellness: [WellnessEntry] = []
        for (i, offset) in stride(from: -60, through: -2, by: 2).enumerated() {
            let hard = i % 3 == 0
            sessions.append(LoadScenario.summary(start: day(offset, hour: 10), effort: hard ? 8 : 4, minutes: hard ? 75 : 50))
            if hard { sessions.append(LoadScenario.summary(start: day(offset, hour: 18), effort: 5, minutes: 60)) }
            let item = hard ? 3 : 4
            wellness.append(WellnessEntry(day: day(offset + 1, hour: 7), fatigue: item, sleepQuality: item, soreness: item, stress: item, mood: item))
        }
        let days = 30, third = days / 3
        for language in AppLanguage.allCases {
            let insight = try #require(PersonalInsights.insight("load", PersonalInsightInput(today: now, wellness: wellness, sessions: sessions),
                                                                calendar: calendar, language: language))
            let parts = L10n.readiness(language).loadNextMorning("§", third, third).components(separatedBy: "§")
            let line = try #require(insight.patterns.first { $0.text.hasPrefix(parts[0]) }, "\(language)").text
            #expect(line.contains(parts[1]), "\(language): \(line)")
        }
        let english = L10n.readiness(.en).loadNextMorning("5", third, third)
        #expect(english.contains("(\(third) and \(third) days)") && !english.contains("sessions"))
    }

    // MARK: Illness: the week plan and the library say ill and offer rest, as Today does

    @Test func anIllDayRestsInTheWeekPlanAndTheLibrary() throws {
        let ill = AdviceWorld.readiness(.red, ill: true)
        for language in AppLanguage.allCases {
            let reason = L10n.readiness(language).reasonIll
            let today = DayPlanner.advise(DayContext(today: now, lastMatch: day(-1, hour: 15), nextMatch: day(6, hour: 15), readiness: ill,
                                                     lastNightHours: 8, load: LoadTrend(lastSevenDays: 1000, usual: 1000)),
                                          calendar: calendar, language: language)
            #expect(today.type == .recovery && today.reasons == [reason])

            // The day after a match would offer an easy swim or spin; ill, it offers nothing and says why.
            var context = ActivityPlanContext(today: now, schedule: WeeklySchedule(sessions: []), fixtures: [], recordedMatches: [day(-1, hour: 15)],
                                              manualNextMatch: day(6, hour: 15), available: Set(ActivityKind.allCases), readiness: .red,
                                              lastNightHours: 8, loadWellAbove: false, log: [])
            context.ill = true
            let week = ActivitySuggester.week(context, calendar: calendar, language: language)
            let first = try #require(week.first)
            #expect(first.suggestions.isEmpty, "\(language): \(first.suggestions.map(\.kind))")
            #expect(first.note == reason, "\(language): \(first.note ?? "")")
            #expect(!(first.note ?? "").contains(L10n.schedule(language).reasonTodayRed))
            #expect(week.dropFirst().contains { !$0.suggestions.isEmpty }, "only today rests")

            var planner = WorkoutPlanner(today: now, calendar: calendar, matchDays: [day(-1), day(6)], schedule: WeeklySchedule(sessions: []),
                                         readiness: .red)
            planner.ill = true
            for id in [WorkoutID.easySpin, .easySwim, .mobility, .fourByFour] {
                #expect(planner.availability(id).block == .ill, "\(id)")
            }
            #expect(WorkoutFormat.summary(planner, language: language) == reason)
            #expect(WorkoutFormat.block(.ill, language: language) == reason)
            #expect(planner.context(1).ill == false)
        }
    }

    // MARK: The player card says why it is still provisional

    @Test func provisionalNoteSaysWhyTheCardIsProvisional() {
        let cards = PlayerCardScenarioTests()
        let uneven = [0.0, 420, 10, 400, 0, 430].enumerated().map { cards.match($0.offset, km90: 10, fast90: 450, sprint90: $0.element, topKmh: 29) }
        let steady = (0..<6).map { cards.match($0, km90: 10, fast90: 450, sprint90: 200, topKmh: 29) }
        let unevenCard = PlayerRatingCalculator.rating(matches: uneven, sessionsPerWeek: nil, position: .midfielder)
        let fewCard = PlayerRatingCalculator.rating(matches: Array(steady.prefix(2)), sessionsPerWeek: nil, position: .midfielder)
        let settledCard = PlayerRatingCalculator.rating(matches: steady, sessionsPerWeek: nil, position: .midfielder)
        #expect(unevenCard.isProvisional && unevenCard.matches >= PlayerRatingCalculator.settledMatches)
        #expect(fewCard.isProvisional && fewCard.matches < PlayerRatingCalculator.settledMatches)
        for language in AppLanguage.allCases {
            let s = PlayerCardStrings.strings(language)
            #expect(unevenCard.provisionalNote(s) == s.provisionalUneven, "\(language)")
            #expect(!(unevenCard.provisionalNote(s) ?? "").contains("\(PlayerRatingCalculator.settledMatches)"))
            #expect(fewCard.provisionalNote(s) == s.provisional(PlayerRatingCalculator.settledMatches))
            if !settledCard.isProvisional { #expect(settledCard.provisionalNote(s) == nil) }
        }
    }

    // MARK: The widget on an ill day

    @Test func theWidgetSaysRestOnAnIllDay() throws {
        let ill = AdviceWorld.readiness(.red, ill: true)
        var readiness = ill
        readiness.components = ["wellness", "sleep", "restingHR"].map {
            ReadinessComponent(id: $0, title: $0, status: .normal, detail: "")
        }
        let advice = TrainingAdvice(type: .recovery, reasons: [], tip: "")
        let snapshot = ReadinessSnapshot(readiness: readiness, advice: advice, nextMatch: nil, load: LoadTrend(lastSevenDays: 0, usual: nil),
                                         checkInDone: true, now: now)
        #expect(snapshot.isIll && snapshot.signsOff == 0)
        let decoded = try #require(ReadinessSnapshot.decode(try snapshot.encoded()))
        #expect(decoded.isIll)
        for language in AppLanguage.allCases {
            let w = WidgetStrings.strings(language)
            #expect(w.title(snapshot) == w.levelIll && w.signsLine(snapshot) == w.levelIll, "\(language)")
            #expect(!w.signsLine(snapshot).contains("0"))
        }
        // A healthy day and an older snapshot without the key read as before.
        let healthy = ReadinessSnapshot(readiness: AdviceWorld.readiness(.orange), advice: advice, nextMatch: nil,
                                        load: LoadTrend(lastSevenDays: 0, usual: nil), checkInDone: true, now: now)
        #expect(!healthy.isIll && healthy.ill == nil)
        #expect(WidgetStrings.strings(.en).title(healthy) == "Go easier")
        let old = Data(#"{"generatedAt":0,"level":"red","signs":[],"adviceType":"recovery","loadThisWeek":0,"checkInDone":true}"#.utf8)
        #expect(ReadinessSnapshot.decode(old)?.isIll == false)
    }

    // MARK: The caffeine question counts from the usual bedtime

    /// Tonight's plan is 30 minutes earlier before a match; the check-in asks about yesterday's caffeine and the docs
    /// say "usual bedtime − 9 h", so a match today or tomorrow must not move the question's time.
    @Test func caffeineCutoffUsesTheUsualBedtime() throws {
        let nights = (1...20).map { offset -> SleepNight in
            let night = day(-offset)
            return SleepNight(day: night, asleepSeconds: 7.5 * 3600, endedAt: calendar.date(byAdding: .minute, value: 7 * 60, to: night))
        }
        let usual = try #require(SleepPlanner.caffeineCutoff(nights: nights, wellness: [], today: now, calendar: calendar))
        let bedtime = try #require(SleepPlanner.usualBedtime(evening: day(-1), nights: nights, wellness: [], today: now, calendar: calendar))
        #expect(calendar.component(.hour, from: bedtime) * 60 + calendar.component(.minute, from: bedtime) == 23 * 60 + 15)
        #expect(usual.hour == 14 && usual.minute == 0)
        let match = AppCore.Fixture(kickoff: day(1, hour: 15), opponent: "FK Dubina", isHome: true)
        let tonight = try #require(SleepPlanner.plan(night: now, nights: nights, wellness: [], fixtures: [match], today: now, calendar: calendar))
        let fromTonight = SleepPlanner.caffeineCutoff(bedtime: tonight.bedtime, calendar: calendar)
        #expect(fromTonight.hour * 60 + fromTonight.minute < usual.hour * 60 + usual.minute, "the plan moves tonight earlier")
        let same = try #require(SleepPlanner.caffeineCutoff(nights: nights, wellness: [], today: now, calendar: calendar))
        #expect(same.hour == usual.hour && same.minute == usual.minute)
    }

    // MARK: French says "tu" like the other languages say du / tú / ty

    /// Every French table addresses the player with "tu". CommunityStrings is left out on purpose: community code was
    /// outside this change.
    @Test func frenchAddressesThePlayerWithTu() {
        let formal = try! Regex(#"(?i)\b(vous|votre|vos)\b"#)
        for table in LocalizationAuditTests.tables {
            for (field, text) in LocalizationAuditTests.texts(table, .fr) {
                #expect(text.firstMatch(of: formal) == nil, "\(table.name).\(field): \(text)")
            }
        }
    }
}
