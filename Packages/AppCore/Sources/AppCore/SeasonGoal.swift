import Foundation

/// The player's own line for a half-season (package D4a). Free text, up to `SeasonGoals.limit` characters. The app never scores,
/// counts or reminds: no progress, no "missed". It stays on the iPhone and in the player's own backup; no export, no shared
/// recording, no community week and no player card carries it. "Delete all data" removes it (`AppSettings.clearSeasonGoals`).
public struct SeasonGoal: Codable, Sendable, Hashable, Identifiable {
    /// The first month of the half-season: year × 12 + month − 1.
    public var half: Int
    public var text: String

    public var id: Int { half }

    public init(half: Int, text: String) {
        self.half = half
        self.text = text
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

    public static func text(_ goals: [SeasonGoal], half: Int) -> String? {
        goals.first { $0.half == half }.map(\.text)
    }

    /// Sets the line of `half`; an empty line removes it. Older halves stay as they were.
    public static func set(_ goals: inout [SeasonGoal], half: Int, text: String) {
        let clean = clipped(text)
        goals.removeAll { $0.half == half }
        if !clean.isEmpty { goals.append(SeasonGoal(half: half, text: clean)) }
        goals.sort { $0.half < $1.half }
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
