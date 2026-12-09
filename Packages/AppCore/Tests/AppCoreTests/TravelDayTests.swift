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
}
