import Foundation

extension Calendar {
    /// The Gregorian calendar in this calendar's time zone, for years, months and day numbers. The app passes the phone's
    /// own calendar, which may be another (Settings → General → Language & Region): 2026 is year 8 in the Japanese one and
    /// 2569 in the Buddhist one, and July is Tammuz or Av in the Hebrew one.
    public var gregorian: Calendar {
        guard identifier != .gregorian else { return self }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
