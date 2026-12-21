@testable import AppCore
import Foundation
import Testing

struct DayLoadTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    /// Thursday 2026-12-17 20:00 UTC.
    let now = Date(timeIntervalSince1970: 1_797_537_600)

    func session(_ kind: SessionKind, daysBack: Int, hour: Int, load: Double) -> SessionLoad {
        let day = calendar.date(byAdding: .day, value: -daysBack, to: calendar.startOfDay(for: now))!
        let start = calendar.date(byAdding: .hour, value: hour, to: day)!
        return SessionLoad(id: UUID(), kind: kind, start: start, end: start.addingTimeInterval(3600), activeMinutes: 60,
                           load: load, source: .rated, effort: 5, heartRate: nil, mechanical: nil, highSpeedShare: nil,
                           intensity: .easy)
    }

    @Test func sevenDaysOldestFirstWithTodayLast() {
        let days = ReadinessCalculator.dailyLoads([], now: now, calendar: calendar)
        #expect(days.count == 7)
        #expect(days.last?.day == calendar.startOfDay(for: now))
        #expect(days.first?.day == calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)))
        #expect(days.allSatisfy { $0.total == 0 })
    }

    @Test func splitsMatchFromTrainingAndAddsUpToTheTrend() {
        let loads = [
            session(.training, daysBack: 0, hour: 18, load: 200),
            session(.training, daysBack: 0, hour: 7, load: 50),
            session(.match, daysBack: 3, hour: 14, load: 700),
            session(.training, daysBack: 6, hour: 0, load: 150),
            session(.training, daysBack: 7, hour: 23, load: 999),
        ]
        let days = ReadinessCalculator.dailyLoads(loads, now: now, calendar: calendar)
        #expect(days.map(\.total) == [150, 0, 0, 700, 0, 0, 250])
        #expect(days[3].match == 700 && days[3].training == 0)
        #expect(days[6].training == 250 && days[6].match == 0)
        let trend = ReadinessCalculator.loadTrend(loads: loads, activity: loads.map(\.start), now: now, calendar: calendar)
        #expect(days.reduce(0) { $0 + $1.total } == trend.lastSevenDays)
    }
}
