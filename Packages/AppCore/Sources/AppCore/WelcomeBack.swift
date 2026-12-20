import Foundation

// "Welcome back" after a break, the Returns badge and the season goal (package D4a, docs/research/ACHIEVEMENTS.md "Returns").
// None of it changes a training or load number: the break plan and the comeback suggestion stay where they are.

/// What counts as a return, for the "Welcome back" card and the Returns badge alike.
///
/// A session is a recorded or logged training, match or test (a `SessionSummary`), the same thing the comeback suggestion
/// (`TrainingPlanner.suggest`, `lastFootball`) looks at; extras in the activity log do not count. A return is a session with
/// `gapDays` or more days without any session before it, so its day is more than `gapDays` after the day of the session before:
/// a match every second weekend (14 days apart, 13 days without a session) is not a return. The first session ever is not one.
public enum Returns {
    /// The report's 14 days of a pause (chapter 4.6), the same number as the comeback suggestion (`TrainingPlanner.comebackDays`),
    /// which appears on the 14th day without football.
    public static let gapDays = TrainingPlanner.comebackDays
    /// The card shows on the day of the return and the day after (our choice).
    public static let shownDays = 2

    /// The day numbers (`Days`) of the returns in `sessionDays`, oldest first.
    public static func days(sessionDays: [Int]) -> [Int] {
        let sorted = Set(sessionDays).sorted()
        var result: [Int] = []
        for (index, day) in sorted.enumerated() where index > 0 && day - sorted[index - 1] > gapDays {
            result.append(day)
        }
        return result
    }

    /// The day number of the return the card is about, or `nil` when there is nothing to show: no return, the latest one is
    /// older than `shownDays` or the player closed it. Sessions after `today` are ignored. A later return shows again after an
    /// earlier one was closed.
    public static func welcomeBack(sessions: [Date], today: Date, closed: Int?, calendar: Calendar) -> Int? {
        let now = Days.day(today, calendar)
        let returns = days(sessionDays: sessions.map { Days.day($0, calendar) }.filter { $0 <= now })
        guard let latest = returns.last, now - latest < shownDays, closed != latest else { return nil }
        return latest
    }

    /// The Returns badge's number: the returns the ledger has counted (`AchievementLedger.returnsKey`).
    static func count(_ ledger: AchievementLedger) -> Int {
        ledger.counted[AchievementLedger.returnsKey]?.count ?? 0
    }
}

extension AchievementLedger {
    /// The `counted` entry with the days of the returns. Kept with the levels' days: backups merge it, it is only ever added to and
    /// an older version that saves the ledger again keeps the entry.
    public static let returnsKey = "returns"
}

public extension AppSettings {
    /// "Delete all data": the card needs no memory once the sessions are gone.
    mutating func clearWelcomeBack() {
        welcomeBackClosed = nil
    }
}
