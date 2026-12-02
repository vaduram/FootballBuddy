@testable import AppCore
import Foundation
import Testing

/// What the iPhone schedules (review of notifications and links from outside, 2 Dec 2026).
/// Wednesday 2 December 2026, 10:00 UTC (`AdviceWorld`).
struct PhoneReminderTests {
    let calendar = AdviceWorld.calendar
    let now = AdviceWorld.now

    func day(_ offset: Int, hour: Int = 0) -> Date { AdviceWorld.day(offset, hour: hour) }

    /// Tuesday, Wednesday and Thursday at 18:00.
    var teamWeek: WeeklySchedule {
        WeeklySchedule(sessions: [3, 4, 5].map { TeamSession(weekday: $0, startMinutes: 18 * 60) })
    }

    func warmUps(plan: TrainingPlan? = nil, restDays: [Date] = []) -> [Date] {
        FIFA11Plus.reminderDates(now: now, schedule: teamWeek, defaultHour: 9, completions: [], matchDays: [], teamDays: [],
                                 plan: plan, restDays: restDays, calendar: calendar)
    }

    // MARK: Warm-up reminders follow the break plan day by day

    /// A planned break that starts after this week: before, the app passed "paused today?" for the whole two weeks, so the
    /// team days inside the break still got "Training today? Start with the warm-up".
    @Test func aBreakThatStartsLaterSilencesOnlyItsOwnDays() {
        var setup = BreakPlanSetup()
        setup.lastMatch = day(4, hour: 15)
        setup.teamStart = day(60, hour: 18)
        let plan = BreakPlanner.plan(setup, today: now, calendar: calendar)
        #expect(!TrainingPlanner.pausesTeam(plan, today: now, calendar: calendar))
        let pausedTeamDays = (0..<14).map { day($0, hour: 16) }.filter {
            teamWeek.weekdays.contains(calendar.component(.weekday, from: $0)) && TrainingPlanner.pausesTeam(plan, today: $0, calendar: calendar)
        }
        #expect(!pausedTeamDays.isEmpty)
        let dates = warmUps(plan: plan)
        #expect(!dates.isEmpty)
        #expect(dates.allSatisfy { !TrainingPlanner.pausesTeam(plan, today: $0, calendar: calendar) })
    }

    /// A break that ends next week: the team trainings after it get their reminders again, even before the app is opened.
    @Test func trainingsAfterABreakGetTheirRemindersBack() {
        let plan = TrainingPlan(kind: .seasonBreak, start: day(-7), weeks: 2)
        #expect(TrainingPlanner.pausesTeam(plan, today: now, calendar: calendar))
        let dates = warmUps(plan: plan)
        #expect(!dates.isEmpty)
        #expect(dates.allSatisfy { $0 >= day(5) && !TrainingPlanner.pausesTeam(plan, today: $0, calendar: calendar) })
    }

    /// Today marked ill (or a pain-log emergency): Today shows no warm-up, so no reminder for one either. Tomorrow keeps its own.
    @Test func noWarmUpReminderOnADayWithoutTrainingSuggestions() {
        let all = warmUps()
        #expect(all.contains { calendar.isDate($0, inSameDayAs: now) })
        let resting = warmUps(restDays: [now])
        #expect(!resting.contains { calendar.isDate($0, inSameDayAs: now) })
        #expect(resting.contains { calendar.isDate($0, inSameDayAs: day(1)) })
    }
}
