@testable import AppCore
import Foundation
import Testing

/// Team trainings are wall-clock times: 18:00 stays 18:00 on the Sundays the clocks change.
struct ScheduleAuditTests {
    let calendar: Calendar = {
        var c = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)
        c.locale = Locale(identifier: "en_US_POSIX")
        return c
    }()

    /// Sunday 29 March 2026 (clocks forward at 02:00) and Sunday 25 October 2026 (back at 03:00).
    var clockChangeSundays: [Date] {
        [(3, 29), (10, 25)].map { calendar.date(from: DateComponents(year: 2026, month: $0.0, day: $0.1, hour: 1))! }
    }

    func clock(_ date: Date) -> String {
        let c = calendar.dateComponents([.month, .day, .hour, .minute], from: date)
        return "\(c.month!)/\(c.day!) \(c.hour!):\(c.minute! < 10 ? "0" : "")\(c.minute!)"
    }

    let sunday = TeamSession(weekday: 1, startMinutes: 18 * 60)

    @Test func trainingStartsAtItsClockTimeWhenTheClocksChange() {
        let schedule = WeeklySchedule(sessions: [sunday])
        let starts = clockChangeSundays.map { schedule.start(of: sunday, on: $0, calendar: calendar).map(clock) }
        #expect(starts == ["3/29 18:00", "10/25 18:00"])
    }

    @Test func warmUpReminderStaysTwoHoursBeforeWhenTheClocksChange() {
        let reminders = clockChangeSundays.map { day in
            FIFA11Plus.reminderDates(now: day, schedule: WeeklySchedule(sessions: [sunday]), defaultHour: 17,
                                     completions: [], calendar: calendar, horizonDays: 1).map(clock)
        }
        #expect(reminders == [["3/29 16:00"], ["10/25 16:00"]])
    }

    @Test func watchPromptComesAtTrainingTimeWhenTheClocksChange() {
        let prompts = clockChangeSundays.map { day in
            TrainingPrompts.plan(now: day, sessions: [sunday], matches: [], calendar: calendar, horizonDays: 1, language: .en)
                .map { clock($0.fireDate) }
        }
        #expect(prompts == [["3/29 18:00"], ["10/25 18:00"]])
    }

    @Test func dayWithAMatchGetsOnlyTheMatchPrompt() {
        let monday = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 8))!
        let mondayTraining = TeamSession(weekday: 2, startMinutes: 18 * 60)
        let wednesday = TeamSession(weekday: 4, startMinutes: 17 * 60 + 30)
        let kickoff = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 19))!
        let prompts = TrainingPrompts.plan(now: monday, sessions: [mondayTraining, wednesday],
                                           matches: [WatchMatch(kickoff: kickoff, label: "vs FK Dubina")],
                                           calendar: calendar, language: .en)
        #expect(prompts.map(\.kind) == [.match, .training])
        #expect(prompts.map { clock($0.fireDate) } == ["11/30 18:40", "12/2 17:30"])
        #expect(prompts.first?.title.contains("FK Dubina") == true)
    }

    @Test func promptsInThePastOrBeyondTheHorizonAreLeftOut() {
        let evening = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 18, minute: 30))!
        let daily = (1...7).map { TeamSession(weekday: $0, startMinutes: 18 * 60) }
        let lateKickoff = calendar.date(byAdding: .day, value: 9, to: evening)!
        let prompts = TrainingPrompts.plan(now: evening, sessions: daily, matches: [WatchMatch(kickoff: lateKickoff, label: nil)],
                                           calendar: calendar, horizonDays: 7, language: .en)
        #expect(prompts.count == 6)
        #expect(prompts.allSatisfy { $0.fireDate > evening && $0.kind == .training })
    }

    /// Both clock changes fall on a Sunday, the review's own day.
    @Test func sundayReviewComesAtSevenWhenTheClocksChange() {
        let reminders = clockChangeSundays.map { day in
            WeeklyReviewReminder.dates(now: day, chosen: nil, schedule: WeeklySchedule(sessions: []), fixtures: [], calendar: calendar)
                .first.map(clock)
        }
        #expect(reminders == ["3/29 19:00", "10/25 19:00"])
    }

    /// The bedtime counts real hours of sleep before a 7:00 wake-up: the night that loses an hour asks for bed an hour
    /// earlier by the clock, the night that gains one an hour later (docs/AUTOMATION.md §6, NT4).
    @Test func bedtimeKeepsTheHoursOfSleepWhenTheClocksChange() {
        let bedtimes = clockChangeSundays.map { sunday -> String? in
            let saturday = calendar.date(byAdding: .day, value: -1, to: sunday)!
            return SleepPlanner.plan(night: saturday, nights: [], wellness: [], fixtures: [], today: saturday, calendar: calendar)
                .map { clock($0.bedtime) }
        }
        #expect(bedtimes == ["3/28 21:45", "10/24 23:45"])
    }

    @Test func atMostTwentyPromptsArePending() {
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 6))!
        let fourADay = (1...7).flatMap { day in (0..<4).map { TeamSession(weekday: day, startMinutes: (8 + 3 * $0) * 60) } }
        let prompts = TrainingPrompts.plan(now: now, sessions: fourADay, matches: [], calendar: calendar, language: .en)
        #expect(prompts.count == TrainingPrompts.maxPending)
        #expect(prompts.map(\.fireDate) == prompts.map(\.fireDate).sorted())
    }

    @Test func oldTrainingDaysKeepStableIDs() {
        let first = WeeklySchedule.fromTrainingDays([3, 5])
        let second = WeeklySchedule.fromTrainingDays([5, 3])
        #expect(first.sessions.map(\.id) == second.sessions.map(\.id))
        #expect(first.sessions.allSatisfy { $0.startMinutes == nil })
    }

    @Test func weekIsOrderedFromMonday() {
        let schedule = WeeklySchedule(sessions: [
            TeamSession(weekday: 1, startMinutes: 10 * 60), TeamSession(weekday: 4, startMinutes: 18 * 60),
            TeamSession(weekday: 2, startMinutes: nil), TeamSession(weekday: 4, startMinutes: 9 * 60),
        ])
        #expect(schedule.ordered.map { "\($0.weekday)-\($0.startMinutes ?? -1)" } == ["2--1", "4-540", "4-1080", "1-600"])
    }

    @Test func clockTimeFollowsTheLanguage() {
        let english = ScheduleFormat.time(minutes: 18 * 60 + 5, language: .en)
        let czech = ScheduleFormat.time(minutes: 18 * 60 + 5, language: .cs)
        #expect(english.hasPrefix("6:05"))
        #expect(czech == "18:05")
    }
}
