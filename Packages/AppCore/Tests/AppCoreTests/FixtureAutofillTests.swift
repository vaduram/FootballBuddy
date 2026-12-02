@testable import AppCore
import Foundation
import Testing

struct FixtureAutofillTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Prague")!
        return c
    }()

    func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    var fixtures: [AppCore.Fixture] {
        [
            AppCore.Fixture(id: "dubina", kickoff: date(5, 14, 30), opponent: "FK Dubina", isHome: true,
                        competition: "I. A třída", source: .calendarLink),
            AppCore.Fixture(id: "vranov", kickoff: date(12, 10, 15), opponent: "FK Meteor Vranov", isHome: false,
                        competition: "I. A třída", source: .calendarLink),
            AppCore.Fixture(id: "olsany", kickoff: date(19, 0), hasKickoffTime: false, opponent: "SK Olšany", isHome: nil,
                        source: .calendarLink),
        ]
    }

    // MARK: Session to fixture

    @Test func picksTheClosestTimedKickoffWithinThreeHours() {
        let early = MatchDiaryPrefill.fixture(for: date(5, 12, 0), in: fixtures, calendar: calendar)
        let late = MatchDiaryPrefill.fixture(for: date(5, 17, 20), in: fixtures, calendar: calendar)
        let tooEarly = MatchDiaryPrefill.fixture(for: date(5, 11, 20), in: fixtures, calendar: calendar)
        let otherDay = MatchDiaryPrefill.fixture(for: date(6, 14, 30), in: fixtures, calendar: calendar)
        let dubina = "dubina"
        #expect(early?.id == dubina)
        #expect(late?.id == dubina)
        #expect(tooEarly == nil)
        #expect(otherDay == nil)
    }

    @Test func allDayFixtureMatchesAnyTimeThatDay() {
        let found = MatchDiaryPrefill.fixture(for: date(19, 17, 45), in: fixtures, calendar: calendar)
        let olsany = "olsany"
        #expect(found?.id == olsany)
    }

    @Test func fillsOpponentNameAndLinkOfAFreshMatch() {
        let record = SessionRecord(kind: .match, startDate: date(5, 14, 10))
        let filled = FixtureAutofill.fill(record, fixtures: fixtures, calendar: calendar)
        let link = filled?.fixture
        let opponent = "FK Dubina", name = fixtures[0].label, home = true, competition = "I. A třída", id = "dubina"
        #expect(filled?.opponent == opponent)
        #expect(filled?.name == name)
        #expect(link?.isHome == home)
        #expect(link?.competition == competition)
        #expect(link?.fixtureID == id)
    }

    @Test func keepsWhatThePlayerEntered() {
        var record = SessionRecord(kind: .match, startDate: date(5, 14, 10))
        record.details.name = "Derby"
        record.details.opponent = "Dubina B"
        let filled = FixtureAutofill.fill(record, fixtures: fixtures, calendar: calendar)
        let name = "Derby", opponent = "Dubina B", id = "dubina"
        #expect(filled?.name == name)
        #expect(filled?.opponent == opponent)
        #expect(filled?.fixture?.fixtureID == id)
    }

    @Test func aLinkedSessionIsNotFilledAgain() {
        var record = SessionRecord(kind: .match, startDate: date(5, 14, 10))
        record.details = FixtureAutofill.fill(record, fixtures: fixtures, calendar: calendar) ?? record.details
        record.details.opponent = nil
        record.details.name = "Edited"
        let again = FixtureAutofill.fill(record, fixtures: fixtures, calendar: calendar)
        #expect(again == nil)
    }

    @Test func aTrainingKeepsTheKindThePlayerChose() {
        let record = SessionRecord(kind: .training, startDate: date(5, 14, 10))
        let filled = FixtureAutofill.fill(record, fixtures: fixtures, calendar: calendar)
        #expect(filled == nil)
    }

    @Test func scoreArrivesWhenTheCalendarTitleGetsIt() {
        var record = SessionRecord(kind: .match, startDate: date(12, 10, 0))
        record.details = FixtureAutofill.fill(record, fixtures: fixtures, calendar: calendar) ?? record.details
        let before = FixtureAutofill.laterScore(record, fixtures: fixtures, calendar: calendar)
        #expect(before == nil)
        var played = fixtures
        // Away at Vranov, title "FK Meteor Vranov – TJ Sokol Lipová 2:1".
        played[1].score = FixtureScore(home: 2, away: 1)
        let after = FixtureAutofill.laterScore(record, fixtures: played, calendar: calendar)
        let goalsFor = 1, goalsAgainst = 2
        #expect(after?.goalsFor == goalsFor)
        #expect(after?.goalsAgainst == goalsAgainst)
        record.details.goalsFor = 3
        record.details.goalsAgainst = 0
        let entered = FixtureAutofill.laterScore(record, fixtures: played, calendar: calendar)
        #expect(entered == nil)
    }

    @Test func watchDefaultNamesInEveryLanguageCountAsUnnamed() {
        for language in AppLanguage.allCases {
            #expect(FixtureAutofill.isDefaultName(L10n.strings(language).kindMatch))
            #expect(FixtureAutofill.isDefaultName(L10n.strings(language).kindTraining))
        }
        #expect(FixtureAutofill.isDefaultName("  "))
        #expect(!FixtureAutofill.isDefaultName("Derby"))
    }

    @Test func linkSurvivesCodingAndOldDetailsStillDecode() throws {
        var details = SessionDetails(name: "vs FK Dubina", opponent: "FK Dubina")
        details.fixture = FixtureLink(fixtures[0])
        let decoded = try JSONDecoder().decode(SessionDetails.self, from: JSONEncoder().encode(details))
        #expect(decoded == details)
        let old = #"{"name":"Match","notes":""}"#
        let legacy = try JSONDecoder().decode(SessionDetails.self, from: Data(old.utf8))
        #expect(legacy.fixture == nil)
    }

    // MARK: Watch start screen

    @Test func watchOffersTheMatchFromAnHourBeforeToHalfAnHourAfterKickoff() {
        let kickoff = date(5, 14, 30)
        let matches = [WatchMatch(kickoff: kickoff, label: "vs FK Dubina"),
                       WatchMatch(kickoff: date(12, 10, 15), label: "at FK Meteor Vranov")]
        let hourBefore = FixtureAutofill.currentMatch(matches, now: kickoff.addingTimeInterval(-60 * 60))
        let tooEarly = FixtureAutofill.currentMatch(matches, now: kickoff.addingTimeInterval(-61 * 60))
        let late = FixtureAutofill.currentMatch(matches, now: kickoff.addingTimeInterval(30 * 60))
        let tooLate = FixtureAutofill.currentMatch(matches, now: kickoff.addingTimeInterval(31 * 60))
        let label = "vs FK Dubina"
        #expect(hourBefore?.label == label)
        #expect(tooEarly == nil)
        #expect(late?.label == label)
        #expect(tooLate == nil)
    }

    // MARK: Import from another watch

    var schedule: WeeklySchedule {
        // Tuesday and Thursday 18:00, 90 min (1 = Sunday).
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
    }

    @Test func importAtFixtureTimeIsTheMatch() {
        let guess = FixtureAutofill.importKind(start: date(5, 14, 20), fixtures: fixtures, schedule: schedule, calendar: calendar)
        #expect(guess?.kind == .match)
        let dubina = "dubina"
        #expect(guess?.fixture?.id == dubina)
    }

    @Test func importAtTeamTrainingTimeIsTraining() {
        // 8 Dec 2026 is a Tuesday.
        let guess = FixtureAutofill.importKind(start: date(8, 17, 40), fixtures: fixtures, schedule: schedule, calendar: calendar)
        let kind = guess?.kind
        #expect(kind == .training)
        #expect(guess?.fixture == nil)
    }

    @Test func importAtAnUnknownTimeAsks() {
        let morning = FixtureAutofill.importKind(start: date(8, 9, 0), fixtures: fixtures, schedule: schedule, calendar: calendar)
        let freeDay = FixtureAutofill.importKind(start: date(9, 18, 0), fixtures: fixtures, schedule: schedule, calendar: calendar)
        #expect(morning == nil)
        #expect(freeDay == nil)
    }

    @Test func aFixtureWinsOverATrainingTheSameEvening() {
        // A cup match on a Thursday at training time.
        let cup = AppCore.Fixture(id: "cup", kickoff: date(10, 18, 0), opponent: "TJ Hlubočky", isHome: true, source: .manual)
        let guess = FixtureAutofill.importKind(start: date(10, 17, 30), fixtures: [cup], schedule: schedule, calendar: calendar)
        #expect(guess?.kind == .match)
    }

    /// 19 Dec has an all-day fixture: the day is a match day, but a run that morning is not the match.
    @Test func anAllDayFixtureLeavesTheImportToThePlayer() {
        let morningRun = FixtureAutofill.importKind(start: date(19, 7, 30), fixtures: fixtures, schedule: schedule, calendar: calendar)
        let afternoon = FixtureAutofill.importKind(start: date(19, 15, 0), fixtures: fixtures, schedule: schedule, calendar: calendar)
        #expect(morningRun == nil)
        #expect(afternoon == nil)
    }

    @Test func anImportedMatchIsNamedAfterItsFixtureNotTheFile() {
        var timed = SessionRecord(kind: .match, startDate: date(5, 14, 10))
        timed.details.name = "Afternoon Run"
        var allDay = SessionRecord(kind: .match, startDate: date(19, 15, 0))
        allDay.details.name = "Afternoon Run"
        var training = SessionRecord(kind: .training, startDate: date(5, 14, 10))
        training.details.name = "Afternoon Run"

        let match = FixtureAutofill.fillImported(timed, fixtures: fixtures, calendar: calendar)
        let saidMatch = FixtureAutofill.fillImported(allDay, fixtures: fixtures, calendar: calendar)
        let kept = FixtureAutofill.fillImported(training, fixtures: fixtures, calendar: calendar)

        let dubina = "dubina", olsany = "olsany", fileName = "Afternoon Run"
        #expect(match.name == fixtures[0].label)
        #expect(match.fixture?.fixtureID == dubina)
        #expect(saidMatch.name == fixtures[2].label)
        #expect(saidMatch.fixture?.fixtureID == olsany)
        #expect(kept.name == fileName)
        #expect(kept.fixture == nil)
    }
}
