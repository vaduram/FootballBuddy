import Foundation

public struct WarmUpExercise: Sendable, Hashable, Identifiable {
    public var id: Int
    public var part: Int
    /// One name for parts 1 and 3; three level variants for part 2.
    public var levels: [String]

    public func name(level: Int) -> String {
        levels[min(max(level, 1), levels.count) - 1]
    }
}

public struct WarmUpPart: Sendable, Hashable, Identifiable {
    public var id: Int
    public var title: String
    public var minutes: Int
}

/// FIFA 11+: the warm-up with randomised-trial evidence of fewer injuries in amateur football
/// (docs/research/SPORTS_SCIENCE.md, section 3.3). Exercise names follow the programme's manual;
/// the app lists them, the manual explains them.
public enum FIFA11Plus {
    public static let sessionsPerWeek = 2

    public static var parts: [WarmUpPart] { parts(in: .current) }
    public static var exercises: [WarmUpExercise] { exercises(in: .current) }

    public static func parts(in language: AppLanguage) -> [WarmUpPart] {
        let s = L10n.strings(language)
        return [
            WarmUpPart(id: 1, title: s.warmUpPartRunning, minutes: 8),
            WarmUpPart(id: 2, title: s.warmUpPartStrength, minutes: 10),
            WarmUpPart(id: 3, title: s.warmUpPartRunning, minutes: 2),
        ]
    }

    /// Exercises 1–6 are part 1, 7–12 part 2 (three levels each), 13–15 part 3.
    public static func exercises(in language: AppLanguage) -> [WarmUpExercise] {
        L10n.strings(language).warmUpExercises.enumerated().map { index, levels in
            let id = index + 1
            return WarmUpExercise(id: id, part: id <= 6 ? 1 : id <= 12 ? 2 : 3, levels: levels)
        }
    }

    /// Before a match only the running parts (1 and 3) are done.
    public static func exercises(beforeMatch: Bool) -> [WarmUpExercise] {
        beforeMatch ? exercises.filter { $0.part != 2 } : exercises
    }

    public static func minutes(beforeMatch: Bool) -> Int {
        parts.filter { !beforeMatch || $0.id != 2 }.reduce(0) { $0 + $1.minutes }
    }

    /// Reminder times on the player's training days (`Calendar` weekdays, 1 = Sunday) within
    /// `horizonDays`, leaving out the rest of this week once it has `sessionsPerWeek` warm-ups.
    public static func reminderDates(now: Date, trainingDays: Set<Int>, hour: Int, completions: [Date],
                                     calendar: Calendar = Trends.weekCalendar(), horizonDays: Int = 14) -> [Date] {
        guard !trainingDays.isEmpty else { return [] }
        let weekDone = completionsThisWeek(completions, now: now, calendar: calendar) >= sessionsPerWeek
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)
        let today = calendar.startOfDay(for: now)
        return (0..<horizonDays).compactMap { offset -> Date? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  trainingDays.contains(calendar.component(.weekday, from: day)),
                  let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                  date > now else { return nil }
            if weekDone, let thisWeek, thisWeek.contains(date) { return nil }
            return date
        }
    }

    /// Days with a full session in the current calendar week; a second completion on one day (Done and
    /// the team's warm-up) is the same session.
    public static func completionsThisWeek(_ dates: [Date], now: Date, calendar: Calendar = Trends.weekCalendar()) -> Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        return Set(dates.filter { week.contains($0) }.map { calendar.startOfDay(for: $0) }).count
    }
}
