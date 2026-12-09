import Foundation

/// One team of the player's club in a club-wide fixtures calendar (L22).
public struct ClubTeam: Sendable, Hashable, Identifiable {
    /// The spelling the calendar uses most for this team ("Hochwolkersdorf Res").
    public var name: String
    /// Two-team titles in the calendar with this team on one side.
    public var matches: Int

    public var id: String { name }

    public init(name: String, matches: Int) {
        self.name = name
        self.matches = matches
    }
}

/// The club's teams in a calendar (L22, docs/research/FIXTURES.md F1). A club calendar such as the ÖFB's carries the first
/// team, the reserve ("… Res") and youth teams ("… U13"); all of them match the club's name, so without a choice each of
/// their matches plans the player's week. After a load the player picks a team; then a title counts only with that team on
/// one side.
public enum ClubTeams {
    /// The club's teams in the calendar's two-team titles, the team with most matches first, then by name. A side is the
    /// club's by `FixtureTitle.parse`'s rule; spellings with the same words apart from club abbreviations are one team
    /// ("SC Hochwolkersdorf" = "Hochwolkersdorf", "TJ Sokol Lipová B" ≠ "TJ Sokol Lipová").
    public static func teams(in events: [CalendarEvent], club: String) -> [ClubTeam] {
        var spellings: [Set<String>: [String: Int]] = [:]
        for event in events {
            guard let side = clubSide(event.summary, club: club) else { continue }
            spellings[key(side), default: [:]][side, default: 0] += 1
        }
        let teams = spellings.values.map { names -> ClubTeam in
            // The most used spelling; on a tie the shorter, then the first in order.
            let name = names.max { a, b in
                if a.value != b.value { return a.value < b.value }
                if a.key.count != b.key.count { return a.key.count > b.key.count }
                return a.key > b.key
            }?.key ?? ""
            return ClubTeam(name: name, matches: names.values.reduce(0, +))
        }
        return teams.sorted { $0.matches != $1.matches ? $0.matches > $1.matches : $0.name < $1.name }
    }

    /// The choice is offered when the calendar has two teams of the club or more.
    public static func offersChoice(_ teams: [ClubTeam]) -> Bool {
        teams.count >= 2
    }

    /// Whether two spellings name the same team.
    public static func sameTeam(_ a: String, _ b: String) -> Bool {
        let keyA = key(a)
        return !keyA.isEmpty && keyA == key(b)
    }

    /// Whether `title` is a match of `team`: the club's side of the title is that team.
    public static func isMatch(of team: String, title: String, club: String) -> Bool {
        clubSide(title, club: club).map { sameTeam($0, team) } ?? false
    }

    /// The club's side of a two-team title; `nil` for single-team titles, other clubs' matches and derbies of two of the
    /// club's teams.
    static func clubSide(_ title: String, club: String) -> String? {
        guard let teams = FixtureTitle.teams(title) else { return nil }
        return FixtureTitle.clubIsHome(teams, club: club).map { $0 ? teams.home : teams.away }
    }

    /// A team's words without club abbreviations (FC, SK, TJ …), keeping the one-letter and number marks that tell a club's
    /// teams apart ("B", "1b", "U13"). `FixtureTitle.significant` drops one-letter words, so it cannot serve here.
    static func key(_ name: String) -> Set<String> {
        let tokens = FixtureTitle.normalizedTokens(name)
        let meaningful = tokens.filter { !FixtureTitle.genericTokens.contains($0) }
        return Set(meaningful.isEmpty ? tokens : meaningful)
    }
}
