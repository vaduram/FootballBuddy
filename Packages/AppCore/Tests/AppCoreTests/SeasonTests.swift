@testable import AppCore
import Foundation
import Testing

struct SeasonTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 15) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    /// A summary with chosen totals; the analysis of an empty record is replaced field by field.
    func summary(_ start: Date, kind: SessionKind = .match, minutes: Double = 90, km: Double = 9, sprints: Int = 18,
                 highSpeed: Double = 600, accelerations: Int? = 20, diary: MatchDiary? = nil,
                 score: (Int, Int)? = nil) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = minutes * 60
        s.meters = km * 1000
        s.sprints = sprints
        s.standardSprints = sprints
        s.highSpeedMeters = highSpeed
        s.standardHighSpeedMeters = highSpeed
        s.accelerations = accelerations
        s.topSpeed = 8
        s.sustainedTopSpeed = 8
        s.diary = diary
        s.goalsFor = score?.0
        s.goalsAgainst = score?.1
        return s
    }

    @Test func seasonsRunJulyToJune() {
        let late = Season.containing(date(2026, 6, 30), calendar: calendar)
        let early = Season.containing(date(2026, 7, 1), calendar: calendar)
        #expect(late.label == "2025/26")
        #expect(early.label == "2026/27")
        #expect(early.contains(date(2027, 6, 30)))
        #expect(!early.contains(date(2027, 7, 1)))
        #expect(early.previous(calendar: calendar).label == "2025/26")
        let calendarYear = Season.containing(date(2026, 3, 1), startMonth: 1, calendar: calendar)
        #expect(calendarYear.label == "2026")
    }

    @Test func perNinetyFromMatches() throws {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let all = [
            summary(date(2026, 9, 5), minutes: 90, km: 10, sprints: 20, diary: MatchDiary(goals: 1, assists: 0, rating: 7), score: (2, 1)),
            summary(date(2026, 9, 12), minutes: 90, km: 8, sprints: 16, diary: MatchDiary(minutesPlayed: 45, goals: 0, assists: 2, rating: 6), score: (1, 1)),
            summary(date(2026, 9, 9), kind: .training, minutes: 60, km: 6, sprints: 10),
        ]

        let s = SeasonCalculator.summary(all, season: season, calendar: calendar)

        let per90 = try #require(s.per90)
        #expect(per90.appearances == 2)
        #expect(per90.showsRange)
        #expect(s.matches == 2)
        #expect(s.trainings == 1)
        // 18 km in 180 recorded minutes: the 8 km were run in all 90 recorded minutes, so the diary's
        // 45 minutes played must not be the divisor (that read 12 km per 90).
        #expect(abs(per90.kilometres - 9) < 0.001)
        #expect(abs(per90.sprints - 18) < 0.001)
        #expect(s.matchMinutes == 135)
        #expect(s.goals == 1)
        #expect(s.assists == 2)
        let average = try #require(s.ratingAverage)
        #expect(abs(average - 6.5) < 0.001)
        #expect(s.wins == 1)
        #expect(s.draws == 1)
        #expect(s.losses == 0)
        let best = try #require(s.bestMatches.first)
        #expect(best.diary?.rating == 7)
    }

    @Test func trainingNeverFeedsPerNinety() {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let all = [
            summary(date(2026, 9, 5), kind: .training, minutes: 60, km: 6),
            summary(date(2026, 9, 7), kind: .training, minutes: 60, km: 6),
            summary(date(2026, 9, 9), minutes: 30, km: 3),
        ]

        let s = SeasonCalculator.summary(all, season: season, calendar: calendar)

        #expect(s.per90 == nil)
        #expect(s.notes(.strings(.en)) == [SeasonStrings.strings(.en).noMatchYet])
    }

    @Test func appearancesUnderThirtyMinutesAreLeftOut() throws {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let all = [
            summary(date(2026, 9, 5), km: 10),
            summary(date(2026, 9, 12), minutes: 20, km: 3),
        ]

        let s = SeasonCalculator.summary(all, season: season, calendar: calendar)

        let per90 = try #require(s.per90)
        #expect(abs(per90.kilometres - 10) < 0.001)
        #expect(per90.appearances == 1)
        #expect(per90.margin == nil)
        #expect(s.shortAppearances == 1)
        #expect(s.notes(.strings(.en)).count == 2)
    }

    @Test func theRangeComesFromTheSpreadBetweenMatches() throws {
        let all = [summary(date(2026, 9, 5), km: 10), summary(date(2026, 9, 12), km: 8)]
        let per90 = try #require(SeasonCalculator.per90(SeasonCalculator.qualifyingMatches(all)))
        let margin = try #require(per90.margin)
        // Rates 10 and 8 km: SD √2, so ± 1.96 · √2 / √2.
        #expect(abs(per90.kilometres - 9) < 0.001)
        #expect(abs(margin.kilometres - 1.96) < 0.001)
        let five = (0..<5).map { summary(date(2026, 9, 5 + 7 * $0), km: 9) }
        let settled = try #require(SeasonCalculator.per90(five))
        #expect(!settled.showsRange)
        #expect(settled.margin?.kilometres == 0)
    }

    @Test func trendAgainstLastSeasonOnTheSameBasis() throws {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let all = [
            summary(date(2025, 10, 4), km: 8, sprints: 16),
            summary(date(2025, 11, 4), km: 8, sprints: 16),
            summary(date(2026, 9, 5), km: 9, sprints: 20),
            summary(date(2026, 9, 12), km: 9, sprints: 20),
        ]

        let s = SeasonCalculator.summary(all, season: season, calendar: calendar)

        let trend = try #require(s.trend)
        #expect(trend.basis == .previousSeason)
        #expect(abs(trend.kilometresChange - 12.5) < 0.001)
        #expect(abs(trend.sprintsChange - 25) < 0.001)
        #expect(SeasonStrings.strings(.cs).trend(trend) == "Na 90 minut proti minulé sezóně: vzdálenost +13 %, sprinty +25 %.")
    }

    @Test func trendAgainstTheFirstHalfWithoutALastSeason() throws {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let all = (0..<4).map { i in summary(date(2026, 9, 5 + 7 * i), km: i < 2 ? 10 : 9) }

        let s = SeasonCalculator.summary(all, season: season, calendar: calendar)

        let trend = try #require(s.trend)
        #expect(trend.basis == .firstHalf)
        #expect(abs(trend.kilometresChange - -10) < 0.001)
        #expect(SeasonStrings.percent(trend.kilometresChange) == "−10 %")
    }

    @Test func noMixedBasisTrend() {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let all = [
            summary(date(2025, 10, 4), kind: .training, minutes: 120, km: 10),
            summary(date(2026, 9, 5), km: 9),
            summary(date(2026, 9, 12), km: 9),
        ]

        let s = SeasonCalculator.summary(all, season: season, calendar: calendar)

        let basis = s.trend?.basis
        #expect(basis != .previousSeason)
    }

    @Test func scoreOnlyAtTheEndOfATwoTeamTitle() throws {
        let score = try #require(FixtureTitle.score("TJ Sokol Lipová - FK Dubina 2:1"))
        #expect(score.home == 2)
        #expect(score.away == 1)
        let dashed = try #require(FixtureTitle.score("Sokol - Dubina (0-3)"))
        #expect(dashed.away == 3)
        #expect(FixtureTitle.score("Sokol - Dubina") == nil)
        #expect(FixtureTitle.score("Training 18:30") == nil)
        let forAway = score.forClub(isHome: false)
        #expect(forAway.goalsFor == 1)
        #expect(forAway.goalsAgainst == 2)
    }

    @Test func fixturesCarryTheScoreFromTheTitle() throws {
        let event = CalendarEvent(uid: "e1", summary: "TJ Sokol Lipová - FK Dubina 2:1", location: nil, start: date(2026, 9, 5),
                                  allDay: false)
        let fixture = try #require(Fixtures.fixtures(from: [event], club: "Sokol Lipová", competition: nil, source: .manual).first)
        #expect(fixture.score == FixtureScore(home: 2, away: 1))
        #expect(fixture.isHome == true)
    }

    /// An all-day fixture (kickoff time unknown) belongs to the match recorded on its day, in whatever zone the calendar is.
    @Test(arguments: ["Europe/Prague", "UTC", "America/Los_Angeles", "Pacific/Kiritimati"])
    func aFixtureWithoutKickoffTimeMatchesTheRecordingOfItsDay(_ zone: String) throws {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = TimeZone(identifier: zone)!
        let midnight = local.date(from: DateComponents(year: 2026, month: 9, day: 5))!
        let allDay = AppCore.Fixture(kickoff: midnight, hasKickoffTime: false, opponent: "FK Dubina", isHome: true)
        func recorded(_ day: Int, _ hour: Int) -> Date { local.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))! }

        #expect(MatchDiaryPrefill.fixture(for: recorded(5, 15), in: [allDay], calendar: local)?.opponent == "FK Dubina")
        #expect(MatchDiaryPrefill.fixture(for: recorded(5, 1), in: [allDay], calendar: local)?.opponent == "FK Dubina")
        #expect(MatchDiaryPrefill.fixture(for: recorded(5, 23), in: [allDay], calendar: local)?.opponent == "FK Dubina")
        #expect(MatchDiaryPrefill.fixture(for: recorded(6, 15), in: [allDay], calendar: local) == nil)
        #expect(MatchDiaryPrefill.fixture(for: recorded(4, 15), in: [allDay], calendar: local) == nil)
        let timed = AppCore.Fixture(kickoff: recorded(5, 13), opponent: "SK Olšany", isHome: false)
        #expect(MatchDiaryPrefill.fixture(for: recorded(5, 15), in: [allDay, timed], calendar: local)?.opponent == "SK Olšany")
    }

    @Test func prefillFromRecordingAndFixtureKeepsWhatThePlayerEntered() throws {
        let fixture = AppCore.Fixture(kickoff: date(2026, 9, 5, 15), opponent: "FK Dubina", isHome: false,
                                      score: FixtureScore(home: 3, away: 1))
        let found = MatchDiaryPrefill.fixture(for: date(2026, 9, 5, 16), in: [fixture], calendar: calendar)
        #expect(found?.opponent == "FK Dubina")
        #expect(MatchDiaryPrefill.fixture(for: date(2026, 9, 5, 20), in: [fixture], calendar: calendar) == nil)

        let filled = MatchDiaryPrefill.prefill(SessionDetails(name: "Match"), activeSeconds: 88 * 60,
                                               fixture: fixture, position: .midfielder)
        #expect(filled.opponent == "FK Dubina")
        #expect(filled.goalsFor == 1)
        #expect(filled.goalsAgainst == 3)
        let diary = try #require(filled.diary)
        #expect(diary.minutesPlayed == 88)
        #expect(diary.position == PlayingPosition.midfielder)
        #expect(diary.isHome == false)

        let entered = SessionDetails(name: "Match", opponent: "Slavoj", goalsFor: 0, goalsAgainst: 0,
                                     diary: MatchDiary(minutesPlayed: 60, goals: 1, rating: 8))
        let kept = MatchDiaryPrefill.prefill(entered, activeSeconds: 88 * 60, fixture: fixture, position: .defender)
        #expect(kept == entered)
        #expect(!MatchDiaryPrefill.needsEntry(kept, kind: .match))
        #expect(MatchDiaryPrefill.needsEntry(filled, kind: .match))
        #expect(!MatchDiaryPrefill.needsEntry(filled, kind: .training))
    }

    @Test func olderDetailsAndSummariesStillDecode() throws {
        let details = try JSONDecoder().decode(SessionDetails.self, from: Data(#"{"name":"Match","notes":""}"#.utf8))
        #expect(details.diary == nil)

        let record = SessionRecord(kind: .match, startDate: date(2026, 9, 5))
        let current = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                               context: AnalysisContext(currentYear: 2026)))
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(current)) as! [String: Any]
        for key in ["diary", "opponent", "goalsFor", "goalsAgainst"] { json.removeValue(forKey: key) }
        let old = try JSONDecoder().decode(SessionSummary.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.diary == nil)
    }

    @Test func diaryClampsAndRoundTripsThroughTheCompactCodec() throws {
        let diary = MatchDiary(minutesPlayed: 400, goals: -1, assists: 2, rating: 14, isHome: true)
        #expect(diary.minutesPlayed == 200)
        #expect(diary.goals == 0)
        #expect(diary.rating == 10)

        var record = SessionRecord(kind: .match, startDate: date(2026, 9, 5))
        record.details.diary = diary
        let decoded = try SessionCodec.decode(SessionCodec.encodeForTransfer(record))
        #expect(decoded.details.diary == diary)
    }

    @Test func demoSeasonHasDiariesAndTheLatestMatchWaits() throws {
        let now = Date(timeIntervalSince1970: 1_795_900_000)
        var settings = AppSettings()
        settings.pitches = [DemoData.pitch]
        let library = SessionLibrary(store: InMemorySessionStore())
        for record in DemoData.library(now: now) {
            try library.save(record, settings: settings, now: now)
        }
        let summaries = try library.summaries()

        let s = SeasonCalculator.summary(summaries, season: Season.containing(now))

        #expect(s.matches == 13)
        #expect(s.goals == 6)
        #expect(s.assists == 4)
        #expect(s.ratedMatches == 12)
        #expect(s.per90 != nil)
        let best = try #require(s.bestMatches.first)
        #expect(best.opponent == "TJ Slavoj Krásná")
        let latest = try #require(summaries.first { $0.kind == .match })
        let details = try library.store.record(latest.id).details
        #expect(MatchDiaryPrefill.needsEntry(details, kind: .match))
        let fixture = MatchDiaryPrefill.fixture(for: latest.startDate, in: DemoData.fixtures(now: now, calendar: calendar), calendar: calendar)
        #expect(fixture?.opponent == "FC Viktorie Brod")
        #expect(SeasonStrings.strings(.cs).fewMatches(2) == "Zatím jen 2 zápasy: do 5 zápasů ukazuje každé číslo na 90 minut i pravděpodobné rozpětí (±).")
    }
}
