import Foundation
import Testing
@testable import AppCore

/// Stored days after a flight (P9, P10, docs/CALENDAR.md): a day stamped at midnight in one time zone is read at noon in
/// another. Every calendar names its zone, so nothing depends on the machine's (UTC on ci-core).
struct TravelDayTests {
    static func zone(_ identifier: String) -> Calendar { Trends.weekCalendar(timeZone: TimeZone(identifier: identifier)!) }
    static let prague = zone("Europe/Prague")
    static let london = zone("Europe/London")
    static let newYork = zone("America/New_York")
    /// Prague ↔ London (1 h) and Prague ↔ New York (6 h; 5 h in the weeks between the American and European clock changes).
    static let flights: [(from: Calendar, to: Calendar)] = [(prague, london), (london, prague), (prague, newYork), (newYork, prague)]
    /// The days the clocks change in Europe in 2026 (29 March, 25 October), the days around them and an ordinary Friday.
    static let days: [(year: Int, month: Int, day: Int)] = [(2026, 3, 28), (2026, 3, 29), (2026, 3, 30), (2026, 10, 24),
                                                            (2026, 10, 25), (2026, 10, 26), (2026, 12, 4)]

    static func midnight(_ year: Int, _ month: Int, _ day: Int, _ calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    static func at(_ year: Int, _ month: Int, _ day: Int, hour: Int, minute: Int = 0, in calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    static func name(_ from: Calendar, _ to: Calendar, _ day: (year: Int, month: Int, day: Int)) -> String {
        "\(from.timeZone.identifier) → \(to.timeZone.identifier), \(day.year)-\(day.month)-\(day.day)"
    }

    @Test func aStoredDayKeepsItsDayAfterAFlight() {
        for (from, to) in Self.flights {
            for d in Self.days {
                let label = Self.name(from, to, d)
                let stamp = Self.midnight(d.year, d.month, d.day, from)
                let here = Self.midnight(d.year, d.month, d.day, to)
                #expect(to.storedDay(stamp) == here, "\(label)")
                #expect(to.isStoredDay(stamp, sameDayAs: Self.at(d.year, d.month, d.day, hour: 0, minute: 30, in: to)), "\(label)")
                #expect(to.isStoredDay(stamp, sameDayAs: Self.at(d.year, d.month, d.day, hour: 23, minute: 30, in: to)), "\(label)")
                #expect(!to.isStoredDay(stamp, sameDayAs: here.addingTimeInterval(-30 * 60)), "\(label)")
                #expect(Days.stampDay(stamp, to) == Days.day(here, to), "\(label)")
                // At home the reading changes nothing.
                #expect(from.storedDay(stamp) == stamp, "\(label)")
            }
        }
    }

    /// A check-in made in Prague counts as today's in London and New York: Today does not ask again.
    @Test func todaysCheckInFromPragueIsTodaysAfterAFlightWest() {
        let entry = WellnessEntry(day: Self.midnight(2026, 12, 4, Self.prague), fatigue: 4, sleepQuality: 4, soreness: 4, stress: 4,
                                  mood: 4)
        for (zone, hour) in [(Self.london, 18), (Self.newYork, 8)] {
            let now = Self.at(2026, 12, 4, hour: hour, in: zone)
            let readiness = ReadinessCalculator.evaluate(ReadinessInput(now: now, wellness: [entry]), calendar: zone, language: .en)
            #expect(!readiness.provisional, "\(zone.timeZone.identifier)")
        }
        // The evening before in New York is still the day before.
        let evening = Self.at(2026, 12, 3, hour: 20, in: Self.newYork)
        let before = ReadinessCalculator.evaluate(ReadinessInput(now: evening, wellness: [entry]), calendar: Self.newYork, language: .en)
        #expect(before.provisional)
    }

    @Test func lastNightAndThisMorningsHRVFollowThePlayer() {
        let expected: Double? = 7.5
        for (from, to) in Self.flights {
            for d in Self.days {
                let label = Self.name(from, to, d)
                let night = SleepNight(day: Self.midnight(d.year, d.month, d.day, from), asleepSeconds: 7.5 * 3600)
                let hours = ReadinessCalculator.lastNightHours([night], on: Self.at(d.year, d.month, d.day, hour: 8, in: to), calendar: to)
                #expect(hours == expected, "\(label)")
                let hrv = DailyValue(day: Self.midnight(d.year, d.month, d.day, from), value: 4.2)
                let recent = ReadinessCalculator.hrvWindows(day: Self.midnight(d.year, d.month, d.day, to), values: [hrv], calendar: to).recent
                #expect(recent.count == 1, "\(label)")
            }
        }
    }

    @Test func anImportantMatchStaysImportantAfterAFlight() {
        let important = [Self.midnight(2026, 12, 12, Self.prague)]
        #expect(MatchTaper.isImportant(Self.midnight(2026, 12, 12, Self.london), important: important, calendar: Self.london))
        #expect(MatchTaper.isImportant(Self.at(2026, 12, 12, hour: 15, in: Self.newYork), important: important, calendar: Self.newYork))
        #expect(!MatchTaper.isImportant(Self.midnight(2026, 12, 11, Self.london), important: important, calendar: Self.london))
        #expect(!MatchTaper.isImportant(Self.at(2026, 12, 11, hour: 20, in: Self.newYork), important: important, calendar: Self.newYork))
    }

    @Test func anAllDayFixtureStaysOnItsDayUntilTheFeedRefreshes() {
        let fixture = AppCore.Fixture(kickoff: Self.midnight(2026, 12, 12, Self.prague), hasKickoffTime: false, opponent: "FK Dubina",
                                      isHome: true)
        for zone in [Self.london, Self.newYork] {
            let label = zone.timeZone.identifier
            let matchDay = Self.midnight(2026, 12, 12, zone)
            #expect(fixture.kickoff(in: zone) == matchDay, "\(label)")
            #expect(!MatchSchedule.isOver(fixture, now: Self.at(2026, 12, 12, hour: 21, in: zone), calendar: zone), "\(label)")
            #expect(MatchSchedule.isOver(fixture, now: Self.at(2026, 12, 13, hour: 0, minute: 30, in: zone), calendar: zone), "\(label)")
            let expected: Date? = matchDay
            let next = MatchSchedule.nextMatch(fixtures: [fixture], manual: nil, now: Self.at(2026, 12, 10, hour: 9, in: zone), calendar: zone)
            #expect(next == expected, "\(label)")
            #expect(ReadinessSnapshot.NextMatch(fixture).date(in: zone) == matchDay, "\(label)")
            var snapshot = ReadinessSnapshot.sample(now: Self.at(2026, 12, 10, hour: 9, in: zone))
            snapshot.nextMatch = ReadinessSnapshot.NextMatch(fixture)
            snapshot.followingMatch = nil
            let two: Int? = 2
            #expect(snapshot.daysToNextMatch(now: Self.at(2026, 12, 10, hour: 9, in: zone), calendar: zone) == two, "\(label)")
        }
        let timed = AppCore.Fixture(kickoff: Self.at(2026, 12, 12, hour: 15, in: Self.prague), opponent: "FK Dubina", isHome: true)
        #expect(timed.kickoff(in: Self.newYork) == timed.kickoff)
    }

    @Test func theManualMatchDateStaysOnItsDay() {
        let manual = Self.midnight(2026, 12, 12, Self.prague)
        #expect(!MatchSchedule.hasClockTime(manual))
        for zone in [Self.london, Self.newYork] {
            let label = zone.timeZone.identifier
            let now = Self.at(2026, 12, 10, hour: 9, in: zone)
            let expected: Date? = Self.midnight(2026, 12, 12, zone)
            #expect(MatchSchedule.manualMatch(manual, fixtures: [], now: now, calendar: zone) == expected, "\(label)")
            #expect(MatchSchedule.nextMatch(fixtures: [], manual: manual, now: now, calendar: zone) == expected, "\(label)")
            let context = ActivityPlanContext(today: now, schedule: WeeklySchedule(sessions: []), fixtures: [], recordedMatches: [],
                                              manualNextMatch: manual, available: [], readiness: .green, lastNightHours: 8,
                                              loadWellAbove: false, log: [])
            #expect(ActivitySuggester.matchDays(context, calendar: zone) == [Self.midnight(2026, 12, 12, zone)], "\(label)")
        }
        // A date saved with a clock time (older versions) stays that moment.
        let timed = Self.at(2026, 12, 12, hour: 15, in: Self.prague).addingTimeInterval(0.25)
        #expect(MatchSchedule.hasClockTime(timed))
        #expect(MatchSchedule.manualDate(timed, calendar: Self.london) == timed)
    }

    @Test func doneOnAPlannedDayKeepsItsDayAndALoggedWorkoutItsMoment() {
        for (from, to) in Self.flights {
            for d in Self.days {
                let done = ActivityLogEntry(day: Self.midnight(d.year, d.month, d.day, from), kind: .mobility, done: true)
                #expect(done.day(in: to) == Self.midnight(d.year, d.month, d.day, to), "\(Self.name(from, to, d))")
            }
        }
        let workout = ActivityLogEntry(day: Self.at(2026, 12, 3, hour: 19, minute: 30, in: Self.prague).addingTimeInterval(0.25),
                                       kind: .gymStrength, done: true, minutes: 45, effort: 6)
        #expect(workout.day(in: Self.newYork) == workout.day)
        // A backup made in Prague merges with the phone's entry for the same day in London.
        let phone = [ActivityLogEntry(day: Self.midnight(2026, 12, 3, Self.london), kind: .mobility, done: true)]
        let other = [ActivityLogEntry(day: Self.midnight(2026, 12, 3, Self.prague), kind: .mobility, done: true)]
        #expect(BackupMerge.mergeActivityLog(phone: phone, other: other, calendar: Self.london).count == 1)
    }

    /// The team led the warm-up on the last four Tuesdays, saved in one zone: the weekday stays Tuesday in the other.
    @Test func teamLedWarmUpsKeepTheirWeekdayAfterAFlight() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60)])
        for (from, to) in Self.flights {
            let teamDays = [10, 17, 24].map { Self.midnight(2026, 11, $0, from) } + [Self.midnight(2026, 12, 1, from)]
            let led = FIFA11Plus.teamLedWeekdays(schedule: schedule, teamDays: teamDays, now: Self.at(2026, 12, 2, hour: 10, in: to),
                                                 calendar: to)
            #expect(led == [3], "\(from.timeZone.identifier) → \(to.timeZone.identifier)")
        }
    }

    @Test func aPlanStaysInItsWeekAfterAFlight() {
        // A plain break template as `TrainingPlanner.suggest` starts it: Monday 30 November 2026, midnight in Prague.
        let plan = TrainingPlan(kind: .seasonBreak, start: Self.midnight(2026, 11, 30, Self.prague), weeks: 1)
        for zone in [Self.london, Self.newYork] {
            let label = zone.timeZone.identifier
            #expect(plan.startWeek(zone) == Self.midnight(2026, 11, 30, zone), "\(label)")
            #expect(TrainingPlanner.pausesTeam(plan, today: Self.at(2026, 12, 6, hour: 20, in: zone), calendar: zone), "\(label)")
            #expect(!TrainingPlanner.pausesTeam(plan, today: Self.at(2026, 12, 7, hour: 9, in: zone), calendar: zone), "\(label)")
        }
        // `BreakPlanner` stores a break's start at noon; a start the player set to "now" is a moment (here a Sunday afternoon).
        let noon = TrainingPlan(kind: .seasonBreak, start: Self.at(2026, 11, 30, hour: 12, in: Self.prague), weeks: 4)
        #expect(noon.startWeek(Self.newYork) == Self.midnight(2026, 11, 30, Self.newYork))
        #expect(noon.startWeek(Self.prague) == Self.midnight(2026, 11, 30, Self.prague))
        let sunday = TrainingPlan(kind: .preseason, start: Self.at(2026, 12, 6, hour: 15, in: Self.prague).addingTimeInterval(0.4), weeks: 5)
        #expect(sunday.startWeek(Self.prague) == Self.midnight(2026, 11, 30, Self.prague))
    }
}
