import Foundation
import Testing
@testable import AppCore

struct WeeklyDistanceChartDataTests {
    private func week(_ index: Int, training: Double = 0, match: Double = 0, run: Double = 0) -> WeekTotal {
        WeekTotal(start: Date(timeIntervalSince1970: Double(index) * 7 * 86_400), training: training, match: match, run: run)
    }

    @Test func noAverageWithoutData() {
        for weeks in [[], (0..<8).map { week($0) }] {
            let data = WeeklyDistanceChartData(weeks: weeks)
            #expect(data.average == nil)
            #expect(data.averageLabel(language: .en) == nil)
            #expect(data.segments.isEmpty)
            #expect(data.top == 1)
        }
        // A few metres would be written as 0.0 km.
        #expect(WeeklyDistanceChartData(weeks: [week(0, training: 0.02)]).average == nil)
    }

    @Test func averageStartsAtTheFirstRecordedWeek() {
        let data = WeeklyDistanceChartData(weeks: [week(0), week(1), week(2, training: 10), week(3), week(4, match: 11), week(5, run: 9)])
        #expect(data.average == 7.5)
        #expect(data.weeks.count == 4)
        #expect(data.averageLabel(language: .en) == "7.5 km")
        #expect(data.averageLabel(language: .cs) == "7,5 km")
    }

    @Test func fewRecordedWeeksStillShowFour() {
        let data = WeeklyDistanceChartData(weeks: (0..<8).map { week($0, training: $0 == 7 ? 6 : 0) })
        #expect(data.weeks.count == 4)
        #expect(data.average == 6)
    }

    @Test func coloursKeepTheirHeightAndGetAGap() {
        let data = WeeklyDistanceChartData(weeks: [week(0, training: 10, match: 8, run: 2)])
        let parts = data.segments
        #expect(parts.map(\.kind) == [.training, .match, .run])
        #expect(parts.allSatisfy { abs(($0.high - $0.low) - $0.km) < 1e-9 })
        #expect(parts[0].low == 0)
        #expect(abs(parts[1].low - parts[0].high - 0.4) < 1e-9)
        #expect(abs(parts[2].low - parts[1].high - 0.4) < 1e-9)
        #expect(data.top >= parts[2].high * 1.15 - 1e-9)
    }

    @Test func aWeekWithOneColourHasNoGap() {
        let data = WeeklyDistanceChartData(weeks: [week(0, match: 8)])
        #expect(data.segments.count == 1)
        #expect(data.segments[0].low == 0)
    }

    @Test func theFingerFindsItsWeek() {
        let data = WeeklyDistanceChartData(weeks: (0..<4).map { week($0, training: 5) })
        #expect(data.week(at: data.weeks[2].start.addingTimeInterval(3 * 86_400)) == data.weeks[2])
        #expect(data.week(at: .distantPast) == data.weeks[0])
    }
}
