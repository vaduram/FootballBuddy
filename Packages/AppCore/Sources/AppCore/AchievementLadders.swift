import Foundation

// Endless levels: cumulative counts that never reset and never run out (docs/research/ACHIEVEMENTS.md).
// They count turning up, habits and recovery, never load: no level for hard days, weekly volume,
// speed or weight. Sessions and distance are lifetime totals, so no week asks for more.

public enum LadderGroup: String, CaseIterable, Sendable {
    case football, habits, recovery, extras, community
}

public enum LadderKind: String, CaseIterable, Sendable {
    // Football
    case sessions, matches, distance, activeWeeks, seasons, pitches
    // Habits
    case checkIns, warmUps, ratedSessions, matchNotes, hrvMornings, challenges
    // Recovery
    case goodNights, mobility, recoveryAfterMatches
    // Extras
    case guidedWeeks, fitnessTests
    // Community, only while the player shares
    case friends

    public var group: LadderGroup {
        switch self {
        case .sessions, .matches, .distance, .activeWeeks, .seasons, .pitches: .football
        case .checkIns, .warmUps, .ratedSessions, .matchNotes, .hrvMornings, .challenges: .habits
        case .goodNights, .mobility, .recoveryAfterMatches: .recovery
        case .guidedWeeks, .fitnessTests: .extras
        case .friends: .community
        }
    }

    public var unit: AchievementUnit {
        switch self {
        case .sessions, .warmUps, .ratedSessions: .sessions
        case .mobility: .days
        case .matches, .matchNotes, .recoveryAfterMatches: .matches
        case .distance: .kilometres
        case .activeWeeks, .guidedWeeks: .weeks
        case .seasons: .seasons
        case .pitches: .pitches
        case .checkIns, .hrvMornings: .mornings
        case .goodNights: .nights
        case .fitnessTests: .tests
        case .friends: .friends
        case .challenges: .challenges
        }
    }

    /// The first levels by hand (app defaults), then every `step` more for ever.
    var levels: (first: [Int], step: Int) {
        switch self {
        case .sessions: ([10, 25, 50, 100, 250, 500, 1000], 500)
        case .matches: ([5, 10, 25, 50, 100, 200], 100)
        case .distance: ([50, 100, 250, 500, 1000, 2500], 2500)
        case .activeWeeks: ([4, 12, 26, 52, 104, 156], 52)
        case .seasons: ([1, 2, 3, 5, 10], 5)
        case .pitches: ([2, 3, 5, 10, 20], 10)
        case .checkIns: ([7, 30, 100, 200, 365, 500, 750, 1000], 250)
        case .warmUps: ([5, 10, 25, 50, 100, 200, 300], 100)
        case .ratedSessions: ([10, 25, 50, 100, 250, 500], 250)
        case .matchNotes: ([1, 5, 10, 25, 50], 25)
        case .hrvMornings: ([7, 30, 100, 200, 365], 200)
        case .challenges: ([1, 5, 10, 25, 50, 100], 50)
        case .goodNights: ([7, 30, 100, 200, 365, 500], 250)
        case .mobility: ([5, 10, 25, 50, 100, 200], 100)
        case .recoveryAfterMatches: ([1, 5, 10, 25, 50], 25)
        case .guidedWeeks: ([1, 4, 10, 25, 50], 25)
        case .fitnessTests: ([1, 3, 6, 10, 15, 20], 5)
        case .friends: ([3, 5, 10, 20, 35, 50], 25)
        }
    }

    /// The count that reaches level `level` (1-based); defined for every level, so it never ends.
    public func threshold(_ level: Int) -> Int {
        let (first, step) = levels
        guard level > first.count else { return first[max(0, level - 1)] }
        return first[first.count - 1] + (level - first.count) * step
    }

    /// Levels reached with `count`.
    public func level(for count: Int) -> Int {
        let (first, step) = levels
        let last = first[first.count - 1]
        guard count >= last else { return first.filter { $0 <= count }.count }
        return first.count + (count - last) / step
    }

    /// Key in `AppSettings.achievementDates` for the level reached at `threshold`.
    func key(_ threshold: Int) -> String { "\(rawValue)@\(threshold)" }
}

/// One endless level ladder: how far the player is and what comes next.
public struct LadderProgress: Sendable, Equatable, Identifiable {
    public var kind: LadderKind
    /// The lifetime count (km for distance); never below the last level reached.
    public var count: Int
    /// Levels reached, 0 before the first.
    public var level: Int
    /// When the latest level was reached; `nil` before the first.
    public var earnedOn: Date?

    public var id: String { kind.rawValue }
    public var isEarned: Bool { level > 0 }
    /// The count the next level needs.
    public var next: Int { kind.threshold(level + 1) }
    /// The count the current level needed, 0 before the first.
    public var floor: Int { level == 0 ? 0 : kind.threshold(level) }
    /// 0...1 from the current level to the next.
    public var fraction: Double {
        let span = next - floor
        return span > 0 ? min(1, max(0, Double(count - floor) / Double(span))) : 0
    }

    public func title(_ strings: MotivationStrings = L10n.motivation) -> String { strings.ladderTitle(kind) }
    public func rule(_ strings: MotivationStrings = L10n.motivation) -> String { strings.ladderRule(kind) }
    /// "Silver · 50 sessions"; `nil` before the first level.
    public func levelLine(_ strings: MotivationStrings = L10n.motivation) -> String? {
        guard level > 0 else { return nil }
        return "\(strings.tier(level)) · \(strings.amount(floor, kind.unit))"
    }
    /// "62 of 100 sessions"
    public func progressLine(_ strings: MotivationStrings = L10n.motivation) -> String {
        strings.progress(count, next, kind.unit)
    }
    /// "Next: Gold"
    public func nextLine(_ strings: MotivationStrings = L10n.motivation) -> String {
        strings.nextTier(strings.tier(level + 1))
    }
}

/// A level reached since the previous evaluation.
public struct LevelUnlock: Sendable, Equatable {
    public var kind: LadderKind
    public var level: Int
    public var date: Date

    public init(kind: LadderKind, level: Int, date: Date) {
        self.kind = kind
        self.level = level
        self.date = date
    }
}

enum Ladders {
    /// Lifetime totals and the date each level was crossed, from events sorted by date.
    static func crossings(_ kind: LadderKind, _ events: [(date: Date, amount: Double)]) -> (count: Int, dates: [Int: Date]) {
        var total = 0.0
        var dates: [Int: Date] = [:]
        var level = 0
        for event in events {
            total += event.amount
            while total + 1e-9 >= Double(kind.threshold(level + 1)) {
                level += 1
                dates[level] = event.date
            }
        }
        return (Int(total + 1e-9), dates)
    }
}
