import Foundation
import Testing
@testable import AppCore

struct ActivityLogRetentionTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func start() -> Date { calendar.date(from: DateComponents(year: 2026, month: 1, day: 5))! }

    private func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: start())! }

    @Test func lighterWeekKeepsComingAfterTheWindowPasses() {
        let workout = WorkoutID.heavyLegs.workout
        var log: [ActivityLogEntry] = []
        for week in 0..<20 {
            for offset in [1, 4] {
                let date = day(week * 7 + offset)
                log.append(ActivityLogEntry(day: date, kind: .gymStrength, done: true, workout: .heavyLegs, effort: 6))
                log = ActivityLogRetention.retained(log, now: date, calendar: calendar)
            }
        }
        for week in [3, 7, 11, 15, 19] {
            let friday = day(week * 7 + 4)
            let progress = WorkoutProgression.progress(workout, log: log, on: friday, calendar: calendar)
            #expect(progress.deloadWeek, "week \(week + 1)")
        }
        for week in [4, 8, 12, 16] {
            let progress = WorkoutProgression.progress(workout, log: log, on: day(week * 7 + 4), calendar: calendar)
            #expect(!progress.deloadWeek, "week \(week + 1)")
        }
    }

    @Test func oneHardSessionDoesNotLowerTheLevelAfterEightWeeks() {
        let workout = WorkoutID.fourByFour.workout
        var trimmed: [ActivityLogEntry] = []
        var all: [ActivityLogEntry] = []
        for week in 0..<14 {
            let date = day(week * 7 + 2)
            let entry = ActivityLogEntry(day: date, kind: .intervals, done: true, workout: .fourByFour, effort: week == 11 ? 10 : 6)
            all.append(entry)
            trimmed = ActivityLogRetention.retained(trimmed + [entry], now: date, calendar: calendar)
        }
        let on = day(14 * 7)
        let kept = WorkoutProgression.progress(workout, log: trimmed, on: on, calendar: calendar)
        let reference = WorkoutProgression.progress(workout, log: all, on: on, calendar: calendar)
        #expect(kept == reference)
        #expect(trimmed.count == 14)
    }

    @Test func dismissedAndMobilityEntriesStillExpire() {
        let old = day(0)
        let now = day(100)
        let log = [
            ActivityLogEntry(day: old, kind: .mobility, done: true),
            ActivityLogEntry(day: old, kind: .gymStrength, done: false, workout: .heavyLegs),
            ActivityLogEntry(day: old, kind: .gymStrength, done: true, workout: .heavyLegs),
            ActivityLogEntry(day: day(90), kind: .mobility, done: true),
        ]
        let kept = ActivityLogRetention.retained(log, now: now, calendar: calendar)
        #expect(kept.count == 2)
    }
}
