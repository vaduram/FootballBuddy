@testable import AppCore
import Foundation
import Testing

/// The match diary's counters and two reflection questions (package D7a): old data, bounds, the counters by position, the
/// prefill, the season totals, the "last time" line, and the player's own words staying on the device.
struct DiaryReflectionTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 15) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    func summary(_ start: Date, kind: SessionKind = .match, diary: MatchDiary? = nil) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.diary = diary
        return s
    }

    func decode(_ json: String) throws -> MatchDiary {
        try JSONDecoder().decode(MatchDiary.self, from: Data(json.utf8))
    }

    func text(_ data: Data) -> String { String(decoding: data, as: UTF8.self) }

    // MARK: Old data

    @Test func aDiaryFromBeforeTheCountersDecodesUnchangedAndEncodesWithoutTheNewKeys() throws {
        let old = #"{"minutesPlayed":90,"position":"midfielder","goals":1,"assists":0,"rating":7,"isHome":true,"enjoyment":4}"#
        let diary = try decode(old)
        #expect(diary == MatchDiary(minutesPlayed: 90, position: .midfielder, goals: 1, assists: 0, rating: 7, isHome: true, enjoyment: 4))
        #expect(diary.shotsOnTarget == nil && diary.saves == nil && diary.goalsConceded == nil)
        #expect(diary.wentWell == nil && diary.nextTime == nil)
        let json = text(try JSONEncoder().encode(diary))
        for key in ["shotsOnTarget", "saves", "goalsConceded", "wentWell", "nextTime"] {
            #expect(!json.contains(key), "\(key)")
        }
    }

    @Test func anOlderAppReadingANewerDiaryKeepsTheRestOfIt() throws {
        let full = MatchDiary(minutesPlayed: 80, position: .goalkeeper, goals: 0, assists: 1, rating: 6, isHome: false,
                              format: .nineASide, saves: 5, goalsConceded: 2,
                              wentWell: DiaryAnswer(tags: ["calm"], text: "Calm."), nextTime: DiaryAnswer(tags: ["communication"]))
        let json = try JSONEncoder().encode(full)
        // What the version before this package does with it: it reads the keys it knows and ignores the others.
        struct Before: Decodable {
            var minutesPlayed: Int?
            var position: PlayingPosition?
            var goals: Int
            var assists: Int
            var rating: Int?
            var isHome: Bool?
        }
        let before = try JSONDecoder().decode(Before.self, from: json)
        #expect(before.minutesPlayed == 80 && before.position == .goalkeeper && before.goals == 0)
        #expect(before.assists == 1 && before.rating == 6 && before.isHome == false)
    }

    @Test func aBackupCarriesTheCountersAndTheAnswersBack() throws {
        var record = SessionRecord(kind: .match, startDate: date(2026, 12, 1))
        record.details.diary = MatchDiary(minutesPlayed: 90, position: .forward, shotsOnTarget: 3,
                                          wentWell: DiaryAnswer(tags: ["shooting", "futureWord"], text: "Hit the target."))
        let data = try BackupArchive.encode(BackupContents(createdAt: date(2026, 12, 2), appVersion: "0.1.0", sessions: [record]))
        let (restored, _) = try BackupArchive.decode(data)
        #expect(restored.sessions.first?.details.diary == record.details.diary)
    }

    // MARK: Bounds and tolerance

    @Test func countersStayBetweenZeroAndNinetyNine() throws {
        #expect(MatchDiary(shotsOnTarget: 150, saves: -3, goalsConceded: 99).shotsOnTarget == 99)
        #expect(MatchDiary(shotsOnTarget: 150, saves: -3, goalsConceded: 99).saves == 0)
        #expect(MatchDiary(goalsConceded: 99).goalsConceded == 99)
        #expect(MatchDiary().shotsOnTarget == nil)
        let stored = try decode(#"{"shotsOnTarget":500,"saves":-2,"goalsConceded":4}"#)
        #expect(stored.shotsOnTarget == 99 && stored.saves == 0 && stored.goalsConceded == 4)
    }

    @Test func anAnswerHoldsSixTagsAndOneHundredFortyCharacters() {
        let many = (1...9).map { "tag\($0)" }
        #expect(DiaryAnswer(tags: many).tags == ["tag1", "tag2", "tag3", "tag4", "tag5", "tag6"])
        #expect(DiaryAnswer(tags: ["effort", " effort ", "", "duels"]).tags == ["effort", "duels"])
        let long = String(repeating: "a", count: 200)
        #expect(DiaryAnswer(text: long).text?.count == 140)
        #expect(DiaryAnswer(text: "  hello \n").text == "hello")
        #expect(DiaryAnswer(text: "   ").text == nil)
        #expect(MatchDiary(wentWell: DiaryAnswer(tags: [], text: "  ")).wentWell == nil)
        var answer = DiaryAnswer(tags: ["effort", "passing", "shooting", "duels", "communication", "calm"])
        answer.toggle(.positioning)
        #expect(answer.tags.count == 6 && !answer.contains(.positioning) && !answer.canAddTag)
        answer.toggle(.calm)
        #expect(!answer.contains(.calm) && answer.canAddTag)
        answer.toggle(.positioning)
        #expect(answer.contains(.positioning))
    }

    @Test func anUnknownTagKeySurvivesARoundTripAndIsNotShown() throws {
        let diary = MatchDiary(wentWell: DiaryAnswer(tags: ["effort", "somethingFromALaterVersion"]))
        let back = try JSONDecoder().decode(MatchDiary.self, from: JSONEncoder().encode(diary))
        #expect(back.wentWell?.tags == ["effort", "somethingFromALaterVersion"])
        #expect(back.wentWell?.knownTags == [.effort])
        let onlyUnknown = DiaryAnswer(tags: ["somethingFromALaterVersion"])
        #expect(!onlyUnknown.isEmpty && !onlyUnknown.hasVisibleContent)
        #expect(MatchDiary(wentWell: onlyUnknown).visibleAnswers.isEmpty)
    }

    @Test func aValueThisVersionDoesNotReadDropsThatFieldAlone() throws {
        let diary = try decode(#"{"minutesPlayed":90,"goals":2,"rating":7,"shotsOnTarget":"many","saves":4,"wentWell":{"tags":5,"text":"ok"},"nextTime":"bad"}"#)
        #expect(diary.minutesPlayed == 90 && diary.goals == 2 && diary.rating == 7)
        #expect(diary.shotsOnTarget == nil && diary.saves == 4)
        #expect(diary.wentWell == DiaryAnswer(text: "ok"))
        #expect(diary.nextTime == nil)
    }

    // MARK: Counters by position

    @Test func theCountersFollowThePositionChosenInThisDiary() {
        #expect(DiaryCounter.shown(for: .goalkeeper) == [.saves, .goalsConceded])
        for position in [PlayingPosition.defender, .midfielder, .forward] {
            #expect(DiaryCounter.shown(for: position) == [.shotsOnTarget])
        }
        #expect(DiaryCounter.shown(for: nil) == [.shotsOnTarget])
        // A field player who went in goal for one match gets the goalkeeper's counters, whatever the profile says.
        #expect(MatchDiary(position: .goalkeeper).shownCounters == [.saves, .goalsConceded])
    }

    @Test func aCounterTheChosenPositionDoesNotShowIsNotSaved() {
        var details = SessionDetails(name: "Match", diary: MatchDiary(position: .forward, shotsOnTarget: 2, saves: 6, goalsConceded: 3))
        var saved = MatchDiaryPrefill.applyEntry(details, to: SessionDetails(name: "Match"))
        #expect(saved.diary?.shotsOnTarget == 2 && saved.diary?.saves == nil && saved.diary?.goalsConceded == nil)
        details.diary?.position = .goalkeeper
        saved = MatchDiaryPrefill.applyEntry(details, to: SessionDetails(name: "Match"))
        #expect(saved.diary?.shotsOnTarget == nil && saved.diary?.saves == 6 && saved.diary?.goalsConceded == 3)
    }

    @Test func anUntouchedCounterStoresNothingAndIsLeftOutOfTheTotals() {
        let saved = MatchDiaryPrefill.applyEntry(SessionDetails(name: "Match", diary: MatchDiary(position: .midfielder)),
                                                 to: SessionDetails(name: "Match"))
        #expect(saved.diary?.shotsOnTarget == nil)
        let matches = [summary(date(2026, 11, 1), diary: MatchDiary(shotsOnTarget: 0)),
                       summary(date(2026, 11, 8), diary: MatchDiary(shotsOnTarget: 3)),
                       summary(date(2026, 11, 15), diary: MatchDiary(position: .midfielder)),
                       summary(date(2026, 11, 22))]
        #expect(DiaryTotals.totals(matches, position: .midfielder) == [DiaryCounterTotal(counter: .shotsOnTarget, total: 3, matches: 2)])
    }

    // MARK: Goals conceded from the result

    func keeper(minutes: Int? = 90, score: (Int, Int)? = (2, 3), position: PlayingPosition = .goalkeeper) -> SessionDetails {
        SessionDetails(name: "Match", goalsFor: score?.0, goalsAgainst: score?.1,
                       diary: MatchDiary(minutesPlayed: minutes, position: position))
    }

    @Test func concededIsFilledOnlyForAWholeMatchWithAKnownResult() {
        #expect(DiaryCounters.concededPrefill(keeper(), recordedMinutes: 90, wholeMatchMinutes: 90) == 3)
        #expect(DiaryCounters.concededPrefill(keeper(minutes: 89), recordedMinutes: 90, wholeMatchMinutes: 90) == nil)
        #expect(DiaryCounters.concededPrefill(keeper(minutes: nil), recordedMinutes: 90, wholeMatchMinutes: 90) == 3)
        #expect(DiaryCounters.concededPrefill(keeper(minutes: nil), recordedMinutes: 60, wholeMatchMinutes: 90) == nil)
        #expect(DiaryCounters.concededPrefill(keeper(score: nil), recordedMinutes: 90, wholeMatchMinutes: 90) == nil)
        #expect(DiaryCounters.concededPrefill(keeper(position: .defender), recordedMinutes: 90, wholeMatchMinutes: 90) == nil)
        #expect(DiaryCounters.concededPrefill(keeper(minutes: 100), recordedMinutes: 90, wholeMatchMinutes: 90) == 3)
    }

    @Test func theWholeMatchIsTwoHalvesOfTheFormatsHalfLength() {
        var settings = AppSettings()
        #expect(DiaryCounters.wholeMatchMinutes(format: .elevenASide, settings: settings) == 2 * settings.defaultHalfMinutes)
        settings.setHalfMinutes(25, for: .fiveASide)
        #expect(DiaryCounters.wholeMatchMinutes(format: .fiveASide, settings: settings) == 50)
    }

    @Test func thePlayersOwnConcededNumberStaysAndShotsAreNeverFilled() {
        var details = keeper()
        details.diary?.goalsConceded = 1
        let saved = MatchDiaryPrefill.applyEntry(details, to: SessionDetails(name: "Match"), recordedMinutes: 90, wholeMatchMinutes: 90)
        #expect(saved.diary?.goalsConceded == 1)
        #expect(DiaryCounters.shownConceded(details, recordedMinutes: 90, wholeMatchMinutes: 90) == 1)
        let filled = MatchDiaryPrefill.applyEntry(keeper(), to: SessionDetails(name: "Match"), recordedMinutes: 90, wholeMatchMinutes: 90)
        #expect(filled.diary?.goalsConceded == 3 && filled.diary?.saves == nil && filled.diary?.shotsOnTarget == nil)
        let forward = MatchDiaryPrefill.applyEntry(keeper(position: .forward), to: SessionDetails(name: "Match"),
                                                   recordedMinutes: 90, wholeMatchMinutes: 90)
        #expect(forward.diary?.shotsOnTarget == nil && forward.diary?.goalsConceded == nil)
        let notWhole = MatchDiaryPrefill.applyEntry(keeper(minutes: 45), to: SessionDetails(name: "Match"),
                                                    recordedMinutes: 90, wholeMatchMinutes: 90)
        #expect(notWhole.diary?.goalsConceded == nil)
    }

    // MARK: Season totals

    @Test func seasonTotalsSkipMatchesWithoutAValueAndCountTheMatchesTheyComeFrom() {
        let matches = [
            summary(date(2026, 10, 3), diary: MatchDiary(position: .goalkeeper, saves: 4, goalsConceded: 2)),
            summary(date(2026, 10, 10), diary: MatchDiary(position: .goalkeeper, saves: 7)),
            summary(date(2026, 10, 17), diary: MatchDiary(position: .goalkeeper, goals: 1)),
            summary(date(2026, 10, 24), diary: MatchDiary(position: .forward, shotsOnTarget: 2)),
            summary(date(2026, 10, 31), kind: .training, diary: MatchDiary(saves: 50)),
        ]
        let totals = DiaryTotals.totals(matches, position: .goalkeeper)
        #expect(totals == [DiaryCounterTotal(counter: .saves, total: 11, matches: 2),
                           DiaryCounterTotal(counter: .goalsConceded, total: 2, matches: 1),
                           DiaryCounterTotal(counter: .shotsOnTarget, total: 2, matches: 1)])
        #expect(DiaryTotals.totals(matches, position: .midfielder).map(\.counter) == [.shotsOnTarget, .saves, .goalsConceded])
        #expect(DiaryTotals.totals([], position: nil).isEmpty)
        #expect(DiaryTotals.totals([summary(date(2026, 10, 3), diary: MatchDiary(goals: 2))], position: nil).isEmpty)
    }

    @Test func theSummaryListsTheCountersThatHaveAValueWithThePositionsOwnFirst() {
        let diary = MatchDiary(position: .goalkeeper, shotsOnTarget: 1, saves: 5)
        #expect(diary.countersWithValue.map(\.counter) == [.saves, .shotsOnTarget])
        #expect(diary.countersWithValue.map(\.value) == [5, 1])
        #expect(MatchDiary().countersWithValue.isEmpty)
    }

    // MARK: "Last time you wrote"

    var on: MatchDaySettings {
        var s = MatchDaySettings()
        s.enabled = true
        return s
    }

    func line(now: Date, _ summaries: [SessionSummary], settings: MatchDaySettings? = nil) -> String? {
        MatchDayCard.lastTimeLine(now: now, summaries: summaries, settings: settings ?? on, calendar: calendar, language: .en)
    }

    func answered(_ day: Int, month: Int = 11, hour: Int = 15, next: DiaryAnswer? = DiaryAnswer(text: "Call for the ball")) -> SessionSummary {
        summary(date(2026, month, day, hour), diary: MatchDiary(nextTime: next))
    }

    @Test func theNewestEarlierMatchWithinThirtyDaysGivesTheLine() {
        let now = date(2026, 12, 5, 14)
        #expect(line(now: now, [answered(28)]) == "Last time you wrote: Call for the ball")
        // 30 days back is still within; 31 is not.
        #expect(line(now: now, [answered(5, month: 11)]) != nil)
        #expect(line(now: now, [answered(4, month: 11)]) == nil)
        // The newest earlier match decides, even when an older one has an answer.
        let silent = summary(date(2026, 12, 1), diary: MatchDiary(wentWell: DiaryAnswer(text: "x")))
        #expect(line(now: now, [answered(20), silent]) == nil)
        #expect(line(now: now, [answered(20), silent, summary(date(2026, 12, 3), kind: .training)]) == nil)
    }

    @Test func todaysOwnMatchAndTheCardBeingOffGiveNoLine() {
        let now = date(2026, 12, 5, 14)
        let morning = summary(date(2026, 12, 5, 8), diary: MatchDiary(nextTime: DiaryAnswer(text: "Today's own")))
        #expect(line(now: now, [morning]) == nil)
        #expect(line(now: now, [morning, answered(28)]) == "Last time you wrote: Call for the ball")
        #expect(line(now: now, [answered(28)], settings: MatchDaySettings()) == nil)
        #expect(line(now: date(2026, 11, 20), [answered(28)]) == nil)
    }

    @Test func theLineShowsTheTextElseTheTagWords() {
        let now = date(2026, 12, 5, 14)
        let tags = answered(28, next: DiaryAnswer(tags: ["communication", "unknownLater", "calm"]))
        #expect(line(now: now, [tags]) == "Last time you wrote: Communication, Calm on the ball")
        #expect(line(now: now, [answered(28, next: DiaryAnswer(tags: ["unknownLater"]))]) == nil)
        #expect(line(now: now, [answered(28, next: nil)]) == nil)
        let both = answered(28, next: DiaryAnswer(tags: ["duels"], text: "Win the second ball"))
        #expect(line(now: now, [both]) == "Last time you wrote: Win the second ball")
    }

    @Test func theLineDoesNotChangeTheProcessGoal() {
        var settings = on
        settings.processGoal = "Look up before every pass"
        _ = line(now: date(2026, 12, 5, 14), [answered(28)], settings: settings)
        #expect(settings.processGoal == "Look up before every pass")
    }

    // MARK: The words stay on the device

    static let marker = "ZQXDIARYMARKER"

    func markedRecord() -> SessionRecord {
        var record = SessionRecord(kind: .match, startDate: date(2026, 12, 1))
        record.details.diary = MatchDiary(minutesPlayed: 90, position: .goalkeeper, goals: 0, rating: 6, format: .nineASide, enjoyment: 3,
                                          shotsOnTarget: 41, saves: 42, goalsConceded: 43,
                                          wentWell: DiaryAnswer(tags: ["calm"], text: Self.marker + " well"),
                                          nextTime: DiaryAnswer(tags: ["duels"], text: Self.marker + " next"))
        return record
    }

    @Test func theCountersAndTheAnswersLeaveInNoExport() throws {
        let record = markedRecord()
        // They are in the player's own copy and in the backup.
        #expect(text(try SessionCodec.encode(record)).contains(Self.marker))
        let (restored, _) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: date(2026, 12, 2), appVersion: "0.1.0",
                                                                                            sessions: [record])))
        #expect(restored.sessions.first?.details.diary?.nextTime?.text == Self.marker + " next")
        #expect(restored.sessions.first?.details.diary?.saves == 42)

        // The "Full recording for analysis" file drops all five, like the enjoyment answer, and keeps the rest of the diary.
        let shared = record.forSharing
        let json = text(try SessionCodec.encode(shared))
        #expect(!json.contains(Self.marker))
        for key in ["shotsOnTarget", "saves", "goalsConceded", "wentWell", "nextTime", "enjoyment"] {
            #expect(!json.contains("\"\(key)\""), "\(key)")
        }
        #expect(shared.details.diary == MatchDiary(minutesPlayed: 90, position: .goalkeeper, goals: 0, rating: 6))
        #expect(record.details.diary?.wentWell != nil)

        #expect(!GPX.export(record).contains(Self.marker))

        // The community's week and the watch carry no diary at all.
        let summaryOfRecord = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                                       context: AnalysisContext(currentYear: 2026)))
        let week = SharedWeekStats.from([summaryOfRecord], playerID: UUID(), weekStart: date(2026, 11, 30, 0), calendar: calendar)
        #expect(!text(try JSONEncoder().encode(week)).contains(Self.marker))
        var settings = AppSettings()
        settings.matchDay.enabled = true
        let sent = WatchSettings(settings: settings, maxHeartRate: 190)
        #expect(!text(try JSONEncoder().encode(sent)).contains(Self.marker))
        let context = try sent.context().map { "\($0.key)=\($0.value)" }.joined()
        #expect(!context.contains(Self.marker) && !context.contains("wentWell") && !context.contains("saves"))
    }

    // MARK: Nothing computed changes

    @Test func theCardTheLoadAndTheSeasonAreTheSameWithAndWithoutTheNewFields() {
        let now = date(2026, 12, 20, 12)
        let with = DemoData.library(now: now, calendar: calendar)
        let filled = with.compactMap(\.details.diary).filter { $0.hasNewFields }
        #expect(filled.count >= 3, "the demo gives some matches counters and answers")
        var without = with
        for index in without.indices {
            without[index].details.diary?.shotsOnTarget = nil
            without[index].details.diary?.saves = nil
            without[index].details.diary?.goalsConceded = nil
            without[index].details.diary?.wentWell = nil
            without[index].details.diary?.nextTime = nil
        }
        func summaries(_ records: [SessionRecord]) -> [SessionSummary] {
            records.map { SessionSummary(record: $0, analysis: SessionAnalysis(record: $0, settings: AppSettings(),
                                                                                 context: AnalysisContext(currentYear: 2026))) }
        }
        let a = summaries(with), b = summaries(without)
        for (x, y) in zip(a, b) {
            var same = x
            same.diary = y.diary
            #expect(same == y, "\(x.startDate)")
        }
        let season = Season.containing(now)
        func seasonNumbers(_ list: [SessionSummary]) -> SeasonSummary {
            var s = SeasonCalculator.summary(list, season: season, calendar: calendar)
            s.bestMatches = []
            return s
        }
        #expect(seasonNumbers(a) == seasonNumbers(b))
        #expect(PlayerRatingCalculator.rating(summaries: a, season: season, position: .midfielder, now: now, calendar: calendar)
                == PlayerRatingCalculator.rating(summaries: b, season: season, position: .midfielder, now: now, calendar: calendar))
        #expect(a.map(\.load) == b.map(\.load))
    }

    @Test func theDemoShowsTheNewPartsWhereTheScreensLookForThem() {
        let now = date(2026, 12, 20, 12)
        let records = DemoData.library(now: now, calendar: calendar)
        let diaries = records.filter { $0.kind == .match }.compactMap(\.details.diary)
        #expect(diaries.filter { $0.shotsOnTarget != nil }.count >= 3)
        let summaries = records.map { SessionSummary(record: $0, analysis: SessionAnalysis(record: $0, settings: AppSettings(),
                                                                                              context: AnalysisContext(currentYear: 2026))) }
        // The match-day card's line: the newest match before the demo's match day has a "next time" answer.
        #expect(MatchDayCard.lastTimeLine(now: now, summaries: summaries.filter { !calendar.isDate($0.startDate, inSameDayAs: now) },
                                          settings: on, calendar: calendar, language: .en) != nil)
    }

    // MARK: Texts

    @Test func everyTagAndEveryCounterHasAWordInEveryLanguageAndNoneAboutHeaders() {
        let banned = ["header", "heading", "hlavičk", "kopfball", "tête", "cabeceo", "główk"]
        for language in AppLanguage.allCases {
            let s = DiaryReflectionStrings.strings(language)
            for tag in DiaryTag.allCases {
                #expect(!s.tag(tag).isEmpty, "\(tag) \(language)")
            }
            #expect(Set(DiaryTag.allCases.map { s.tag($0) }).count == DiaryTag.allCases.count, "\(language) tags differ")
            for counter in DiaryCounter.allCases { #expect(!s.counter(counter).isEmpty) }
            let everything = [s.countersNote, s.reflectionHint, s.wentWellQuestion, s.nextTimeQuestion, s.tagsHint, s.privacyNote,
                              s.lastTime("x"), s.seasonTotal("a", 1, "b")] + DiaryTag.allCases.map { s.tag($0) }
                + DiaryCounter.allCases.map { s.counter($0) }
            for sentence in everything {
                for word in banned { #expect(!sentence.lowercased().contains(word), "\(language): \(sentence)") }
            }
            #expect(s.tagsHint.contains("\(DiaryAnswer.tagLimit)"), "\(language) names the tag limit")
        }
        #expect(DiaryTag.allCases.count == 7)
    }

    @Test func theSeasonLineNamesTheCounterTheTotalAndTheMatches() {
        let s = DiaryReflectionStrings.strings(.en)
        #expect(s.seasonTotal(s.saves, 31, MatchRecordStrings.strings(.en).matchesCount(9)) == "Saves 31 (9 matches)")
    }
}

extension MatchDiary {
    var hasNewFields: Bool {
        shotsOnTarget != nil || saves != nil || goalsConceded != nil || wentWell != nil || nextTime != nil
    }
}

extension LocalizationAuditTests {
    static func fields(of s: DiaryReflectionStrings) -> [String: [String]] {
        [
            "shotsOnTarget": [s.shotsOnTarget],
            "saves": [s.saves],
            "goalsConceded": [s.goalsConceded],
            "countersNote": [s.countersNote],
            "notCounted": [s.notCounted],
            "reflectionTitle": [s.reflectionTitle],
            "reflectionHint": [s.reflectionHint],
            "wentWellQuestion": [s.wentWellQuestion],
            "nextTimeQuestion": [s.nextTimeQuestion],
            "tagsHint": [s.tagsHint],
            "textPlaceholder": [s.textPlaceholder],
            "privacyNote": [s.privacyNote],
            "tagEffort": [s.tagEffort],
            "tagPositioning": [s.tagPositioning],
            "tagPassing": [s.tagPassing],
            "tagShooting": [s.tagShooting],
            "tagDuels": [s.tagDuels],
            "tagCommunication": [s.tagCommunication],
            "tagCalm": [s.tagCalm],
            "chipOn": [s.chipOn],
            "chipOff": [s.chipOff],
            "wentWellLabel": [s.wentWellLabel],
            "nextTimeLabel": [s.nextTimeLabel],
            "seasonTotal": [s.seasonTotal(Probe.texts[0], Probe.ints[0], Probe.texts[1])],
            "lastTime": [s.lastTime(Probe.texts[0])],
        ]
    }
}
