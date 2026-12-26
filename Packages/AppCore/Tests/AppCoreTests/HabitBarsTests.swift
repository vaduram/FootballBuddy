@testable import AppCore
import Foundation
import Testing

struct HabitBarsTests {
    func pattern(_ metric: HabitPattern.Metric, _ with: Double?, _ without: Double?, kind: HabitPattern.Kind = .alcohol,
                 afterMatch: Bool = false) -> HabitPattern {
        HabitPattern(kind: kind, title: "", metric: metric, nightsWith: 10, nightsWithout: 30, valueWith: with, valueWithout: without,
                     text: "", afterMatch: afterMatch)
    }

    @Test func thereAreNoBarsWithoutEnoughMornings() {
        #expect(HabitBars(pattern(.sleepHours, nil, nil)) == nil)
        #expect(HabitBars(pattern(.sleepHours, 7, nil)) == nil)
    }

    @Test func hoursStartAtZeroSoASmallDifferenceLooksSmall() throws {
        let bars = try #require(HabitBars(pattern(.sleepHours, 7, 7.5), language: .en))
        #expect(bars.start == 0)
        #expect(abs(bars.with.end - 0.7) < 1e-9 && abs(bars.without.end - 0.75) < 1e-9)
        #expect(bars.with.label == "after alcohol" && bars.without.label == "without")
    }

    @Test func theHeartRateGoesUpOrDownFromTheUsual() throws {
        let bars = try #require(HabitBars(pattern(.morningHeartRate, 3, -1.5, afterMatch: true), language: .en))
        #expect(bars.start == 0.5)
        #expect(abs(bars.with.end - 0.75) < 1e-9 && abs(bars.without.end - 0.375) < 1e-9)
        #expect(bars.with.value == "+3 bpm" && bars.without.value == "−2 bpm")
        #expect(bars.with.label == "after a match with alcohol")
        #expect(bars.measure == "Next-morning heart rate against your usual")
        let wide = try #require(HabitBars(pattern(.morningHeartRate, 12, 0), language: .en))
        #expect(wide.with.end == 1 && wide.without.end == 0.5 && wide.without.value == "0 bpm")
    }

    @Test func theScalesOfTheAnswersStartAtTheirLowestAnswer() throws {
        let sleep = try #require(HabitBars(pattern(.sleepQuality, 1, 5, kind: .lateCaffeine), language: .en))
        #expect(sleep.with.end == 0 && sleep.without.end == 1)
        let checkIn = try #require(HabitBars(pattern(.checkInWithoutStress, 12, 20, kind: .outsideStress), language: .en))
        #expect(checkIn.with.end == 0.5 && checkIn.without.end == 1 && checkIn.with.value.hasSuffix("/20"))
    }

    @Test func theWeekShowsTheMostImportantThingOfEachDay() throws {
        let calendar = LoadScenario.calendar()
        // Monday 23 to Sunday 29 November 2026, seen on Saturday.
        func at(_ day: Int, _ hour: Int = 18) -> Date { calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))! }
        func played(_ day: Int, _ kind: SessionKind) -> SessionSummary {
            let record = SessionRecord(kind: kind, startDate: at(day), intervals: [ActiveInterval(period: 0, start: 0, end: 3600)])
            return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                            context: AnalysisContext(currentYear: 2026)))
        }
        let week = DateInterval(start: at(23, 0), end: at(30, 0))
        let extras = [ActivityLogEntry(day: at(23, 0), kind: .mobility, done: true), ActivityLogEntry(day: at(24, 0), kind: .gymStrength, done: true),
                      ActivityLogEntry(day: at(25, 0), kind: .cycling, done: false)]
        let days = WeekDayMark.week(week, sessions: [played(24, .training), played(26, .training), played(26, .match)], runs: [],
                                    extras: extras, now: at(28, 12), calendar: calendar)
        #expect(days.map(\.kind) == [.extra(.mobility), .training, .nothing, .match, .nothing, .nothing, .ahead])
        #expect(days.map(\.day) == (23...29).map { at($0, 0) })
    }
}
