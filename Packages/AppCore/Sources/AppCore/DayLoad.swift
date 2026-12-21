import Foundation

/// One of the last seven days on Today's load bars, training and match apart.
public struct DayLoad: Sendable, Equatable {
    public var day: Date
    public var training: Double
    public var match: Double

    public var total: Double { training + match }
}

extension ReadinessCalculator {
    /// The days of `loadTrend`'s last seven, oldest first and today last; together they make its `lastSevenDays`.
    public static func dailyLoads(_ loads: [SessionLoad], now: Date, calendar: Calendar = Trends.weekCalendar()) -> [DayLoad] {
        let today = calendar.startOfDay(for: now)
        return (0..<loadRecentDays).reversed().compactMap { back -> DayLoad? in
            guard let day = calendar.date(byAdding: .day, value: -back, to: today),
                  let next = calendar.date(byAdding: .day, value: 1, to: day) else { return nil }
            let onDay = loads.filter { $0.start >= day && $0.start < next }
            return DayLoad(day: day,
                           training: onDay.filter { $0.kind != .match }.reduce(0) { $0 + $1.load },
                           match: onDay.filter { $0.kind == .match }.reduce(0) { $0 + $1.load })
        }
    }
}
