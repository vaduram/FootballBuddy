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
    /// Format and type of the match (decision C16). `nil` reads as 11 a side, league (`effectiveFormat`,
    /// `effectiveType`). Optional, so older sessions still decode and an older app ignores them.
    public var format: MatchFormat?
    public var type: MatchType?
    /// "How much did you enjoy it?", 1...5, asked after a match and optional (decision C20). Changes no number and no advice.
    public var enjoyment: Int?
    /// Rare, countable events the player remembers clearly (package D7a); each `nil` until touched and left out of every total
    /// then. 0...`counterLimit`. Which of them the sheet shows follows the position chosen in this diary (`DiaryCounter.shown`).
    public var shotsOnTarget: Int?
    public var saves: Int?
    public var goalsConceded: Int?
    /// The two optional reflection questions: "What went well?" and "What will I try next time?". Tags and a short text, the
    /// player's own record: no number, advice or badge reads them and they never leave the device (`SessionRecord.forSharing`).
    public var wentWell: DiaryAnswer?
    public var nextTime: DiaryAnswer?

    public static let counterLimit = 99

    public init(minutesPlayed: Int? = nil, position: PlayingPosition? = nil, goals: Int = 0, assists: Int = 0,
                rating: Int? = nil, isHome: Bool? = nil, format: MatchFormat? = nil, type: MatchType? = nil,
                enjoyment: Int? = nil, shotsOnTarget: Int? = nil, saves: Int? = nil, goalsConceded: Int? = nil,
                wentWell: DiaryAnswer? = nil, nextTime: DiaryAnswer? = nil) {
        self.minutesPlayed = minutesPlayed.map { min(200, max(0, $0)) }
        self.position = position
        self.goals = max(0, goals)
        self.assists = max(0, assists)
        self.rating = rating.map { min(10, max(1, $0)) }
        self.isHome = isHome
        self.format = format
        self.type = type
        self.enjoyment = enjoyment.map { min(5, max(1, $0)) }
        self.shotsOnTarget = shotsOnTarget.map(Self.clampedCounter)
        self.saves = saves.map(Self.clampedCounter)
        self.goalsConceded = goalsConceded.map(Self.clampedCounter)
        self.wentWell = wentWell?.nonEmpty
        self.nextTime = nextTime?.nonEmpty
    }

    static func clampedCounter(_ value: Int) -> Int { min(counterLimit, max(0, value)) }

    /// A value this version does not know (a format added later) drops that field, not the whole diary.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        minutesPlayed = try c.decodeIfPresent(Int.self, forKey: .minutesPlayed)
        position = try c.decodeIfPresent(PlayingPosition.self, forKey: .position)
        goals = try c.decodeIfPresent(Int.self, forKey: .goals) ?? 0
        assists = try c.decodeIfPresent(Int.self, forKey: .assists) ?? 0
        rating = try c.decodeIfPresent(Int.self, forKey: .rating)
        isHome = try c.decodeIfPresent(Bool.self, forKey: .isHome)
        format = try? c.decodeIfPresent(MatchFormat.self, forKey: .format)
        type = try? c.decodeIfPresent(MatchType.self, forKey: .type)
        enjoyment = (try? c.decodeIfPresent(Int.self, forKey: .enjoyment)).map { min(5, max(1, $0)) }
        shotsOnTarget = (try? c.decodeIfPresent(Int.self, forKey: .shotsOnTarget)).map(Self.clampedCounter)
        saves = (try? c.decodeIfPresent(Int.self, forKey: .saves)).map(Self.clampedCounter)
        goalsConceded = (try? c.decodeIfPresent(Int.self, forKey: .goalsConceded)).map(Self.clampedCounter)
        wentWell = (try? c.decodeIfPresent(DiaryAnswer.self, forKey: .wentWell))?.nonEmpty
        nextTime = (try? c.decodeIfPresent(DiaryAnswer.self, forKey: .nextTime))?.nonEmpty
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

    /// Fills what the recording and the fixture know; anything the player already entered stays. A goal marked on the watch
    /// (`marks`) counts as the player's own.
    public static func prefill(_ details: SessionDetails, activeSeconds: Double, fixture: Fixture?,
                               position: PlayingPosition?, setup: MatchSetup = .standard, marks: [SessionMark] = []) -> SessionDetails {
        var out = fixture.map { applyFixture(details, fixture: $0) } ?? details
        if out.diary == nil {
            out.diary = MatchDiary(minutesPlayed: Int((activeSeconds / 60).rounded()), position: position,
                                   goals: marks.count { $0.kind == .goal },
                                   isHome: fixture?.isHome, format: setup.format, type: setup.type)
        }
        return out
    }

    /// The diary sheet's own fields from `entry` on top of the session as it is now. The sheet's
    /// draft was taken when it opened; a pitch found on the map or another edit in the meantime stays.
    /// The counters the position does not show are dropped, the others are kept within their bounds, and a goalkeeper's goals
    /// conceded is filled from the result when `DiaryCounters.concededPrefill` allows it (`recordedMinutes` and
    /// `wholeMatchMinutes` are what the sheet knew; without them nothing is prefilled).
    public static func applyEntry(_ entry: SessionDetails, to current: SessionDetails, recordedMinutes: Int? = nil,
                                  wholeMatchMinutes: Int? = nil) -> SessionDetails {
        var out = current
        out.opponent = entry.opponent
        out.goalsFor = entry.goalsFor
        out.goalsAgainst = entry.goalsAgainst
        out = out.completingScore()
        out.diary = entry.diary
        out.diary?.normaliseForSaving()
        if let recordedMinutes, let wholeMatchMinutes, out.diary?.goalsConceded == nil,
           let conceded = DiaryCounters.concededPrefill(out, recordedMinutes: recordedMinutes, wholeMatchMinutes: wholeMatchMinutes) {
            out.diary?.goalsConceded = conceded
        }
        out.notes = entry.notes
        // Given in the steps after the match; a rating the session has by now, for example from the watch, stays.
        if out.effort == nil { out.effort = entry.effort }
        return out
    }

    /// A match that still needs the player's few taps after it synced. With "I play for fun" there is no rating to wait
    /// for, so a saved diary is enough (decision P11).
    public static func needsEntry(_ details: SessionDetails, kind: SessionKind, playForFun: Bool = false) -> Bool {
        kind == .match && (details.diary == nil || (details.diary?.rating == nil && !playForFun))
    }
}
