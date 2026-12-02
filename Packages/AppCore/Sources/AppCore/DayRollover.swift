import Foundation

/// The day Today shows while the app stays open. The system says when the calendar day may have changed (midnight, a new
/// time zone); Today rebuilds only when the day it shows is really another one, so a notice on the same day costs nothing.
public enum DayRollover {
    /// The start of the day `now` falls on, or `nil` while that is still `shown` (the start of the day Today shows).
    public static func newDay(shown: Date, now: Date, calendar: Calendar) -> Date? {
        let day = calendar.startOfDay(for: now)
        return day == shown ? nil : day
    }
}
