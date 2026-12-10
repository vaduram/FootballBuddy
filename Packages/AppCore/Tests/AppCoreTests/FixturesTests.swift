@testable import AppCore
import Foundation
import Testing

/// The test target has its own `Fixture` helper for GPS tracks.
private typealias ClubFixture = AppCore.Fixture

struct ICalendarTests {
    let prague = TimeZone(identifier: "Europe/Prague")!

    /// Shaped like feeds from league and club sites: CRLF, a VTIMEZONE block, folded lines, an alarm.
    let feed = [
        "BEGIN:VCALENDAR",
        "VERSION:2.0",
        "PRODID:-//League//Fixtures//CS",
        "BEGIN:VTIMEZONE",
        "TZID:Europe/Prague",
        "BEGIN:STANDARD",
        "DTSTART:19701025T030000",
        "TZOFFSETFROM:+0200",
        "TZOFFSETTO:+0100",
        "END:STANDARD",
        "END:VTIMEZONE",
        "BEGIN:VEVENT",
        "UID:match-1@league",
        "DTSTART;TZID=Europe/Prague:20261205T143000",
        "SUMMARY:TJ Sokol Lipová - FK Dubina",
        "LOCATION:Sportovní areál Lipová\\, hřiště 1",
        "BEGIN:VALARM",
        "TRIGGER:-PT1H",
        "DESCRIPTION:Reminder",
        "SUMMARY:Alarm text that must not replace the match",
        "END:VALARM",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:match-2@league",
        "DTSTART:20261212T130000Z",
        "SUMMARY:FK Meteor Vranov – TJ Sokol Lipová",
        // Folding drops exactly one leading space, so the score keeps the second one.
        "  2:1",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:match-3@league",
        "DTSTART;VALUE=DATE:20261219",
        "SUMMARY:I.A třída: SK Olsany vs. Sokol Lipova",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:cancelled@league",
        "STATUS:CANCELLED",
        "DTSTART:20261226T130000Z",
        "SUMMARY:TJ Sokol Lipová - FK Zrušeno",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "DTSTART;TZID=Europe/Prague:20261208T180000",
        "SUMMARY:Trénink",
        "END:VEVENT",
        "END:VCALENDAR",
    ].joined(separator: "\r\n")

    @Test func readsEventsWithTimeZonesFoldingAndEscapes() throws {
        let events = ICalendar.events(feed, defaultTimeZone: prague)

        #expect(events.count == 4)
        let first = try #require(events.first)
        // 14:30 in Prague in December is 13:30 UTC.
        let expectedFirst = Date(timeIntervalSince1970: 1_796_477_400)
        #expect(first.start == expectedFirst)
        #expect(first.summary == "TJ Sokol Lipová - FK Dubina")
        let location = first.location ?? ""
        #expect(location == "Sportovní areál Lipová, hřiště 1")
        #expect(events[1].summary == "FK Meteor Vranov – TJ Sokol Lipová 2:1")
        let utc = Date(timeIntervalSince1970: 1_797_080_400)
        #expect(events[1].start == utc)
        #expect(events[2].allDay)
        #expect(!events[0].allDay)
    }

    /// RFC 5545 3.1: a simple writer may fold in the middle of a multi-byte UTF-8 character, so lines
    /// are unfolded before the bytes are decoded.
    @Test func foldInsideAMultiByteCharacterKeepsTheCharacter() throws {
        let a = Array("BEGIN:VEVENT\r\nDTSTART:20261212T130000Z\r\nSUMMARY:TJ Sokol Lipov".utf8)
        let split = Array("á".utf8)
        let b = Array(" - FK Dubina\r\nEND:VEVENT\r\n".utf8)
        let bytes = a + [split[0]] + Array("\r\n ".utf8) + [split[1]] + b

        let event = try #require(ICalendar.events(Data(bytes), defaultTimeZone: prague).first)

        #expect(event.summary == "TJ Sokol Lipová - FK Dubina")
    }

    @Test func unknownTimeZoneNameFallsBackToTheDefault() throws {
        let text = "BEGIN:VEVENT\nDTSTART;TZID=Nowhere Standard Time:20261205T143000\nSUMMARY:A - B\nEND:VEVENT"
        let event = try #require(ICalendar.events(text, defaultTimeZone: prague).first)
        let expected = Date(timeIntervalSince1970: 1_796_477_400)
        #expect(event.start == expected)
    }

    /// Outlook and Exchange write Windows zone names; read on a phone in London they used to shift every kick-off.
    @Test func aWindowsTimeZoneNameIsReadInThatZone() throws {
        let london = TimeZone(identifier: "Europe/London")!
        let text = "BEGIN:VEVENT\nDTSTART;TZID=Central Europe Standard Time:20261205T143000\nSUMMARY:A - B\nEND:VEVENT\n"
            + "BEGIN:VEVENT\nDTSTART;TZID=GMT Standard Time:20260705T143000\nSUMMARY:C - D\nEND:VEVENT"
        let events = ICalendar.events(text, defaultTimeZone: london)

        #expect(events.first?.start == Date(timeIntervalSince1970: 1_796_477_400))
        #expect(events.last?.start == Date(timeIntervalSince1970: 1_783_258_200))
    }

    @Test func aFeedOverTheLimitIsRefused() {
        let big = Data(repeating: 0x41, count: ICalendar.maxFeedBytes + 1)
        #expect(ICalendar.events(big, defaultTimeZone: prague).isEmpty)
    }

    /// A weekly series as Google Calendar exports it, one Saturday moved to Sunday (same UID, RECURRENCE-ID).
    let series = [
        "BEGIN:VEVENT",
        "UID:series@club",
        "DTSTART;TZID=Europe/Prague:20260905T150000",
        "RRULE:FREQ=WEEKLY;BYDAY=SA",
        "SUMMARY:Sokol Lipová - Soupeř",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:series@club",
        "RECURRENCE-ID;TZID=Europe/Prague:20260912T150000",
        "DTSTART;TZID=Europe/Prague:20260913T103000",
        "SUMMARY:Sokol Lipová - Soupeř",
        "END:VEVENT",
    ]

    /// The moved instance used to take the series' place, so its first match vanished from the fixtures.
    @Test func aMovedInstanceDoesNotReplaceTheSeries() {
        let events = ICalendar.events(series.joined(separator: "\r\n"), defaultTimeZone: prague)

        let fixtures = Fixtures.fixtures(from: events, club: "Sokol Lipová", competition: nil, source: .calendarLink)

        let firstSaturday = Date(timeIntervalSince1970: 1_788_613_200), movedSunday = Date(timeIntervalSince1970: 1_789_288_200)
        #expect(fixtures.map(\.kickoff) == [firstSaturday, movedSunday])
        #expect(Set(fixtures.map(\.id)).count == 2)
    }

    /// An instance moved or cancelled on its own that is the series' first takes its place.
    @Test func aMovedOrCancelledFirstInstanceReplacesIt() {
        var moved = series
        moved[8] = "RECURRENCE-ID;TZID=Europe/Prague:20260905T150000"
        var cancelled = moved
        cancelled.insert("STATUS:CANCELLED", at: 10)

        let afterMove = ICalendar.events(moved.joined(separator: "\r\n"), defaultTimeZone: prague)
        let afterCancel = ICalendar.events(cancelled.joined(separator: "\r\n"), defaultTimeZone: prague)

        let movedSunday = Date(timeIntervalSince1970: 1_789_288_200)
        #expect(afterMove.map(\.start) == [movedSunday])
        #expect(afterCancel.isEmpty)
    }

    /// RFC 5545 3.1.4: UTF-8 unless the HTTP header names another charset.
    @Test func feedInTheCharsetItsHeaderNames() throws {
        let latin1 = try #require("BEGIN:VEVENT\r\nDTSTART:20261212T130000Z\r\nSUMMARY:Wiener Neustädter SC : Ternitz\r\nEND:VEVENT\r\n"
            .data(using: .isoLatin1))

        let declared = try #require(ICalendar.events(latin1, charset: "ISO-8859-1", defaultTimeZone: prague).first)
        let undeclared = try #require(ICalendar.events(latin1, defaultTimeZone: prague).first)

        let title = "Wiener Neustädter SC : Ternitz"
        #expect(declared.summary == title)
        #expect(undeclared.summary != title)
        #expect(ICalendar.encoding("\"windows-1250\"") == .windowsCP1250)
        #expect(ICalendar.encoding("utf-8") == nil)
    }
}

private let homeSide: Bool? = true
private let awaySide: Bool? = false
private let unknownSide: Bool? = nil

struct FixtureTitleTests {
    @Test func homeAndAwayFromTheClubName() throws {
        let home = try #require(FixtureTitle.parse("TJ Sokol Lipová - FK Dubina", club: "Sokol Lipová"))
        #expect(home.opponent == "FK Dubina")
        #expect(home.isHome == homeSide)

        let away = try #require(FixtureTitle.parse("FK Dubina – TJ Sokol Lipová 2:1", club: "TJ Sokol Lipová"))
        #expect(away.opponent == "FK Dubina")
        #expect(away.isHome == awaySide)

        // Feed without diacritics, a competition prefix and "vs."
        let prefixed = try #require(FixtureTitle.parse("I.A třída: SK Olsany vs. Sokol Lipova", club: "TJ Sokol Lipová"))
        #expect(prefixed.opponent == "SK Olsany")
        #expect(prefixed.isHome == awaySide)
    }

    @Test func sharedClubWordDoesNotDecideTheSide() throws {
        let derby = try #require(FixtureTitle.parse("TJ Sokol Dubina - TJ Sokol Lipová B", club: "Sokol Lipová"))
        #expect(derby.opponent == "TJ Sokol Dubina")
        #expect(derby.isHome == awaySide)

        let official = try #require(FixtureTitle.parse("TJ Sokol Lipová - FK Dubina", club: "Tělovýchovná jednota Sokol Lipová, z.s."))
        #expect(official.isHome == homeSide)
    }

    /// The Austrian federation's team calendars (fussballoesterreich.at, downloaded 2. 12. 2026) write "Home : Away".
    @Test func colonBetweenTheTeams() throws {
        let home = try #require(FixtureTitle.parse("Hochwolkersdorf : Bad Fischau-Brunn", club: "SC Hochwolkersdorf/Bromberg"))
        #expect(home.opponent == "Bad Fischau-Brunn")
        #expect(home.isHome == homeSide)

        let away = try #require(FixtureTitle.parse("SPG L-O-K : Hochwolkersdorf", club: "Hochwolkersdorf"))
        #expect(away.opponent == "SPG L-O-K")
        #expect(away.isHome == awaySide)

        let prefixed = try #require(FixtureTitle.parse("1. Klasse Süd: Pfaffstätten : Hochwolkersdorf", club: "Hochwolkersdorf"))
        #expect(prefixed.opponent == "Pfaffstätten")
        let kickoffIsATeam = FixtureTitle.teams("Training : 18:00") != nil
        #expect(!kickoffIsATeam)
    }

    @Test func unknownSideAndNonMatches() throws {
        let unknown = try #require(FixtureTitle.parse("SK Olšany - FK Dubina", club: "TJ Sokol Lipová"))
        #expect(unknown.isHome == unknownSide)
        #expect(unknown.opponent == "SK Olšany – FK Dubina")

        let word = try #require(FixtureTitle.parse("Zápas Dubina", club: "Sokol Lipová"))
        #expect(word.isHome == unknownSide)

        let trainingIsMatch = FixtureTitle.parse("Trénink", club: "Sokol Lipová") != nil
        #expect(!trainingIsMatch)
        let tournamentIsMatch = FixtureTitle.parse("Frýdek-Místek turnaj", club: "Sokol Lipová") != nil
        #expect(tournamentIsMatch)
    }
}

struct FixturesTests {
    let prague = TimeZone(identifier: "Europe/Prague")!

    @Test func feedBecomesFixturesWithoutTrainingsOrDuplicates() {
        let events = ICalendarTests().feed
        var parsed = ICalendar.events(events, defaultTimeZone: prague)
        parsed.append(parsed[0])

        let fixtures = Fixtures.fixtures(from: parsed, club: "Sokol Lipová", competition: "I. A třída", source: .calendarLink)

        #expect(fixtures.map(\.opponent) == ["FK Dubina", "FK Meteor Vranov", "SK Olsany"])
        let sides: [Bool?] = [true, false, false]
        #expect(fixtures.map(\.isHome) == sides)
        #expect(fixtures.map(\.hasKickoffTime) == [true, true, false])
        #expect(fixtures.allSatisfy { $0.competition == "I. A třída" && $0.source == .calendarLink })
    }

    /// Shaped like an ÖFB team calendar (fussballoesterreich.at, downloaded 2. 12. 2026): UTC times, DURATION,
    /// "Home : Away", a folded URL, a cancelled match with STATUS and the club's trainings in the same feed.
    @Test func austrianFederationFeed() {
        let feed = [
            "BEGIN:VCALENDAR",
            "PRODID:-//Silbergrau//iCal4j 1.0//DE",
            "VERSION:2.0",
            "X-WR-CALNAME:Hochwolkersdorf",
            "X-WR-TIMEZONE:Europe/Vienna",
            "BEGIN:VEVENT",
            "DTSTART:20260815T153000Z",
            "DURATION:PT1H45M",
            "SUMMARY:Hochwolkersdorf : Oberwaltersdorf",
            "DESCRIPTION:1. Klasse Süd (1. Runde)",
            "UID:9000001",
            "URL:https://www.oefb.at/bewerbe/Spiel/Spielbericht/9000001/?Hochwolkersdorf",
            " -1-SUED-vs-Oberwaltersdorf-",
            "LOCATION:SC Hochwolkersdorf/Bromberg (Dreibuchen 34\\, 2802 Hochwolkersdorf)",
            "END:VEVENT",
            "BEGIN:VEVENT",
            "DTSTART:20260822T150000Z",
            "DURATION:PT1H45M",
            "SUMMARY:Pfaffstätten : Hochwolkersdorf",
            "UID:9000002",
            "END:VEVENT",
            "BEGIN:VEVENT",
            "DTSTART:20260829T150000Z",
            "SUMMARY:Abgesagt - Marz : Hochwolkersdorf",
            "STATUS:CANCELLED",
            "UID:9000003",
            "END:VEVENT",
            "BEGIN:VEVENT",
            "DTSTART:20260829T150000Z",
            "SUMMARY:Hochwolkersdorf : Weikersdorf",
            "UID:9000004",
            "END:VEVENT",
            "BEGIN:VEVENT",
            "DTSTART:20260902T160000Z",
            "SUMMARY:U15 Training",
            "UID:9000005",
            "END:VEVENT",
            "END:VCALENDAR",
        ].joined(separator: "\r\n")
        let events = ICalendar.events(feed, defaultTimeZone: prague)

        let club = FixtureCalendarDetector.club(in: events.map(\.summary)) ?? ""
        let fixtures = Fixtures.fixtures(from: events, club: club, competition: nil, source: .calendarLink)

        #expect(club == "Hochwolkersdorf")
        #expect(fixtures.map(\.opponent) == ["Oberwaltersdorf", "Pfaffstätten", "Weikersdorf"])
        let sides: [Bool?] = [true, false, true]
        #expect(fixtures.map(\.isHome) == sides)
    }

    @Test func refreshKeepsMatchesAddedByHand() {
        let day = Date(timeIntervalSince1970: 1_796_477_400)
        let manual = ClubFixture(kickoff: day, opponent: "Friendly", isHome: true)
        let old = ClubFixture(id: "a", kickoff: day.addingTimeInterval(86_400), opponent: "Old", isHome: true, source: .calendarLink)
        let new = ClubFixture(id: "a", kickoff: day.addingTimeInterval(2 * 86_400), opponent: "Moved", isHome: true, source: .calendarLink)

        let merged = Fixtures.replacing(.calendarLink, in: [manual, old], with: [new])

        #expect(merged.map(\.opponent) == ["Friendly", "Moved"])
    }

    /// Mid-March after a winter break from early November: the season's last match was 127 days ago. Read only
    /// 90 days back, it dropped out of the fixtures at the next refresh.
    @Test func theIPhoneCalendarIsReadAWholeSeasonBack() {
        let march = Date(timeIntervalSince1970: 1_804_939_200)
        let lastMatch = march.addingTimeInterval(-127 * 86_400), seasonStart = march.addingTimeInterval(-200 * 86_400)
        let nextSeason = march.addingTimeInterval(300 * 86_400)

        let window = Fixtures.deviceCalendarWindow(around: march)

        #expect(window.contains(lastMatch))
        #expect(window.contains(seasonStart))
        #expect(window.contains(nextSeason))
        #expect(window.duration < 4 * 365 * 86_400)
    }

    @Test func weeklyMatchesAreSeparateFixtures() {
        let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let saturday = Date(timeIntervalSince1970: 1_796_477_400)

        let season = Fixtures.weekly(first: saturday, weeks: 3, opponent: "Match", isHome: nil, competition: nil, calendar: calendar)

        let gaps = zip(season, season.dropFirst()).map { $1.kickoff.timeIntervalSince($0.kickoff) }
        let week: [Double] = [7 * 86_400, 7 * 86_400]
        #expect(gaps == week)
        #expect(Set(season.map(\.id)).count == 3)
        #expect(season.allSatisfy { $0.source == .manual })
    }

    @Test func countryHintsFallBackToGeneric() {
        #expect(FixtureSourceHint.hint(country: "at").contains("fussballoesterreich.at"))
        #expect(FixtureSourceHint.hint(country: "CZ").contains("if it is offered"))
        #expect(FixtureSourceHint.hint(country: "BR") == FixtureSourceHint.generic)
        #expect(FixtureSourceHint.hint(country: nil) == FixtureSourceHint.generic)
    }

    @Test func titleWithoutSidesKeepsTheLabel() {
        let fixture = ClubFixture(kickoff: Date(), opponent: "SK Olšany – FK Dubina", isHome: nil)
        #expect(fixture.label == "SK Olšany – FK Dubina")
        #expect(ClubFixture(kickoff: Date(), opponent: "FK Dubina", isHome: false).label == "at FK Dubina")
    }
}

struct MatchScheduleTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    /// Wednesday 2026-11-25 12:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_608_000)

    private func fixture(daysFromNow days: Double, hour: Double = 15, opponent: String = "FK Dubina", home: Bool = true) -> ClubFixture {
        let start = calendar.startOfDay(for: now).addingTimeInterval(days * 86_400 + hour * 3600)
        return ClubFixture(id: opponent + "\(days)", kickoff: start, opponent: opponent, isHome: home, source: .calendarLink)
    }

    @Test func nextFixtureWinsOverTheManualDate() throws {
        let fixtures = [fixture(daysFromNow: -4), fixture(daysFromNow: 3, opponent: "SK Olšany")]
        let manual = calendar.startOfDay(for: now).addingTimeInterval(86_400)

        let next = try #require(MatchSchedule.nextMatch(fixtures: fixtures, manual: manual, now: now, calendar: calendar))
        let expected = fixtures[1].kickoff
        #expect(next == expected)
        let fallback = MatchSchedule.nextMatch(fixtures: [fixtures[0]], manual: manual, now: now, calendar: calendar)
        #expect(fallback == manual)
    }

    @Test func matchInProgressIsStillNextAndThenCountsAsPlayed() throws {
        let today = fixture(daysFromNow: 0, hour: 11)
        let next = try #require(MatchSchedule.nextFixture([today], now: now, calendar: calendar))
        #expect(next.id == today.id)

        let evening = now.addingTimeInterval(6 * 3600)
        let stillNext = MatchSchedule.nextFixture([today], now: evening, calendar: calendar) != nil
        #expect(!stillNext)
        let last = MatchSchedule.lastMatch(fixtures: [today], recordedMatches: [], now: evening, calendar: calendar)
        let expected = today.kickoff
        #expect(last == expected)
    }

    @Test func lastMatchIsTheLaterOfFixturesAndRecordings() throws {
        let fixtures = [fixture(daysFromNow: -7)]
        let recorded = calendar.startOfDay(for: now).addingTimeInterval(-3 * 86_400 + 10 * 3600)

        let last = try #require(MatchSchedule.lastMatch(fixtures: fixtures, recordedMatches: [recorded], now: now))
        #expect(last == recorded)
    }

    /// A Saturday league season with one midweek cup match, as a player would import it.
    @Test func dayAdviceFollowsTheSeason() {
        // now = Wednesday; league matches on Saturdays, a cup match on Tuesday after the next weekend.
        let season = [
            fixture(daysFromNow: -4, hour: 10, opponent: "TJ Start Lhota", home: false),
            fixture(daysFromNow: 3, hour: 15.5, opponent: "FK Dubina", home: true),
            fixture(daysFromNow: 7, hour: 18, opponent: "SK Olšany", home: false),
            fixture(daysFromNow: 10, hour: 15, opponent: "FK Meteor Vranov", home: false),
        ]
        func advice(daysFromNow days: Double) -> TrainingAdvice {
            let day = calendar.startOfDay(for: now).addingTimeInterval(days * 86_400 + 9 * 3600)
            let context = DayContext(today: day, fixtures: season, recordedMatches: [], manualNextMatch: nil,
                                     readiness: Readiness(level: .green, components: []), lastNightHours: 8,
                                     load: LoadTrend(lastSevenDays: 0, usual: nil), calendar: calendar)
            return DayPlanner.advise(context, calendar: calendar)
        }

        let thursday = advice(daysFromNow: 1)
        #expect(thursday.type == .moderate)
        let firstReason = thursday.reasons.first ?? ""
        #expect(firstReason == "Match in two days (vs FK Dubina).")
        #expect(advice(daysFromNow: 2).type == .activation)
        #expect(advice(daysFromNow: 3).type == .matchDay)
        // Sunday after the home match: no session recorded, the fixture alone counts.
        #expect(advice(daysFromNow: 4).type == .recovery)
        // Monday before the Tuesday cup match, three days after Saturday: congestion.
        let monday = advice(daysFromNow: 5)
        #expect(monday.type == .recovery)
        #expect(monday.reasons.contains { $0.hasPrefix("Two matches within") })
        #expect(advice(daysFromNow: 6).type == .activation)
    }

    /// An all-day match (no kick-off time) is upcoming until its day ends, also on days of 23 and 25 hours: 24 hours
    /// after its midnight ended it at 23:00 on the day the clocks go back.
    @Test(arguments: [("Europe/Prague", 2026, 3, 29), ("Europe/Prague", 2026, 10, 25), ("Pacific/Auckland", 2026, 4, 5),
                      ("Pacific/Auckland", 2026, 9, 27), ("UTC", 2026, 10, 25)])
    func allDayMatchLastsItsWholeDay(zone: String, year: Int, month: Int, day: Int) throws {
        let calendar = Trends.weekCalendar(timeZone: try #require(TimeZone(identifier: zone)))
        let kickoff = try #require(calendar.date(from: DateComponents(year: year, month: month, day: day)))
        let match = ClubFixture(id: "allDay", kickoff: kickoff, hasKickoffTime: false, opponent: "FK Dubina", isHome: true,
                                source: .calendarLink)
        let lateEvening = try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 23, minute: 30)))
        let nextDay = try #require(calendar.date(byAdding: .day, value: 1, to: kickoff))

        #expect(MatchSchedule.nextFixture([match], now: lateEvening, calendar: calendar)?.id == match.id)
        #expect(MatchSchedule.lastMatch(fixtures: [match], recordedMatches: [], now: lateEvening, calendar: calendar) == nil)
        #expect(MatchSchedule.nextFixture([match], now: nextDay, calendar: calendar) == nil)
        #expect(MatchSchedule.lastMatch(fixtures: [match], recordedMatches: [], now: nextDay, calendar: calendar) == kickoff)
    }
}

struct FixtureSettingsTests {
    @Test func olderSettingsHaveNoClub() throws {
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        let hasClub = settings.club != nil
        let hasSource = settings.fixtureSource != nil
        #expect(!hasClub)
        #expect(!hasSource)
    }

    @Test func unknownFixtureSourceDoesNotBreakTheSettings() throws {
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"club":"Lipová","fixtureSource":"satellite"}"#.utf8))
        let club = settings.club ?? ""
        let hasSource = settings.fixtureSource != nil
        #expect(club == "Lipová")
        #expect(!hasSource)
        #expect(settings.onboardingDone)
    }

    @Test func demoSeasonMatchesTheDemoLibrary() {
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let fixtures = DemoData.fixtures(now: now, calendar: calendar)
        let matchDays = Set(DemoData.library(now: now, calendar: calendar).filter { $0.kind == .match }.map { calendar.startOfDay(for: $0.startDate) })
        let pastDays = Set(fixtures.filter { $0.kickoff <= now }.map { calendar.startOfDay(for: $0.kickoff) })

        #expect(matchDays.isSubset(of: pastDays))
        let next = MatchSchedule.nextFixture(fixtures, now: now.addingTimeInterval(3 * 3600), calendar: calendar)
        let nextOpponent = next?.opponent ?? ""
        #expect(nextOpponent == "TJ Družstevník Podhradí")
    }

    /// A training title with a separator is not a match, whatever the separator; real matches stay matches.
    @Test func trainingTitlesWithSeparatorsAreNotMatches() throws {
        let club = "Sokol Lipová"
        for title in ["Trénink - hřiště B", "Trénink - umělka", "Trénink – umělka", "Trénink: hřiště B", "Trénink v hale",
                      "Schůzka v klubovně", "Training - pitch B", "Trénink Sokol Lipová - hřiště", "Oslava v hospodě",
                      "Sokol Lipová trénink - Dubina hala"] {
            #expect(FixtureTitle.parse(title, club: club) == nil, "\(title)")
        }
        let home = try #require(FixtureTitle.parse("Sokol Lipová - FK Dubina", club: club))
        #expect(home.isHome == true)
        let hyphenAway = try #require(FixtureTitle.parse("Frýdek-Místek - Sokol Lipová", club: club))
        #expect(hyphenAway.isHome == false && hyphenAway.opponent == "Frýdek-Místek")
        let hyphenOther = try #require(FixtureTitle.parse("FK Frýdek-Místek - SK Dubina", club: club))
        #expect(hyphenOther.isHome == unknownSide)
        let scored = try #require(FixtureTitle.parse("Lipová - Dubina 2:1", club: "Tělovýchovná jednota Bohdalec"))
        #expect(scored.isHome == unknownSide)
        #expect(FixtureTitle.parse("Zápas Lipová - Dubina", club: "Bohdalec") != nil)
    }

    @Test func aRepeatedTrainingFromTheDeviceCalendarGivesNoFixtures() {
        let start = Date(timeIntervalSince1970: 1_788_613_200)
        let events = (0..<4).map { week in
            CalendarEvent(uid: "tr\(week)", summary: "Trénink - umělka", location: nil,
                          start: start.addingTimeInterval(Double(week) * 7 * 86_400), allDay: false)
        } + [CalendarEvent(uid: "m1", summary: "Sokol Lipová - FK Dubina", location: nil, start: start, allDay: false)]

        let fixtures = Fixtures.fixtures(from: events, club: "Sokol Lipová", competition: nil, source: .deviceCalendar)

        #expect(fixtures.map(\.id) == ["m1"])
    }
}
