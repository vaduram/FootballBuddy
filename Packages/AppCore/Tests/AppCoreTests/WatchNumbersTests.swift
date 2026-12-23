@testable import AppCore
import Foundation
import Testing

@Suite struct WatchNumbersTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Prague")!
        return c
    }()
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 9))! }
    private func day(_ ago: Int, hour: Int = 0) -> Date {
        calendar.date(byAdding: .hour, value: hour, to: calendar.date(byAdding: .day, value: -ago, to: calendar.startOfDay(for: now))!)!
    }

    @Test func todaysUnfinishedEnergyIsLeftOutButTodaysRunIsNot() throws {
        let built = WatchNumberBuilder.build([
            .activeEnergy: [DailyValue(day: day(1), value: 700), DailyValue(day: day(0), value: 37)],
            .strideLength: [DailyValue(day: day(0, hour: 8), value: 1.1)],
        ], today: now, calendar: calendar)

        #expect(built.first { $0.number == .activeEnergy }?.values.map(\.value) == [700])
        #expect(built.first { $0.number == .strideLength }?.values.count == 1)
    }

    @Test func aDayWithMoreMeasurementsGetsTheirMedian() {
        let built = WatchNumberBuilder.build([.strideLength: [1.0, 1.1, 1.6].map { DailyValue(day: day(2, hour: 10), value: $0) }],
                                             today: now, calendar: calendar)
        #expect(built.first?.values == [DailyValue(day: day(2), value: 1.1)])
    }

    @Test func theUsualRangeNeedsSevenDays() {
        let six = (1...6).map { DailyValue(day: day($0), value: 50) }
        #expect(WatchNumberBuilder.build([.vo2max: six], today: now, calendar: calendar).first?.usual == nil)
        let seven = six + [DailyValue(day: day(9), value: 50)]
        #expect(WatchNumberBuilder.build([.vo2max: seven], today: now, calendar: calendar).first?.usual == 49.5...50.5)
    }

    @Test func nothingMeasuredGivesNoSeries() {
        #expect(WatchNumberBuilder.build([.vo2max: [DailyValue(day: day(400), value: 50)], .heartRateRecovery: []],
                                         today: now, calendar: calendar).isEmpty)
    }

    @Test func demoDataFillsEveryNumber() {
        let built = WatchNumberBuilder.build(DemoData.watchNumbers(now: now, calendar: calendar), today: now, calendar: calendar)
        #expect(built.map(\.number) == WatchNumber.allCases)
        #expect(built.allSatisfy { $0.usual != nil })
    }

    @Test func everyNumberHasANoteInEveryLanguage() {
        for language in AppLanguage.allCases {
            let s = WatchNumberStrings.strings(language)
            #expect(Set(WatchNumber.allCases.map(s.note)).count == 4)
            #expect(WatchNumber.allCases.allSatisfy { !s.name($0).isEmpty && !s.unit($0).isEmpty })
        }
    }
}
