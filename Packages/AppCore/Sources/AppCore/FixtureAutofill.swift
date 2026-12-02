import Foundation

/// The club fixture a match session was matched to, as it was then: fixtures are replaced on
/// every calendar refresh, so the session keeps its own copy.
public struct FixtureLink: Codable, Sendable, Hashable {
    public var fixtureID: String
    public var kickoff: Date
    public var opponent: String
    public var isHome: Bool?
    public var competition: String?

    public init(fixtureID: String, kickoff: Date, opponent: String, isHome: Bool?, competition: String?) {
        self.fixtureID = fixtureID
        self.kickoff = kickoff
        self.opponent = opponent
        self.isHome = isHome
        self.competition = competition
    }

    public init(_ fixture: Fixture) {
        self.init(fixtureID: fixture.id, kickoff: fixture.kickoff, opponent: fixture.opponent, isHome: fixture.isHome,
                  competition: fixture.competition)
    }
}

/// What the app decided about a file imported from another watch.
public struct ImportKindGuess: Sendable, Hashable {
    public var kind: SessionKind
    /// The fixture the match belongs to; `nil` for a training.
    public var fixture: Fixture?
}

/// Uses the club's fixtures wherever the player would otherwise type or choose: the watch start
/// screen, a match arriving from the watch, a later score, an imported file. The session-to-fixture
/// match itself is `MatchDiaryPrefill.fixture(for:in:calendar:)`.
public enum FixtureAutofill {
    /// The watch offers the match from an hour before kickoff ...
    public static let watchLead: TimeInterval = 60 * 60
    /// ... until half an hour after it (a substitute starting late).
    public static let watchLate: TimeInterval = 30 * 60
    /// A team training counts from this long before its start.
    static let trainingLead: TimeInterval = 60 * 60

    /// The match the watch start screen offers now, the closest kickoff in the window.
    public static func currentMatch(_ matches: [WatchMatch], now: Date) -> WatchMatch? {
        matches
            .filter {
                let lead = $0.kickoff.timeIntervalSince(now)
                return lead <= watchLead && lead >= -watchLate
            }
            .min { abs($0.kickoff.timeIntervalSince(now)) < abs($1.kickoff.timeIntervalSince(now)) }
    }

    /// Fills what the fixture knows into a match's details: opponent and score (shared with the
    /// match diary), the name "vs FK Dubina" and the link with home/away and competition. Anything
    /// the player entered stays, and a session that was linked once is left alone, so a resend
    /// from the watch cannot undo an edit.
    public static func fill(_ details: SessionDetails, from fixture: Fixture) -> SessionDetails {
        guard details.fixture == nil else { return details }
        var out = MatchDiaryPrefill.applyFixture(details, fixture: fixture)
        out.fixture = FixtureLink(fixture)
        if isDefaultName(out.name) {
            out.name = fixture.label
        }
        return out
    }

    /// The details of a match from the watch with the fixture at its time filled in; `nil` when
    /// there is nothing to change. A training keeps the kind the player tapped on the watch.
    public static func fill(_ record: SessionRecord, fixtures: [Fixture], calendar: Calendar) -> SessionDetails? {
        guard record.kind == .match, record.details.fixture == nil,
              let fixture = MatchDiaryPrefill.fixture(for: record.startDate, in: fixtures, calendar: calendar) else { return nil }
        let filled = fill(record.details, from: fixture)
        return filled == record.details ? nil : filled
    }

    /// The score of a played match once the calendar title carries it ("Sokol – Dubina 2:1"); `nil`
    /// when the score is already entered or still unknown.
    public static func laterScore(_ record: SessionRecord, fixtures: [Fixture], calendar: Calendar) -> SessionDetails? {
        guard record.kind == .match, record.details.goalsFor == nil, record.details.goalsAgainst == nil,
              let fixture = MatchDiaryPrefill.fixture(for: record.startDate, in: fixtures, calendar: calendar),
              fixture.score != nil else { return nil }
        let filled = MatchDiaryPrefill.applyFixture(record.details, fixture: fixture)
        return filled == record.details ? nil : filled
    }

    /// Match or training for a file from another watch, from the fixtures and the team's training
    /// week; `nil` when neither tells, and only then the player is asked. An all-day fixture tells the
    /// day, not whether this file is the match (a morning run on match day), so it leaves the question
    /// to the player; a file they call a match gets it from `fillImported`.
    public static func importKind(start: Date, fixtures: [Fixture], schedule: WeeklySchedule,
                                  calendar: Calendar) -> ImportKindGuess? {
        if let fixture = MatchDiaryPrefill.fixture(for: start, in: fixtures, calendar: calendar), fixture.hasKickoffTime {
            return ImportKindGuess(kind: .match, fixture: fixture)
        }
        for session in schedule.sessions(on: start, calendar: calendar) {
            guard let begin = schedule.start(of: session, on: start, calendar: calendar) else { continue }
            let end = begin.addingTimeInterval(TimeInterval(session.durationMinutes) * 60)
            if start >= begin.addingTimeInterval(-trainingLead) && start <= end {
                return ImportKindGuess(kind: .training, fixture: nil)
            }
        }
        return nil
    }

    /// A file imported as a match gets what a match from the watch gets: the fixture at its time, an
    /// all-day one too. The file's own name ("Afternoon Run" from Strava) is the exporter's, not the
    /// player's, so the match is named after the fixture, "vs FK Dubina".
    public static func fillImported(_ record: SessionRecord, fixtures: [Fixture], calendar: Calendar) -> SessionDetails {
        guard record.kind == .match, record.details.fixture == nil,
              let fixture = MatchDiaryPrefill.fixture(for: record.startDate, in: fixtures, calendar: calendar) else {
            return record.details
        }
        var out = fill(record.details, from: fixture)
        out.name = fixture.label
        return out
    }

    /// The name the watch or an importer gives a session ("Match", "Zápas" ...): the player has
    /// not named it yet.
    public static func isDefaultName(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return true }
        return AppLanguage.allCases.contains { language in
            let s = L10n.strings(language)
            return trimmed == s.kindMatch || trimmed == s.kindTraining
        }
    }
}
