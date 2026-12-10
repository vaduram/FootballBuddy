import Foundation

public enum FixtureSource: String, Codable, Sendable, CaseIterable {
    /// An iCalendar link (https or webcal) from the league, the club or a fixtures site.
    case calendarLink
    /// A calendar on the iPhone, e.g. one the coach shares.
    case deviceCalendar
    case manual

    public var title: String {
        switch self {
        case .calendarLink: L10n.s.sourceCalendarLink
        case .deviceCalendar: L10n.s.sourceDeviceCalendar
        case .manual: L10n.s.sourceManual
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
    /// The result when the calendar title carries one ("Home - Away 2:1"), home side first.
    public var score: FixtureScore?

    public init(id: String = UUID().uuidString, kickoff: Date, hasKickoffTime: Bool = true, opponent: String,
                isHome: Bool?, competition: String? = nil, venue: String? = nil, source: FixtureSource = .manual,
                score: FixtureScore? = nil) {
        self.id = id
        self.kickoff = kickoff
        self.hasKickoffTime = hasKickoffTime
        self.opponent = opponent
        self.isHome = isHome
        self.competition = competition
        self.venue = venue
        self.source = source
        self.score = score
    }

    /// "vs X" at home, "at X" away, the bare title when the side is unknown.
    public var label: String {
        Self.label(opponent: opponent, isHome: isHome, language: .current)
    }

    public static func label(opponent: String, isHome: Bool?, language: AppLanguage) -> String {
        let s = L10n.strings(language)
        switch isHome {
        case true?: return s.fixtureHome(opponent)
        case false?: return s.fixtureAway(opponent)
        case nil: return opponent
        }
    }

    /// Until then a match with a kick-off time counts as upcoming (or in progress). `nil` for an all-day entry: it counts
    /// until its day ends (`MatchSchedule.isOver`), which is not 24 hours after its midnight on the days the clocks change.
    public var assumedEnd: Date? {
        hasKickoffTime ? kickoff.addingTimeInterval(MatchSchedule.assumedMatchLength) : nil
    }
}

/// Reads a calendar entry title such as "TJ Sokol Lipová - FK Dubina 2:1".
public enum FixtureTitle {
    /// " : " is how the Austrian federation's calendars write it ("Hochwolkersdorf : Wiesmath").
    static let separators = [" - ", " – ", " — ", " vs. ", " vs ", " v. ", " v ", " x ", " : "]
    /// A result at the end of a title: "2:1", "(2:1)", "2-1", and the half-time score Czech and
    /// Slovak results add in brackets, "2:1 (1:0)".
    static let resultPattern = #"\(?\d{1,2}\s*[:\-–]\s*\d{1,2}\)?(\s*\(\d{1,2}\s*[:\-–]\s*\d{1,2}\))?\s*$"#
    /// Words that mark a single-team entry ("Match Dubina") as a match, in the languages of most users.
    static let matchWords: Set<String> = [
        "match", "zapas", "utkani", "spiel", "mecz", "game", "fixture", "partido", "partita", "wedstrijd",
        "meccs", "kamp", "ottelu", "jogo", "macs", "turnaj", "tournament",
    ]
    /// Entries a team calendar has besides matches; they never count as matches.
    static let trainingWords: Set<String> = [
        "trenink", "treninky", "training", "trainings", "practice", "entrainement", "entrenamiento", "trening",
        "treningi", "allenamento", "schuzka", "sraz", "meeting", "besprechung", "reunion", "zebranie",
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
            if let score = away.range(of: #"\s*"# + resultPattern, options: .regularExpression) {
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
        if !Set(normalizedTokens(title)).isDisjoint(with: trainingWords) { return nil }
        if let teams = teams(title) {
            switch clubIsHome(teams, club: club) {
            case true?: return (teams.away, true)
            case false?: return (teams.home, false)
            case nil:
                guard looksLikeMatch(title, teams: teams) else { return nil }
                return ("\(teams.home) – \(teams.away)", nil)
            }
        }
        let tokens = Set(normalizedTokens(title))
        guard !tokens.isDisjoint(with: matchWords) else { return nil }
        return (title.trimmingCharacters(in: .whitespaces), nil)
    }

    /// A two-team title with neither side the club ("Trénink - hřiště B", "Schůzka v klubovně") is a match only with a
    /// score, a club abbreviation (FC, SK ...) or a match word, as in `FixtureCalendarDetector.analyze`.
    static func looksLikeMatch(_ title: String, teams: (home: String, away: String)) -> Bool {
        guard teams.home.contains(where: \.isLetter), teams.away.contains(where: \.isLetter) else { return false }
        if score(title) != nil { return true }
        let sides = Set(normalizedTokens(teams.home) + normalizedTokens(teams.away))
        let all = Set(normalizedTokens(title))
        return !sides.isDisjoint(with: FixtureCalendarDetector.clubTokens)
            || !all.isDisjoint(with: matchWords.union(FixtureCalendarDetector.sportWords))
    }

    /// Which side of a two-team title is the club's: `true` home, `false` away, `nil` when neither side matches the club or
    /// both match alike (a derby of two of the club's teams). The one rule for `parse` and `ClubTeams`.
    static func clubIsHome(_ teams: (home: String, away: String), club: String) -> Bool? {
        let homeScore = similarity(teams.home, club), awayScore = similarity(teams.away, club)
        if homeScore >= 0.5 && homeScore > awayScore { return true }
        if awayScore >= 0.5 && awayScore > homeScore { return false }
        return nil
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
    /// How far back and ahead the iPhone calendar is read. Every refresh replaces that calendar's fixtures,
    /// so what lies further back disappears. A year back keeps a whole season: the played matches in the
    /// fixture list, also for a calendar chosen mid-season, and the season's last match the break plan
    /// starts from, months into a winter break. EventKit searches at most four years in one query.
    public static let deviceCalendarDaysBack = 365
    public static let deviceCalendarDaysAhead = 365

    public static func deviceCalendarWindow(around now: Date) -> DateInterval {
        DateInterval(start: now.addingTimeInterval(-Double(deviceCalendarDaysBack) * 86_400),
                     end: now.addingTimeInterval(Double(deviceCalendarDaysAhead) * 86_400))
    }

    /// Calendar entries that are matches, as fixtures of `club`. With a `team` (L22, `ClubTeams`) only titles with that team
    /// on one side count. Entries without a UID get a stable id from their title and start, so a refresh does not duplicate
    /// them.
    public static func fixtures(from events: [CalendarEvent], club: String, team: String? = nil, competition: String?,
                                source: FixtureSource) -> [Fixture] {
        var byID: [String: Fixture] = [:]
        for event in events {
            if let team, !ClubTeams.isMatch(of: team, title: event.summary, club: club) { continue }
            guard let parsed = FixtureTitle.parse(event.summary, club: club) else { continue }
            let id = event.uid ?? "\(event.summary)|\(Int(event.start.timeIntervalSince1970))"
            byID[id] = Fixture(id: id, kickoff: event.start, hasKickoffTime: !event.allDay, opponent: parsed.opponent,
                               isHome: parsed.isHome, competition: competition, venue: event.location, source: source,
                               score: FixtureTitle.score(event.summary))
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
    public static var generic: String { L10n.s.hintGeneric }

    public static func hint(country: String?, language: AppLanguage = .current) -> String {
        let s = L10n.strings(language)
        return country.flatMap { s.hintsByCountry[$0.uppercased()] } ?? s.hintGeneric
    }
}

/// Which matches the day suggestion plans around.
public enum MatchSchedule {
    /// 2 × 45 min plus half-time and stoppages.
    public static let assumedMatchLength: TimeInterval = 2 * 3600

    /// The manual next-match date for day arithmetic in `calendar`. The Today picker keeps only the day, stored as its local
    /// midnight: read at noon (P9). A date saved with a clock time (before the picker kept only the day) is that moment.
    public static func manualDate(_ manual: Date, calendar: Calendar) -> Date {
        Days.isWholeQuarterHour(manual) ? calendar.storedDay(manual) : manual
    }

    /// The days with an upcoming match that has no kick-off time (an all-day fixture, a manual date), for the watch: its
    /// team-training prompt is skipped on them like on any match day. Noon of each day (P9), so any time zone reads it
    /// as that day.
    public static func untimedMatchDays(_ fixtures: [Fixture], manual: Date?, now: Date, horizon: Date,
                                        calendar: Calendar = .current) -> [Date] {
        let coming = upcoming(fixtures, now: now, calendar: calendar)
        var days = coming.filter { !$0.hasKickoffTime && $0.kickoff(in: calendar) < horizon }.map { $0.kickoff(in: calendar) }
        if coming.isEmpty, let manual, !hasClockTime(manual) {
            let day = manualDate(manual, calendar: calendar)
            if calendar.startOfDay(for: day) >= calendar.startOfDay(for: now), day < horizon { days.append(day) }
        }
        return days
    }

    /// Whether a manual next-match date carries a kickoff time rather than only its day.
    public static func hasClockTime(_ manual: Date) -> Bool {
        !Days.isWholeQuarterHour(manual)
    }

    /// Over: past its assumed end, or on a day that has ended. A late kickoff runs past midnight, but the plans count by
    /// days: after midnight it is yesterday's match ("day after the match"), never the next one, "in −1 days".
    static func isOver(_ fixture: Fixture, now: Date, calendar: Calendar) -> Bool {
        fixture.assumedEnd.map { $0 <= now } == true || fixture.kickoff(in: calendar) < calendar.startOfDay(for: now)
    }

    public static func upcoming(_ fixtures: [Fixture], now: Date, calendar: Calendar = .current) -> [Fixture] {
        fixtures.filter { !isOver($0, now: now, calendar: calendar) }.sorted { $0.kickoff < $1.kickoff }
    }

    public static func past(_ fixtures: [Fixture], now: Date, calendar: Calendar = .current) -> [Fixture] {
        fixtures.filter { isOver($0, now: now, calendar: calendar) }.sorted { $0.kickoff > $1.kickoff }
    }

    public static func nextFixture(_ fixtures: [Fixture], now: Date, calendar: Calendar = .current) -> Fixture? {
        upcoming(fixtures, now: now, calendar: calendar).first
    }

    /// The next fixture, or the date the player set by hand when there are no upcoming fixtures.
    public static func nextMatch(fixtures: [Fixture], manual: Date?, now: Date, calendar: Calendar) -> Date? {
        if let next = nextFixture(fixtures, now: now, calendar: calendar) { return next.kickoff(in: calendar) }
        guard let manual = manual.map({ manualDate($0, calendar: calendar) }),
              calendar.startOfDay(for: manual) >= calendar.startOfDay(for: now) else { return nil }
        return manual
    }

    /// The date the player set by hand, while it still counts: only without an upcoming fixture, as the day advice and the
    /// week plan read it. A date set before the club's fixtures were loaded stays in the settings, hidden behind the
    /// fixture card; it must not make a second match day.
    public static func manualMatch(_ manual: Date?, fixtures: [Fixture], now: Date, calendar: Calendar = .current) -> Date? {
        nextFixture(fixtures, now: now, calendar: calendar) == nil ? manual.map { manualDate($0, calendar: calendar) } : nil
    }

    /// Every day that holds a match for the plans: recorded match sessions, all fixtures, and the date set by hand while it
    /// counts (`manualMatch`) and is not in the past. One answer for the warm-up reminders, the week and the target load.
    public static func matchDays(fixtures: [Fixture], recordedMatches: [Date], manual: Date?, now: Date,
                                 calendar: Calendar = .current) -> [Date] {
        var days = recordedMatches + fixtures.map { $0.kickoff(in: calendar) }
        if let byHand = manualMatch(manual, fixtures: fixtures, now: now, calendar: calendar),
           calendar.startOfDay(for: byHand) >= calendar.startOfDay(for: now) {
            days.append(byHand)
        }
        return days
    }

    /// The latest match played: a recorded match session or a fixture that is over.
    public static func lastMatch(fixtures: [Fixture], recordedMatches: [Date], now: Date, calendar: Calendar = .current) -> Date? {
        let fromFixtures = past(fixtures, now: now, calendar: calendar).first?.kickoff(in: calendar)
        let recorded = recordedMatches.filter { $0 <= now }.max()
        return [fromFixtures, recorded].compactMap { $0 }.max()
    }
}

extension DayContext {
    /// The context for today from the club's fixtures, recorded match sessions and the manual next-match date.
    public init(today: Date, fixtures: [Fixture], recordedMatches: [Date], manualNextMatch: Date?,
                readiness: Readiness, lastNightHours: Double?, load: LoadTrend, calendar: Calendar) {
        let next = MatchSchedule.nextFixture(fixtures, now: today, calendar: calendar)
        self.init(
            today: today,
            lastMatch: MatchSchedule.lastMatch(fixtures: fixtures, recordedMatches: recordedMatches, now: today, calendar: calendar),
            nextMatch: MatchSchedule.nextMatch(fixtures: fixtures, manual: manualNextMatch, now: today, calendar: calendar),
            readiness: readiness,
            lastNightHours: lastNightHours,
            load: load,
            nextMatchLabel: next?.label
        )
    }
}
