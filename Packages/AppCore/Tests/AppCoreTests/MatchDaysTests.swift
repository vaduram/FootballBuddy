@testable import AppCore
import Foundation
import Testing

/// One answer to "when is the next match" and "which days hold a match", fixtures and the date set by hand together.
struct MatchDaysTests {
    let calendar = AdviceWorld.prague

    func at(_ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    func fixture(_ month: Int, _ day: Int) -> AppCore.Fixture {
        AppCore.Fixture(kickoff: at(month, day, 15), opponent: "Sparta", isHome: true)
    }

    @Test func aManualMatchOnThursdayDropsThursdaysWarmUpReminder() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 1080), TeamSession(weekday: 5, startMinutes: 1080)])
        let now = at(11, 30)
        let manual = calendar.startOfDay(for: at(12, 3))
        func remindedDays(_ matchDays: [Date]) -> [Date] {
            FIFA11Plus.warmUpReminders(now: now, schedule: schedule, defaultHour: 9, completions: [], matchDays: matchDays, teamDays: [],
                                       plan: nil, restDays: [], calendar: calendar, horizonDays: 7).map(\.trainingDay)
        }
        let thursday = calendar.startOfDay(for: at(12, 3))

        #expect(remindedDays([]).contains(thursday))
        let days = MatchSchedule.matchDays(fixtures: [], recordedMatches: [], manual: manual, now: now, calendar: calendar)
        #expect(!remindedDays(days).contains(thursday))
        #expect(remindedDays(days).contains(calendar.startOfDay(for: at(12, 1))))
    }

    @Test func aManualDateInThePastIsNeitherTheNextMatchNorAMatchDay() {
        let now = at(12, 10)
        let old = calendar.startOfDay(for: at(12, 3))
        #expect(MatchSchedule.nextMatch(fixtures: [], manual: old, now: now, calendar: calendar) == nil)
        #expect(MatchSchedule.matchDays(fixtures: [], recordedMatches: [], manual: old, now: now, calendar: calendar).isEmpty)
    }

    @Test func aManualDateBehindAFixtureIsHiddenAndRecordedMatchesCount() {
        let now = at(12, 1)
        let recorded = at(11, 28, 10)
        let upcoming = fixture(12, 5)
        let manual = calendar.startOfDay(for: at(12, 3))
        let days = MatchSchedule.matchDays(fixtures: [upcoming], recordedMatches: [recorded], manual: manual, now: now, calendar: calendar)
        #expect(days == [recorded, upcoming.kickoff(in: calendar)])
        #expect(MatchSchedule.nextMatch(fixtures: [upcoming], manual: manual, now: now, calendar: calendar) == upcoming.kickoff(in: calendar))
    }

    @Test func todaysManualMatchIsAMatchDay() {
        let now = at(12, 3, 9)
        let manual = calendar.startOfDay(for: at(12, 3))
        let days = MatchSchedule.matchDays(fixtures: [], recordedMatches: [], manual: manual, now: now, calendar: calendar)
        #expect(days.map { calendar.startOfDay(for: $0) } == [manual])
    }
}
