@testable import AppCore
import Foundation
import Testing

struct FixtureCalendarDetectorTests {
    let start = Date(timeIntervalSince1970: 1_788_000_000)

    /// One entry per week from `start`, in the order given.
    func scan(_ id: String, _ title: String, _ titles: [String], everyDays: Double = 7) -> CalendarScan {
        CalendarScan(id: id, title: title, events: titles.enumerated().map { index, summary in
            CalendarEvent(uid: "\(id)-\(index)", summary: summary, location: nil,
                          start: start.addingTimeInterval(Double(index) * everyDays * 86_400), allDay: false)
        })
    }

    var czechTeam: CalendarScan {
        scan("cz", "Sokol – muži", [
            "TJ Sokol Lipová - FK Dubina",
            "Trénink",
            "SK Hradec – TJ Sokol Lipová 2:1",
            "Trénink",
            "I.A třída: TJ Sokol Lipová - Slavoj Kopřivnice",
            "Sokol Lipova - Spartak Bílovec",
            "Trénink",
            "FK Meteor Vranov – TJ Sokol Lipová",
        ])
    }

    var germanTeam: CalendarScan {
        scan("de", "SV Musterstadt Herren", [
            "SV Musterstadt - TSV Beispielhausen",
            "Training",
            "FC Oberdorf - SV Musterstadt 0:3",
            "Kreisliga: SV Musterstadt - SpVgg Talheim",
            "Training",
            "VfB Unterberg - SV Musterstadt",
        ])
    }

    var englishTeam: CalendarScan {
        scan("en", "Riverside Sunday League", [
            "Riverside FC vs Hilltop Rangers",
            "Hilltop Athletic v Riverside FC",
            "Cup: Riverside FC - Lakeside United 2-1",
            "Practice",
            "Northgate Town vs Riverside FC",
        ])
    }

    var polishTeam: CalendarScan {
        scan("pl", "Orzeł seniorzy", [
            "KS Orzeł Wola - LKS Sokół Brzeg",
            "Trening",
            "MKS Wisła Dolna - KS Orzeł Wola 1:1",
            "Mecz: KS Orzeł Wola - GKS Pogoń",
            "Trening",
            "Sparing z Odrą",
        ])
    }

    var personal: CalendarScan {
        scan("me", "Domů", [
            "Call - Client A",
            "Lunch - Petr",
            "Zubař",
            "Call - Client B",
            "Narozeniny Jana",
            "Call - Client C",
            "Dovolená - Chorvatsko",
            "Call - Client D",
            "Schůzka 9 - 10",
        ])
    }

    var coachNotes: CalendarScan {
        // A coach's calendar without team names on both sides: match words alone.
        scan("coach", "U15", ["Zápas Dubina", "Trénink", "Zápas Hradec", "Mistrovské utkání Vranov", "Trénink"])
    }

    @Test func findsTheClubCalendarInEachLanguage() {
        let expected: [(CalendarScan, String)] = [
            (czechTeam, "TJ Sokol Lipová"), (germanTeam, "SV Musterstadt"), (englishTeam, "Riverside FC"),
            (polishTeam, "KS Orzeł Wola"),
        ]
        for (calendar, club) in expected {
            let found = FixtureCalendarDetector.suggestion([personal, calendar])
            #expect(found?.calendarID == calendar.id)
            #expect(found?.club == club)
        }
    }

    @Test func countsTheMatchesNotTheTrainings() {
        let found = FixtureCalendarDetector.suggestion([czechTeam])
        let five = 5
        #expect(found?.matchCount == five)
    }

    @Test func aPersonalCalendarIsNotASchedule() {
        let found = FixtureCalendarDetector.suggestion([personal])
        #expect(found == nil)
    }

    @Test func matchWordsAloneMakeAScheduleWithoutAClub() {
        let found = FixtureCalendarDetector.suggestion([personal, coachNotes])
        let id = "coach"
        #expect(found?.calendarID == id)
        #expect(found?.club == nil)
    }

    @Test func oneTournamentWeekendIsNotASeason() {
        let weekend = scan("t", "Turnaj", ["Turnaj: Lipová - Dubina", "Turnaj: Hradec - Lipová", "Turnaj: Lipová - Vranov"],
                           everyDays: 0.1)
        let found = FixtureCalendarDetector.suggestion([weekend])
        #expect(found == nil)
    }

    @Test func aFootballTrainingEveryWeekIsNotAMatchSchedule() {
        let trainings = scan("f", "Fotbal", Array(repeating: "Fotbal", count: 10))
        let found = FixtureCalendarDetector.suggestion([trainings])
        #expect(found == nil)
    }

    @Test func theCalendarWithAClubComesFirst() {
        let ranked = FixtureCalendarDetector.candidates([coachNotes, czechTeam])
        let ids = ranked.map(\.calendarID)
        let expected = ["cz", "coach"]
        #expect(ids == expected)
    }

    @Test func clubFromAnIcsFeedsTitles() {
        let titles = germanTeam.events.map(\.summary)
        let club = FixtureCalendarDetector.club(in: titles)
        let expected = "SV Musterstadt"
        #expect(club == expected)
        let none = FixtureCalendarDetector.club(in: ["Lipová - Dubina"])
        #expect(none == nil)
    }
}
