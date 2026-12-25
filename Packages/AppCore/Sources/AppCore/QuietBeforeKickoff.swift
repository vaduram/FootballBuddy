import Foundation

/// The hour before a kickoff from the schedule is quiet: the iPhone delivers none of its own reminders in it (package D3a,
/// docs/research/DAY_PLANNING.md "Quiet before kickoff"). The rule is the report's (5.2: "V hodině před výkopem žádné
/// notifikace"; note 20 backs it with one research group's finding on phone use before a performance, low to medium
/// confidence). The 60 minutes are our choice. This only moves or drops a time; how often reminders come (the thinning of
/// P36) is not touched.
public enum QuietBeforeKickoff {
    public static let quietMinutes = 60

    /// What happens to a reminder that would fall inside the quiet hour.
    public enum Action: Sendable, Equatable {
        /// To the minute before the hour starts, when that is still ahead; else it is dropped.
        case moveEarlier
        case drop
    }

    /// The check-in, the warm-up and the supplements are about getting ready for the day, so they come earlier; the rest (bedtime, the weekly
    /// review, the plan, the effort rating, home strength) can wait and are dropped.
    public static func action(for kind: ReminderKind) -> Action {
        switch kind {
        case .checkIn, .warmUp, .supplements: .moveEarlier
        case .bedtime, .weeklyReview, .plan, .effort, .homeStrength: .drop
        }
    }

    /// The kickoffs the quiet hour counts for: fixtures with a kickoff time that are still ahead.
    public static func kickoffs(_ fixtures: [Fixture], now: Date) -> [Date] {
        fixtures.filter { $0.hasKickoffTime && $0.kickoff > now }.map(\.kickoff).sorted()
    }

    /// The first minute of the quiet hour of `kickoff` to the kickoff itself is quiet.
    public static func isQuiet(_ date: Date, kickoffs: [Date]) -> Bool {
        kickoffs.contains { quietStart($0) <= date && date <= $0 }
    }

    static func quietStart(_ kickoff: Date) -> Date {
        kickoff.addingTimeInterval(-Double(quietMinutes) * 60)
    }

    /// `dates` of a reminder `kind` with none inside a quiet hour. Moved dates that are no longer ahead of `now` are dropped;
    /// two dates moved to the same minute stay one, since a request is named by its minute.
    public static func apply(_ kind: ReminderKind, to dates: [Date], kickoffs: [Date], now: Date) -> [Date] {
        guard !kickoffs.isEmpty else { return dates }
        switch action(for: kind) {
        case .drop:
            return dates.filter { !isQuiet($0, kickoffs: kickoffs) }
        case .moveEarlier:
            var seen = Set<Date>()
            return dates.compactMap { earlier($0, kickoffs: kickoffs, now: now) }.filter { seen.insert($0).inserted }
        }
    }

    /// The warm-up reminders moved the same way (`apply(.warmUp, …)`), each keeping what it says (the evening before or not).
    public static func apply(warmUps: [FIFA11Plus.WarmUpReminder], kickoffs: [Date], now: Date) -> [FIFA11Plus.WarmUpReminder] {
        guard !kickoffs.isEmpty else { return warmUps }
        var seen = Set<Date>()
        return warmUps.compactMap { reminder -> FIFA11Plus.WarmUpReminder? in
            guard let date = earlier(reminder.date, kickoffs: kickoffs, now: now), seen.insert(date).inserted else { return nil }
            var moved = reminder
            moved.date = date
            return moved
        }
    }

    /// The minute before the quiet hour a date inside it moves to (again, when that lies in another quiet hour); a date outside
    /// stays. `nil` when the new time is not ahead of `now`.
    public static func earlier(_ date: Date, kickoffs: [Date], now: Date) -> Date? {
        var moved = date
        for _ in 0...kickoffs.count {
            guard let hit = kickoffs.first(where: { quietStart($0) <= moved && moved <= $0 }) else { break }
            moved = quietStart(hit).addingTimeInterval(-60)
        }
        return moved > now ? moved : nil
    }
}
