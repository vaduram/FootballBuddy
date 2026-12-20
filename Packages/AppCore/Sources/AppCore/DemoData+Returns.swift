import Foundation

/// Demo data for the screens of package D4a (`welcomeback`, `returnsbadge`). The plain demo history (`DemoData.library`) has no gap
/// of 14 days, so no other demo screen shows a "Welcome back" card or a Returns badge.
extension DemoData {
    /// The library with the sessions of the last 19 days taken out except today's: the first session in 24 days is today's.
    public static func returnsLibrary(_ records: [SessionRecord], now: Date, calendar: Calendar = Trends.weekCalendar()) -> [SessionRecord] {
        let today = calendar.startOfDay(for: now)
        let cutoff = calendar.date(byAdding: .day, value: -20, to: today) ?? today
        return records.filter { $0.startDate < cutoff || $0.startDate >= today }
    }

    /// The ledger with two earlier returns counted, so the badge shows a number.
    public static func returnsLedger(_ ledger: AchievementLedger, now: Date, calendar: Calendar = Trends.weekCalendar()) -> AchievementLedger {
        var copy = ledger
        let today = Days.day(now, calendar)
        copy.counted[AchievementLedger.returnsKey] = IntRanges([today - 120, today - 60])
        return copy
    }
}
