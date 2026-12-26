@testable import AppCore
import Foundation
import Testing

struct WeeklyDistanceFilterTests {
    private let weeks = [WeekTotal(start: Date(timeIntervalSince1970: 0), training: 4, match: 10, run: 5)]

    private func shown(_ filter: SessionFilter) -> [Double]? {
        WeeklyDistanceChartData.weeks(weeks, shownBy: filter).map { $0.map(\.total) }
    }

    @Test func theChartSumsWhatTheListShows() {
        #expect(shown(.all) == [19])
        #expect(shown(.match) == [10])
        #expect(shown(.training) == [4])
        #expect(shown(.run) == [5])
    }

    @Test func rowsWithoutKilometresHaveNoChart() {
        #expect(shown(.gym) == nil)
        #expect(shown(.other) == nil)
    }
}
