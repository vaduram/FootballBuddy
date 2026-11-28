import Foundation

public enum FixtureSource: String, Codable, Sendable, CaseIterable {
    /// An iCalendar link (https or webcal) from the league, the club or a fixtures site.
    case calendarLink
    /// A calendar on the iPhone, e.g. one the coach shares.
    case deviceCalendar
    case manual

    public var title: String {
        switch self {
        case .calendarLink: "Calendar link"
        case .deviceCalendar: "iPhone calendar"
        case .manual: "By hand"
        }
    }
}

/// A match of the player's club.
public struct Fixture: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var kickoff: Date
    /// `false` for all-day calendar entries: the day is known, the kickoff is not.
    public var hasKickoffTime: Bool
    public var opponent: String
    /// `nil` when the title did not tell which side the player's club is.
    public var isHome: Bool?
    public var competition: String?
    public var venue: String?
    public var source: FixtureSource

    public init(id: String = UUID().uuidString, kickoff: Date, hasKickoffTime: Bool = true, opponent: String,
                isHome: Bool?, competition: String? = nil, venue: String? = nil, source: FixtureSource = .manual) {
        self.id = id
        self.kickoff = kickoff
        self.hasKickoffTime = hasKickoffTime
        self.opponent = opponent
        self.isHome = isHome
        self.competition = competition
        self.venue = venue
        self.source = source
    }

    /// "vs X" at home, "at X" away, the bare title when the side is unknown.
    public var label: String {
        switch isHome {
        case true?: "vs \(opponent)"
        case false?: "at \(opponent)"
        case nil: opponent
        }
    }

    /// Until then the match counts as upcoming (or in progress).
    public var assumedEnd: Date {
        kickoff.addingTimeInterval(hasKickoffTime ? MatchSchedule.assumedMatchLength : 24 * 3600)
    }
}

/// Reads a calendar entry title such as "TJ Sokol Lipová - FK Dubina 2:1".
public enum FixtureTitle {
    static let separators = [" - ", " – ", " — ", " vs. ", " vs ", " v. ", " v ", " x "]
    /// Words that mark a single-team entry ("Match Dubina") as a match, in the languages of most users.
    static let matchWords: Set<String> = [
        "match", "zapas", "utkani", "spiel", "mecz", "game", "fixture", "partido", "partita", "wedstrijd",
        "meccs", "kamp", "ottelu", "jogo", "macs", "turnaj", "tournament",
    ]
    static let genericTokens: Set<String> = [
        "fc", "fk", "sk", "tj", "afc", "ac", "as", "sc", "sv", "cf", "cd", "ud", "club", "klub", "football", "fotbal",
        "futbal", "team", "mfk", "ofk", "sfc", "bk", "if", "ik", "fbc", "tsv", "vfb", "vfl", "sg", "ssv", "fsv",
        "spvgg", "tsg", "rsc", "kv", "krc", "usd", "asd", "zs", "os", "the", "de", "la",
    ]

    /// The two team names, or `nil` when the title names only one side.
    public static func teams(_ title: String) -> (home: String, away: String)? {
        for separator in separators {
            guard let range = title.range(of: separator, options: .caseInsensitive) else { continue }
            var home = String(title[..<range.lowerBound])
            var away = String(title[range.upperBound...])
            // "I.A třída: Home - Away"
            if let colon = home.range(of: ": ", options: .backwards) {
                home = String(home[colon.upperBound...])
            }
            if let score = away.range(of: #"\s*\(?\d{1,2}\s*[:\-–]\s*\d{1,2}\)?\s*$"#, options: .regularExpression) {
                away.removeSubrange(score)
            }
            home = home.trimmingCharacters(in: .whitespaces)
            away = away.trimmingCharacters(in: .whitespaces)
            guard !home.isEmpty, !away.isEmpty else { continue }
            return (home, away)
        }
        return nil
    }

    /// `nil` when the title is not a match (e.g. "Training").
    public static func parse(_ title: String, club: String) -> (opponent: String, isHome: Bool?)? {
        if let teams = teams(title) {
            let homeScore = similarity(teams.home, club), awayScore = similarity(teams.away, club)
            if homeScore >= 0.5 && homeScore > awayScore { return (teams.away, true) }
            if awayScore >= 0.5 && awayScore > homeScore { return (teams.home, false) }
            return ("\(teams.home) – \(teams.away)", nil)
        }
        let tokens = Set(normalizedTokens(title))
        guard !tokens.isDisjoint(with: matchWords) else { return nil }
        return (title.trimmingCharacters(in: .whitespaces), nil)
    }

    /// How well a team name matches the club, 0...1: the shared significant words as a share of
    /// each name, averaged. "TJ Sokol Dubina" vs "Sokol Lipová" shares only "sokol" and scores lower
    /// than "TJ Sokol Lipová B".
    static func similarity(_ team: String, _ club: String) -> Double {
        let a = significant(team), b = significant(club)
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        let common = Double(a.intersection(b).count)
        return (common / Double(a.count) + common / Double(b.count)) / 2
    }

    static func significant(_ name: String) -> Set<String> {
        let tokens = normalizedTokens(name).filter { $0.count >= 2 }
        let meaningful = tokens.filter { !genericTokens.contains($0) }
        return Set(meaningful.isEmpty ? tokens : meaningful)
    }

    static func normalizedTokens(_ text: String) -> [String] {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        return folded.split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }
}

public enum Fixtures {
    /// Calendar entries that are matches, as fixtures of `club`. Entries without a UID get a stable id
    /// from their title and start, so a refresh does not duplicate them.
    public static func fixtures(from events: [CalendarEvent], club: String, competition: String?, source: FixtureSource) -> [Fixture] {
        var byID: [String: Fixture] = [:]
        for event in events {
            guard let parsed = FixtureTitle.parse(event.summary, club: club) else { continue }
            let id = event.uid ?? "\(event.summary)|\(Int(event.start.timeIntervalSince1970))"
            byID[id] = Fixture(id: id, kickoff: event.start, hasKickoffTime: !event.allDay, opponent: parsed.opponent,
                               isHome: parsed.isHome, competition: competition, venue: event.location, source: source)
        }
        return byID.values.sorted { $0.kickoff < $1.kickoff }
    }

    /// A match added by hand that repeats every week, e.g. every Saturday at 15:00 for a season.
    /// Each week is its own fixture, so one can be moved or deleted later.
    public static func weekly(first: Date, weeks: Int, opponent: String, isHome: Bool?, competition: String?,
                              calendar: Calendar = Calendar.current) -> [Fixture] {
        let series = UUID().uuidString
        return (0..<max(weeks, 1)).compactMap { week in
            guard let kickoff = calendar.date(byAdding: .weekOfYear, value: week, to: first) else { return nil }
            return Fixture(id: "\(series)-\(week)", kickoff: kickoff, opponent: opponent, isHome: isHome,
                           competition: competition, source: .manual)
        }
    }

    /// Replaces every fixture that came from `source` and keeps the others (e.g. ones added by hand).
    public static func replacing(_ source: FixtureSource, in existing: [Fixture], with incoming: [Fixture]) -> [Fixture] {
        var byID: [String: Fixture] = [:]
        for fixture in existing where fixture.source != source { byID[fixture.id] = fixture }
        for fixture in incoming { byID[fixture.id] = fixture }
        return byID.values.sorted { $0.kickoff < $1.kickoff }
    }
}

/// Where a player in a given country can find a calendar link for their team, from
/// docs/research/FIXTURES.md. One table, so more countries can be added as they are checked.
/// The app only reads links the player pastes; it never scrapes federation sites.
public enum FixtureSourceHint {
    public static let generic = "Ask your coach or club for a calendar link (iCal, .ics or webcal), check your team app (Spond, SpielerPlus, TeamSnap and others can share a calendar), or add your matches by hand."

    static let byCountry: [String: String] = [
        "AT": "On fussballoesterreich.at (ÖFB), open your team's page: it has a calendar (iCal) link. Copy it and paste it here.",
        "CZ": "On fotbal.cz, open your competition and look for \"Export do kalendáře\" if it is offered. Otherwise use your club's or team app's calendar, or add your matches by hand.",
        "DE": "fussball.de has no calendar link to copy. Use your club's or team app's calendar (Spond, SpielerPlus, TeamSnap), or add your matches by hand.",
        "GB": "England's Full-Time site has no calendar link to copy. Use your club's or team app's calendar (Spond, TeamSnap), or add your matches by hand.",
        "PL": "The regional league sites have no calendar link to copy. Use your club's or team app's calendar, or add your matches by hand.",
    ]

    public static func hint(country: String?) -> String {
        country.flatMap { byCountry[$0.uppercased()] } ?? generic
    }
}

/// Which matches the day suggestion plans around.
public enum MatchSchedule {
    /// 2 × 45 min plus half-time and stoppages.
    public static let assumedMatchLength: TimeInterval = 2 * 3600

    public static func upcoming(_ fixtures: [Fixture], now: Date) -> [Fixture] {
        fixtures.filter { $0.assumedEnd > now }.sorted { $0.kickoff < $1.kickoff }
    }

    public static func past(_ fixtures: [Fixture], now: Date) -> [Fixture] {
        fixtures.filter { $0.assumedEnd <= now }.sorted { $0.kickoff > $1.kickoff }
    }

    public static func nextFixture(_ fixtures: [Fixture], now: Date) -> Fixture? {
        upcoming(fixtures, now: now).first
    }

    /// The next fixture, or the date the player set by hand when there are no upcoming fixtures.
    public static func nextMatch(fixtures: [Fixture], manual: Date?, now: Date, calendar: Calendar) -> Date? {
        if let next = nextFixture(fixtures, now: now) { return next.kickoff }
        guard let manual, calendar.startOfDay(for: manual) >= calendar.startOfDay(for: now) else { return nil }
        return manual
    }

    /// The latest match played: a recorded match session or a fixture that is over.
    public static func lastMatch(fixtures: [Fixture], recordedMatches: [Date], now: Date) -> Date? {
        let fromFixtures = past(fixtures, now: now).first?.kickoff
        let recorded = recordedMatches.filter { $0 <= now }.max()
        return [fromFixtures, recorded].compactMap { $0 }.max()
    }
}

extension DayContext {
    /// The context for today from the club's fixtures, recorded match sessions and the manual next-match date.
    public init(today: Date, fixtures: [Fixture], recordedMatches: [Date], manualNextMatch: Date?,
                readiness: Readiness, lastNightHours: Double?, load: LoadTrend, calendar: Calendar) {
        let next = MatchSchedule.nextFixture(fixtures, now: today)
        self.init(
            today: today,
            lastMatch: MatchSchedule.lastMatch(fixtures: fixtures, recordedMatches: recordedMatches, now: today),
            nextMatch: MatchSchedule.nextMatch(fixtures: fixtures, manual: manualNextMatch, now: today, calendar: calendar),
            readiness: readiness,
            lastNightHours: lastNightHours,
            load: load,
            nextMatchLabel: next?.label
        )
    }
}
