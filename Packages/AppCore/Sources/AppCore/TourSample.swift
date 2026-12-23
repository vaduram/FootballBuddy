import Foundation

/// Fixed values behind the pictures of the app tour. They only feed views and are never saved.
public enum TourSample {
    public static func score() -> ReadinessScore {
        ReadinessScore(value: 88, level: .green, contributions: [], provisional: false, judged: 3, signs: 4)
    }

    /// Sleep and resting heart rate of the last two months, judged by the same rules as the player's own.
    public static func recovery(now: Date, calendar: Calendar) -> (sleep: RecoverySeries, restingHeartRate: RecoverySeries) {
        let days = (0..<60).compactMap { back in
            calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: now))?.addingTimeInterval(12 * 3600)
        }
        let hours = [7.6, 7.9, 7.2, 8.1, 7.4]
        let beats = [52.0, 53, 51, 52, 54]
        let nights = days.enumerated().map { SleepNight(day: $0.element, asleepSeconds: hours[$0.offset % hours.count] * 3600) }
        let resting = days.enumerated().map { DailyValue(day: $0.element, value: beats[$0.offset % beats.count]) }
        let input = ReadinessInput(now: now, sleep: nights, restingHeartRate: resting)
        return (sleep: RecoveryTrends.sleep(input, calendar: calendar),
                restingHeartRate: RecoveryTrends.restingHeartRate(input, calendar: calendar))
    }

    /// Today and six days on: two team trainings and a match.
    public static func week(now: Date, calendar: Calendar) -> [PlannedDay] {
        (0..<7).compactMap { ahead in
            guard let day = calendar.date(byAdding: .day, value: ahead, to: calendar.startOfDay(for: now)) else { return nil }
            let team = ahead == 1 || ahead == 3
                ? [TeamSession(weekday: calendar.component(.weekday, from: day), startMinutes: 18 * 60)] : []
            return PlannedDay(day: day, isMatchDay: ahead == 5, teamSessions: team, suggestions: [], logged: [])
        }
    }

    /// Eight weeks, oldest first.
    public static func weeks(now: Date, calendar: Calendar) -> [WeekTotal] {
        let training: [Double] = [620, 780, 700, 850, 540, 760, 820, 690]
        let match: [Double] = [540, 0, 560, 530, 550, 0, 570, 540]
        return training.indices.compactMap { index in
            guard let start = calendar.date(byAdding: .weekOfYear, value: index - training.count + 1, to: now) else { return nil }
            return WeekTotal(start: start, training: training[index], match: match[index])
        }
    }

    public static let usualWeek = 1150.0

    public static func records(now: Date) -> [PersonalRecord] {
        [PersonalRecord(id: "topSpeed", title: L10n.s.recordTopSpeed, value: 27.4, unit: "km/h", digits: 1, date: now, detail: ""),
         PersonalRecord(id: "sprints", title: L10n.s.recordMostSprints, value: 21, unit: "", digits: 0, date: now, detail: ""),
         PersonalRecord(id: "longestSprint", title: L10n.s.recordLongestSprint, value: 38, unit: "m", digits: 0, date: now, detail: "")]
    }
}
