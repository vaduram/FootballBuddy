@testable import AppCore
import Foundation
import Testing

/// Hard days, the rest-day rule and the planner's memory (PLANNING.md B2, B3, R1–R4; LOAD.md 3.4, 3.6).
struct HardDayPlanningTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.locale = Locale(identifier: "en_US")
        return c
    }()
    /// Saturday 2026-11-28, 10:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_860_000)

    func day(_ offset: Int, hour: Int = 0) -> Date {
        calendar.date(byAdding: .hour, value: hour, to: calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!)!
    }

    func hold(_ blocks: [(minutes: Double, bpm: Double)]) -> [HeartRateSample] {
        var samples: [HeartRateSample] = []
        var t = 0.0
        for block in blocks {
            for _ in 0..<Int(block.minutes * 60) {
                samples.append(HeartRateSample(time: t, bpm: block.bpm))
                t += 1
            }
        }
        return samples
    }

    func session(_ offset: Int, kind: SessionKind = .training, effort: Int? = 7, minutes: Double = 75, hour: Int = 18,
                 heartRate: [(minutes: Double, bpm: Double)]? = nil) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: day(offset, hour: hour))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        if let heartRate { record.heartRates = hold(heartRate) }
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                       context: AnalysisContext(currentYear: 2026)))
    }

    let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190)

    func memory(_ sessions: [SessionSummary]) -> TrainingMemory {
        TrainingMemory.build(sessions: sessions, calibration: calibration, now: now, calendar: calendar)
    }

    func readiness(normal: Int, off: Int = 0) -> Readiness {
        let components = (0..<normal).map { ReadinessComponent(id: "n\($0)", title: "", status: .normal, detail: "") }
            + (0..<off).map { ReadinessComponent(id: "o\($0)", title: "", status: .deviation, detail: "") }
        return ReadinessCalculator.readiness(components)
    }

    func advise(_ memory: TrainingMemory?, today: Date? = nil, last: Date? = nil, next: Date? = nil,
                readiness: Readiness = Readiness(level: .unknown, components: []), schedule: WeeklySchedule? = nil,
                language: AppLanguage = .en) -> TrainingAdvice {
        let day = today ?? now
        var context = DayContext(today: day, lastMatch: last, nextMatch: next, readiness: readiness, lastNightHours: 8,
                                 load: ReadinessCalculator.loadTrend([], now: day))
        if let schedule {
            context.schedule = schedule
            context.teamSession = schedule.sessions(on: day, calendar: calendar).first
        }
        return DayPlanner.advise(context.with(memory: memory), calendar: calendar, language: language)
    }

    // MARK: Hard days (B2, B3)

    @Test func whatMakesADayHard() {
        func reason(_ s: SessionSummary) -> HardDayReason? {
            HardDays.hardReason([calibration.load(s)], matchLoad: 720)
        }
        #expect(reason(session(-1, kind: .match, effort: nil, minutes: 60)) == .match)
        #expect(reason(session(-1, effort: 7, minutes: 20)) == .effort)
        #expect(reason(session(-1, effort: 7, minutes: 15)) == nil)
        // An ordinary team session at effort 6 × 75 = 450 is not hard; 5 × 100 = 500 is, by load.
        #expect(reason(session(-1, effort: 6, minutes: 75)) == nil)
        #expect(reason(session(-1, effort: 5, minutes: 100)) == .load)
        #expect(reason(session(-1, effort: nil, minutes: 26, heartRate: [(16, 180), (10, 100)])) == .heartRate)
        // Decision Z3: a rated session with 15+ hard minutes is hard too; 14 are not enough.
        #expect(reason(session(-1, effort: 5, minutes: 26, heartRate: [(16, 180), (10, 100)])) == .heartRate)
        #expect(reason(session(-1, effort: 5, minutes: 26, heartRate: [(14, 180), (12, 100)])) == nil)
        #expect(reason(session(-1, effort: 3, minutes: 75)) == nil)
    }

    @Test func theStreakEndsYesterdayAndNamesTheDays() {
        let m = memory([session(-3), session(-2, kind: .match, minutes: 90, hour: 15), session(-1), session(0, hour: 8)])
        #expect(m.hardDays.streak == 3)
        #expect(m.hardDays.todayIsHard)
        #expect(m.hardDays.lastSevenDays == 4)
        #expect(LoadText.days(m.hardDays.streakDays, calendar: calendar, language: .en) == "Wed, Thu match, Fri")
        #expect(LoadText.days(m.hardDays.streakDays, calendar: calendar, language: .cs) == "st, čt zápas, pá")
    }

    @Test func usualHardDaysPerWeek() {
        // Two hard sessions every week (Tue and Thu) for seven weeks.
        let sessions = (0..<7).flatMap { w in [session(-4 - 7 * w), session(-2 - 7 * w)] }
        let m = memory(sessions)
        #expect(m.hardDays.usualPerWeek == 2)
        #expect(m.hardDays.lastSevenDays == 2)
        #expect(m.hardDays.streak == 0)
    }

    // MARK: The product owner's example

    @Test func threeHardDaysInARowMeanARestDay() {
        let m = memory([session(-3), session(-2), session(-1)])
        let advice = advise(m)
        #expect(advice.type == .recovery)
        #expect(advice.reasons.contains("Rest day due: 3 hard days in a row (Wed, Thu, Fri). Easy movement is fine."))
        let czech = advise(m, language: .cs)
        #expect(czech.reasons.contains("Je čas na den volna: 3 těžké dny za sebou (st, čt, pá). Lehký pohyb nevadí."))
    }

    @Test func normalSignsTurnTheRestDayIntoALightOne() {
        let m = memory([session(-3), session(-2), session(-1)])
        let advice = advise(m, readiness: readiness(normal: 2))
        #expect(advice.type == .light)
        #expect(advice.reasons.contains("Your readiness signs are all normal, so a light session is fine instead of rest."))
    }

    @Test func twoHardDaysCapTodayAtLight() {
        // Effort 7 x 65 min, LOAD.md's hard session; two of them at 75 min would already reach recovery.
        let m = memory([session(-2, minutes: 65), session(-1, minutes: 65)])
        #expect(m.fatigue.level == .light)
        let advice = advise(m)
        #expect(advice.type == .light)
        #expect(advice.reasons.contains("2 hard days in a row (Thu, Fri): keep today light."))
        // With a readiness sign off as well: recovery.
        let off = advise(m, readiness: readiness(normal: 1, off: 1))
        #expect(off.type == .recovery)
    }

    @Test func fourLightSessionsChangeNothing() {
        let m = memory((1...4).map { session(-$0, effort: 3) })
        #expect(m.hardDays.streak == 0)
        #expect(m.hardDays.lastSevenDays == 0)
        #expect(m.fatigue.level == .none)
        #expect(abs(m.hardDays.weekLoad - 900) < 1)
        let advice = advise(m)
        #expect(advice.type == .moderate)
    }

    @Test func twoHardDaysWithTheSameLoadAsFourLightOnesDoCount() {
        let light = memory((1...4).map { session(-$0, effort: 3) })
        let hard = memory([session(-2, effort: 7, minutes: 65), session(-1, effort: 7, minutes: 65)])
        #expect(abs(light.hardDays.weekLoad - hard.hardDays.weekLoad) < 15)
        #expect(hard.hardDays.lastSevenDays == 2)
        #expect(hard.fatigue.index > 2.5 * light.fatigue.index)
    }

    // MARK: Schedule base (R1)

    let tueThu = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])

    @Test func withoutAFixtureDaysAreNoLongerAllMain() {
        // Saturday + 3 = Tuesday, + 4 = Wednesday, + 5 = Thursday.
        #expect(advise(nil, today: day(3, hour: 9), schedule: tueThu).type == .main)
        let wednesday = advise(nil, today: day(4, hour: 9), schedule: tueThu)
        #expect(wednesday.type == .moderate)
        #expect(wednesday.reasons.contains("No team training today: an optional session at moderate effort, or rest."))
        #expect(advise(nil, today: day(5, hour: 9), schedule: tueThu).type == .moderate)
        let unknown = advise(nil)
        #expect(unknown.type == .moderate)
        #expect(unknown.reasons.contains { $0.hasPrefix("No match and no team schedule known") })
    }

    @Test func theTeamDayClosestToFourDaysBeforeTheMatchIsMain() {
        // Match next Saturday (day 7); Monday is MD-5, Wednesday MD-3.
        let monWed = WeeklySchedule(sessions: [TeamSession(weekday: 2, startMinutes: 1080), TeamSession(weekday: 4, startMinutes: 1080)])
        let monday = advise(nil, today: day(2, hour: 9), last: day(-7, hour: 15), next: day(7, hour: 15), schedule: monWed)
        let wednesday = advise(nil, today: day(4, hour: 9), last: day(-7, hour: 15), next: day(7, hour: 15), schedule: monWed)
        #expect(monday.type == .moderate)
        #expect(monday.reasons.first == "Match in 5 days.")
        #expect(wednesday.type == .main)
        #expect(wednesday.reasons.contains("Today's team training is the hardest session of your week."))
    }

    @Test func teamTrainingTwoDaysAfterTheMatchIsModerate() {
        let saturdayTeam = WeeklySchedule(sessions: [TeamSession(weekday: 7, startMinutes: 600)])
        let withTeam = advise(nil, last: day(-2, hour: 15), schedule: saturdayTeam)
        #expect(withTeam.type == .moderate)
        #expect(withTeam.reasons.contains("Team training two days after the match: go, at a moderate effort of your own."))
        #expect(advise(nil, last: day(-2, hour: 15)).type == .light)
    }

    @Test func aShortAppearanceAllowsATopUp() {
        let short = memory([session(-1, kind: .match, effort: 6, minutes: 30, hour: 15)])
        let advice = advise(short, last: day(-1, hour: 15))
        #expect(advice.type == .moderate)
        #expect(advice.reasons.first == "You played 30 minutes yesterday: an optional top-up session at moderate effort is fine today.")
        let full = memory([session(-1, kind: .match, effort: 8, minutes: 90, hour: 15)])
        #expect(advise(full, last: day(-1, hour: 15)).type == .recovery)
    }

    @Test func onATeamDayTheAdviceIsAboutOwnEffort() {
        let saturdayTeam = WeeklySchedule(sessions: [TeamSession(weekday: 7, startMinutes: 600)])
        let m = memory([session(-2, minutes: 65), session(-1, minutes: 65)])
        let advice = advise(m, schedule: saturdayTeam)
        #expect(advice.type == .light)
        #expect(advice.reasons.contains { $0.hasPrefix("Team training today at") })
        #expect(advice.reasons.contains("At team training keep your own effort around 3–4 of 10: sit out the hardest drill or game, skip extras today and tell your coach."))
        let rest = advise(memory([session(-3), session(-2), session(-1)]), schedule: saturdayTeam)
        #expect(rest.type == .recovery)
        #expect(rest.reasons.contains { $0.hasPrefix("If you go to team training") })
    }

    @Test func aMatchAfterAStreakSaysTomorrowIsRest() {
        let m = memory([session(-2), session(-1)])
        let advice = advise(m, next: day(0, hour: 15))
        #expect(advice.type == .matchDay)
        #expect(advice.reasons.contains("2 hard days in a row before today's match: tomorrow is a rest day."))
    }

    @Test func theHardestWeekdayIsLearned() {
        let sessions = (0..<5).flatMap { w in [session(-4 - 7 * w, effort: 8), session(-2 - 7 * w, effort: 5)] }
        let m = memory(sessions)
        // day(-4) is a Tuesday.
        #expect(m.hardWeekday == 3)
    }

    // MARK: Target load (R2, LOAD.md 3.4)

    @Test func targetFollowsTheRestDayRule() throws {
        let m = memory([session(-3), session(-2), session(-1)])
        let target = try #require(TargetLoad.plan(for: .main, readiness: .unknown, sessions: [], matchDays: [], now: now,
                                                  calendar: calendar, context: TargetContext(memory: m)))
        #expect(target.type == .recovery)
        #expect(target.fatigueLowered)
        #expect(target.basisLines(language: .en).contains("Lowered for the hard days behind you."))
    }

    @Test func theWeeklyBudgetCountsTheTeamSessionsStillAhead() throws {
        // Monday's easy session is done; a team session is still due on Sunday; the usual week is small.
        let m = memory([session(-5, effort: 4)])
        let sunday = WeeklySchedule(sessions: [TeamSession(weekday: 1, startMinutes: 600)])
        let target = try #require(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar,
                                                  context: TargetContext(memory: m, schedule: sunday, usualWeek: 500)))
        let budget = try #require(target.budget)
        #expect(budget.done == 300)
        #expect(budget.planned == 450)
        #expect(budget.lowered)
        #expect(target.type == .moderate)
        #expect(target.high == target.low + 10)
        #expect(target.basisLines(language: .en).contains { $0.hasPrefix("Lower than this day type alone") })

        let roomy = try #require(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar,
                                                 context: TargetContext(memory: m, schedule: sunday, usualWeek: 1600)))
        #expect(roomy.type == .main)
        #expect(roomy.budget?.lowered == false)
    }

    @Test func hardMinutesHintNeedsHeartRate() throws {
        let withHR = memory([session(-5, effort: 5, minutes: 60, heartRate: [(60, 140)])])
        #expect(withHR.hasHeartRate)
        let main = try #require(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar,
                                                context: TargetContext(memory: withHR)))
        #expect(main.intensityHint(language: .en) == "with 10–25 hard minutes")
        let light = try #require(TargetLoad.plan(for: .light, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar,
                                                 context: TargetContext(memory: withHR)))
        #expect(light.intensityHint(language: .en) == "no more than 5 hard minutes")
        let without = try #require(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar,
                                                   context: TargetContext(memory: memory([session(-5, effort: 5)]))))
        #expect(without.intensityHint(language: .en) == nil)
        #expect(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar)?.hardMinutes == nil)
    }

    @Test func planFactorFollowsThePlanWeek() {
        #expect(WeeklyBudget.planFactor(.build) == 1.1)
        #expect(WeeklyBudget.planFactor(.sharpen) == 0.6)
        #expect(WeeklyBudget.planFactor(.easeIn) == 0.7)
        #expect(WeeklyBudget.planFactor(nil) == 1)
    }

    // MARK: Extras (LOAD.md 3.7)

    @Test func extrasStayEasyAfterHardDays() throws {
        let week = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let monday = Date(timeIntervalSince1970: 1_795_996_800)
        func at(_ days: Int, _ hours: Int) -> Date { monday.addingTimeInterval(TimeInterval(days * 86_400 + hours * 3600)) }
        var context = ActivityPlanContext(today: at(0, 8), schedule: tueThu,
                                          fixtures: [AppCore.Fixture(kickoff: at(5, 15), opponent: "FK Dubina", isHome: true)],
                                          recordedMatches: [at(-2, 15)], manualNextMatch: nil, available: Set(ActivityKind.allCases),
                                          readiness: .green, lastNightHours: 7.5, loadWellAbove: false, log: [])
        let normal = ActivitySuggester.week(context, calendar: week, language: .en)
        #expect(normal[1].suggestions.first?.kind == .gymStrength)

        context.restDay = .light
        let light = ActivitySuggester.week(context, calendar: week, language: .en)
        let hardSoon = light.prefix(2).contains { day in day.suggestions.contains { $0.kind == .gymStrength || $0.kind == .intervals } }
        #expect(!hardSoon)
        #expect(light.dropFirst(2).contains { day in day.suggestions.contains { $0.kind == .gymStrength } })
        let note = light[0].note ?? ""
        #expect(note == "No gym or intervals today and tomorrow: let the hard days settle first.")

        context.restDay = .recovery
        let rest = ActivitySuggester.week(context, calendar: week, language: .en)
        let today = try #require(rest[0].suggestions.first)
        #expect(today.kind == .mobility)
        #expect(today.reason == "Rest day due after your hard days: mobility at most today.")
    }

    // MARK: Two ledgers and texts

    @Test func ledgerShowsHardDaysBesideTheLoad() {
        let m = memory([session(-2), session(-1), session(-6, effort: nil)])
        let lines = m.ledgerLines(language: .en)
        #expect(lines.first == "2 hard days in the last 7 days")
        #expect(lines.contains("2 in a row up to yesterday"))
        #expect(lines.contains { $0.hasPrefix("Leftover fatigue: about") })
        #expect(m.hardDays.estimatedSessions == 1)
        #expect(m.fatigueBasis(language: .en).hasPrefix("Based on typical recovery times"))
    }

    @Test func everyLanguageWritesTheLoadTextsWithoutRiskWords() {
        let risk = ["risk", "riziko", "risiko", "risque", "riesgo", "ryzyko", "danger", "gefahr", "peligro", "zagroż", "nebezpe"]
        let m = memory([session(-3), session(-2, kind: .match, minutes: 90, hour: 15), session(-1, effort: nil, heartRate: [(75, 170)])])
        for language in AppLanguage.allCases {
            let l = L10n.load(language)
            var texts = m.ledgerLines(language: language) + [m.fatigueBasis(language: language), l.ledgerNote, l.dayAdviceAddendum(2, 3)]
            texts += advise(m, language: language).reasons
            texts += m.loads.flatMap { $0.lines(calibration: calibration, language: language) }
            texts += l.metrics(.typical).flatMap { [$0.title, $0.summary, $0.what, $0.why, $0.howItWorks, $0.whatToDo, $0.limits, $0.evidence] }
            let all = texts.joined(separator: " ").lowercased()
            for phrase in (forbiddenClaimPhrases[language] ?? []) + risk {
                #expect(!all.contains(phrase), "\(language) says \"\(phrase)\"")
            }
            #expect(l.weekdays.count == 7)
        }
    }

    @Test func theGuideExplainsTheNewMetricsWithTheCodesNumbers() {
        let hardDays = MetricGuide.hardDays
        #expect(hardDays.what.contains("45 minutes"))
        #expect(hardDays.what.contains("65 %"))
        #expect(hardDays.howItWorks.contains("Hard days in a row: from 2"))
        let freshness = MetricGuide.freshness
        #expect(freshness.howItWorks.contains("33 hours after a hard one"))
        #expect(freshness.howItWorks.contains("From 90 %"))
        #expect(freshness.howItWorks.contains("from 120 %"))
        #expect(MetricGuide.heartRateLoad.what.contains("80 %"))
        #expect(MetricGuide.dayAdvice.howItWorks.contains("never replaces the coach"))
        for language in AppLanguage.allCases {
            let ids = MetricGuide.all(in: language).map(\.id)
            #expect(ids.suffix(3) == ["heartRateLoad", "freshness", "hardDays"])
        }
    }
}
