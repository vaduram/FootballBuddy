@testable import AppCore
import Foundation
import Testing

/// The weekly review repeats numbers the app already computes (docs/research/WEEKLY_REVIEW.md), so most
/// tests check that each section agrees with the screen it comes from.
struct WeeklyReviewTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    /// Sunday 2026-11-29, 19:30 UTC; the reviewed week starts on Monday 2026-11-23.
    let sunday = Date(timeIntervalSince1970: 1_795_980_600)
    let monday = Date(timeIntervalSince1970: 1_795_392_000)

    /// `offset` days after Monday 23 November.
    func day(_ offset: Int, hour: Int = 0, minute: Int = 0) -> Date {
        monday.addingTimeInterval(Double(offset) * 86_400 + Double(hour) * 3600 + Double(minute) * 60)
    }

    func summary(_ offset: Int, kind: SessionKind = .training, effort: Int? = 6, minutes: Double = 75, hour: Int = 18,
                 topSpeed: Double? = nil, sprint: Double = 0, steady: [SteadyRun]? = nil) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: day(offset, hour: hour))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                        context: AnalysisContext(currentYear: 2026)))
        s.meters = minutes * 100
        s.sprints = 3
        s.accelerations = 10
        if let topSpeed { s.sustainedTopSpeed = topSpeed }
        s.longestSprintMeters = sprint
        if let steady { s.steadyRuns = steady }
        return s
    }

    /// Tue and Thu trainings at effort 6 × 75 min and a Saturday match at 8 × 90 min, in week `w` (0 = reviewed).
    func week(_ w: Int, topSpeed: Double? = nil, sprint: Double = 0) -> [SessionSummary] {
        [summary(7 * w + 1, topSpeed: topSpeed, sprint: sprint), summary(7 * w + 3, topSpeed: topSpeed, sprint: sprint),
         summary(7 * w + 5, kind: .match, effort: 8, minutes: 90, hour: 15, topSpeed: topSpeed, sprint: sprint)]
    }

    var history: [SessionSummary] { (-6 ... -1).flatMap { week($0) } }

    func review(_ sessions: [SessionSummary], now: Date? = nil, extras: [ActivityLogEntry] = [], readiness: ReadinessInput? = nil,
                fixtures: [AppCore.Fixture] = [], manual: Date? = nil, schedule: WeeklySchedule = WeeklySchedule(sessions: []),
                warmUps: [Date] = [], plan: TrainingPlan? = nil) -> WeeklyReview {
        let at = now ?? sunday
        var input = WeeklyReviewInput(now: at, sessions: sessions, extras: extras, readiness: readiness, fixtures: fixtures,
                                      manualNextMatch: manual, schedule: schedule, warmUps: warmUps, plan: plan)
        input.readiness.now = at
        return WeeklyReview.build(input, calendar: calendar, language: .en)
    }

    // MARK: Which week

    @Test func sundayReviewsTheWeekEndingTodayOtherDaysTheLastFullWeek() {
        let onSunday = WeeklyReview.reviewedWeek(now: sunday, calendar: calendar)
        #expect(onSunday.start == monday)
        #expect(onSunday.end == day(7))
        let onMonday = WeeklyReview.reviewedWeek(now: day(7, hour: 8), calendar: calendar)
        let onWednesday = WeeklyReview.reviewedWeek(now: day(9, hour: 10), calendar: calendar)
        #expect(onMonday == onSunday)
        #expect(onWednesday == onSunday)
        let onSaturday = WeeklyReview.reviewedWeek(now: day(5, hour: 10), calendar: calendar)
        #expect(onSaturday.end == monday)
    }

    @Test func todayShowsTheCardOnSundayAndMondayOnly() {
        #expect(WeeklyReview.showsOnToday(sunday, calendar: calendar))
        #expect(WeeklyReview.showsOnToday(day(7, hour: 9), calendar: calendar))
        #expect(!WeeklyReview.showsOnToday(day(8, hour: 9), calendar: calendar))
        #expect(!WeeklyReview.showsOnToday(day(5, hour: 9), calendar: calendar))
    }

    // MARK: Load and sessions

    @Test func onSundayTheLoadIsTheOneTodaysCardShows() {
        let sessions = history + week(0)
        let extras = [ActivityLogEntry(day: day(2, hour: 19), kind: .gymStrength, done: true, minutes: 40, effort: 5)]
        let r = review(sessions, extras: extras)
        let today = ReadinessCalculator.loadTrend(sessions, calibration: LoadCalibration(), extras: extras, now: sunday,
                                                  calendar: calendar)
        #expect(r.load == today)
        // 450 + 450 + 720 + the rated extra 5 × 40.
        let expected = 1820.0
        #expect(r.load.lastSevenDays == expected)
        let usual = 1620.0
        #expect(r.load.usual == usual)
    }

    @Test func laterSessionsStayOutOfAPastWeek() {
        let sessions = history + week(0) + [summary(8, effort: 9, minutes: 100)]
        let r = review(sessions, now: day(9, hour: 10))
        let total = 1620.0
        #expect(r.load.lastSevenDays == total)
        #expect(r.sessions.count == 3)
        #expect(r.totals.matches == 1)
        #expect(r.totals.trainings == 2)
        #expect(r.totals.minutes == 240)
        #expect(r.totals.meters == 24_000)
        #expect(r.totals.sprints == 9)
        #expect(r.totals.accelerations == 30)
    }

    @Test func topSpeedIsTheRobustOne() {
        var sessions = week(0)
        sessions[0].topSpeed = 11
        sessions[0].sustainedTopSpeed = 8.2
        sessions[1].sustainedTopSpeed = 8.4
        let r = review(sessions)
        let best = 8.4
        #expect(r.totals.topSpeed == best)
    }

    @Test func hardDaysAndFatigueComeFromTheLoadScreensRules() {
        let r = review(history + week(0))
        // The match is hard; 6 × 75 = 450 is under 0.65 × 720.
        #expect(r.hardDays == 1)
        let usual = 1.0
        #expect(r.usualHardDays == usual)
        #expect(r.hardDaysLine(in: .en) == "1 hard day this week · usually 1")
        let mondayMorning = Date(timeIntervalSince1970: 1_796_022_000)
        #expect(r.fatigue.at == mondayMorning)
        #expect(r.fatigue.index > 0)
        #expect(r.fatigueLine(in: .en).hasPrefix("Leftover fatigue"))
    }

    @Test func doneExtrasOfTheWeekAreCounted() {
        let extras = [ActivityLogEntry(day: day(0, hour: 9), kind: .mobility, done: true),
                      ActivityLogEntry(day: day(2, hour: 9), kind: .easyRun, done: true),
                      ActivityLogEntry(day: day(4, hour: 9), kind: .easyRun, done: false),
                      ActivityLogEntry(day: day(8, hour: 9), kind: .gymStrength, done: true)]
        #expect(review(week(0), now: day(9, hour: 10), extras: extras).extrasDone == 2)
    }

    @Test func anEmptyWeekHasNoTotals() {
        let r = review(history)
        #expect(r.sessions.isEmpty)
        #expect(r.totals.sessions == 0)
        #expect(r.totals.topSpeed == nil)
        #expect(r.totals.accelerations == nil)
        #expect(r.load.lastSevenDays == 0)
    }

    // MARK: Readiness and sleep

    @Test func readinessMorningsCountTheLightOfEachDay() {
        let ill = WellnessEntry(day: day(2), fatigue: 2, sleepQuality: 2, soreness: 3, stress: 3, mood: 2, ill: true)
        let r = review(week(0), readiness: ReadinessInput(now: sunday, wellness: [ill]))
        #expect(r.readinessDays.red == 1)
        #expect(r.readinessDays.unknown == 6)
        #expect(r.readinessDays.green + r.readinessDays.orange == 0)
    }

    @Test func sleepIsTheWeeksAverageAgainstTheUsualNight() {
        let before = (1...28).map { SleepNight(day: day(-$0), asleepSeconds: 8 * 3600) }
        let thisWeek = (0..<6).map { SleepNight(day: day($0), asleepSeconds: 7 * 3600) }
        let r = review(week(0), readiness: ReadinessInput(now: sunday, sleep: before + thisWeek))
        let average = 7.0, usual = 8.0
        #expect(r.sleep.averageHours == average)
        #expect(r.sleep.usualHours == usual)
        #expect(r.sleep.nights == 6)
        #expect(r.sleepLines(in: .en) == ["7 h 0 min a night on average (6 nights)", "usually 8 h 0 min"])
        #expect(review(week(0)).sleepLines(in: .en) == ["No sleep data this week."])
    }

    /// A day with only a nap or a broken recording (under 3 hours) is no night on Recovery or in the sleep sign,
    /// so here it neither pulls the average down nor counts as a night.
    @Test func aDayUnderThreeHoursIsNoNight() {
        let before = (1...28).map { SleepNight(day: day(-$0), asleepSeconds: 8 * 3600) }
        let thisWeek = (0..<6).map { SleepNight(day: day($0), asleepSeconds: 7.5 * 3600) }
            + [SleepNight(day: day(6), asleepSeconds: 1.5 * 3600)]
        let r = review(week(0), readiness: ReadinessInput(now: sunday, sleep: before + thisWeek))
        #expect(r.sleep.nights == 6)
        #expect(r.sleep.averageHours == 7.5)
        #expect(r.highlights.contains(.sleep(6)))
    }

    // MARK: Fitness

    @Test func steadyRunsGiveTheTrendsCardsLine() {
        func run(_ bpm: Double) -> [SteadyRun] { [SteadyRun(start: 300, seconds: 200, speedKmh: 10, heartRate: bpm, source: .strap)] }
        let earlier = [-40, -38, -36].map { summary($0, steady: run(160)) }
        let recent = [-10, 1, 3].map { summary($0, steady: run(150)) }
        let r = review(earlier + recent)
        guard case .steadyRuns(let trend) = r.fitness else {
            Issue.record("expected the steady-run trend")
            return
        }
        #expect(trend.direction == .falling)
        #expect(r.fitnessText(in: .en)?.hasPrefix("In steady runs at") == true)
        #expect(review(week(0)).fitness == nil)
    }

    // MARK: Training plan

    var planHistory: [SessionSummary] { (-6 ... -1).flatMap { week($0) } }

    @Test func aPlanWeekThatWentWellMovesOn() {
        let plan = TrainingPlan(kind: .preseason, start: monday, weeks: 5)
        let extras = [(0, ActivityKind.gymStrength), (1, .easyRun), (2, .gymStrength), (4, .easyRun), (6, .gymUpperCore)]
            .map { ActivityLogEntry(day: day($0.0, hour: 9), kind: $0.1, done: true) }
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        let r = review(planHistory + week(0), extras: extras, schedule: schedule, plan: plan)
        let gate = r.plan?.gate
        #expect(gate?.advances == true)
        #expect(r.plan?.week?.done == 5)
        #expect(r.plan?.next.weekIndex == 1)
        #expect(r.gateText(in: .en) == "You did 100 % of the plan week and your readiness held: next week moves on.")
        #expect(r.highlights.contains(.planMovesOn))
    }

    @Test func aPlanWeekWithNothingDoneRepeats() {
        let plan = TrainingPlan(kind: .preseason, start: monday, weeks: 5)
        let r = review(planHistory, plan: plan)
        #expect(r.plan?.gate?.reason == .tooLittle)
        #expect(r.gateText(in: .en) == "The plan week reached 0 % (70 % moves it on): next week repeats its level.")
        #expect(!r.highlights.contains(.planMovesOn))
    }

    @Test func aPlanStartingNextWeekHasNoGateYet() {
        let plan = TrainingPlan(kind: .preseason, start: day(7), weeks: 5)
        let r = review(planHistory + week(0), plan: plan)
        #expect(r.plan?.week == nil)
        #expect(r.plan?.gate == nil)
        #expect(r.plan?.next.weekIndex == 0)
    }

    // MARK: Next week

    @Test func nextWeekListsFixturesAndTeamSessions() {
        let fixtures = [AppCore.Fixture(kickoff: day(5, hour: 10), opponent: "FC Old", isHome: true),
                        AppCore.Fixture(kickoff: day(12, hour: 15, minute: 30), opponent: "TJ Next", isHome: false)]
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        let r = review(week(0), fixtures: fixtures, schedule: schedule)
        #expect(r.nextWeek.count == 7)
        #expect(r.nextWeek[0].day == day(7))
        #expect(r.nextWeek[1].teamSessions.count == 1)
        #expect(r.nextWeek[3].teamSessions.count == 1)
        #expect(r.nextWeek[5].fixtures.map(\.opponent) == ["TJ Next"])
        #expect(r.nextWeek.filter { !$0.isEmpty }.count == 3)
    }

    /// The week plan shows no team training while a break plan runs (`TrainingPlanner.pausesTeam`); next week's list must not
    /// send the player to one either. A friendly on the calendar still shows.
    @Test func aBreakPlanLeavesTheTeamOutOfNextWeek() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        let friendly = [AppCore.Fixture(kickoff: day(12, hour: 15), opponent: "FK Zima", isHome: true)]
        let running = TrainingPlan(kind: .seasonBreak, start: monday, weeks: 3)
        let r = review(week(0), fixtures: friendly, schedule: schedule, plan: running)
        #expect(r.nextWeek.filter { !$0.teamSessions.isEmpty }.isEmpty)
        #expect(r.nextWeek[5].fixtures.map(\.opponent) == ["FK Zima"])
        for next in r.nextWeek {
            #expect(TrainingPlanner.pausesTeam(running, today: next.day, calendar: calendar))
        }

        let endsThisWeek = TrainingPlan(kind: .seasonBreak, start: day(-7), weeks: 2)
        #expect(review(week(0), schedule: schedule, plan: endsThisWeek).nextWeek.filter { !$0.teamSessions.isEmpty }.count == 2)
        #expect(review(week(0), schedule: schedule).nextWeek.filter { !$0.teamSessions.isEmpty }.count == 2)
    }

    @Test func theManualMatchDateCountsWithoutFixtures() {
        let r = review(week(0), manual: day(11, hour: 17))
        #expect(r.nextWeek[4].manualMatch)
        #expect(r.nextWeek.filter(\.manualMatch).count == 1)
    }

    // MARK: Highlights

    @Test func highlightsFollowTheFixedOrderAndStopAtThree() {
        let sessions = (-6 ... -1).flatMap { week($0, topSpeed: 8.0, sprint: 30) } + week(0, topSpeed: 8.5, sprint: 40)
        let checkIns = (0..<7).map { WellnessEntry(day: day($0), fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4, mood: 4) }
        let r = review(sessions, readiness: ReadinessInput(now: sunday, wellness: checkIns))
        let speed = 8.5, sprint = 40.0
        #expect(r.highlights == [.topSpeed(speed), .longestSprint(sprint), .activeWeeks(7)])
        #expect(r.highlights[0].text(in: .en) == "New top speed: 30.6 km/h")
        #expect(r.highlights[2].text(in: .en) == "7 weeks in a row with football")
    }

    @Test func regularityHighlightsWithoutRecords() {
        let checkIns = (0..<7).map { WellnessEntry(day: day($0), fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4, mood: 4) }
        let nights = (0..<7).map { SleepNight(day: day($0), asleepSeconds: 7.5 * 3600) }
        let warmUps = [day(1, hour: 17), day(3, hour: 17)]
        let r = review(week(0), readiness: ReadinessInput(now: sunday, wellness: checkIns, sleep: nights), warmUps: warmUps)
        #expect(r.highlights == [.checkInEveryDay, .warmUps(2), .sleep(7)])
    }

    @Test func noHighlightForMoreLoad() {
        let heavy = week(0) + [summary(2, effort: 9, minutes: 120), summary(4, effort: 9, minutes: 120), summary(6, effort: 9, minutes: 120)]
        let r = review(history + heavy)
        #expect(r.load.isWellAbove)
        #expect(r.highlights == review(history + week(0)).highlights)
    }

    // MARK: Today card

    @Test func teaserNamesSessionsLoadAndTheUsualWeek() {
        let text = WeeklyReview.teaser(sessions: history + week(0), extras: [], calibration: LoadCalibration(), now: sunday, calendar: calendar, language: .en)
        #expect(text == "3 sessions · load 1620 · usually 1620")
        let czech = WeeklyReview.teaser(sessions: week(0), extras: [], calibration: LoadCalibration(), now: sunday, calendar: calendar, language: .cs)
        #expect(czech == "3 jednotky · zátěž 1620")
    }

    // MARK: Reminder

    let noSchedule = WeeklySchedule(sessions: [])

    @Test func reminderDefaultsToSundayEvening() {
        let minutes = WeeklyReviewReminder.minutes(on: day(6), chosen: nil, schedule: noSchedule, fixtures: [], calendar: calendar)
        #expect(minutes == 19 * 60)
    }

    @Test func reminderWaitsForALateSundaySession() {
        let team = WeeklySchedule(sessions: [TeamSession(weekday: 1, startMinutes: 17 * 60, durationMinutes: 90)])
        #expect(WeeklyReviewReminder.minutes(on: day(6), chosen: nil, schedule: team, fixtures: [], calendar: calendar) == 19 * 60 + 30)
        let evening = [AppCore.Fixture(kickoff: day(6, hour: 18), opponent: "FC Late", isHome: true)]
        #expect(WeeklyReviewReminder.minutes(on: day(6), chosen: nil, schedule: noSchedule, fixtures: evening, calendar: calendar) == 21 * 60)
        let night = [AppCore.Fixture(kickoff: day(6, hour: 20, minute: 30), opponent: "FC Night", isHome: true)]
        #expect(WeeklyReviewReminder.minutes(on: day(6), chosen: nil, schedule: noSchedule, fixtures: night, calendar: calendar) == 22 * 60)
        let morning = [AppCore.Fixture(kickoff: day(6, hour: 10), opponent: "FC Early", isHome: true)]
        #expect(WeeklyReviewReminder.minutes(on: day(6), chosen: nil, schedule: noSchedule, fixtures: morning, calendar: calendar) == 19 * 60)
    }

    /// A Sunday team session the break pauses does not happen, so the reminder does not wait for it; after the break it does.
    @Test func theReminderDoesNotWaitForATeamSessionTheBreakPauses() {
        let team = WeeklySchedule(sessions: [TeamSession(weekday: 1, startMinutes: 17 * 60, durationMinutes: 90)])
        let running = TrainingPlan(kind: .seasonBreak, start: monday, weeks: 2)
        #expect(WeeklyReviewReminder.minutes(on: day(6), chosen: nil, schedule: team, fixtures: [], plan: running, calendar: calendar)
            == 19 * 60)
        let dates = WeeklyReviewReminder.dates(now: day(6, hour: 12), chosen: nil, schedule: team, fixtures: [], plan: running,
                                               calendar: calendar)
        #expect(dates == [day(6, hour: 19), day(13, hour: 19), day(20, hour: 19, minute: 30), day(27, hour: 19, minute: 30)])
    }

    @Test func theChosenTimeWins() {
        let evening = [AppCore.Fixture(kickoff: day(6, hour: 18), opponent: "FC Late", isHome: true)]
        #expect(WeeklyReviewReminder.minutes(on: day(6), chosen: 18 * 60, schedule: noSchedule, fixtures: evening, calendar: calendar) == 18 * 60)
    }

    @Test func remindersReachFourSundaysAhead() {
        let dates = WeeklyReviewReminder.dates(now: day(6, hour: 20), chosen: nil, schedule: noSchedule, fixtures: [], calendar: calendar)
        #expect(dates == [13, 20, 27, 34].map { day($0, hour: 19) })
        let fromSaturday = WeeklyReviewReminder.dates(now: day(5, hour: 12), chosen: nil, schedule: noSchedule, fixtures: [],
                                                      calendar: calendar)
        #expect(fromSaturday.first == day(6, hour: 19))
        #expect(fromSaturday.count == 4)
    }

    // MARK: Settings

    @Test func settingsSavedBeforeTheReviewTurnTheReminderOn() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{\"onboardingDone\": true}".utf8))
        #expect(old.weeklyReviewReminder)
        #expect(old.weeklyReviewMinutes == nil)
        var settings = AppSettings()
        settings.weeklyReviewReminder = false
        settings.weeklyReviewMinutes = 20 * 60
        let copy = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(!copy.weeklyReviewReminder)
        let minutes = 20 * 60
        #expect(copy.weeklyReviewMinutes == minutes)
    }

    // MARK: Wording

    /// No injury, risk or pain wording in the review, its card, its reminder or its setting.
    @Test func noInjuryRiskOrPainWordsInAnyLanguage() {
        let forbidden = ["injur", "zraněn", "verletz", "blessure", "lesión", "kontuzj", "risk", "rizik", "risiko", "risque",
                         "riesgo", "ryzyk", "pain", "bolest", "schmerz", "douleur", "dolor", "ból", "overtrain", "přetrén",
                         "danger", "gefahr", "peligro", "niebezpie", "nebezpe"]
        for language in AppLanguage.allCases {
            let texts = LocalizationAuditTests.fields(of: L10n.weekReview(language)).values.flatMap { $0 }
            for text in texts {
                for word in forbidden {
                    #expect(!text.lowercased().contains(word), "\(language): \(text)")
                }
            }
        }
    }

    /// The reminder is scheduled ahead of time, so it carries no numbers, and nothing from the pain log.
    @Test func theReminderTextCarriesNoData() {
        for language in AppLanguage.allCases {
            let w = L10n.weekReview(language)
            let digits = (w.title + w.notificationBody).filter(\.isNumber)
            #expect(digits.isEmpty, "\(language)")
        }
    }
}

private let (i1, i2) = (Probe.ints[0], Probe.ints[1])
private let s1 = Probe.texts[0]

private func probe(_ v: String) -> [String] { [v] }
private func probe(_ f: (Int) -> String) -> [String] { [f(i1)] + Probe.counts.map(f) }
private func probe(_ f: (String) -> String) -> [String] { [f(s1)] }
private func probe(_ f: (Int, Int) -> String) -> [String] { [f(i1, i2), f(1, 4), f(2, 4), f(5, 22)] }
private func probe(_ f: (String, Int) -> String) -> [String] { [f(s1, i1)] + Probe.counts.map { f(s1, $0) } }

extension LocalizationAuditTests {
    static func fields(of s: WeekReviewStrings) -> [String: [String]] {
        [
            "title": probe(s.title), "note": probe(s.note), "sectionLoad": probe(s.sectionLoad),
            "sectionSessions": probe(s.sectionSessions), "sectionRecovery": probe(s.sectionRecovery),
            "sectionFitness": probe(s.sectionFitness), "sectionPlan": probe(s.sectionPlan), "sectionNextWeek": probe(s.sectionNextWeek),
            "sectionHighlights": probe(s.sectionHighlights), "hardDays": probe(s.hardDays), "fatigueTitle": probe(s.fatigueTitle),
            "matches": probe(s.matches), "trainings": probe(s.trainings), "minutes": probe(s.minutes), "distance": probe(s.distance),
            "sprints": probe(s.sprints), "topSpeed": probe(s.topSpeed), "accelerations": probe(s.accelerations),
            "extrasDone": probe(s.extrasDone), "noSessions": probe(s.noSessions), "readinessMornings": probe(s.readinessMornings),
            "levelGreen": probe(s.levelGreen), "levelOrange": probe(s.levelOrange), "levelRed": probe(s.levelRed),
            "levelUnknown": probe(s.levelUnknown), "sleepAverage": probe(s.sleepAverage), "sleepUsual": probe(s.sleepUsual),
            "sleepNone": probe(s.sleepNone), "gateMovesOn": probe(s.gateMovesOn), "gateTooLittle": probe(s.gateTooLittle),
            "gateRedDays": probe(s.gateRedDays), "gateEffort": probe(s.gateEffort), "nextWeekEmpty": probe(s.nextWeekEmpty),
            "matchNoOpponent": probe(s.matchNoOpponent), "openWeekPlan": probe(s.openWeekPlan),
            "highlightTopSpeed": probe(s.highlightTopSpeed), "highlightLongestSprint": probe(s.highlightLongestSprint),
            "highlightPlan": probe(s.highlightPlan), "highlightActiveWeeks": probe(s.highlightActiveWeeks),
            "highlightCheckIns": probe(s.highlightCheckIns), "highlightWarmUps": probe(s.highlightWarmUps),
            "highlightSleep": probe(s.highlightSleep), "loadValue": probe(s.loadValue), "usual": probe(s.usual),
            "notificationBody": probe(s.notificationBody), "reminderToggle": probe(s.reminderToggle),
            "reminderFollows": probe(s.reminderFollows), "reminderAutomatic": probe(s.reminderAutomatic),
            "reminderFooter": probe(s.reminderFooter),
        ]
    }
}
