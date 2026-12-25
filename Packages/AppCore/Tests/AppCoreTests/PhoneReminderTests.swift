@testable import AppCore
import Foundation
import Testing

/// What the iPhone schedules and what a tap on it opens (review of notifications and links from outside, 2 Dec 2026).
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

    // MARK: A tap opens the reminder's screen

    @Test func everyReminderTheAppSchedulesNamesItsScreen() {
        let session = UUID()
        let at = day(1, hour: 16)
        #expect(PhoneReminder(identifier: PhoneReminder.checkInIdentifier) == .checkIn)
        #expect(PhoneReminder(identifier: PhoneReminder.identifier(PhoneReminder.warmUpPrefix, at: at)) == .warmUp)
        #expect(PhoneReminder(identifier: PhoneReminder.identifier(PhoneReminder.bedtimePrefix, at: at)) == .bedtime)
        #expect(PhoneReminder(identifier: PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: at)) == .weeklyReview)
        #expect(PhoneReminder(identifier: PhoneReminder.effortIdentifier(session)) == .effort(session))
        #expect(PhoneReminder(identifier: PhoneReminder.gymRestIdentifier) == .gymRest)
    }

    @Test func otherIdentifiersOpenNothing() {
        for identifier in ["", "prompt-match-1796227200", "effort-not-a-session", "something-else", "warm-up", "gym-rest-1"] {
            #expect(PhoneReminder(identifier: identifier) == nil, "\(identifier)")
        }
    }

    /// One identifier per kind and time: a rebuild replaces the request instead of adding a second one.
    @Test func aRebuildGivesTheSameIdentifiers() {
        let at = day(3, hour: 19)
        #expect(PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: at)
            == PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: at.addingTimeInterval(0.4)))
        let prefixes = [PhoneReminder.warmUpPrefix, PhoneReminder.bedtimePrefix, PhoneReminder.weeklyReviewPrefix, PhoneReminder.effortPrefix]
        for prefix in prefixes {
            #expect(!prefixes.contains { $0 != prefix && $0.hasPrefix(prefix) }, "\(prefix)")
            #expect(!PhoneReminder.checkInIdentifier.hasPrefix(prefix))
            #expect(!prefix.hasPrefix(TrainingPrompts.idPrefix))
        }
    }

    @Test func aGuidedWorkoutsEffortReminderOpensItsRating() {
        let end = day(0, hour: 9)
        let id = PhoneReminder.guidedEffortIdentifier(.fourByFour, end: end)
        #expect(id == "effort-guided-fourByFour-\(Int(end.timeIntervalSince1970))")
        #expect(id.hasPrefix(PhoneReminder.effortPrefix))
        let opened = PhoneReminder(identifier: id), expected: PhoneReminder? = .guidedEffort(.fourByFour, end: end)
        #expect(opened == expected)
        let none: PhoneReminder? = nil
        for broken in ["effort-guided-", "effort-guided-futureWorkout-1796000000", "effort-guided-fourByFour-",
                       "effort-guided-fourByFour-x", "effort-guided-1796000000"] {
            let parsed = PhoneReminder(identifier: broken)
            #expect(parsed == none, "\(broken)")
        }
    }

    // MARK: "How hard was it?" once, for the latest session

    /// Three sessions from a tournament day arrive together: one "Rate the effort of your last session", not three.
    @Test func sessionsArrivingTogetherLeaveOneEffortReminder() {
        let sessions = (0..<3).map { (id: UUID(), start: day(-1, hour: 9 + 3 * $0)) }
        var pending: [(identifier: String, start: Date?)] = []
        for session in sessions {
            let change = PhoneReminder.effortChange(pending: pending, session: session.id, start: session.start)
            pending.removeAll { change.remove.contains($0.identifier) }
            if change.add { pending.append((PhoneReminder.effortIdentifier(session.id), session.start)) }
        }
        #expect(pending.map(\.identifier) == [PhoneReminder.effortIdentifier(sessions[2].id)])
    }

    /// An older session that arrives after a newer one keeps the newer one's reminder.
    @Test func anOlderSessionDoesNotReplaceTheLatest() {
        let latest = UUID()
        let pending = [(identifier: PhoneReminder.effortIdentifier(latest), start: Optional(day(0, hour: 9)))]
        let change = PhoneReminder.effortChange(pending: pending, session: UUID(), start: day(-2, hour: 18))
        #expect(!change.add)
        #expect(change.remove.isEmpty)
    }

    @Test func otherRemindersAreNotTouched() {
        let others: [(identifier: String, start: Date?)] = [(PhoneReminder.checkInIdentifier, nil),
                                                            (PhoneReminder.identifier(PhoneReminder.bedtimePrefix, at: day(0, hour: 22)), nil)]
        let change = PhoneReminder.effortChange(pending: others, session: UUID(), start: day(0, hour: 9))
        #expect(change.add)
        #expect(change.remove.isEmpty)
    }

    /// A match without an effort, then a guided workout without one: one "How hard was it?", for what started last.
    @Test func aSessionAndAGuidedWorkoutShareOneEffortReminder() {
        let match = (id: UUID(), start: day(-1, hour: 18))
        let guided = PhoneReminder.guidedEffortIdentifier(.fourByFour, end: day(0, hour: 10))
        var pending: [(identifier: String, start: Date?)] = [(PhoneReminder.effortIdentifier(match.id), match.start)]
        let change = PhoneReminder.effortChange(pending: pending, own: guided, start: day(0, hour: 9))
        #expect(change.add)
        #expect(change.remove == [PhoneReminder.effortIdentifier(match.id)])
        pending = [(guided, day(0, hour: 9))]
        let older = PhoneReminder.effortChange(pending: pending, session: UUID(), start: day(-2, hour: 18))
        #expect(!older.add)
        #expect(older.remove.isEmpty)
    }

    // MARK: The 64 pending requests iOS keeps

    /// Apple keeps the 64 soonest pending requests of an app and drops the rest (UILocalNotification reference; an Apple
    /// engineer confirmed it for UNNotificationRequest, developer forums thread 811171). The worst case of every kind.
    @Test func theWorstCaseStaysWellUnderTheSystemLimit() {
        let monday = day(-2)
        let everyDay = WeeklySchedule(sessions: (1...7).map { TeamSession(weekday: $0, startMinutes: 20 * 60) })
        let warmUp = FIFA11Plus.reminderDates(now: monday, schedule: everyDay, defaultHour: 9, completions: [], matchDays: [],
                                              teamDays: [], calendar: calendar)
        let bedtime = SleepPlanner.reminderDates(SleepPlanner.plans(from: monday, days: SleepPlanner.reminderNights, nights: [],
                                                                    wellness: [], fixtures: [], calendar: calendar), now: monday)
        let weekly = WeeklyReviewReminder.dates(now: monday, chosen: nil, schedule: everyDay, fixtures: [], calendar: calendar)
        let checkIn = 1
        let effort = 1
        let missedDay = PhoneReminder.missedDayLimit
        let home = PhoneReminder.homeStrengthLimit
        let supplements = SupplementPlanner.reminderLimit
        let gymRest = 1
        let total = warmUp.count + bedtime.count + weekly.count + checkIn + effort + missedDay + home + supplements + gymRest
        #expect(warmUp.count == 14)
        #expect(bedtime.count == 7)
        #expect(weekly.count == 4)
        #expect(total == 56)
        // Eight stay free, so nothing is dropped when a kind gets one more.
        #expect(total <= PhoneReminder.systemLimit - 8)
    }
}
