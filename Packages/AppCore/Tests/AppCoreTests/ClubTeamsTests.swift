@testable import AppCore
import Foundation
import Testing

/// L22: the club's teams in a club-wide calendar and the team filter.
struct ClubTeamsTests {
    /// Shaped like the ÖFB club calendar (docs/research/FIXTURES.md F1): first team, reserve, a youth team, a training.
    let austrian = [
        "Hochwolkersdorf : Oberwaltersdorf",
        "Hochwolkersdorf Res : Oberwaltersdorf Res",
        "Pfaffstätten : Hochwolkersdorf",
        "Wiesmath Res : Hochwolkersdorf Res",
        "Hochwolkersdorf : Weikersdorf",
        "Hochwolkersdorf U13 : Krumbach U13",
        "U15 Training",
    ]

    /// One entry a day from 5 Dec 2026 13:30 UTC; no day arithmetic, so no zone matters.
    func events(_ titles: [String]) -> [CalendarEvent] {
        titles.enumerated().map { i, title in
            CalendarEvent(uid: "e\(i)", summary: title, location: nil,
                          start: Date(timeIntervalSince1970: 1_796_477_400 + Double(i) * 86_400), allDay: false)
        }
    }

    @Test func findsTheClubsTeamsMostMatchesFirst() {
        let teams = ClubTeams.teams(in: events(austrian), club: "Hochwolkersdorf")
        #expect(teams.map(\.name) == ["Hochwolkersdorf", "Hochwolkersdorf Res", "Hochwolkersdorf U13"])
        #expect(teams.map(\.matches) == [3, 2, 1])
        #expect(ClubTeams.offersChoice(teams))
    }

    @Test func aChosenTeamKeepsOnlyItsMatches() {
        let reserve = Fixtures.fixtures(from: events(austrian), club: "Hochwolkersdorf", team: "Hochwolkersdorf Res",
                                        competition: nil, source: .calendarLink)
        #expect(reserve.map(\.opponent) == ["Oberwaltersdorf Res", "Wiesmath Res"])
        let sides: [Bool?] = [true, false]
        #expect(reserve.map(\.isHome) == sides)
        let first = Fixtures.fixtures(from: events(austrian), club: "Hochwolkersdorf", team: "Hochwolkersdorf",
                                      competition: nil, source: .calendarLink)
        #expect(first.map(\.opponent) == ["Oberwaltersdorf", "Pfaffstätten", "Weikersdorf"])
        // No choice: every team of the club, as before L22 (the training is not a match).
        let all = Fixtures.fixtures(from: events(austrian), club: "Hochwolkersdorf", competition: nil, source: .calendarLink)
        #expect(all.count == 6)
    }

    @Test func aCzechBTeamIsItsOwnTeam() {
        let czech = events(["TJ Sokol Lipová - FK Dubina", "TJ Sokol Lipová B - FK Dubina B", "SK Hranice - TJ Sokol Lipová"])
        let teams = ClubTeams.teams(in: czech, club: "TJ Sokol Lipová")
        #expect(teams.map(\.name) == ["TJ Sokol Lipová", "TJ Sokol Lipová B"])
        let b = Fixtures.fixtures(from: czech, club: "TJ Sokol Lipová", team: "TJ Sokol Lipová B", competition: nil,
                                  source: .calendarLink)
        #expect(b.map(\.opponent) == ["FK Dubina B"])
    }

    @Test func spellingsWithTheSameWordsAreOneTeam() {
        #expect(ClubTeams.sameTeam("SC Hochwolkersdorf", "Hochwolkersdorf"))
        #expect(ClubTeams.sameTeam("Sokol Lipova", "TJ Sokol Lipová"))
        #expect(!ClubTeams.sameTeam("TJ Sokol Lipová B", "TJ Sokol Lipová"))
        #expect(!ClubTeams.sameTeam("Hochwolkersdorf U13", "Hochwolkersdorf U15"))
        let teams = ClubTeams.teams(in: events(["SC Hochwolkersdorf : Wiesmath", "Hochwolkersdorf : Marz",
                                                "Hochwolkersdorf : Krumbach"]), club: "Hochwolkersdorf")
        #expect(teams.map(\.name) == ["Hochwolkersdorf"])
        #expect(teams.map(\.matches) == [3])
        #expect(!ClubTeams.offersChoice(teams))
    }

    @Test func theChosenTeamIsKeptInTheSettings() throws {
        var settings = AppSettings()
        settings.fixtureTeam = "Hochwolkersdorf Res"
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        let expected: String? = "Hochwolkersdorf Res"
        #expect(decoded.fixtureTeam == expected)
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        let none: String? = nil
        #expect(old.fixtureTeam == none)
    }
}
