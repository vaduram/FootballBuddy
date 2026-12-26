import Foundation

/// A goal the app can count from the recorded sessions: so many trainings or matches in a week.
public struct WeeklyGoal: Codable, Sendable, Hashable {
    public enum Kind: String, Codable, Sendable, CaseIterable {
        case trainings, matches

        public var sessionKind: SessionKind { self == .trainings ? .training : .match }
        /// The counts offered (our choice).
        public var choices: ClosedRange<Int> { self == .trainings ? 1...4 : 1...2 }
    }

    public var kind: Kind
    public var perWeek: Int

    public init(kind: Kind, perWeek: Int) {
        self.kind = kind
        self.perWeek = perWeek
    }
}

/// One week of a counted goal.
public struct GoalWeek: Sendable, Hashable, Identifiable {
    public var start: Date
    public var done: Int
    /// The week still running.
    public var isCurrent: Bool

    public var id: Date { start }
}

/// The player's own line for a half-season (package D4a): free text up to `SeasonGoals.limit` characters, or a counted goal.
/// Free text is never scored; a counted one shows its weeks, without reminders or blame. It stays on the iPhone and in the
/// player's own backup; no export, no shared recording, no community week and no player card carries it. "Delete all data"
/// removes it (`AppSettings.clearSeasonGoals`).
public struct SeasonGoal: Codable, Sendable, Hashable, Identifiable {
    /// The first month of the half-season: year × 12 + month − 1.
    public var half: Int
    /// For a counted goal the line as it read when chosen, so a version without counted goals still shows it.
    public var text: String
    public var weekly: WeeklyGoal?

    public var id: Int { half }

    public init(half: Int, text: String, weekly: WeeklyGoal? = nil) {
        self.half = half
        self.text = text
        self.weekly = weekly
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        half = try c.decode(Int.self, forKey: .half)
        text = try c.decode(String.self, forKey: .text)
        // A kind this version does not know leaves the line as free text.
        weekly = try? c.decodeIfPresent(WeeklyGoal.self, forKey: .weekly)
    }
}

public enum SeasonGoals {
    /// Our choice: one short line.
    public static let limit = 80
    /// A season is split in two halves of six months (our choice: `Season.swift` only knows whole seasons; July to
    /// December and January to June by default, the autumn and the spring part of an amateur league).
    static let halfMonths = 6

    private static func key(_ date: Date, _ calendar: Calendar) -> (year: Int, key: Int) {
        let c = calendar.gregorian.dateComponents([.year, .month], from: date)
        let year = c.year ?? 2000
        return (year, year * 12 + (c.month ?? 1) - 1)
    }

    /// The half-season `date` falls in.
    public static func half(containing date: Date, startMonth: Int = Season.defaultStartMonth, calendar: Calendar) -> Int {
        let month = min(12, max(1, startMonth))
        let now = key(date, calendar)
        let monthOfYear = now.key - now.year * 12 + 1
        let seasonYear = monthOfYear >= month ? now.year : now.year - 1
        let seasonStart = seasonYear * 12 + month - 1
        return seasonStart + (now.key - seasonStart >= halfMonths ? halfMonths : 0)
    }

    /// The two half-seasons of `season`, the first one first.
    public static func halves(of season: Season, calendar: Calendar) -> [Int] {
        let start = key(season.start, calendar).key
        return [start, start + halfMonths]
    }

    public static func clipped(_ text: String) -> String {
        MatchDaySettings.clipped(text.trimmingCharacters(in: .whitespacesAndNewlines), limit: limit)
    }

    /// The line of `half`; a counted goal is worded in `language`.
    public static func text(_ goals: [SeasonGoal], half: Int, language: AppLanguage = .current) -> String? {
        goals.first { $0.half == half }.map { goal in
            goal.weekly.map { ReturnStrings.strings(language).goalCountedTitle($0.kind, $0.perWeek) } ?? goal.text
        }
    }

    public static func weekly(_ goals: [SeasonGoal], half: Int) -> WeeklyGoal? {
        goals.first { $0.half == half }?.weekly
    }

    /// Sets the line of `half`; an empty line removes it. Older halves stay as they were.
    public static func set(_ goals: inout [SeasonGoal], half: Int, text: String, weekly: WeeklyGoal? = nil) {
        let clean = clipped(text)
        goals.removeAll { $0.half == half }
        if !clean.isEmpty { goals.append(SeasonGoal(half: half, text: clean, weekly: weekly)) }
        goals.sort { $0.half < $1.half }
    }

    /// Weeks shown at most: the newest ones (design choice).
    public static let weekLimit = 10

    /// The weeks of the half-season up to `now`, oldest first, with the recorded sessions of the goal's kind. Weeks before
    /// the first recorded session of any kind are left out: the app has nothing to say about them.
    public static func weeks(_ goal: WeeklyGoal, half: Int, sessions: [(kind: SessionKind, date: Date)], now: Date,
                             calendar: Calendar = Trends.weekCalendar()) -> [GoalWeek] {
        guard let start = calendar.date(from: DateComponents(year: half / 12, month: half % 12 + 1, day: 1)),
              let end = calendar.date(byAdding: .month, value: halfMonths, to: start), now >= start else { return [] }
        let last = min(now, end.addingTimeInterval(-1))
        let first = max(start, sessions.map(\.date).min() ?? now)
        guard var week = calendar.dateInterval(of: .weekOfYear, for: min(first, last)) else { return [] }
        var result: [GoalWeek] = []
        while week.start <= last {
            let done = sessions.filter {
                $0.kind == goal.kind.sessionKind && $0.date >= max(start, week.start) && $0.date < min(end, week.end)
            }.count
            result.append(GoalWeek(start: week.start, done: done, isCurrent: now < week.end))
            guard let next = calendar.dateInterval(of: .weekOfYear, for: week.end.addingTimeInterval(3600)),
                  next.start > week.start else { break }
            week = next
        }
        return Array(result.suffix(weekLimit))
    }

    /// Both sides' lines, one per half-season; `primary` wins where both have one.
    public static func merge(_ primary: [SeasonGoal], _ secondary: [SeasonGoal]) -> [SeasonGoal] {
        var merged = primary
        for goal in secondary where !merged.contains(where: { $0.half == goal.half }) { merged.append(goal) }
        return merged.sorted { $0.half < $1.half }
    }
}

public extension AppSettings {
    /// "Delete all data" takes the player's own lines.
    mutating func clearSeasonGoals() {
        seasonGoals = []
    }
}
