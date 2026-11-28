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
}
