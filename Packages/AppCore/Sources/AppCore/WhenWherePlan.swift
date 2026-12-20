import Foundation

// One "when and where" plan in the weekly review (P52, decided 19 Dec 2026; docs/research/algorithms/REMINDERS.md). For one
// extra the player tends to forget: which day, which part of the day, where, and one fallback. One quiet reminder a
// week at most. Plans like this help only a little in studies of exercise, so the app says that and promises nothing.

public struct WhenWherePlan: Codable, Sendable, Hashable {
    /// The extras a plan can be for: the ones a player wants to do and tends to forget next to team training.
    public enum Item: String, Codable, CaseIterable, Sendable {
        case copenhagen, nordic, elevenPlusPart2
    }

    public enum Part: String, Codable, CaseIterable, Sendable {
        case morning, afternoon, evening

        /// The hour of the reminder. Our choice.
        public var hour: Int {
            switch self {
            case .morning: 8
            case .afternoon: 15
            case .evening: 19
            }
        }
    }

    public enum Place: String, Codable, CaseIterable, Sendable {
        case home, gym, pitch
    }

    public var item: Item
    /// `Calendar` weekday, 1 = Sunday, as the team schedule keeps it.
    public var weekday: Int
    public var part: Part
    public var place: Place
    /// The one fallback: another slot of the same week.
    public var fallbackWeekday: Int
    public var fallbackPart: Part

    public init(item: Item, weekday: Int, part: Part, place: Place, fallbackWeekday: Int, fallbackPart: Part) {
        self.item = item
        self.weekday = weekday
        self.part = part
        self.place = place
        self.fallbackWeekday = fallbackWeekday
        self.fallbackPart = fallbackPart
    }

    /// The fallback is another slot, and both days are real weekdays.
    public var isValid: Bool {
        (1...7).contains(weekday) && (1...7).contains(fallbackWeekday) && !(weekday == fallbackWeekday && part == fallbackPart)
    }

    /// The weekly reminders still ahead of `now`, one per week for the next `weeks` weeks (Monday to Sunday). The reminder is
    /// at the plan's slot; when that day is a match day or the day before one, it moves to the fallback slot of the same week,
    /// and when that is no better there is none that week (our choice: the app never nudges an extra into a match day or the
    /// day before it). A slot that has already passed this week gives none.
    public static func reminderDates(_ plan: WhenWherePlan, now: Date, calendar: Calendar, weeks: Int = 4,
                                     matchDays: [Date] = []) -> [Date] {
        guard plan.isValid, let thisWeek = calendar.dateInterval(of: .weekOfYear, for: calendar.startOfDay(for: now))?.start else {
            return []
        }
        let matches = matchDays.map { calendar.startOfDay(for: $0) }
        func blocked(_ date: Date) -> Bool {
            matches.contains { match in
                calendar.isDate(date, inSameDayAs: match)
                    || calendar.date(byAdding: .day, value: -1, to: match).map { calendar.isDate(date, inSameDayAs: $0) } == true
            }
        }
        var result: [Date] = []
        for week in 0..<(weeks + 1) {
            guard let monday = calendar.date(byAdding: .day, value: 7 * week, to: thisWeek) else { continue }
            func slot(_ weekday: Int, _ part: Part) -> Date? {
                (0..<7).lazy.compactMap { calendar.date(byAdding: .day, value: $0, to: monday) }
                    .first { calendar.component(.weekday, from: $0) == weekday }
                    .flatMap { calendar.date(bySettingHour: part.hour, minute: 0, second: 0, of: $0) }
            }
            guard let primary = slot(plan.weekday, plan.part) else { continue }
            if blocked(primary) {
                if let fallback = slot(plan.fallbackWeekday, plan.fallbackPart), fallback > now, !blocked(fallback) {
                    result.append(fallback)
                }
            } else if primary > now {
                result.append(primary)
            }
        }
        return Array(result.prefix(weeks))
    }
}
