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

    public static let parts: [WarmUpPart] = [
        WarmUpPart(id: 1, title: "Running exercises", minutes: 8),
        WarmUpPart(id: 2, title: "Strength, plyometrics and balance", minutes: 10),
        WarmUpPart(id: 3, title: "Running exercises", minutes: 2),
    ]

    public static let exercises: [WarmUpExercise] = [
        WarmUpExercise(id: 1, part: 1, levels: ["Running straight ahead"]),
        WarmUpExercise(id: 2, part: 1, levels: ["Running hip out"]),
        WarmUpExercise(id: 3, part: 1, levels: ["Running hip in"]),
        WarmUpExercise(id: 4, part: 1, levels: ["Running circling partner"]),
        WarmUpExercise(id: 5, part: 1, levels: ["Running, jumping with shoulder contact"]),
        WarmUpExercise(id: 6, part: 1, levels: ["Running quick forwards and backwards"]),
        WarmUpExercise(id: 7, part: 2, levels: ["Plank", "Plank, alternating legs", "Plank, single-leg hold"]),
        WarmUpExercise(id: 8, part: 2, levels: ["Side plank with bent knee", "Side plank with leg lift", "Side plank with knees extended"]),
        WarmUpExercise(id: 9, part: 2, levels: Array(repeating: "Nordic hamstrings, fall forwards", count: 3)),
        WarmUpExercise(id: 10, part: 2, levels: ["Stand on one leg with the ball held out in front",
                                                  "Stand on one leg, throw the ball",
                                                  "Stand on one leg, balance perturbations with a teammate"]),
        WarmUpExercise(id: 11, part: 2, levels: ["Squats with toe raises", "Walking lunges", "Single-leg squats with a teammate"]),
        WarmUpExercise(id: 12, part: 2, levels: ["Jump up", "Lateral jumps", "Box jumps, jump in different directions"]),
        WarmUpExercise(id: 13, part: 3, levels: ["Running across the pitch"]),
        WarmUpExercise(id: 14, part: 3, levels: ["Bounding"]),
        WarmUpExercise(id: 15, part: 3, levels: ["Plant and cut"]),
    ]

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

    /// Full sessions done in the current calendar week.
    public static func completionsThisWeek(_ dates: [Date], now: Date, calendar: Calendar = Trends.weekCalendar()) -> Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        return dates.filter { week.contains($0) }.count
    }
}
