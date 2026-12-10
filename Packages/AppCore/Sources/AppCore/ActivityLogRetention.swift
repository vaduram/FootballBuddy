import Foundation

/// What the extras log keeps. Everything else goes after `windowDays`; completed library workouts and gym sets stay,
/// because `WorkoutProgression.progress` replays them from the start: a trimmed history moves the block start
/// (the lighter week) and drops the level.
public enum ActivityLogRetention {
    public static let windowDays = 60

    public static func retained(_ log: [ActivityLogEntry], now: Date, calendar: Calendar) -> [ActivityLogEntry] {
        guard let cutoff = calendar.date(byAdding: .day, value: -windowDays, to: now) else { return log }
        return log.filter { $0.day >= cutoff || ($0.done && ($0.workout != nil || $0.gym != nil)) }
    }
}
