import Foundation

// The player's level is two numbers: the competition and the team's trainings a week (T); T decides
// (docs/research/LEVEL_AND_OFFSEASON.md §1.4–1.5, rules L1–L3). The class defaults rest on one coach's
// opinion, one measured regional team and one district player-coach (§1.2), so they are estimates the
// app always lets the player correct. Nothing here is shared with the community.

/// Classes of competition (LEVEL_AND_OFFSEASON.md §1.4). A tier number does not travel between countries
/// (a Portuguese district team trains 3× a week, a Czech one about once), so the app compares classes.
public enum CompetitionLevel: String, Codable, Sendable, CaseIterable, Identifiable {
    case professional, semiProfessional, upperAmateur, regionalAmateur, amateur, lowerAmateur, recreational

    public var id: String { rawValue }

    /// Team trainings a week assumed until the player says (§1.4 table; decision 4.5 #3: 2 for KP and I. A).
    public var defaultTeamSessions: Int {
        switch self {
        case .professional: 5
        case .semiProfessional: 4
        case .upperAmateur: 3
        case .regionalAmateur, .amateur: 2
        case .lowerAmateur, .recreational: 1
        }
    }

    /// The usual spread in the sources (§1.2), shown next to the estimate.
    public var teamSessionRange: ClosedRange<Int> {
        switch self {
        case .professional: 5...6
        case .semiProfessional: 3...6
        case .upperAmateur: 3...4
        case .regionalAmateur: 2...3
        case .amateur: 1...2
        case .lowerAmateur: 0...2
        case .recreational: 0...1
        }
    }

    /// One class more demanding; `nil` at the top.
    public var higher: CompetitionLevel? {
        let all = Self.allCases
        guard let index = all.firstIndex(of: self), index > 0 else { return nil }
        return all[index - 1]
    }

    public func title(in language: AppLanguage = .current) -> String { TeamLevelStrings.strings(language).levelTitle(self) }
}

/// One rung of the Czech pyramid (Wikipedia, revision 16 Apr 2026). Names stay Czech in every language.
public struct CzechCompetition: Sendable, Hashable, Identifiable {
    public var tier: Int
    public var name: String
    public var level: CompetitionLevel

    public var id: Int { tier }
}

public enum CzechCompetitions {
    public static let country = "CZ"

    public static let all: [CzechCompetition] = [
        CzechCompetition(tier: 1, name: "Chance Liga", level: .professional),
        CzechCompetition(tier: 2, name: "Chance národní liga", level: .professional),
        CzechCompetition(tier: 3, name: "ČFL / MSFL", level: .semiProfessional),
        CzechCompetition(tier: 4, name: "Divize", level: .upperAmateur),
        CzechCompetition(tier: 5, name: "Krajský přebor", level: .regionalAmateur),
        CzechCompetition(tier: 6, name: "I. A třída", level: .regionalAmateur),
        CzechCompetition(tier: 7, name: "I. B třída", level: .amateur),
        CzechCompetition(tier: 8, name: "Okresní přebor", level: .lowerAmateur),
        CzechCompetition(tier: 9, name: "III. třída", level: .lowerAmateur),
        CzechCompetition(tier: 10, name: "IV. třída", level: .lowerAmateur),
    ]

    public static func competition(tier: Int?) -> CzechCompetition? {
        guard let tier else { return nil }
        return all.first { $0.tier == tier }
    }
}

/// Where the player aims (§1.4). It changes the in-season extras and the Levels screen, never how a plan
/// progresses (L3); a higher competition is a goal only when the player picks it.
public enum LevelAmbition: String, Codable, Sendable, CaseIterable, Identifiable {
    /// The minimum that keeps the player fit for their own competition (decision 4.5 #4: the default).
    case keepUp
    /// The usual extras (the caps the app had before levels).
    case improve
    /// Getting ready for a more demanding competition.
    case stepUp

    public var id: String { rawValue }

    public static let standard = LevelAmbition.keepUp
    /// L19 (decided 4 Dec 2026): settings saved before the ambition existed load with the extras the player had then, until
    /// the player picks another ambition.
    public static let existingPlayer = LevelAmbition.improve

    public func title(in language: AppLanguage = .current) -> String { TeamLevelStrings.strings(language).ambitionTitle(self) }
    public func detail(in language: AppLanguage = .current) -> String { TeamLevelStrings.strings(language).ambitionDetail(self) }
}

/// Where the team's trainings a week came from (L1).
public enum TeamSessionsSource: String, Sendable, Hashable {
    /// The team schedule: entered, or learned from the sessions and accepted.
    case schedule
    /// The player's answer to "How many times a week does your team train?".
    case answer
    /// The default of the competition's class.
    case level
    /// Nothing known: a typical amateur.
    case fallback
}

public struct TeamSessionsEstimate: Sendable, Hashable {
    public var count: Int
    public var source: TeamSessionsSource

    public init(count: Int, source: TeamSessionsSource) {
        self.count = count
        self.source = source
    }

    /// The app guesses and has to say so (§1.5 #4).
    public var isEstimate: Bool { source == .level || source == .fallback }
}

public enum LevelDefaults {
    /// §1.5 #2: without a competition and a schedule, a typical amateur with two trainings and a match.
    public static let fallbackTeamSessions = 2
    /// The answers the settings offer ("0–6+").
    public static let teamSessionsRange = 0...6

    /// L2: a week of T team sessions at effort 6 × 75 min and a match at 8 × 90 (450 · T + 720); T = 2 gives
    /// the 1 620 the plans used before levels.
    public static func typicalWeek(teamSessions: Int) -> Double {
        Double(max(0, teamSessions)) * TargetLoad.typicalSessionLoad + MatchReference.defaultLoad
    }
}

extension AppSettings {
    var playsInCzechia: Bool {
        country?.caseInsensitiveCompare(CzechCompetitions.country) == .orderedSame
    }

    /// The Czech competition picked from the list, while the country is Czechia.
    public var czechCompetition: CzechCompetition? {
        playsInCzechia ? CzechCompetitions.competition(tier: competitionTier) : nil
    }

    /// The class: the Czech competition's, else the one the player chose; `nil` when unknown.
    public var competitionClass: CompetitionLevel? {
        czechCompetition?.level ?? competitionLevel
    }

    /// L1: the team schedule, then the player's answer, then the class default, then two (§1.5). A class and a
    /// count that disagree keep the count (decision 4.5 #2).
    public var teamSessionsEstimate: TeamSessionsEstimate {
        let scheduled = teamSessions.isEmpty ? trainingDays.count : teamSessions.count
        if scheduled > 0 { return TeamSessionsEstimate(count: scheduled, source: .schedule) }
        if let answer = teamTrainingsPerWeek {
            let range = LevelDefaults.teamSessionsRange
            return TeamSessionsEstimate(count: min(max(answer, range.lowerBound), range.upperBound), source: .answer)
        }
        if let level = competitionClass { return TeamSessionsEstimate(count: level.defaultTeamSessions, source: .level) }
        return TeamSessionsEstimate(count: LevelDefaults.fallbackTeamSessions, source: .fallback)
    }

    /// T, the number the plans and the week plan use.
    public var teamPerWeek: Int { teamSessionsEstimate.count }

    /// Picks a Czech tier and keeps the class with it, so the class survives a change of country; "Don't know" clears
    /// both, so T falls back to a typical amateur (§1.5 #2).
    public mutating func setCzechTier(_ tier: Int?) {
        competitionTier = tier
        competitionLevel = CzechCompetitions.competition(tier: tier)?.level
    }

    /// The footer under the level questions: what the app assumes and why it asks.
    public func levelNote(in language: AppLanguage = .current) -> String {
        let s = TeamLevelStrings.strings(language)
        let estimate = teamSessionsEstimate
        let lead: String
        switch estimate.source {
        case .schedule: lead = s.fromSchedule(estimate.count)
        case .answer: lead = s.fromAnswer
        case .level:
            let level = competitionClass ?? .regionalAmateur
            lead = s.levelEstimate(level.title(in: language), estimate.count)
        case .fallback: lead = s.unknownLevel
        }
        return lead + " " + s.whyWeAsk
    }
}
