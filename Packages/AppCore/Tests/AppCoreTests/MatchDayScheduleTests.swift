@testable import AppCore
import Foundation
import Testing

/// A match on a day the team normally trains replaces that training everywhere.
/// Week of Monday 30 Nov 2026 (UTC); the team trains Tuesday and Saturday at 10:00, the match is Saturday at 15:00.
struct MatchDayScheduleTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    var tueSat: WeeklySchedule {
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 10 * 60), TeamSession(weekday: 7, startMinutes: 10 * 60)])
    }

    var saturdayMatch: AppCore.Fixture { AppCore.Fixture(kickoff: day(5, hour: 15), opponent: "FK Dubina", isHome: true) }

    @Test func weekPlanHidesTheTeamTrainingOnAMatchDay() throws {
        let context = ActivityPlanContext(today: day(0, hour: 8), schedule: tueSat, fixtures: [saturdayMatch],
                                          recordedMatches: [], manualNextMatch: nil, available: Set(ActivityKind.allCases),
                                          readiness: .green, lastNightHours: 7.5, loadWellAbove: false, log: [])
        let plan = ActivitySuggester.week(context, calendar: calendar, language: .en)
        let saturday = try #require(plan.first { calendar.isDate($0.day, inSameDayAs: day(5)) })
        #expect(saturday.isMatchDay)
        #expect(saturday.teamSessions.isEmpty)
        let tuesday = try #require(plan.first { calendar.isDate($0.day, inSameDayAs: day(1)) })
        #expect(tuesday.teamSessions.count == 1)
    }

    @Test func noLightSessionNoteOnADayWithTeamTraining() throws {
        // Match Saturday, the next one Thursday: Monday is MD+2 and has team training in this schedule.
        let monTue = WeeklySchedule(sessions: [TeamSession(weekday: 2, startMinutes: 18 * 60)])
        let context = ActivityPlanContext(today: day(0, hour: 8), schedule: monTue,
                                          fixtures: [AppCore.Fixture(kickoff: day(3, hour: 15), opponent: "FK Dubina", isHome: true)],
                                          recordedMatches: [day(-2, hour: 15)], manualNextMatch: nil, available: [],
                                          readiness: .green, lastNightHours: 7.5, loadWellAbove: false, log: [])
        let plan = ActivitySuggester.week(context, calendar: calendar, language: .en)
        let monday = try #require(plan.first)
        #expect(monday.teamSessions.count == 1)
        #expect(monday.note != L10n.schedule(.en).noteLightAfterMatch)
    }

    @Test func noTeamTrainingReasonAfterAMatchPlayedToday() {
        let readiness = Readiness(level: .green, components: [])
        let load = LoadTrend(lastSevenDays: 0, usual: nil)
        let saturdayEvening = DayContext(today: day(5, hour: 19), fixtures: [saturdayMatch], recordedMatches: [day(5, hour: 15)],
                                         manualNextMatch: nil, readiness: readiness, lastNightHours: 7.5, load: load,
                                         calendar: calendar, schedule: tueSat)
        let advice = DayPlanner.advise(saturdayEvening, calendar: calendar, language: .en)
        #expect(advice.type == .recovery)
        #expect(!advice.reasons.contains { $0.contains("Team training") })
    }

    @Test func noWarmUpReminderBeforeATrainingThatAMatchReplaces() {
        let all = FIFA11Plus.reminderDates(now: day(0, hour: 8), schedule: tueSat, defaultHour: 9, completions: [],
                                           calendar: calendar, horizonDays: 7)
        #expect(all == [day(1, hour: 8), day(5, hour: 8)])
        let withMatch = FIFA11Plus.reminderDates(now: day(0, hour: 8), schedule: tueSat, defaultHour: 9, completions: [],
                                                 matchDays: [saturdayMatch.kickoff], calendar: calendar, horizonDays: 7)
        #expect(withMatch == [day(1, hour: 8)])
    }
}
