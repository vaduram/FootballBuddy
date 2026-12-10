import Foundation

/// What the player did in one match, entered after it (or pre-filled and confirmed).
public struct MatchDiary: Codable, Sendable, Hashable {
    /// Minutes on the pitch; `nil` means "the whole recorded session".
    public var minutesPlayed: Int?
    public var position: PlayingPosition?
    public var goals: Int
    public var assists: Int
    /// The player's own rating of the match, 1...10.
    public var rating: Int?
    /// `nil` when unknown.
    public var isHome: Bool?

    public init(minutesPlayed: Int? = nil, position: PlayingPosition? = nil, goals: Int = 0, assists: Int = 0,
                rating: Int? = nil, isHome: Bool? = nil) {
        self.minutesPlayed = minutesPlayed.map { min(200, max(0, $0)) }
        self.position = position
        self.goals = max(0, goals)
        self.assists = max(0, assists)
        self.rating = rating.map { min(10, max(1, $0)) }
        self.isHome = isHome
    }
}

/// A score read from a calendar title, home side first.
public struct FixtureScore: Codable, Sendable, Hashable {
    public var home: Int
    public var away: Int

    public init(home: Int, away: Int) {
        self.home = home
        self.away = away
    }

    /// The player's club's goals first, when the side is known.
    public func forClub(isHome: Bool) -> (goalsFor: Int, goalsAgainst: Int) {
        isHome ? (home, away) : (away, home)
    }
}

extension FixtureTitle {
    /// "Sokol Lipová - FK Dubina 2:1" → 2:1. Only a score at the end of a two-team title counts,
    /// so a team separator like " - " is never read as a result.
    public static func score(_ title: String) -> FixtureScore? {
        guard teams(title) != nil, let range = title.range(of: resultPattern, options: .regularExpression) else { return nil }
        let digits = title[range].split { !$0.isNumber }.compactMap { Int($0) }
        guard digits.count == 2 || digits.count == 4 else { return nil }
        return FixtureScore(home: digits[0], away: digits[1])
    }
}

public enum MatchDiaryPrefill {
    /// How far a fixture's kickoff may be from the session start and still be the same match.
    public static let window: TimeInterval = 3 * 3600

    /// The fixture a match recorded at `start` belongs to: the closest kickoff within `window`, else
    /// an all-day fixture (kickoff time unknown) on the same day.
    public static func fixture(for start: Date, in fixtures: [Fixture], calendar: Calendar = .current) -> Fixture? {
        let timed = fixtures
            .filter { $0.hasKickoffTime && abs($0.kickoff.timeIntervalSince(start)) <= window }
            .min { abs($0.kickoff.timeIntervalSince(start)) < abs($1.kickoff.timeIntervalSince(start)) }
        return timed ?? fixtures.first { !$0.hasKickoffTime && calendar.isDate($0.kickoff(in: calendar), inSameDayAs: start) }
    }

    /// What the fixture itself says: the opponent and, once the calendar title carries it, the score.
    /// Anything the player already entered stays.
    public static func applyFixture(_ details: SessionDetails, fixture: Fixture) -> SessionDetails {
        var out = details
        if out.opponent?.isEmpty ?? true {
            out.opponent = fixture.opponent
        }
        if out.goalsFor == nil, out.goalsAgainst == nil, let score = fixture.score, let isHome = fixture.isHome {
            let result = score.forClub(isHome: isHome)
            out.goalsFor = result.goalsFor
            out.goalsAgainst = result.goalsAgainst
        }
        return out
    }

    /// Fills what the recording and the fixture know; anything the player already entered stays.
    public static func prefill(_ details: SessionDetails, activeSeconds: Double, fixture: Fixture?,
                               position: PlayingPosition?) -> SessionDetails {
        var out = fixture.map { applyFixture(details, fixture: $0) } ?? details
        if out.diary == nil {
            out.diary = MatchDiary(minutesPlayed: Int((activeSeconds / 60).rounded()), position: position,
                                   isHome: fixture?.isHome)
        }
        return out
    }

    /// The diary sheet's own fields from `entry` on top of the session as it is now. The sheet's
    /// draft was taken when it opened; a pitch found on the map or another edit in the meantime stays.
    public static func applyEntry(_ entry: SessionDetails, to current: SessionDetails) -> SessionDetails {
        var out = current
        out.opponent = entry.opponent
        out.goalsFor = entry.goalsFor
        out.goalsAgainst = entry.goalsAgainst
        out = out.completingScore()
        out.diary = entry.diary
        out.notes = entry.notes
        return out
    }

    /// A match that still needs the player's few taps after it synced.
    public static func needsEntry(_ details: SessionDetails, kind: SessionKind) -> Bool {
        kind == .match && (details.diary == nil || details.diary?.rating == nil)
    }
}
