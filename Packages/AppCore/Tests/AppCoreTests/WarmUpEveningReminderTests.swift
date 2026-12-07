@testable import AppCore
import Foundation
import Testing

/// L13 (decided 4 Dec 2026): a team training at 09:00 or earlier gets its FIFA 11+ reminder at 20:00 the evening before, and
/// every rule reads the training's day. Europe/Prague, explicit.
struct WarmUpEveningReminderTests {
    let calendar = AdviceWorld.prague

    func at(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    func dayStart(_ month: Int, _ day: Int) -> Date { calendar.startOfDay(for: at(month, day, 12)) }

    func reminders(_ schedule: WeeklySchedule, now: Date, completions: [Date] = [], teamDays: [Date] = [],
                   plan: TrainingPlan? = nil, restDays: [Date] = []) -> [FIFA11Plus.WarmUpReminder] {
        FIFA11Plus.warmUpReminders(now: now, schedule: schedule, defaultHour: 9, completions: completions, matchDays: [],
                                   teamDays: teamDays, plan: plan, restDays: restDays, calendar: calendar, horizonDays: 7)
    }

    @Test func anEarlyTrainingIsRemindedTheEveningBefore() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 4, startMinutes: 480), TeamSession(weekday: 6, startMinutes: 1080)])
        let now = at(11, 30, 12)
        let expected = [FIFA11Plus.WarmUpReminder(trainingDay: dayStart(12, 2), date: at(12, 1, 20), eveningBefore: true),
                        FIFA11Plus.WarmUpReminder(trainingDay: dayStart(12, 4), date: at(12, 4, 16), eveningBefore: false)]
        #expect(reminders(schedule, now: now) == expected)
        let dates = FIFA11Plus.reminderDates(now: now, schedule: schedule, defaultHour: 9, completions: [], matchDays: [], teamDays: [],
                                             calendar: calendar, horizonDays: 7)
        #expect(dates == [at(12, 1, 20), at(12, 4, 16)])
    }

    @Test func nineOClockIsTheLatestEarlyStart() {
        #expect(FIFA11Plus.eveningBeforeLatestStart == 540)
        #expect(FIFA11Plus.eveningReminderMinutes == 1200)
        func date(_ m: Int?) -> Date? {
            FIFA11Plus.reminderDate(for: TeamSession(weekday: 4, startMinutes: m), on: dayStart(12, 2), defaultHour: 9, calendar: calendar)
        }
        let early: [Date?] = [date(360), date(420), date(540)]
        let expectedEarly: [Date?] = [at(12, 1, 20), at(12, 1, 20), at(12, 1, 20)]
        #expect(early == expectedEarly)
        let later: [Date?] = [date(541), date(570), date(1080), date(nil)]
        let expectedLater: [Date?] = [at(12, 2, 7, 1), at(12, 2, 7, 30), at(12, 2, 16), at(12, 2, 9)]
        #expect(later == expectedLater)
    }

    @Test func theEveningReminderGoesOnlyWhileItIsAhead() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 4, startMinutes: 480)])
        #expect(reminders(schedule, now: at(12, 1, 19)).map(\.date) == [at(12, 1, 20)])
        #expect(reminders(schedule, now: at(12, 1, 20, 30)).isEmpty)
        #expect(reminders(schedule, now: at(12, 2, 7, 30)).isEmpty)
    }

    @Test func theWeeksDoseCountsTheTrainingsWeek() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 2, startMinutes: 480), TeamSession(weekday: 7, startMinutes: 480)])
        let done = [at(11, 30, 18), at(12, 1, 18)]
        #expect(reminders(schedule, now: at(12, 3, 12), completions: done).map(\.date) == [at(12, 6, 20)])
    }

    @Test func teamLedPausedAndRestDaysAreTheTrainingsDays() {
        let teamLedSchedule = WeeklySchedule(sessions: [TeamSession(weekday: 2, startMinutes: 480), TeamSession(weekday: 1, startMinutes: 1080)])
        let led = [9, 16, 23, 30].map { dayStart(11, $0) }
        #expect(reminders(teamLedSchedule, now: at(12, 3, 12), teamDays: led).map(\.date) == [at(12, 6, 16)])

        let monday = WeeklySchedule(sessions: [TeamSession(weekday: 2, startMinutes: 480)])
        let breakPlan = TrainingPlan(kind: .seasonBreak, start: dayStart(11, 23), weeks: 2)
        let paused = TrainingPlanner.pausesTeam(breakPlan, today: at(12, 6, 20), calendar: calendar)
        #expect(paused)
        #expect(reminders(monday, now: at(12, 3, 12), plan: breakPlan).map(\.date) == [at(12, 6, 20)])

        let wednesday = WeeklySchedule(sessions: [TeamSession(weekday: 4, startMinutes: 480)])
        #expect(reminders(wednesday, now: at(12, 1, 12), restDays: [at(12, 1, 12)]).map(\.date) == [at(12, 1, 20)])
        #expect(reminders(wednesday, now: at(12, 1, 12), restDays: [at(12, 2, 6)]).isEmpty)
    }

    @Test func oneReminderAMinute() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 1320), TeamSession(weekday: 4, startMinutes: 480)])
        let result = reminders(schedule, now: at(11, 30, 12))
        #expect(result.map(\.date) == [at(12, 1, 20)])
        #expect(result.map(\.trainingDay) == [dayStart(12, 1)])
    }
}
