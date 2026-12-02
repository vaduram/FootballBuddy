import Foundation

extension Calendar {
    /// `isDate(_:inSameDayAs:)` behind a cheap check: two moments of one calendar day are less than two days apart
    /// (a day lasts at most 25 hours), so a scan over a year of daily entries does the calendar arithmetic only for
    /// the few entries next to `other`. The answer is the same; the readiness signs, the score and the Recovery
    /// charts look up a day this way many times per screen (PERFORMANCE.md).
    func isSameDay(_ date: Date, _ other: Date) -> Bool {
        abs(date.timeIntervalSince(other)) < 2 * 86_400 && isDate(date, inSameDayAs: other)
    }
}
