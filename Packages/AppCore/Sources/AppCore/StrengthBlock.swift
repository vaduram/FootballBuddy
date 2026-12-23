import Foundation

// A strength block for a player without a strength base (research row 26, decision C13, Dec 2026; note 09 and Faude 2013:
// the one amateur RCT, 2 × 30 min a week for 7 weeks in season, raised 1RM and jump height 11-18 %). One session a week
// only keeps strength; the player with nothing to keep builds first: 2 sessions a week for `weeks`, then one (the usual
// in-season cap). The app does not ask whether the player trains strength elsewhere: it reads its own activity log, so
// "no base" means no lower-body strength session logged in the last `baseWeeks`.

public enum StrengthBlock {
    /// Design choices inside the research's "6-8 weeks": the short end, so the block asks for less gym time.
    public static let weeks = 6
    /// No logged lower-body strength session for this long: the player has no base to keep, a block starts again (D).
    public static let baseWeeks = 8

    /// Whether `day` is inside a block: the player's first lower-body strength session in `baseWeeks` starts it, and it runs
    /// for `weeks` from that day. A day with no earlier session in the base period is inside one too (it would start it).
    /// `startedOnly`: a player with no session at all is not in a block yet (the week plan waits for the first one).
    public static func isActive(log: [ActivityLogEntry], on day: Date, calendar: Calendar, startedOnly: Bool = false) -> Bool {
        let start = calendar.startOfDay(for: day)
        let sessions = Set(log.filter { $0.done && !$0.isShortTry && WorkoutHistory.category($0) == .lowerStrength }
            .map { calendar.startOfDay(for: $0.day(in: calendar)) }.filter { $0 < start }).sorted()
        func days(_ a: Date, _ b: Date) -> Int { calendar.dateComponents([.day], from: a, to: b).day ?? 0 }
        var blockStart: Date?
        var last: Date?
        for session in sessions {
            if let last, days(last, session) < baseWeeks * 7 {
                blockStart = blockStart ?? session
            } else {
                blockStart = session
            }
            last = session
        }
        guard let last, let blockStart, days(last, start) < baseWeeks * 7 else { return !startedOnly }
        return days(blockStart, start) < weeks * 7
    }
}
