@testable import AppCore
import Foundation
import Testing

/// The cards on Today read the same day from different rules: the day advice (DayPlanner + the pain log), the week plan
/// (ActivitySuggester), the extras library (WorkoutRules), the load target (TargetLoad), the training plan and the
/// after-training card (RecoveryNutrition). Each scenario mixes features that were reviewed one by one and checks that the
/// cards do not contradict each other. Wednesday 2 December 2026, 10:00 UTC (`AdviceWorld`).
struct TodayConsistencyTests {
    let calendar = AdviceWorld.calendar
    let now = AdviceWorld.now

    func day(_ offset: Int, hour: Int = 0) -> Date { AdviceWorld.day(offset, hour: hour) }

    /// Monday, Wednesday and Friday at 18:00 (T = 3, a divize team): today is a team day.
    var teamWeek: WeeklySchedule {
        WeeklySchedule(sessions: [2, 4, 6].map { TeamSession(weekday: $0, startMinutes: 18 * 60) })
    }

    /// A Czech winter break from the questionnaire: last match 8 November, team back on 11 January.
    var winterBreak: TrainingPlan {
        var setup = BreakPlanSetup()
        setup.lastMatch = day(-24, hour: 15)
        setup.teamStart = day(40, hour: 18)
        setup.firstMatch = day(102, hour: 15)
        setup.weekdays = [3, 5, 7]
        return BreakPlanner.plan(setup, today: day(-23), calendar: calendar)
    }

    func dayContext(schedule: WeeklySchedule, teamPaused: Bool, fixtures: [AppCore.Fixture] = [],
                    readiness: Readiness = AdviceWorld.readiness(.green)) -> DayContext {
        DayContext(today: now, fixtures: fixtures, recordedMatches: [], manualNextMatch: nil, readiness: readiness, lastNightHours: 8,
                   load: LoadTrend(lastSevenDays: 900, usual: 1000), calendar: calendar, schedule: schedule, teamPaused: teamPaused)
    }

    // MARK: A break plan pauses the team everywhere, not only in the week plan

    /// The cheap check the app reads many times agrees with the plan's own snapshot on every day around the break.
    @Test func theTeamPauseFollowsTheBreakSnapshot() {
        let template = TrainingPlan(kind: .seasonBreak, start: day(0), weeks: 3)
        let preseason = TrainingPlan(kind: .preseason, start: day(-7), weeks: 5)
        for plan in [winterBreak, template, preseason] {
            for offset in -45...60 {
                let today = day(offset, hour: 12)
                let snapshot = TrainingPlanner.snapshot(plan, today: today, teamPerWeek: 3, readiness: .green, loadWellAbove: false,
                                                        log: [], calendar: calendar, language: .en)
                let running = snapshot.isRunning && snapshot.target.teamPaused
                #expect(TrainingPlanner.pausesTeam(plan, today: today, calendar: calendar) == running, "\(plan.kind) day \(offset)")
            }
        }
        #expect(TrainingPlanner.pausesTeam(winterBreak, today: now, calendar: calendar))
        #expect(!TrainingPlanner.pausesTeam(nil, today: now, calendar: calendar))
    }

    /// The watch gets the pause as one stretch of weeks (`WatchSettings.teamPause`); it holds exactly the days `pausesTeam`
    /// pauses, from the phone's week on to the look-ahead.
    @Test func theWatchGetsTheSamePause() {
        let template = TrainingPlan(kind: .seasonBreak, start: day(0), weeks: 3)
        let openEnded = TrainingPlan(kind: .seasonBreak, start: day(-14), weeks: nil)
        let preseason = TrainingPlan(kind: .preseason, start: day(-7), weeks: 5)
        let horizon = 7 * TrainingPlanner.teamPauseLookaheadWeeks - 7
        for plan in [winterBreak, template, openEnded, preseason] {
            for from in [-45, -2, 0, 30, 60] {
                let pause = TrainingPlanner.teamPause(plan, from: day(from, hour: 12), calendar: calendar)
                for offset in from...(from + horizon) {
                    let today = day(offset, hour: 12)
                    let inPause = pause.map { today >= $0.start && today < $0.end } ?? false
                    #expect(inPause == TrainingPlanner.pausesTeam(plan, today: today, calendar: calendar),
                            "\(plan.kind) from \(from) day \(offset)")
                }
            }
        }
        #expect(TrainingPlanner.teamPause(nil, from: now, calendar: calendar) == nil)
    }

    /// During the break the week plan shows no team training; the day advice must not send the player to one.
    @Test func theDayAdviceDoesNotNameTheTeamTrainingInABreak() {
        let team = L10n.schedule(.en).reasonTeamTrainingToday(ScheduleFormat.time(minutes: 18 * 60, language: .en))
        let before = DayPlanner.advise(dayContext(schedule: teamWeek, teamPaused: false), calendar: calendar, language: .en)
        #expect(before.reasons.contains(team))

        let paused = DayPlanner.advise(dayContext(schedule: teamWeek, teamPaused: true), calendar: calendar, language: .en)
        #expect(!paused.reasons.contains(team))
        #expect(!paused.reasons.contains(L10n.load(.en).reasonTeamHardDay) && !paused.reasons.contains(L10n.load(.en).reasonTeamNormalDay))
        #expect(paused.reasons.contains(L10n.load(.en).reasonFreeDay))
        #expect(!paused.reasons.contains(L10n.load(.en).reasonNoPlanKnown))
    }

    /// The break's keep-fit weeks ask for two hard sessions; with the team's T = 3 the library used to call every interval
    /// session "carried by your team" and block it on the team's weekdays.
    @Test func theLibraryOffersTheBreaksHardSessions() {
        func planner(_ schedule: WeeklySchedule) -> WorkoutPlanner {
            WorkoutPlanner(today: now, calendar: calendar, matchDays: [], schedule: schedule, readiness: .green, lastNightHours: 8)
        }
        #expect(!planner(teamWeek).availability(.fourByFour).isAllowed)
        let paused = planner(.paused)
        #expect(paused.availability(.fourByFour).isAllowed)
        #expect(paused.availability(.heavyLegs).isAllowed)
        #expect(!paused.context(0).teamSession && paused.context(0).teamSessionsPerWeek == 0)
        #expect(WorkoutFormat.summary(paused, language: .en) == L10n.workouts(.en).hardFitsToday)
    }

    /// The load target's weekly budget counted the paused team's Friday session as still to come.
    @Test func theLoadBudgetLeavesThePausedTeamOut() {
        func target(_ schedule: WeeklySchedule) -> LoadTarget? {
            TargetLoad.plan(for: .moderate, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar,
                            context: TargetContext(memory: AdviceWorld.memory(streak: 0, fatigueIndex: 0.3),
                                                   readiness: AdviceWorld.readiness(.green), schedule: schedule, usualWeek: 1000))
        }
        #expect((target(teamWeek)?.budget?.planned ?? 0) > 0)
        #expect(target(.paused)?.budget?.planned == 0)
    }

    /// The after-training card timed the refuelling to the paused team's next training.
    @Test func theAfterTrainingCardDoesNotWaitForThePausedTeam() {
        let end = day(0, hour: 9)
        let team = RecoveryNutrition.nextSession(after: end, excluding: UUID(), sessions: [], schedule: teamWeek, fixtures: [],
                                                 manualMatch: nil, calendar: calendar)
        #expect(team?.date == day(0, hour: 18))
        let paused = RecoveryNutrition.nextSession(after: end, excluding: UUID(), sessions: [], schedule: .paused, fixtures: [],
                                                   manualMatch: nil, calendar: calendar)
        #expect(paused == nil)
    }

    // MARK: A friendly in the break keeps the days around it

    func breakWeek(fixtures: [AppCore.Fixture], today: Date) -> [PlannedDay] {
        let target = TrainingPlanner.snapshot(winterBreak, today: today, teamPerWeek: 3, readiness: .green, loadWellAbove: false,
                                              log: [], calendar: calendar, language: .en).target
        return ActivitySuggester.week(ActivityPlanContext(today: today, schedule: teamWeek, fixtures: fixtures, recordedMatches: [],
                                                          manualNextMatch: nil, available: [], readiness: .green, lastNightHours: 8,
                                                          loadWellAbove: false, log: [], plan: target),
                                      calendar: calendar, language: .en)
    }

    /// A winter indoor tournament on Friday: the break's Thursday session would land on MD-1 and Saturday's on MD+1, while
    /// the day advice says "match tomorrow" and "recovery" (WEEK_PLANNING.md §4: the rules around a match still hold).
    @Test func aFriendlyInTheBreakKeepsTheDaysAroundIt() {
        let monday = day(5)
        let free = breakWeek(fixtures: [], today: monday)
        let thursday = 3, saturday = 5, sunday = 6
        #expect(!free[thursday].suggestions.isEmpty && !free[saturday].suggestions.isEmpty)

        let friendly = AppCore.Fixture(kickoff: day(9, hour: 19), opponent: "TJ Halovka", isHome: true)
        let week = breakWeek(fixtures: [friendly], today: monday)
        #expect(week[4].isMatchDay && week[4].suggestions.isEmpty)
        #expect(week[thursday].matchDayCode == "MD-1" && week[saturday].matchDayCode == "MD+1")
        #expect(week[thursday].suggestions.allSatisfy { $0.kind == .mobility && $0.minutes <= WorkoutRules.matchMinus1MobilityMinutes })
        for suggestion in week[saturday].suggestions + week[sunday].suggestions {
            let workout = suggestion.workout.map(WorkoutCatalog.workout)
            #expect(workout?.workoutClass.isHard != true && suggestion.kind != .gymStrength && suggestion.kind != .intervals,
                    "\(suggestion.kind) on \(suggestion.day)")
        }
        #expect(week[sunday].suggestions.isEmpty)
        if week[thursday].suggestions.isEmpty { #expect(week[thursday].note == L10n.workouts(.en).blockMatchTomorrow) }
        if week[saturday].suggestions.isEmpty { #expect(week[saturday].note == L10n.workouts(.en).blockDayAfterMatch) }

        // The day advice for Thursday says the same.
        let advice = DayPlanner.advise(DayContext(today: day(8, hour: 10), fixtures: [friendly], recordedMatches: [], manualNextMatch: nil,
                                                  readiness: AdviceWorld.readiness(.green), lastNightHours: 8,
                                                  load: LoadTrend(lastSevenDays: 900, usual: 1000), calendar: calendar,
                                                  schedule: teamWeek, teamPaused: true),
                                       calendar: calendar, language: .en)
        #expect(advice.type == .activation)
    }

    @Test func breakSessionsNearAMatchFollowTheWeekPlanTable() {
        // MD-1: mobility only, 15 minutes at most.
        #expect(ActivitySuggester.nearMatch(.mobility, hard: false, minutes: 30, to: 1, since: nil) == 15)
        #expect(ActivitySuggester.nearMatch(.easyRun, hard: false, minutes: 30, to: 1, since: nil) == nil)
        // MD+1: easy swim or ride (25 min) and mobility; MD+2: a day off.
        #expect(ActivitySuggester.nearMatch(.cycling, hard: false, minutes: 40, to: nil, since: 1) == 25)
        #expect(ActivitySuggester.nearMatch(.cycling, hard: true, minutes: 30, to: nil, since: 1) == nil)
        #expect(ActivitySuggester.nearMatch(.mobility, hard: false, minutes: 20, to: nil, since: 2) == nil)
        // Strength and hard work three days from both matches; easy work two days before.
        #expect(ActivitySuggester.nearMatch(.gymStrength, hard: false, minutes: 45, to: 2, since: nil) == nil)
        #expect(ActivitySuggester.nearMatch(.gymStrength, hard: false, minutes: 45, to: 3, since: 3) == 45)
        #expect(ActivitySuggester.nearMatch(.easyRun, hard: true, minutes: 30, to: 5, since: 2) == nil)
        #expect(ActivitySuggester.nearMatch(.easyRun, hard: false, minutes: 30, to: 2, since: nil) == 30)
        #expect(ActivitySuggester.nearMatch(.intervals, hard: true, minutes: 35, to: nil, since: nil) == 35)
        for language in AppLanguage.allCases {
            #expect(!ActivitySuggester.matchNote(to: 2, since: nil, language: language).isEmpty)
        }
    }

    // MARK: A run of off mornings: no hard extras anywhere for three days

    @Test func offMorningsKeepHardExtrasOutOfTheLibraryToo() {
        let trend = ReadinessTrend(mornings: [.orange, .orange, .green, .orange, .green])
        let adjustment = TrainingAdjustment.decide(readiness: .green, trend: trend, loadWellAbove: false)
        #expect(adjustment.hardExtrasOffDays == 3)

        // A match on Sunday and no team schedule: today would be the main day; the trend takes it to moderate and says
        // "no hard extras for the next 3 days".
        let sunday = AppCore.Fixture(kickoff: day(4, hour: 15), opponent: "FK Dubina", isHome: true)
        var context = dayContext(schedule: WeeklySchedule(sessions: []), teamPaused: false, fixtures: [sunday])
        #expect(DayPlanner.advise(context, calendar: calendar, language: .en).type == .main)
        context.adjustment = adjustment
        let advice = DayPlanner.advise(context, calendar: calendar, language: .en)
        #expect(advice.type == .moderate && advice.reasons.contains(L10n.planning(.en).reasonOffMornings(3)))

        var planner = WorkoutPlanner(today: now, calendar: calendar, matchDays: [], schedule: WeeklySchedule(sessions: []),
                                     readiness: .green, lastNightHours: 8)
        #expect(planner.availability(.fourByFour).isAllowed)
        planner.hardExtrasOffDays = adjustment.hardExtrasOffDays
        for offset in 0..<3 {
            #expect(planner.availability(.fourByFour, offset: offset).block == .readinessTrend)
            #expect(planner.availability(.heavyLegs, offset: offset).block == .readinessTrend)
        }
        #expect(planner.availability(.easyRun).isAllowed)
        #expect(planner.nextDay(.fourByFour) == day(3))
        #expect(planner.status(.running) == .easyOnly)
        #expect(WorkoutFormat.summary(planner, language: .en) == L10n.workouts(.en).easyOnlyToday(L10n.planning(.en).extrasTrend))
        for language in AppLanguage.allCases {
            #expect(WorkoutFormat.block(.readinessTrend, language: language) == L10n.planning(language).extrasTrend)
        }
    }

    // MARK: Pain log and illness: "no training" means no number to aim for and no library offer

    var headKnock: PainLog {
        PainLog(entries: [PainEntry(region: .ankle, level: 2, onset: .sudden, since: day(0), recordedAt: day(0, hour: 8),
                                    flags: [.headKnock], asked: true)])
    }

    @Test func noTrainingAfterAHeadKnockOnEveryCard() {
        let log = headKnock
        let effect = log.dayEffect(now: now, calendar: calendar, language: .en)
        #expect(effect.blocksAllSuggestions)
        let advice = log.adjust(DayPlanner.advise(dayContext(schedule: teamWeek, teamPaused: false), calendar: calendar, language: .en),
                                now: now, calendar: calendar, language: .en)
        #expect(advice.reasons.contains(L10n.pain(.en).dayHeadKnock))

        // Library: it said "only easy recovery today" and showed the recovery options as blocked by that.
        let planner = WorkoutPlanner(today: now, calendar: calendar, matchDays: [], schedule: teamWeek, readiness: .green,
                                     pain: log.extrasGate(now: now, calendar: calendar))
        #expect(WorkoutFormat.summary(planner, language: .en) == L10n.mobility(.en).blockNothingToday)
        for id in WorkoutRules.painStopOptions { #expect(planner.availability(id).block == .painLogStop) }
        #expect(WorkoutFormat.block(.painLogStop, language: .cs) == L10n.mobility(.cs).blockNothingToday)

        // Load target: "Rest, or up to 30 min very easy" under "No training until a doctor or physio says you may".
        var target = TargetContext(memory: AdviceWorld.memory(streak: 0, fatigueIndex: 0.3), readiness: AdviceWorld.readiness(.green),
                                   schedule: teamWeek, usualWeek: 1000)
        #expect(TargetLoad.plan(for: advice.type, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar,
                                context: target) != nil)
        target.noTraining = true
        #expect(TargetLoad.plan(for: advice.type, readiness: .green, sessions: [], matchDays: [], now: now, calendar: calendar,
                                context: target) == nil)

        // Week plan: nothing today, and today's line says so.
        var c = ActivityPlanContext(today: now, schedule: WeeklySchedule(sessions: []), fixtures: [], recordedMatches: [],
                                    manualNextMatch: nil, available: [.mobility, .easyRun], readiness: .green, lastNightHours: 8,
                                    loadWellAbove: false, log: [])
        c.restDay = effect.ceiling
        c.painRecovery = effect.ceiling != nil
        let week = log.gate(ActivitySuggester.week(c, calendar: calendar, language: .en), now: now, calendar: calendar, language: .en)
        #expect(week.allSatisfy { $0.suggestions.isEmpty })
        #expect(week[0].note == L10n.mobility(.en).blockNothingToday)
    }

    @Test func anIllDayHasNoLoadTarget() {
        let ill = AdviceWorld.readiness(.green, ill: true)
        let advice = DayPlanner.advise(dayContext(schedule: teamWeek, teamPaused: false, readiness: ill), calendar: calendar, language: .en)
        #expect(advice.type == .recovery && advice.reasons == [L10n.readiness(.en).reasonIll])
        let context = TargetContext(memory: AdviceWorld.memory(streak: 0, fatigueIndex: 0.3), readiness: ill, schedule: teamWeek,
                                    usualWeek: 1000)
        #expect(TargetLoad.plan(for: advice.type, readiness: ill.level, sessions: [], matchDays: [], now: now, calendar: calendar,
                                context: context) == nil)
        var planner = WorkoutPlanner(today: now, calendar: calendar, matchDays: [], schedule: teamWeek, readiness: ill.level)
        planner.ill = true
        #expect(WorkoutFormat.summary(planner, language: .en) == L10n.readiness(.en).reasonIll)
    }

    /// Pain at 4/10 makes today a recovery day; the week plan blamed "your hard days" for it.
    @Test func aPainRestDaySaysThePainLogNotTheHardDays() {
        let sore = AdviceWorld.pain(5)
        let effect = sore.dayEffect(now: now, calendar: calendar, language: .en)
        #expect(effect.ceiling == .recovery && !effect.blocksAllSuggestions)
        func week(available: Set<ActivityKind>, pain: Bool) -> [PlannedDay] {
            var c = ActivityPlanContext(today: now, schedule: WeeklySchedule(sessions: []), fixtures: [], recordedMatches: [],
                                        manualNextMatch: nil, available: available, readiness: .green, lastNightHours: 8,
                                        loadWellAbove: false, log: [])
            c.restDay = .recovery
            c.painRecovery = pain
            return ActivitySuggester.week(c, calendar: calendar, language: .en)
        }
        let stop = L10n.workouts(.en).painStopMessage
        let mobility = week(available: [.mobility, .gymStrength], pain: true)[0]
        #expect(mobility.suggestions.map(\.kind) == [.mobility] && mobility.suggestions.first?.reason == stop)
        #expect(week(available: [.gymStrength], pain: true)[0].note == stop)
        // The hard-day rest call keeps its own sentence.
        #expect(week(available: [.gymStrength], pain: false)[0].note == L10n.load(.en).extrasRestDay)
        for language in AppLanguage.allCases {
            #expect(!L10n.workouts(language).painStopMessage.isEmpty)
        }
    }

    // MARK: The manual next-match date

    /// A date the player set before the club's fixtures came stays in the settings behind the fixture card. The day advice
    /// and the week plan ignore it; the after-training card took it as a match tomorrow.
    @Test func aManualDateBehindAFixtureMakesNoSecondMatch() {
        let sunday = AppCore.Fixture(kickoff: day(4, hour: 15), opponent: "FK Dubina", isHome: true)
        let staleSaturday = day(3)
        let friday = day(2)
        #expect(MatchSchedule.manualMatch(staleSaturday, fixtures: [sunday], now: friday, calendar: calendar) == nil)
        #expect(MatchSchedule.manualMatch(staleSaturday, fixtures: [], now: friday, calendar: calendar) == staleSaturday)

        let context = ActivityPlanContext(today: friday, schedule: WeeklySchedule(sessions: []), fixtures: [sunday], recordedMatches: [],
                                          manualNextMatch: staleSaturday, available: [], readiness: .green, lastNightHours: 8,
                                          loadWellAbove: false, log: [])
        #expect(!ActivitySuggester.matchDays(context, calendar: calendar).contains(staleSaturday))

        var settings = AppSettings()
        settings.birthYear = 1990
        let window = BodySessionWindow(id: UUID(), start: day(2, hour: 18), end: day(2, hour: 19))
        func card(_ manual: Date?) -> RecoveryContext {
            RecoveryNutrition.context(window: window, kind: .training, activeSeconds: 3600, effort: 6, minutesPlayed: nil, temperatureC: nil,
                                      sessions: [], schedule: WeeklySchedule(sessions: []), fixtures: [sunday], manualNextMatch: manual,
                                      readings: [], settings: settings, bedtime: nil, now: day(2, hour: 20), calendar: calendar)
        }
        #expect(card(staleSaturday).matchTomorrow)
        let fixed = card(MatchSchedule.manualMatch(staleSaturday, fixtures: [sunday], now: day(2, hour: 20), calendar: calendar))
        #expect(!fixed.matchTomorrow && fixed.matchInTwoDays)
    }

    // MARK: Day boundaries

    /// A 22:30 kickoff "ends" at 00:30. Opening the app at 00:15 to see the synced session, the day advice planned around
    /// yesterday's fixture as the next match: "Main training day. Match in -1 days: room for your hardest session."
    @Test func aLateKickoffIsYesterdaysMatchAfterMidnight() {
        let late = AppCore.Fixture(kickoff: day(-1, hour: 22).addingTimeInterval(30 * 60), opponent: "FK Noc", isHome: true)
        let nextWeek = AppCore.Fixture(kickoff: day(6, hour: 15), opponent: "FK Dubina", isHome: false)
        let quarterPast = day(0).addingTimeInterval(15 * 60)
        #expect(MatchSchedule.nextFixture([late, nextWeek], now: quarterPast, calendar: calendar)?.id == nextWeek.id)
        #expect(MatchSchedule.past([late, nextWeek], now: quarterPast, calendar: calendar).first?.id == late.id)
        // Before midnight it is still today's match.
        let elevenPM = day(-1, hour: 23)
        #expect(MatchSchedule.nextFixture([late, nextWeek], now: elevenPM, calendar: calendar)?.id == late.id)

        let context = DayContext(today: quarterPast, fixtures: [late, nextWeek], recordedMatches: [], manualNextMatch: nil,
                                 readiness: AdviceWorld.readiness(.green), lastNightHours: nil,
                                 load: LoadTrend(lastSevenDays: 900, usual: 1000), calendar: calendar)
        let advice = DayPlanner.advise(context, calendar: calendar, language: .en)
        #expect(advice.type == .recovery)
        #expect(advice.reasons.contains(L10n.strings(.en).reasonDayAfterMatch))
        #expect(!advice.reasons.contains { $0.contains("-1") })
        // An all-day fixture keeps its whole day.
        let allDay = AppCore.Fixture(kickoff: day(0), hasKickoffTime: false, opponent: "Turnaj", isHome: nil)
        #expect(MatchSchedule.nextFixture([allDay], now: day(0, hour: 20), calendar: calendar)?.id == allDay.id)
    }

    /// With the app open over midnight Today kept yesterday's cards. The system's notice comes at midnight, but also after a
    /// clock change or a new time zone: Today rebuilds only when the day it shows is another one.
    @Test func todayMovesOnOnlyWhenTheDayChanges() throws {
        var prague = Calendar(identifier: .gregorian)
        prague.timeZone = try #require(TimeZone(identifier: "Europe/Prague"))
        var newYork = prague
        newYork.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        func at(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, in calendar: Calendar) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)) ?? .distantPast
        }
        let wednesday = at(12, 2, 0, in: prague)
        #expect(DayRollover.newDay(shown: wednesday, now: at(12, 2, 23, 59, in: prague), calendar: prague) == nil)
        #expect(DayRollover.newDay(shown: wednesday, now: at(12, 3, 0, in: prague), calendar: prague) == at(12, 3, 0, in: prague))
        // Summer time starts at 2:00 on 29 March: the clock jumps, the day stays.
        #expect(DayRollover.newDay(shown: at(3, 29, 0, in: prague), now: at(3, 29, 3, 30, in: prague), calendar: prague) == nil)
        // The phone moves to New York's time zone just after midnight in Prague: it is Wednesday evening there.
        #expect(DayRollover.newDay(shown: at(12, 3, 0, in: prague), now: at(12, 3, 0, 30, in: prague), calendar: newYork)
            == at(12, 2, 0, in: newYork))
    }

    // MARK: Cards that leave

    /// A finished plan kept "Comeback · Finished" on Today for good and hid the plan the fixtures suggest next.
    @Test func aFinishedPlanLeavesTodayAWeekAfterItsEnd() {
        let comeback = TrainingPlan(kind: .comeback, start: day(-21), weeks: 3)
        func snapshot(_ today: Date) -> PlanSnapshot {
            TrainingPlanner.snapshot(comeback, today: today, teamPerWeek: 2, readiness: .green, loadWellAbove: false, log: [],
                                     calendar: calendar, language: .en)
        }
        let lastWeek = snapshot(day(-7))
        #expect(lastWeek.isRunning && lastWeek.showsOnToday)
        let weekAfter = snapshot(now)
        #expect(weekAfter.isFinished && weekAfter.showsOnToday)
        let later = snapshot(day(7))
        #expect(later.isFinished && !later.showsOnToday)
        // The fixtures can point to the next plan as soon as this one is over.
        let suggestion = TrainingPlanner.suggest(today: now, fixtures: [AppCore.Fixture(kickoff: day(4, hour: 15), opponent: "FK Dubina",
                                                                                       isHome: true)],
                                                 recordedMatches: [], lastFootball: day(-2), current: comeback, dismissed: nil,
                                                 calendar: calendar, language: .en)
        #expect(suggestion?.plan.kind == .inSeason)
    }

    // MARK: The seven days cross into the plan's next week

    /// On Saturday of a pre-season's last build week, Monday to Friday are the lighter sharpen week before the first match.
    /// The week plan used the build week's counts and lengths for them (two strength sessions, upper body, full minutes).
    @Test func theWeekPlanFollowsThePlansNextWeek() {
        let preseason = TrainingPlan(kind: .preseason, start: day(-21), weeks: 5)
        let saturday = day(3, hour: 10)
        let snapshot = TrainingPlanner.snapshot(preseason, today: saturday, teamPerWeek: 2, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en)
        let sharpen = TrainingPlanner.week(.preseason, index: 4, of: 5, teamPerWeek: 2).target
        #expect(snapshot.week.focus == .build && snapshot.target.nextWeek == sharpen && !snapshot.target.endsThisWeek)

        var c = ActivityPlanContext(today: saturday, schedule: WeeklySchedule(sessions: [], assumedPerWeek: 2), fixtures: [],
                                    recordedMatches: [], manualNextMatch: nil,
                                    available: [.gymStrength, .gymUpperCore, .easyRun, .intervals, .mobility],
                                    readiness: .green, lastNightHours: 8, loadWellAbove: false, log: [], plan: snapshot.target)
        let week = ActivitySuggester.week(c, calendar: calendar, language: .en)
        let next = week.dropFirst(2).flatMap { $0.suggestions }
        #expect(!next.isEmpty)
        #expect(!next.contains { $0.kind == .gymUpperCore })
        #expect(next.filter { $0.kind == .gymStrength }.count <= sharpen.strength)
        #expect(next.filter { $0.kind.slot == .conditioning }.count <= sharpen.conditioning)
        for suggestion in next where suggestion.kind != .mobility || suggestion.minutes != 15 {
            #expect(suggestion.minutes == sharpen.scaled(suggestion.kind.defaultMinutes), "\(suggestion.kind) \(suggestion.minutes)")
        }
        // The same days without the next week: the build week's counts and full lengths, as before.
        c.plan?.nextWeek = nil
        let old = ActivitySuggester.week(c, calendar: calendar, language: .en).dropFirst(2).flatMap { $0.suggestions }
        #expect(old.contains { $0.minutes == $0.kind.defaultMinutes && $0.kind != .mobility })

        // A taper before an important match eases both weeks.
        #expect(MatchTaper.ease(snapshot.target).nextWeek == MatchTaper.ease(sharpen))
    }

    /// A comeback in its last week: next week's days get the usual caps, and their interval session is not "your plan's".
    @Test func theDaysAfterAPlanGetTheUsualCaps() {
        let comeback = TrainingPlan(kind: .comeback, start: day(-14), weeks: 3)
        let snapshot = TrainingPlanner.snapshot(comeback, today: day(3, hour: 10), teamPerWeek: 1, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en)
        #expect(snapshot.isRunning && snapshot.target.endsThisWeek)
        #expect(snapshot.target.nextWeek == PlanWeekTarget.unplanned(teamPerWeek: 1))
        let week = ActivitySuggester.week(ActivityPlanContext(today: day(3, hour: 10), schedule: WeeklySchedule(sessions: [], assumedPerWeek: 1),
                                                              fixtures: [], recordedMatches: [], manualNextMatch: nil,
                                                              available: [.intervals, .easyRun], readiness: .green, lastNightHours: 8,
                                                              loadWellAbove: false, log: [], plan: snapshot.target),
                                          calendar: calendar, language: .en)
        let intervals = week.dropFirst(2).flatMap { $0.suggestions }.filter { $0.kind == .intervals }
        #expect(intervals.allSatisfy { $0.reason == L10n.schedule(.en).reasonIntervals })
    }
}
