import Foundation
import Testing
@testable import AppCore

struct SessionMonthTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague") ?? .gmt
        return calendar
    }()

    func gym(_ year: Int, _ month: Int, _ day: Int) -> SessionListItem {
        let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast
        return .gym(GymSessionLog(date: date, request: GymSetRequest(part: .legs), exercises: []))
    }

    @Test func rowsAreGroupedByMonthInTheOrderTheyCameIn() {
        let items = [gym(2026, 12, 25), gym(2026, 12, 1), gym(2026, 11, 30), gym(2025, 12, 5)]
        let months = SessionListing.months(items, calendar: calendar)
        #expect(months.map(\.items.count) == [2, 1, 1])
        #expect(months.map { calendar.component(.month, from: $0.id) } == [12, 11, 12])
        #expect(months.first?.gym == 2)
    }

    @Test func totalsNameOneOtherKindAndFoldSeveral() {
        let month = SessionMonth(id: .distantPast, items: [gym(2026, 12, 25), gym(2026, 12, 1)])
        let gymOnly = SessionViewStrings.strings(.cs).monthTotals(month, distance: nil)
        #expect(gymOnly == "2× posilovna")
        let run = GuidedRunRecord(id: UUID(), planID: nil, workout: nil, start: month.items[0].date, seconds: 600, meters: 2000)
        let mixed = SessionMonth(id: .distantPast, items: month.items + [.run(run)])
        let folded = SessionViewStrings.strings(.en).monthTotals(mixed, distance: "2 km")
        #expect(folded == "3 other, 2 km")
        #expect(mixed.meters == 2000)
    }
}
