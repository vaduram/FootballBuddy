@testable import AppCore
import Foundation
import Testing

/// Format and type of a match, the enjoyment answer, the rating by result and "I play for fun" (package B7a).
struct MatchRecordTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 15) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    func summary(_ start: Date, minutes: Double = 90, km: Double = 10, diary: MatchDiary? = nil,
                 score: (Int, Int)? = nil) -> SessionSummary {
        let record = SessionRecord(kind: .match, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = minutes * 60
        s.meters = km * 1000
        s.sprints = 18
        s.standardSprints = 18
        s.highSpeedMeters = 600
        s.standardHighSpeedMeters = 600
        s.accelerations = 20
        s.topSpeed = 8
        s.sustainedTopSpeed = 8
        s.diary = diary
        s.goalsFor = score?.0
        s.goalsAgainst = score?.1
        return s
    }

    // MARK: Storage

    @Test func aDiaryFromBeforeTheNewFieldsDecodesAndReadsAsElevenASideLeague() throws {
        let old = #"{"minutesPlayed":90,"position":"midfielder","goals":1,"assists":0,"rating":7,"isHome":true}"#
        let diary = try JSONDecoder().decode(MatchDiary.self, from: Data(old.utf8))
        #expect(diary.rating == 7)
        #expect(diary.format == nil && diary.type == nil && diary.enjoyment == nil)
        #expect(diary.effectiveFormat == .elevenASide)
        #expect(diary.effectiveType == .league)
        #expect(summary(date(2026, 9, 5), diary: diary).matchFormat == .elevenASide)
        #expect(summary(date(2026, 9, 5)).matchFormat == .elevenASide)
    }

    @Test func aDiaryWithoutTheNewFieldsWritesNoNewKeys() throws {
        let json = try #require(String(data: JSONEncoder().encode(MatchDiary(minutesPlayed: 90, rating: 7)), encoding: .utf8))
        for key in ["format", "type", "enjoyment"] { #expect(!json.contains("\"\(key)\"")) }
    }

    /// What an older app does: its diary type has no such fields, and decoding ignores unknown keys, so the match loads
    /// with what it knew and the new values are dropped when that app saves the match again.
    @Test func anOlderAppReadsANewDiaryAndIgnoresTheNewFields() throws {
        struct OlderDiary: Codable {
            var minutesPlayed: Int?
            var position: PlayingPosition?
            var goals: Int
            var assists: Int
            var rating: Int?
            var isHome: Bool?
        }
        let new = MatchDiary(minutesPlayed: 60, goals: 2, rating: 8, format: .fiveASide, type: .friendly, enjoyment: 4)
        let older = try JSONDecoder().decode(OlderDiary.self, from: JSONEncoder().encode(new))
        #expect(older.rating == 8 && older.goals == 2 && older.minutesPlayed == 60)
    }

    @Test func newFieldsSurviveTheTransferCodecAndABackup() throws {
        var record = SessionRecord(kind: .match, startDate: date(2026, 9, 5))
        record.details.diary = MatchDiary(minutesPlayed: 50, rating: 6, format: .indoor, type: .veterans, enjoyment: 5)
        record.details.goalsFor = 3
        record.details.goalsAgainst = 3
        let transferred = try SessionCodec.decode(SessionCodec.encodeForTransfer(record))
        #expect(transferred.details.diary == record.details.diary)

        var settings = AppSettings()
        settings.playForFun = true
        settings.setHalfMinutes(25, for: .indoor)
        let contents = BackupContents(createdAt: date(2026, 9, 6), appVersion: "1.0", sessions: [record], settings: settings)
        let (restored, skipped) = try BackupArchive.decode(BackupArchive.encode(contents))
        #expect(skipped == 0)
        #expect(restored.sessions.first?.details.diary == record.details.diary)
        #expect(restored.settings?.playForFun == true)
        #expect(restored.settings?.halfMinutes(for: .indoor) == 25)
    }

    @Test func theSharedRecordingKeepsTheNewFieldsOnTheDevice() throws {
        var record = SessionRecord(kind: .match, startDate: date(2026, 9, 5))
        record.details.diary = MatchDiary(minutesPlayed: 50, rating: 6, format: .indoor, type: .veterans, enjoyment: 5)
        let shared = record.forSharing
        #expect(shared.details.diary == MatchDiary(minutesPlayed: 50, rating: 6))
        #expect(record.details.diary?.format == .indoor)
    }

    @Test func aFormatAddedLaterDropsOnlyThatField() throws {
        let future = #"{"minutesPlayed":90,"goals":0,"assists":0,"rating":7,"format":"13","type":"cup","enjoyment":9}"#
        let diary = try JSONDecoder().decode(MatchDiary.self, from: Data(future.utf8))
        #expect(diary.rating == 7)
        #expect(diary.format == nil && diary.type == nil)
        #expect(diary.enjoyment == 5)
    }

    @Test func enjoymentStaysInOneToFive() {
        #expect(MatchDiary(enjoyment: 0).enjoyment == 1)
        #expect(MatchDiary(enjoyment: 9).enjoyment == 5)
        #expect(MatchDiary().enjoyment == nil)
    }

    // MARK: Defaults

    @Test func aNewMatchStartsWithTheLastEnteredFormatAndType() {
        let none = MatchDefaults.setup(before: date(2026, 9, 12), in: [])
        #expect(none == MatchSetup(format: .elevenASide, type: .league))

        let indoor = summary(date(2026, 9, 5), diary: MatchDiary(format: .indoor, type: .friendly))
        let unentered = summary(date(2026, 9, 8))
        let sevenVeterans = summary(date(2026, 9, 10), diary: MatchDiary(format: .sevenASide, type: .veterans))
        #expect(MatchDefaults.setup(before: date(2026, 9, 12), in: [indoor, unentered]) == MatchSetup(format: .indoor, type: .friendly))
        #expect(MatchDefaults.setup(before: date(2026, 9, 12), in: [indoor, unentered, sevenVeterans])
                == MatchSetup(format: .sevenASide, type: .veterans))
        // A later match does not decide the start of an earlier one.
        #expect(MatchDefaults.setup(before: date(2026, 9, 9), in: [indoor, sevenVeterans]) == MatchSetup(format: .indoor, type: .friendly))
    }

    @Test func prefillStoresTheStartValues() throws {
        let filled = MatchDiaryPrefill.prefill(SessionDetails(name: "Match"), activeSeconds: 40 * 60, fixture: nil, position: nil,
                                               setup: MatchSetup(format: .fiveASide, type: .friendly))
        let diary = try #require(filled.diary)
        #expect(diary.format == .fiveASide && diary.type == .friendly)
        let plain = MatchDiaryPrefill.prefill(SessionDetails(name: "Match"), activeSeconds: 40 * 60, fixture: nil, position: nil)
        #expect(plain.diary?.format == .elevenASide && plain.diary?.type == .league)
    }

    // MARK: Comparison with a reference

    @Test func aReferenceIsUsedOnlyForElevenASideThatIsNotVeterans() {
        #expect(ReferenceRule.isComparable(format: .elevenASide, type: .league))
        #expect(ReferenceRule.isComparable(format: .elevenASide, type: .friendly))
        #expect(!ReferenceRule.isComparable(format: .elevenASide, type: .veterans))
        for format in [MatchFormat.nineASide, .sevenASide, .fiveASide, .indoor] {
            for type in MatchType.allCases { #expect(!ReferenceRule.isComparable(format: format, type: type)) }
        }
    }

    @Test func theContextLineFollowsTheFormatRule() throws {
        let start = date(2026, 9, 5)
        let old = summary(start, km: 10)
        let friendly = summary(start, km: 10, diary: MatchDiary(format: .elevenASide, type: .friendly))
        let indoor = summary(start, km: 10, diary: MatchDiary(format: .indoor, type: .league))
        let veterans = summary(start, km: 10, diary: MatchDiary(format: .elevenASide, type: .veterans))

        #expect(LiteratureBenchmarks.matchContext(position: .midfielder, summary: old, language: .en) != nil)
        // A friendly is a label only: the comparison stays and nothing is corrected.
        let plain = try #require(LiteratureBenchmarks.matchContext(position: .midfielder, summary: old, language: .en))
        #expect(LiteratureBenchmarks.matchContext(position: .midfielder, summary: friendly, language: .en) == plain)
        #expect(LiteratureBenchmarks.referenceNote(summary: friendly) == nil)

        for other in [indoor, veterans] {
            #expect(LiteratureBenchmarks.matchContext(position: .midfielder, summary: other, language: .en) == nil)
            let note = try #require(LiteratureBenchmarks.referenceNote(summary: other, language: .en))
            #expect(note.contains("95–113"))
        }
        #expect(LiteratureBenchmarks.referenceNote(summary: old) == nil)
    }

    @Test func theSeasonContextUsesOnlyComparableMatches() {
        let indoor = MatchDiary(format: .indoor)
        let matches = [summary(date(2026, 9, 5)), summary(date(2026, 9, 12), diary: indoor)]
        let both = LiteratureBenchmarks.seasonContext(position: .midfielder, matches: matches, language: .en)
        let one = LiteratureBenchmarks.seasonContext(position: .midfielder, matches: [matches[0]], language: .en)
        #expect(both == one)
        #expect(LiteratureBenchmarks.seasonContext(position: .midfielder, matches: [matches[1]], language: .en) == nil)
        #expect(LiteratureBenchmarks.seasonReferenceNote(matches: matches, language: .en) != nil)
        #expect(LiteratureBenchmarks.seasonReferenceNote(matches: [matches[0]], language: .en) == nil)
    }

    // MARK: Season

    @Test func theSeasonAveragesTheMostFrequentFormatAndSaysSo() throws {
        let indoor = MatchDiary(format: .indoor)
        var matches = (0..<3).map { summary(date(2026, 9, 5 + 7 * $0), km: 10) }
        matches.append(summary(date(2026, 10, 3), km: 5, diary: indoor))
        let season = Season.containing(date(2026, 9, 5), calendar: calendar)
        let mixed = SeasonCalculator.summary(matches, season: season, calendar: calendar)
        let only = SeasonCalculator.summary(Array(matches.prefix(3)), season: season, calendar: calendar)

        #expect(mixed.per90Format == .elevenASide)
        #expect(mixed.otherFormatMatches == 1)
        #expect(mixed.per90 == only.per90)
        let note = try #require(mixed.formatNote(language: .en))
        #expect(note.contains("11 a side") && note.contains("1 match"))
        #expect(only.formatNote(language: .en) == nil)
        // The totals still count every match.
        #expect(mixed.matches == 4)
    }

    @Test func aTieInFormatsGoesToTheOneWithMoreMinutes() throws {
        let five = summary(date(2026, 9, 5), minutes: 50, diary: MatchDiary(format: .fiveASide))
        let eleven = summary(date(2026, 9, 12), minutes: 90)
        let basis = try #require(FormatBasis.dominant([five, eleven]))
        #expect(basis.format == .elevenASide && basis.leftOut == 1)
    }

    // MARK: Half length

    @Test func theEnteredHalfLengthIsTheOneUsed() {
        var settings = AppSettings()
        #expect(settings.halfMinutes(for: .fiveASide) == 45)
        settings.defaultHalfMinutes = 40
        #expect(settings.halfMinutes(for: .elevenASide) == 40)
        settings.setHalfMinutes(20, for: .fiveASide)
        #expect(settings.halfMinutes(for: .fiveASide) == 20)
        #expect(settings.halfMinutes(for: .sevenASide) == 40)
        settings.setHalfMinutes(200, for: .indoor)
        #expect(settings.halfMinutes(for: .indoor) == 60)
        settings.setHalfMinutes(nil, for: .fiveASide)
        #expect(settings.halfMinutes(for: .fiveASide) == 40)
    }

    @Test func theWatchGetsTheHalfLengthOfTheFormatTheNextMatchIsAssumedToHave() {
        var settings = AppSettings()
        settings.setHalfMinutes(25, for: .fiveASide)
        let now = date(2026, 9, 20)
        func day(_ summaries: [SessionSummary]) -> WatchSettings {
            PhoneDay(now: now, calendar: calendar, settings: settings, summaries: summaries, fixtures: [], sleepNights: [],
                     activityLog: [], painLog: PainLog())
                .watchSettings(maxHeartRate: 190, analysis: nil, weekCalendar: calendar)
        }
        #expect(day([]).halfMinutes == 45)
        #expect(day([summary(date(2026, 9, 12), diary: MatchDiary(format: .fiveASide))]).halfMinutes == 25)
    }

    @Test func settingsFromBeforeLoadWithTheDefaults() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"defaultHalfMinutes":35}"#.utf8))
        #expect(old.playForFun == false)
        #expect(old.halfMinutesByFormat.isEmpty)
        #expect(old.halfMinutes(for: .nineASide) == 35)
        var changed = old
        changed.playForFun = true
        changed.setHalfMinutes(30, for: .nineASide)
        let again = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(changed))
        #expect(again.playForFun && again.halfMinutes(for: .nineASide) == 30)
    }

    // MARK: Rating by result

    func rated(_ day: Int, _ rating: Int, _ score: (Int, Int)?) -> SessionSummary {
        summary(date(2026, 9, day), diary: MatchDiary(rating: rating), score: score)
    }

    @Test func theMirrorShowsOnlyGroupsOfFiveAndNeedsTwoOfThem() throws {
        let wins = (1...5).map { rated($0, 8, (2, 0)) }
        let losses = (6...10).map { rated($0, 4, (0, 1)) }
        let draws = (11...13).map { rated($0, 6, (1, 1)) }
        let mirror = try #require(RatingByResult.mirror(wins + losses + draws))
        #expect(mirror.groups.map(\.result) == [.win, .loss])
        #expect(mirror.groups.map(\.matches) == [5, 5])
        #expect(mirror.groups.map(\.average) == [8, 4])

        #expect(RatingByResult.mirror(wins + draws) == nil)
        #expect(RatingByResult.mirror(Array(wins.prefix(4)) + Array(losses.prefix(4))) == nil)
        #expect(RatingByResult.mirror(wins) == nil)
    }

    @Test func theMirrorCountsOnlyMatchesWithAResultAndARating() throws {
        let wins = (1...5).map { rated($0, 9, (1, 0)) }
        let noResult = (6...10).map { rated($0, 3, nil) }
        let noRating = (11...15).map { summary(date(2026, 9, $0), diary: MatchDiary(), score: (0, 2)) }
        let losses = (16...20).map { rated($0, 5, (0, 2)) }
        #expect(RatingByResult.mirror(wins + noResult + noRating) == nil)
        let mirror = try #require(RatingByResult.mirror(wins + noResult + noRating + losses))
        #expect(mirror.groups.count == 2)
    }

    // MARK: I play for fun

    @Test func withTheSwitchOnARatingIsNotWaitedFor() {
        var details = SessionDetails(name: "Match")
        #expect(MatchDiaryPrefill.needsEntry(details, kind: .match, playForFun: true))
        details.diary = MatchDiary(minutesPlayed: 90)
        #expect(MatchDiaryPrefill.needsEntry(details, kind: .match))
        #expect(!MatchDiaryPrefill.needsEntry(details, kind: .match, playForFun: true))
        details.diary?.rating = 7
        #expect(!MatchDiaryPrefill.needsEntry(details, kind: .match))
    }

    @Test func theSwitchDeletesNothing() throws {
        var settings = AppSettings()
        let diary = MatchDiary(minutesPlayed: 80, rating: 8, enjoyment: 4)
        settings.playForFun = true
        settings.playForFun = false
        #expect(diary.rating == 8 && diary.enjoyment == 4)
        #expect(settings.playForFun == false)
    }
}
