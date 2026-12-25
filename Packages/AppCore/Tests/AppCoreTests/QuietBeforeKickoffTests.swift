@testable import AppCore
import Foundation
import Testing

/// Package D3a, part 3: the iPhone delivers none of its own reminders in the hour before a kickoff from the schedule.
/// Saturday 5 December 2026, kickoff 15:00 UTC.
struct QuietBeforeKickoffTests {
    let calendar = AdviceWorld.calendar
    let kickoff = AdviceWorld.calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 15))!
    let now = AdviceWorld.calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 10))!

    func at(_ hour: Int, _ minute: Int = 0, day: Int = 5) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    @Test func theHourIsQuietFromItsFirstMinuteToTheKickoff() {
        let kickoffs = [kickoff]
        #expect(!QuietBeforeKickoff.isQuiet(at(13, 59), kickoffs: kickoffs))
        #expect(QuietBeforeKickoff.isQuiet(at(14), kickoffs: kickoffs))
        #expect(QuietBeforeKickoff.isQuiet(at(14, 30), kickoffs: kickoffs))
        #expect(QuietBeforeKickoff.isQuiet(at(15), kickoffs: kickoffs))
        #expect(!QuietBeforeKickoff.isQuiet(at(15, 1), kickoffs: kickoffs))
    }

    /// For every kind of reminder: dates on both sides of the hour and inside it; none comes out inside.
    @Test func noKindOfReminderComesOutInsideTheHour() {
        let dates = [at(13, 30), at(13, 59), at(14), at(14, 20), at(14, 59), at(15), at(15, 1), at(18)]
        for kind in ReminderKind.allCases {
            let kept = QuietBeforeKickoff.apply(kind, to: dates, kickoffs: [kickoff], now: now)
            #expect(!kept.isEmpty)
            #expect(kept.allSatisfy { !QuietBeforeKickoff.isQuiet($0, kickoffs: [kickoff]) }, "\(kind): \(kept)")
            #expect(kept.contains(at(13, 30)) && kept.contains(at(15, 1)) && kept.contains(at(18)))
        }
    }

    @Test func theCheckInAndTheWarmUpMoveEarlierTheOthersAreDropped() {
        let inside = [at(14, 20)]
        for kind in [ReminderKind.checkIn, .warmUp] {
            #expect(QuietBeforeKickoff.action(for: kind) == .moveEarlier)
            #expect(QuietBeforeKickoff.apply(kind, to: inside, kickoffs: [kickoff], now: now) == [at(13, 59)])
        }
        for kind in [ReminderKind.bedtime, .weeklyReview, .plan, .effort, .homeStrength] {
            #expect(QuietBeforeKickoff.action(for: kind) == .drop)
            #expect(QuietBeforeKickoff.apply(kind, to: inside, kickoffs: [kickoff], now: now).isEmpty)
        }
    }

    @Test func warmUpRemindersKeepTheirMeaningWhenMoved() {
        let tomorrowMorning = FIFA11Plus.WarmUpReminder(trainingDay: at(0, day: 6), date: at(14, 20), eveningBefore: true)
        let other = FIFA11Plus.WarmUpReminder(trainingDay: at(0, day: 7), date: at(18, day: 6), eveningBefore: true)
        let moved = QuietBeforeKickoff.apply(warmUps: [tomorrowMorning, other], kickoffs: [kickoff], now: now)
        #expect(moved.map(\.date) == [at(13, 59), at(18, day: 6)])
        #expect(moved.first?.eveningBefore == true && moved.first?.trainingDay == at(0, day: 6))
        #expect(QuietBeforeKickoff.apply(warmUps: [tomorrowMorning], kickoffs: [], now: now) == [tomorrowMorning])
    }

    @Test func aMovedReminderThatIsNoLongerAheadIsDropped() {
        let nearly = at(13, 59)
        #expect(QuietBeforeKickoff.apply(.warmUp, to: [at(14, 20)], kickoffs: [kickoff], now: nearly).isEmpty)
        #expect(QuietBeforeKickoff.apply(.warmUp, to: [at(14, 20)], kickoffs: [kickoff], now: at(13, 58)) == [at(13, 59)])
    }

    @Test func twoMatchesCloseTogetherAndTwoRemindersMovedToOneMinute() {
        let second = at(15, 30)
        let kickoffs = [kickoff, second]
        let moved = QuietBeforeKickoff.apply(.checkIn, to: [at(15, 15)], kickoffs: kickoffs, now: now)
        #expect(moved == [at(13, 59)])
        let both = QuietBeforeKickoff.apply(.warmUp, to: [at(14, 10), at(14, 40)], kickoffs: [kickoff], now: now)
        #expect(both == [at(13, 59)])
    }

    @Test func otherDaysAndFixturesWithoutATimeChangeNothing() {
        let timed = AppCore.Fixture(kickoff: kickoff, opponent: "A", isHome: true)
        let allDay = AppCore.Fixture(kickoff: calendar.startOfDay(for: at(0, day: 6)), hasKickoffTime: false, opponent: "B", isHome: true)
        let past = AppCore.Fixture(kickoff: at(9, day: 1), opponent: "C", isHome: true)
        let kickoffs = QuietBeforeKickoff.kickoffs([timed, allDay, past], now: now)
        #expect(kickoffs == [kickoff])
        let sunday = [at(14, 20, day: 6)]
        #expect(QuietBeforeKickoff.apply(.bedtime, to: sunday, kickoffs: kickoffs, now: now) == sunday)
        #expect(QuietBeforeKickoff.apply(.warmUp, to: sunday, kickoffs: [], now: now) == sunday)
    }

    /// The reminder generators themselves: the dates they give for a week with a match, run through the rule.
    @Test func theRealGeneratorsNeverLandInsideTheHour() {
        // Training Sunday 09:00: its warm-up reminder is the evening before at 20:00; a match at 20:30 on Saturday.
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 1, startMinutes: 9 * 60)])
        let evening = calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 20, minute: 30))!
        let reminders = FIFA11Plus.reminderDates(now: now, schedule: schedule, defaultHour: 9, completions: [], matchDays: [evening],
                                                 teamDays: [], calendar: calendar)
        #expect(reminders.contains(at(20, day: 5)))
        let kept = QuietBeforeKickoff.apply(.warmUp, to: reminders, kickoffs: [evening], now: now)
        #expect(!kept.contains(at(20, day: 5)))
        #expect(kept.contains(at(19, 29, day: 5)))
        #expect(kept.allSatisfy { !QuietBeforeKickoff.isQuiet($0, kickoffs: [evening]) })

        let sundayReview = WeeklyReviewReminder.dates(now: now, chosen: 14 * 60 + 30, schedule: schedule, fixtures: [], calendar: calendar)
        let sundayMatch = calendar.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 15))!
        let reviewKept = QuietBeforeKickoff.apply(.weeklyReview, to: sundayReview, kickoffs: [sundayMatch], now: now)
        #expect(sundayReview.contains(at(14, 30, day: 6)))
        #expect(!reviewKept.contains(at(14, 30, day: 6)))
    }
}
