@testable import AppCore
import Foundation
import Testing

/// Week of Monday 30 Nov 2026 (UTC): team trains Tuesday and Thursday at 18:00, last match was
/// Saturday 28 Nov, next match Saturday 5 Dec at 15:00.
struct WeeklyScheduleTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    var tueThu: WeeklySchedule {
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
    }

    var saturdayMatch: AppCore.Fixture { AppCore.Fixture(kickoff: day(5, hour: 15), opponent: "FK Dubina", isHome: true) }

    func context(today: Date? = nil, schedule: WeeklySchedule? = nil, available: Set<ActivityKind> = Set(ActivityKind.allCases),
                 readiness: ReadinessLevel = .green, night: Double? = 7.5, loadHigh: Bool = false,
                 log: [ActivityLogEntry] = []) -> ActivityPlanContext {
        ActivityPlanContext(today: today ?? day(0, hour: 8), schedule: schedule ?? tueThu, fixtures: [saturdayMatch],
                            recordedMatches: [day(-2, hour: 15)], manualNextMatch: nil, available: available,
                            readiness: readiness, lastNightHours: night, loadWellAbove: loadHigh, log: log)
    }

    func kinds(_ plan: [PlannedDay]) -> [ActivityKind?] { plan.map { $0.suggestions.first?.kind } }

    // MARK: Schedule

    @Test func olderSettingsBecomeAnUntimedSchedule() throws {
        var settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"trainingDays":[3,5]}"#.utf8))
        let schedule = settings.schedule
        #expect(schedule.weekdays == [3, 5])
        #expect(schedule.sessions.allSatisfy { $0.startMinutes == nil })
        let again = settings.schedule
        #expect(again.sessions.map(\.id) == schedule.sessions.map(\.id))
        #expect(!settings.suggestExtraActivities)
        #expect(settings.extraActivities.isEmpty)

        settings.schedule = tueThu
        #expect(settings.trainingDays == [3, 5])
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        let times = decoded.schedule.sessions.compactMap(\.startMinutes)
        #expect(times == [18 * 60, 18 * 60])
    }

    @Test func unknownActivityKindsDoNotBreakSettings() throws {
        let json = #"{"onboardingDone":true,"extraActivities":["swimming","skydiving"],"suggestExtraActivities":true}"#
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))
        #expect(settings.extraActivities == [.swimming])
        #expect(settings.suggestExtraActivities)
    }

    @Test func sessionsAreOrderedMondayFirst() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 1, startMinutes: 600), TeamSession(weekday: 3, startMinutes: 1080),
                                                 TeamSession(weekday: 3, startMinutes: 600)])
        let order = schedule.ordered.map { "\($0.weekday)-\($0.startMinutes ?? 0)" }
        #expect(order == ["3-600", "3-1080", "1-600"])
        let tuesday = schedule.sessions(on: day(1), calendar: calendar).count
        #expect(tuesday == 2)
    }

    @Test func clockTimeFollowsTheLanguage() {
        let cs = ScheduleFormat.time(minutes: 18 * 60, language: .cs)
        let de = ScheduleFormat.time(minutes: 18 * 60 + 30, language: .de)
        #expect(cs == "18:00")
        #expect(de == "18:30")
        #expect(ScheduleFormat.time(minutes: 18 * 60, language: .en).contains("6:00"))
        // The check-in reminder hour in Settings: 12-hour in English.
        let reminder = ScheduleFormat.time(minutes: 7 * 60, language: .en)
        #expect(reminder.hasPrefix("7:00") && reminder.hasSuffix("AM"), "\(reminder)")
    }

    // MARK: FIFA 11+ reminders

    @Test func warmUpRemindersComeTwoHoursBeforeTraining() throws {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: nil)])
        let dates = FIFA11Plus.reminderDates(now: day(0, hour: 8), schedule: schedule, defaultHour: 9, completions: [],
                                             calendar: calendar, horizonDays: 7)
        let first = try #require(dates.first)
        let second = try #require(dates.dropFirst().first)
        #expect(first == day(1, hour: 16))
        #expect(second == day(3, hour: 9))

        let done = [day(0, hour: 7), day(1, hour: 17)]
        let afterTwo = FIFA11Plus.reminderDates(now: day(2, hour: 8), schedule: schedule, defaultHour: 9, completions: done,
                                                calendar: calendar, horizonDays: 5)
        #expect(afterTwo.isEmpty)
    }

    // MARK: Day suggestion

    @Test func dayPlannerNamesTodaysTeamTraining() {
        let readiness = Readiness(level: .green, components: [])
        let load = LoadTrend(lastSevenDays: 0, usual: nil)
        let tuesday = DayContext(today: day(1, hour: 8), fixtures: [saturdayMatch], recordedMatches: [day(-2, hour: 15)],
                                 manualNextMatch: nil, readiness: readiness, lastNightHours: 7.5, load: load,
                                 calendar: calendar, schedule: tueThu)
        let advice = DayPlanner.advise(tuesday, calendar: calendar, language: .en)
        #expect(advice.reasons.contains { $0.hasPrefix("Team training today at") })

        let saturday = DayContext(today: day(5, hour: 8), fixtures: [saturdayMatch], recordedMatches: [],
                                  manualNextMatch: nil, readiness: readiness, lastNightHours: 7.5, load: load,
                                  calendar: calendar, schedule: WeeklySchedule(sessions: [TeamSession(weekday: 7, startMinutes: 600)]))
        let matchDay = DayPlanner.advise(saturday, calendar: calendar, language: .en)
        #expect(matchDay.type == .matchDay)
        #expect(!matchDay.reasons.contains { $0.contains("Team training") })
    }

    // MARK: Extra activities

    @Test func typicalWeekAroundASaturdayMatch() throws {
        let plan = ActivitySuggester.week(context(), calendar: calendar, language: .en)
        let expected: [ActivityKind?] = [nil, .gymStrength, .easyRun, nil, .mobility, nil, .swimming]
        #expect(kinds(plan) == expected)

        let monday = plan[0], tuesday = plan[1], friday = plan[4], saturday = plan[5], sunday = plan[6]
        let mondayNote = monday.note ?? "", mondayCode = monday.matchDayCode ?? ""
        #expect(mondayNote == L10n.schedule(.en).noteLightAfterMatch)
        #expect(mondayCode == "MD+2")
        let strength = try #require(tuesday.suggestions.first)
        #expect(strength.reason.hasPrefix("4 days before the match"))
        #expect(strength.timing == L10n.schedule(.en).timingAfterTeamTraining)
        #expect(tuesday.teamSessions.count == 1)
        let fridayMinutes = try #require(friday.suggestions.first).minutes
        #expect(fridayMinutes == 15)
        #expect(saturday.isMatchDay)
        let saturdayCode = saturday.matchDayCode ?? "", saturdayNote = saturday.note ?? ""
        #expect(saturdayCode == "MD")
        #expect(saturdayNote == L10n.schedule(.en).noteMatchDay)
        let recovery = try #require(sunday.suggestions.first)
        #expect(recovery.reason.contains("mixed"))
    }

    @Test func nothingWithoutChosenActivities() {
        let plan = ActivitySuggester.week(context(available: []), calendar: calendar, language: .en)
        #expect(plan.allSatisfy { $0.suggestions.isEmpty })
        let wednesdayNote = plan[2].note ?? ""
        #expect(wednesdayNote == L10n.schedule(.en).noteRest)
    }

    @Test func redReadinessLeavesOnlyMobilityToday() throws {
        let wednesday = context(today: day(2, hour: 8), readiness: .red)
        let plan = ActivitySuggester.week(wednesday, calendar: calendar, language: .en)
        let today = try #require(plan.first?.suggestions.first)
        #expect(today.kind == .mobility)
        #expect(today.reason == L10n.schedule(.en).reasonTodayRed)
    }

    @Test func shortNightBlocksHardWorkToday() {
        let tuesday = context(today: day(1, hour: 8), night: 5.2)
        let plan = ActivitySuggester.week(tuesday, calendar: calendar, language: .en)
        let todayHard = plan[0].suggestions.contains { $0.kind == .gymStrength || $0.kind == .intervals }
        #expect(!todayHard)
    }

    @Test func highLoadMeansNoExtraHardSession() {
        let plan = ActivitySuggester.week(context(loadHigh: true), calendar: calendar, language: .en)
        let hard = plan.flatMap(\.suggestions).filter { $0.kind == .gymStrength || $0.kind == .intervals }
        #expect(hard.isEmpty)
    }

    @Test func oneTeamSessionAddsIntervalsAndAllowsMoreStrength() {
        let single = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60)])
        let plan = ActivitySuggester.week(context(schedule: single), calendar: calendar, language: .en)
        let all = plan.flatMap(\.suggestions).map(\.kind)
        #expect(all.filter { $0 == .intervals }.count == 1)
        #expect(all.contains(.gymStrength))
        let intervalsDay = plan.first { $0.suggestions.contains { $0.kind == .intervals } }
        let code = intervalsDay?.matchDayCode ?? ""
        #expect(code == "MD-3")
    }

    @Test func doneAndDismissedCountAndDisappear() {
        let log = [ActivityLogEntry(day: day(0), kind: .gymStrength, done: true),
                   ActivityLogEntry(day: day(2), kind: .easyRun, done: false)]
        let plan = ActivitySuggester.week(context(log: log), calendar: calendar, language: .en)
        let strength = plan.flatMap(\.suggestions).filter { $0.kind == .gymStrength }
        #expect(strength.isEmpty)
        let wednesday = plan[2]
        #expect(!wednesday.suggestions.contains { $0.kind == .easyRun })
        #expect(wednesday.logged.count == 1)
        let doneMonday = plan[0].logged.first?.done ?? false
        #expect(doneMonday)
    }

    @Test func threeTeamSessionsMeanNoExtraConditioning() {
        let three = WeeklySchedule(sessions: [2, 3, 5].map { TeamSession(weekday: $0, startMinutes: 18 * 60) })
        let plan = ActivitySuggester.week(context(schedule: three), calendar: calendar, language: .en)
        let conditioning = plan.flatMap(\.suggestions).filter { [.easyRun, .intervals].contains($0.kind) }
        #expect(conditioning.isEmpty)
    }

    // MARK: Watch prompts

    @Test func watchPromptsAtTrainingAndBeforeKickOff() {
        let prompts = TrainingPrompts.plan(now: day(0, hour: 8), sessions: tueThu.sessions,
                                           matches: [WatchMatch(kickoff: day(5, hour: 15), label: "vs FK Dubina")],
                                           calendar: calendar, language: .en)
        #expect(prompts.map(\.fireDate) == [day(1, hour: 18), day(3, hour: 18), day(5, hour: 15).addingTimeInterval(-20 * 60)])
        #expect(prompts.map(\.kind) == [.training, .training, .match])
        let matchTitle = prompts.last?.title ?? ""
        #expect(matchTitle == "Match vs FK Dubina")
        #expect(Set(prompts.map(\.id)).count == 3)
    }

    @Test func startingASessionWithdrawsThePromptsOfTheNextHours() {
        let start = day(1, hour: 17)
        let pending: [(id: String, fireDate: Date?)] = [
            ("prompt-training-1", day(1, hour: 18)),
            ("prompt-match-2", day(1, hour: 21)),
            ("prompt-training-3", day(3, hour: 18)),
            ("other-reminder", day(1, hour: 18)),
            ("prompt-unknown", nil),
        ]
        #expect(TrainingPrompts.idsToWithdraw(pending: pending, sessionStart: start) == ["prompt-training-1"])
        #expect(TrainingPrompts.idsToWithdraw(pending: pending, sessionStart: day(1, hour: 18)) == ["prompt-training-1", "prompt-match-2"])
    }

    @Test func noPromptWithoutTimeOrOnAMatchDay() {
        let sessions = [TeamSession(weekday: 3, startMinutes: nil), TeamSession(weekday: 7, startMinutes: 10 * 60)]
        let prompts = TrainingPrompts.plan(now: day(0, hour: 8), sessions: sessions,
                                           matches: [WatchMatch(kickoff: day(5, hour: 15), label: nil)], calendar: calendar,
                                           language: .en)
        #expect(prompts.map(\.kind) == [.match])
    }

    @Test func aMatchDayWithoutKickOffTimeHasNoTrainingPrompt() throws {
        let saturdayTraining = [TeamSession(weekday: 7, startMinutes: 10 * 60)]
        let allDay = AppCore.Fixture(id: "m", kickoff: day(5, hour: 0), hasKickoffTime: false, opponent: "FK Dubina", isHome: true,
                             competition: nil, venue: nil, source: .calendarLink, score: nil)
        let now = day(0, hour: 8), horizon = day(14, hour: 0)

        let days = MatchSchedule.untimedMatchDays([allDay], manual: nil, now: now, horizon: horizon, calendar: calendar)
        let prompts = TrainingPrompts.plan(now: now, sessions: saturdayTraining, matches: [], matchDays: days,
                                           calendar: calendar, language: .en)
        let withoutDays = TrainingPrompts.plan(now: now, sessions: saturdayTraining, matches: [], calendar: calendar, language: .en)

        #expect(days.count == 1 && calendar.isDate(days[0], inSameDayAs: day(5, hour: 15)))
        #expect(prompts.isEmpty)
        #expect(withoutDays.count == 1)

        let manual = MatchSchedule.untimedMatchDays([], manual: calendar.startOfDay(for: day(5, hour: 0)), now: now,
                                                    horizon: horizon, calendar: calendar)
        #expect(manual.count == 1 && calendar.isDate(manual[0], inSameDayAs: day(5, hour: 15)))
        var settings = WatchSettings(settings: AppSettings(), maxHeartRate: 190)
        settings.matchDays = days
        let received = try #require(WatchSettings(context: try settings.context()))
        #expect(received.matchDays == days)
    }

    @Test func watchSettingsCarryTheScheduleAndStayCompatible() throws {
        var settings = AppSettings()
        settings.schedule = tueThu
        let sent = WatchSettings(settings: settings, maxHeartRate: 190, upcomingMatches: [WatchMatch(kickoff: day(5, hour: 15), label: nil)])
        let received = try #require(WatchSettings(context: try sent.context()))
        let sessions = received.teamSessions?.count ?? 0, matches = received.upcomingMatches?.count ?? 0
        #expect(sessions == 2)
        #expect(matches == 1)

        let old = try JSONDecoder().decode(WatchSettings.self, from: Data(#"{"maxHeartRate":190,"halfMinutes":45}"#.utf8))
        let noSessions = old.teamSessions == nil, noPause = old.teamPause == nil
        #expect(noSessions)
        #expect(noPause)
    }

    /// A break plan pauses the team (`TrainingPlanner.pausesTeam`), as the week plan shows: the watch hears it with the settings
    /// and offers no start at training time while it runs, only before a friendly's kick-off. The prompts come back in the
    /// week the break ends, and settings without the pause (no break plan, or an older phone) prompt as before.
    @Test func watchPromptsSkipTheTeamTrainingsABreakPauses() throws {
        var settings = AppSettings()
        settings.schedule = tueThu
        settings.trainingPlan = TrainingPlan(kind: .seasonBreak, start: day(0), weeks: 1)
        let friendly = WatchMatch(kickoff: day(5, hour: 15), label: nil)
        let sent = WatchSettings(settings: settings, maxHeartRate: 190, upcomingMatches: [friendly], now: day(0, hour: 8),
                                 calendar: calendar)
        let received = try #require(WatchSettings(context: try sent.context()))
        #expect(received.teamPause == DateInterval(start: day(0), end: day(7)))
        func fireDates(_ watch: WatchSettings) -> [Date] {
            TrainingPrompts.plan(now: day(0, hour: 8), sessions: watch.teamSessions ?? [], matches: watch.upcomingMatches ?? [],
                                 teamPause: watch.teamPause, calendar: calendar, horizonDays: 14, language: .en).map(\.fireDate)
        }
        let beforeKickOff = day(5, hour: 15).addingTimeInterval(-TrainingPrompts.matchLead)
        #expect(fireDates(received) == [beforeKickOff, day(8, hour: 18), day(10, hour: 18)])

        settings.trainingPlan = nil
        let noBreak = WatchSettings(settings: settings, maxHeartRate: 190, upcomingMatches: [friendly], now: day(0, hour: 8),
                                    calendar: calendar)
        #expect(noBreak.teamPause == nil)
        #expect(fireDates(noBreak) == [day(1, hour: 18), day(3, hour: 18), beforeKickOff, day(8, hour: 18), day(10, hour: 18)])
    }

    // MARK: Text

    @Test func everyLanguageHasEveryActivityAndAReasonableCzech() {
        for language in AppLanguage.allCases {
            let s = L10n.schedule(language)
            #expect(ActivityKind.allCases.allSatisfy { !s.activityTitle($0).isEmpty && !s.activityHowTo($0).isEmpty }, "\(language)")
        }
        let cs = L10n.schedule(.cs)
        #expect(cs.reasonStrengthSlot(4) == "4 dny před zápasem: obvyklé místo pro sílu ve fotbale.")
        #expect(cs.teamTraining("18:00") == "Týmový trénink 18:00")
        let pl = L10n.schedule(.pl).reasonStrengthSlot(3)
        #expect(pl.hasPrefix("3 dni"))
    }

    @Test func noInjuryPredictionClaimsInScheduleText() {
        let forbidden: [AppLanguage: [String]] = [
            .en: ["injury risk", "risk of injury", "prevents injur", "will prevent", "danger zone", "red zone", "won't get injured"],
            .cs: ["riziko zranění", "zabrání zranění", "předchází zranění", "nezraníš", "nebezpečná zóna", "červená zóna"],
            .de: ["verletzungsrisiko", "verhindert verletzungen", "gefahrenzone", "rote zone", "verletzt dich nicht"],
            .fr: ["risque de blessure", "prévient les blessures", "zone de danger", "zone rouge", "tu ne te blesseras"],
            .es: ["riesgo de lesión", "previene lesiones", "zona de peligro", "zona roja", "no te lesionarás"],
            .pl: ["ryzyko kontuzji", "zapobiega kontuzjom", "strefa zagrożenia", "czerwona strefa", "nie doznasz kontuzji"],
        ]
        for language in AppLanguage.allCases {
            let s = L10n.schedule(language)
            let text = ([s.reasonStrengthSlot(4), s.reasonStrengthNoMatch, s.timingAfterTeamTraining, s.reasonUpperCore,
                         s.reasonIntervals, s.reasonEasyAerobic, s.reasonRecovery, s.reasonMobilityDayBefore, s.reasonMobilityFree,
                         s.reasonTodayRed, s.reasonTodayOrange, s.reasonShortNight, s.reasonLoadHigh, s.noteLightAfterMatch, s.noteRest,
                         s.reasonTeamTrainingToday("18:00"), s.promptTrainingBody, s.promptMatchBody]
                        + ActivityKind.allCases.map { s.activityHowTo($0) }).joined(separator: " ").lowercased()
            for phrase in forbidden[language] ?? [] {
                #expect(!text.contains(phrase), "\(language) says \"\(phrase)\"")
            }
        }
    }
}
