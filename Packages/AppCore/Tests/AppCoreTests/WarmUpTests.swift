import AppCore
import Foundation
import Testing

struct WarmUpTests {
    @Test func fifteenExercisesInThreeParts() {
        #expect(FIFA11Plus.exercises.count == 15)
        #expect(FIFA11Plus.exercises.filter { $0.part == 2 }.allSatisfy { $0.levels.count == 3 })
        #expect(FIFA11Plus.minutes(beforeMatch: false) == 20)
    }

    @Test func beforeAMatchOnlyRunningParts() {
        let ids = FIFA11Plus.exercises(beforeMatch: true).map(\.id)

        #expect(ids == [1, 2, 3, 4, 5, 6, 13, 14, 15])
        #expect(FIFA11Plus.minutes(beforeMatch: true) == 10)
    }

    @Test func aSplitSessionIsOneFullSessionOnlyWithBothHalvesOnTheSameDay() {
        let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let tuesdayEvening = Date(timeIntervalSince1970: 1_795_608_000 - 86_400 + 8 * 3_600)
        let tuesdayMorning = tuesdayEvening.addingTimeInterval(-11 * 3_600)
        let wednesday = tuesdayEvening.addingTimeInterval(24 * 3_600)
        #expect(FIFA11Plus.splitSessionDone(before: [tuesdayMorning], after: [tuesdayEvening], on: tuesdayEvening, calendar: calendar))
        // Part 2 alone, or parts 1 and 3 alone, or the halves on different days: not a full session.
        #expect(!FIFA11Plus.splitSessionDone(before: [], after: [tuesdayEvening], on: tuesdayEvening, calendar: calendar))
        #expect(!FIFA11Plus.splitSessionDone(before: [tuesdayMorning], after: [], on: tuesdayEvening, calendar: calendar))
        #expect(!FIFA11Plus.splitSessionDone(before: [tuesdayMorning], after: [wednesday], on: wednesday, calendar: calendar))
        // The mode shows parts 1 and 3 in every language, like the pre-match warm-up.
        #expect(FIFA11Plus.minutes(mode: .beforeTrainingSplit) == 10)
        for language in AppLanguage.allCases {
            #expect(FIFA11Plus.exercises(mode: .beforeTrainingSplit, in: language).allSatisfy { $0.part != 2 })
        }
        // Once credited as a completion, the day counts once in the week's dose.
        #expect(FIFA11Plus.completionsThisWeek([tuesdayEvening, tuesdayMorning], now: wednesday, calendar: calendar) == 1)
    }

    @Test func levelIsClamped() {
        let plank = FIFA11Plus.exercises[6]

        #expect(plank.name(level: 0) == "Plank")
        #expect(plank.name(level: 3) == "Plank, single-leg hold")
        #expect(plank.name(level: 9) == "Plank, single-leg hold")
    }

    @Test func countsThisWeekOnly() {
        let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let wednesday = Date(timeIntervalSince1970: 1_795_608_000)
        let monday = wednesday.addingTimeInterval(-2 * 86_400)
        let lastWeek = wednesday.addingTimeInterval(-7 * 86_400)

        #expect(FIFA11Plus.completionsThisWeek([monday, lastWeek, wednesday], now: wednesday, calendar: calendar) == 2)
    }

    // Wednesday 12:00 UTC; training on Tuesday (3), Thursday (5) and Saturday (7).
    private let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    private let wednesdayNoon = Date(timeIntervalSince1970: 1_795_608_000)
    private let trainingDays: Set<Int> = [3, 5, 7]

    @Test func remindersOnTrainingDaysForTwoWeeks() {
        let dates = FIFA11Plus.reminderDates(now: wednesdayNoon, trainingDays: trainingDays, hour: 9, completions: [], calendar: calendar)

        let offsets = dates.map { ($0.timeIntervalSince(wednesdayNoon) + 3 * 3600) / 86_400 }
        let thuSatTueThuSatTue: [Double] = [1, 3, 6, 8, 10, 13]
        #expect(offsets == thuSatTueThuSatTue)
    }

    @Test func noMoreRemindersThisWeekAfterTwoWarmUps() throws {
        let done = [wednesdayNoon.addingTimeInterval(-2 * 86_400), wednesdayNoon.addingTimeInterval(-3600)]

        let dates = FIFA11Plus.reminderDates(now: wednesdayNoon, trainingDays: trainingDays, hour: 9, completions: done, calendar: calendar)

        let first = try #require(dates.first).timeIntervalSince(wednesdayNoon)
        let nextTuesday: TimeInterval = 6 * 86_400 - 3 * 3600
        #expect(dates.count == 4)
        #expect(first == nextTuesday)
    }

    @Test func todayOnlyBeforeTheReminderHour() throws {
        let morning = FIFA11Plus.reminderDates(now: wednesdayNoon, trainingDays: [4], hour: 9, completions: [], calendar: calendar)
        let afternoon = FIFA11Plus.reminderDates(now: wednesdayNoon, trainingDays: [4], hour: 17, completions: [], calendar: calendar)

        let firstMorning = try #require(morning.first).timeIntervalSince(wednesdayNoon)
        let firstAfternoon = try #require(afternoon.first).timeIntervalSince(wednesdayNoon)
        let nextWednesday: TimeInterval = 7 * 86_400 - 3 * 3600
        let todayAt17: TimeInterval = 5 * 3600
        #expect(firstMorning == nextWednesday)
        #expect(firstAfternoon == todayAt17)
        #expect(FIFA11Plus.reminderDates(now: wednesdayNoon, trainingDays: [], hour: 9, completions: [], calendar: calendar).isEmpty)
    }

    @Test func olderSettingsHaveNoTrainingDays() throws {
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))

        #expect(settings.trainingDays.isEmpty)
        #expect(!settings.warmUpReminder)
    }
}
