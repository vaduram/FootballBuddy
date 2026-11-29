import Foundation

/// One calendar on the phone, read only after the player granted calendar access. Nothing of it
/// leaves the device.
public struct CalendarScan: Sendable, Hashable {
    public var id: String
    public var title: String
    public var events: [CalendarEvent]

    public init(id: String, title: String, events: [CalendarEvent]) {
        self.id = id
        self.title = title
        self.events = events
    }
}

/// A calendar that looks like the player's match schedule.
public struct FixtureCalendarSuggestion: Sendable, Hashable, Identifiable {
    public var calendarID: String
    public var calendarTitle: String
    /// The team that appears in most match titles, when one does.
    public var club: String?
    public var matchCount: Int

    public var id: String { calendarID }

    public init(calendarID: String, calendarTitle: String, club: String?, matchCount: Int) {
        self.calendarID = calendarID
        self.calendarTitle = calendarTitle
        self.club = club
        self.matchCount = matchCount
    }
}

/// Finds the calendar with the player's matches and the club's name from event titles alone,
/// so the player picks nothing by hand. Heuristics, so the result is only ever offered, never applied.
public enum FixtureCalendarDetector {
    /// Fewer matches than this is not a schedule.
    static let minimumMatches = 3
    /// The matches must spread over at least two weeks to be a season, not one tournament weekend.
    static let minimumSpan: TimeInterval = 13 * 86_400
    /// Without a recurring club name, at least this share of the calendar's entries must be matches.
    static let minimumShare = 0.4

    /// Words that make an entry a match on their own ("Zápas Dubina", "Spiel gegen ..."), in the app's
    /// languages (cs, en, de, fr, es, pl) and a few neighbours, folded to plain ASCII lower case.
    static let matchWords: Set<String> = [
        // cs, sk
        "zapas", "utkani", "mistrovske", "mistrovsky", "mistrak", "pratelske", "pratelsky", "pratak", "pohar",
        "prebor", "divize", "turnaj", "liga",
        // en
        "match", "fixture", "league", "cup", "friendly", "kickoff", "tournament",
        // de
        "spiel", "punktspiel", "ligaspiel", "freundschaftsspiel", "testspiel", "pokal", "pokalspiel", "spieltag",
        "turnier", "anstoss", "kreisliga", "bezirksliga", "landesliga", "verbandsliga", "oberliga",
        // fr
        "coupe", "championnat", "amical", "journee", "tournoi",
        // es
        "partido", "copa", "jornada", "amistoso", "torneo",
        // pl
        "mecz", "puchar", "kolejka", "sparing", "turniej", "okregowa",
    ]
    /// Words that only say "football" ("Fotbal" every Tuesday is a training): they back up a two-team
    /// title but do not make a match alone.
    static let sportWords: Set<String> = [
        "fotbal", "futbal", "football", "soccer", "fussball", "futbol", "pilka", "foot", "trida", "klasa", "kolo",
    ]
    /// Club abbreviations that mark a side as a team (FC, SK, TJ, SV, KS ...).
    static let clubTokens: Set<String> = [
        "fc", "fk", "sk", "tj", "afc", "ac", "sc", "sv", "cf", "cd", "ud", "mfk", "ofk", "sfc", "bk", "ik", "fbc",
        "tsv", "vfb", "vfl", "ssv", "fsv", "spvgg", "tsg", "rsc", "kv", "krc", "usd", "asd", "ks", "lks", "mks", "gks",
        "rks", "sokol", "slavoj", "slovan", "spartak", "dynamo", "united", "rangers", "athletic", "sporting", "real",
        "olympique", "racing", "stade",
    ]
    /// Entries a team calendar has besides matches; they never count as matches.
    static let trainingWords: Set<String> = [
        "trenink", "treninky", "training", "trainings", "practice", "entrainement", "entrenamiento", "trening",
        "treningi", "allenamento", "schuzka", "sraz", "meeting", "besprechung", "reunion", "zebranie",
    ]

    /// The calendar to offer, or `nil` when none looks convincing.
    public static func suggestion(_ calendars: [CalendarScan]) -> FixtureCalendarSuggestion? {
        candidates(calendars).first
    }

    /// Every calendar that looks like a match schedule, the most convincing first: one with a club
    /// name before one without, then the one with more matches.
    public static func candidates(_ calendars: [CalendarScan]) -> [FixtureCalendarSuggestion] {
        let scored = calendars.compactMap { scan -> FixtureCalendarSuggestion? in
            let analysis = analyze(scan.events)
            guard analysis.matches.count >= minimumMatches,
                  let first = analysis.matches.map(\.start).min(), let last = analysis.matches.map(\.start).max(),
                  last.timeIntervalSince(first) >= minimumSpan else { return nil }
            let share = Double(analysis.matches.count) / Double(max(scan.events.count, 1))
            guard analysis.club != nil || share >= minimumShare else { return nil }
            return FixtureCalendarSuggestion(calendarID: scan.id, calendarTitle: scan.title, club: analysis.club,
                                             matchCount: analysis.matches.count)
        }
        return scored.sorted {
            if ($0.club != nil) != ($1.club != nil) { return $0.club != nil }
            if $0.matchCount != $1.matchCount { return $0.matchCount > $1.matchCount }
            return $0.calendarTitle < $1.calendarTitle
        }
    }

    /// The club in a list of match titles: the team on one side of most two-team titles, playing
    /// different opponents. `nil` when no team recurs.
    public static func club(in titles: [String]) -> String? {
        clubCluster(titles.compactMap(Pair.init))?.name
    }

    // MARK: Analysis

    struct Analysis {
        var matches: [CalendarEvent]
        var club: String?
    }

    static func analyze(_ events: [CalendarEvent]) -> Analysis {
        var strong: [CalendarEvent] = []
        var pairs: [(event: CalendarEvent, pair: Pair)] = []
        for event in events {
            let tokens = Set(FixtureTitle.normalizedTokens(event.summary))
            if !tokens.isDisjoint(with: trainingWords) { continue }
            if let pair = Pair(event.summary) {
                if pair.hasScore || pair.hasClubToken || !tokens.isDisjoint(with: matchWords.union(sportWords)) {
                    strong.append(event)
                } else {
                    pairs.append((event, pair))
                }
                continue
            }
            if !tokens.isDisjoint(with: matchWords) { strong.append(event) }
        }
        let allPairs = events.compactMap { event -> Pair? in
            let tokens = Set(FixtureTitle.normalizedTokens(event.summary))
            return tokens.isDisjoint(with: trainingWords) ? Pair(event.summary) : nil
        }
        let cluster = clubCluster(allPairs)
        var matches = strong
        if let cluster {
            // Plain "A - B" titles count only when one side is the recurring club.
            matches += pairs.filter { cluster.contains($0.pair.home) || cluster.contains($0.pair.away) }.map(\.event)
        }
        return Analysis(matches: matches, club: cluster?.name)
    }

    /// One side of two-team titles, grouped by name similarity ("TJ Sokol Lipová", "Sokol Lipova").
    struct Cluster {
        var spellings: [String: Int] = [:]
        var count = 0
        var sides: Set<Bool> = []
        var opponents: Set<String> = []
        var supported = 0

        var name: String {
            spellings.max { $0.value != $1.value ? $0.value < $1.value : $0.key.count < $1.key.count }?.key ?? ""
        }

        func contains(_ team: String) -> Bool {
            spellings.keys.contains { FixtureTitle.similarity($0, team) >= 0.75 }
        }
    }

    static func clubCluster(_ pairs: [Pair]) -> Cluster? {
        guard !pairs.isEmpty else { return nil }
        var clusters: [Cluster] = []
        for pair in pairs {
            for (team, isHome, opponent) in [(pair.home, true, pair.away), (pair.away, false, pair.home)] {
                let index = clusters.firstIndex { $0.contains(team) } ?? {
                    clusters.append(Cluster())
                    return clusters.count - 1
                }()
                clusters[index].spellings[team, default: 0] += 1
                clusters[index].count += 1
                clusters[index].sides.insert(isHome)
                clusters[index].opponents.insert(FixtureTitle.significant(opponent).sorted().joined(separator: " "))
                if pair.hasScore || pair.hasClubToken { clusters[index].supported += 1 }
            }
        }
        guard let best = clusters.max(by: { $0.count < $1.count }),
              best.count >= minimumMatches,
              Double(best.count) >= Double(pairs.count) * 0.5,
              best.opponents.count >= 2,
              // A real club plays at home and away; "Meeting - client" always has the same word first.
              best.sides.count == 2 || best.supported * 2 >= best.count else { return nil }
        return best
    }

    struct Pair {
        var home: String
        var away: String
        var hasScore: Bool
        /// A word like FC, SK, TJ or SV on either side.
        var hasClubToken: Bool

        init?(_ title: String) {
            guard let teams = FixtureTitle.teams(title),
                  teams.home.contains(where: \.isLetter), teams.away.contains(where: \.isLetter) else { return nil }
            home = teams.home
            away = teams.away
            hasScore = FixtureTitle.score(title) != nil
            let tokens = FixtureTitle.normalizedTokens(teams.home) + FixtureTitle.normalizedTokens(teams.away)
            hasClubToken = tokens.contains { FixtureCalendarDetector.clubTokens.contains($0) }
        }
    }
}
