@testable import AppCore
import Foundation
import Testing

// Yesterday evening for the morning light and the cycle mark (package D2; decisions C25, P63, Q6).
// docs/research/algorithms/READINESS.md section 3.10.

private let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    c.locale = Locale(identifier: "en_US")
    return c
}()

/// Wednesday 2026-11-25 12:00 UTC
private let now = Date(timeIntervalSince1970: 1_795_608_000)
private let e = EveningStrings.strings(.en)
private let r = L10n.readiness(.en)

private func day(_ offset: Int, hour: Int = 0) -> Date {
    let start = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    return calendar.date(byAdding: .hour, value: hour, to: start)!
}

private func entry(_ offset: Int, total: Int = 20, alcohol: AlcoholAmount? = nil, lateCaffeine: Bool? = nil, coldWater: Bool? = nil,
                   sauna: Bool? = nil, cycle: Bool? = nil) -> WellnessEntry {
    let items = (0..<5).map { total / 5 + ($0 < total % 5 ? 1 : 0) }
    return WellnessEntry(day: day(offset), fatigue: items[0], sleepQuality: items[1], soreness: items[2], stress: items[3],
                         mood: items[4], alcohol: alcohol, lateCaffeine: lateCaffeine, coldWater: coldWater, sauna: sauna,
                         cycleAffects: cycle)
}

private func night(_ offset: Int, _ hours: Double) -> SleepNight { SleepNight(day: day(offset), asleepSeconds: hours * 3600) }

/// A calm month, then four mornings with the resting heart rate 10 bpm up and the HRV about 25 % down (far below usual), whatever
/// the day's marks. `marked` are earlier mornings with `coldWater`, whose own values are as calm as the rest.
private func input(today: WellnessEntry? = nil, checkIn: Int = 20, marked: Set<Int> = [], hrvDays: ClosedRange<Int> = 8...50,
                   match: Bool = false) -> ReadinessInput {
    let past = (1...30).map { entry(-$0, coldWater: marked.contains($0) ? true : nil) }
    let hrv = hrvDays.map { DailyValue(day: day(-$0), value: log(60 + Double($0 % 5))) }
        + (0...3).map { DailyValue(day: day(-$0), value: log(45)) }
    let heart = (8...40).map { DailyValue(day: day(-$0), value: 50 + Double($0 % 3)) }
        + (0...3).map { DailyValue(day: day(-$0), value: 62) }
    return ReadinessInput(now: now, wellness: past + [today ?? entry(0, total: checkIn)], sleep: (0...30).map { night(-$0, 7.8) },
                          morningHeartRate: heart, morningHRV: hrv,
                          matches: match ? [PlayedMatch(kickoff: day(-1, hour: 19))] : [])
}

private func evaluate(_ input: ReadinessInput, language: AppLanguage = .en) -> Readiness {
    ReadinessCalculator.evaluate(input, calendar: calendar, language: language)
}

private func sign(_ id: String, _ readiness: Readiness) -> ReadinessComponent? { readiness.components.first { $0.id == id } }

struct EveningMarksMorningTests {
    /// A new player: the check-in is still learning, no HRV. Sleep and the resting heart rate give the number before the check-in;
    /// alcohol in it marks the resting heart rate as affected and only sleep has a verdict.
    @Test func aMarkedCheckInDoesNotTakeTheNumberAway() throws {
        func morning(_ entries: [WellnessEntry], heart: Double) -> ReadinessInput {
            ReadinessInput(now: now, wellness: entries, sleep: (0...30).map { night(-$0, 7.8) },
                           morningHeartRate: (8...40).map { DailyValue(day: day(-$0), value: 50 + Double($0 % 3)) }
                               + (0...6).map { DailyValue(day: day(-$0), value: heart) }, morningHRV: [])
        }
        func report(_ input: ReadinessInput) -> ReadinessScoreReport {
            ReadinessScoring.report(evaluate(input), input: input, calendar: calendar, language: .en)
        }
        let before = report(morning([], heart: 51)), after = report(morning([entry(0, alcohol: .oneOrTwo)], heart: 51))
        #expect(evaluate(morning([entry(0, alcohol: .oneOrTwo)], heart: 51)).judged == 1)
        #expect(try #require(after.score).value == before.score?.value)
        #expect(after.lines.contains { $0.contains("Marked as affected") })
        #expect(!before.lines.contains { $0.contains("Marked as affected") })

        // Far above the usual: it lowers the number, but the light and its colour stay as sleep decides.
        let high = try #require(report(morning([entry(0, alcohol: .oneOrTwo)], heart: 62)).score)
        #expect(high.level == .green && high.signsOff == 0)
        #expect(ReadinessScoring.band(.green)?.contains(high.value) == true)
        #expect(high.value < (after.score?.value ?? 0))
    }

    @Test func withoutAMarkTheSameMorningIsRed() {
        let control = evaluate(input())

        #expect(control.level == .red)
        #expect(sign("hrv", control)?.status == .deviation)
        #expect(sign("restingHR", control)?.status == .deviation)
    }

    @Test func coldWaterMakesTheHeartSignsAffectedAndTheGoodQuestionnaireDecides() throws {
        let result = evaluate(input(today: entry(0, coldWater: true)))

        #expect(result.level == .green)
        for id in ["hrv", "restingHR"] {
            let component = try #require(sign(id, result))
            #expect(component.affected)
            #expect(component.status == .normal)
            #expect(!component.hasVerdict)
            #expect(component.detail.contains(e.affectedTag + ". " + (id == "hrv" ? e.sentenceColdWater : e.sentenceColdWaterResting)))
        }
        #expect(sign("wellness", result)?.affected == false)
        #expect(result.deviations == 0)
        #expect(result.judged == 2)
    }

    @Test func aBadQuestionnaireStillCountsOnAMarkedMorning() {
        let marked = evaluate(input(today: entry(0, total: 8, coldWater: true)))
        let control = evaluate(input(checkIn: 8))

        #expect(sign("wellness", marked)?.status == .deviation)
        #expect(marked.level == .orange)
        #expect(control.level == .red)
    }

    @Test func aShortNightStillCountsOnAMarkedMorning() {
        var short = input(today: entry(0, coldWater: true))
        short.sleep = (1...30).map { night(-$0, 7.8) } + [night(0, 5.0)]

        let result = evaluate(short)

        #expect(sign("sleep", result)?.status == .deviation)
        #expect(result.level == .orange)
    }

    @Test func alcoholLoggedForTheEveningIsTheSameMarkAsInTheEveningMatchRule() {
        let drank = evaluate(input(today: entry(0, alcohol: .oneOrTwo)))
        let sober = evaluate(input(today: entry(0, alcohol: AlcoholAmount.zero)))

        #expect(drank.level == .green)
        #expect(sign("hrv", drank)?.detail.contains(e.sentenceAlcohol) == true)
        #expect(ReadinessCalculator.drankLastEvening(input(today: entry(0, alcohol: .oneOrTwo)), on: day(0), calendar: calendar))
        #expect(sober.level == .red)
        #expect(sign("hrv", sober)?.affected == false)
    }

    @Test func theCycleMarkMakesTheSignsAffectedWithItsOwnSentence() {
        let result = evaluate(input(today: entry(0, cycle: true)))

        #expect(result.level == .green)
        #expect(sign("restingHR", result)?.detail.hasSuffix(e.sentenceCycle) == true)
        #expect(sign("hrv", result)?.affected == true)
    }

    @Test func severalMarksGiveEachSentence() throws {
        let result = evaluate(input(today: entry(0, alcohol: .threeOrMore, coldWater: true)))

        let detail = try #require(sign("hrv", result)?.detail)
        #expect(detail.contains(e.sentenceColdWater) && detail.contains(e.sentenceAlcohol))
    }

    @Test func aMorningWithoutAnyHeartDataHasNothingToMark() {
        var bare = input(today: entry(0, coldWater: true))
        bare.morningHRV = []
        bare.morningHeartRate = []

        let result = evaluate(bare)

        #expect(result.components.allSatisfy { !$0.affected })
    }

    @Test func anIllMorningStaysIll() {
        var ill = entry(0, coldWater: true)
        ill.ill = true

        let result = evaluate(input(today: ill))

        #expect(result.ill && result.level == .red)
        #expect(result.components.allSatisfy { !$0.affected })
    }

    @Test func saunaAndLateCaffeineChangeNothingInTheLight() throws {
        let control = evaluate(input())
        let result = evaluate(input(today: entry(0, lateCaffeine: true, sauna: true)))

        #expect(result.level == control.level)
        #expect(result.components == control.components)
        #expect(result.notes.contains(e.yesterdayLine("sauna, late caffeine")))
        let notes = result.notes.filter { !$0.hasPrefix("Yesterday:") }
        #expect(notes == control.notes)
        let context = input(today: entry(0, lateCaffeine: true, sauna: true)).context(calendar: calendar)
        #expect(context.affectedDays.isEmpty)
    }

    @Test func aMarkedMorningWithoutShownOnlyItemsHasNoYesterdayLine() {
        let result = evaluate(input(today: entry(0, coldWater: true)))

        #expect(!result.notes.contains { $0.hasPrefix("Yesterday:") })
    }
}

struct EveningMarksWithEveningMatchTests {
    @Test func coldWaterAndAnEveningMatchAreNamedTogetherWithoutAVerdict() {
        let result = evaluate(input(today: entry(0, coldWater: true), match: true))

        #expect(result.level == .green)
        #expect(result.notes.contains(e.eveningMatchWithMarks("cold water")))
        #expect(!result.notes.contains(r.eveningMatchExpected))
        #expect(sign("hrv", result)?.affected == true)
        #expect(sign("hrv", result)?.detail.contains(r.hrvExpectedAfterEveningMatch) == false)
    }

    @Test func coldWaterAlcoholAndAMatchNameBothMarks() {
        let result = evaluate(input(today: entry(0, alcohol: .oneOrTwo, coldWater: true), match: true))

        #expect(result.notes.contains(e.eveningMatchWithMarks("cold water and alcohol")))
    }

    @Test func alcoholAloneAfterAMatchKeepsTheSentenceOfTheEveningMatchRule() {
        let result = evaluate(input(today: entry(0, alcohol: .oneOrTwo), match: true))

        #expect(result.notes.contains(r.eveningMatchWithAlcohol))
        #expect(sign("hrv", result)?.affected == true)
        #expect(result.level == .green)
    }

    @Test func theEveningMatchRuleWithoutAMarkIsAsItWas() {
        let result = evaluate(input(match: true))

        #expect(result.level == .orange)
        #expect(sign("hrv", result)?.status == .expected)
        #expect(result.notes.contains(r.eveningMatchExpected))
    }

    @Test func theCycleMarkAfterAnEveningMatchNamesTheCycleAndTheMatch() {
        let result = evaluate(input(today: entry(0, cycle: true), match: true))

        #expect(result.notes.contains(e.eveningMatchWithMarks("the cycle mark")))
    }
}

struct EveningUsualValuesTests {
    private let marked: Set<Int> = [10, 15, 20, 25, 30, 35, 40, 45, 50]

    private func marks(_ days: Set<Int>) -> [WellnessEntry] { days.map { entry(-$0, coldWater: true) } }

    @Test func markedMorningsStayOutOfTheUsualHRVAndTheGuardIsQuiet() {
        // The marked mornings have a low HRV; left out, the usual is the calm one.
        let hrv = (8...60).map { DailyValue(day: day(-$0), value: log(marked.contains($0) ? 40 : 60 + Double($0 % 5))) }
        let context = ReadinessContext(wellness: marks(marked), calendar: calendar)

        let with = ReadinessCalculator.hrvWindowsChecked(day: day(0), values: hrv, context: context, calendar: calendar)
        let without = ReadinessCalculator.hrvWindowsChecked(day: day(0), values: hrv, context: .none, calendar: calendar)

        #expect(without.baseline.count == 53)
        #expect(with.baseline.count == 53 - marked.count)
        #expect(!with.guardKeptMarked)
        let usualWith = ReadinessCalculator.hrvBaseline(with.baseline, calendar: calendar)?.mean ?? 0
        let usualWithout = ReadinessCalculator.hrvBaseline(without.baseline, calendar: calendar)?.mean ?? 0
        #expect(usualWith > usualWithout + 0.05)
    }

    @Test func markedMorningsStayOutOfTheUsualRestingHeartRate() {
        let heart = (8...40).map { DailyValue(day: day(-$0), value: marked.contains($0) ? 58 : 51) }
        let context = ReadinessContext(wellness: marks(marked), calendar: calendar)

        let with = ReadinessCalculator.restingWindows(day: day(0), days: heart, context: context, calendar: calendar)
        let without = ReadinessCalculator.restingWindows(day: day(0), days: heart, context: .none, calendar: calendar)

        #expect(with.baseline.allSatisfy { $0 == 51 })
        #expect(with.baseline.count < without.baseline.count)
    }

    @Test func theHabitPatternsKeepTheirOwnBaseline() {
        let wellness = marks(marked)
        let context = ReadinessContext(wellness: wellness, calendar: calendar)

        #expect(!context.affectedDays.isEmpty)
        #expect(context.ignoringMarks.affectedDays.isEmpty)
    }

    /// 23 HRV mornings (days 8 to 30, 21+ days apart) are the least the usual accepts: 14 values over 21 days.
    @Test func guardLeavesTheMarkedMorningsInWhenTheRestWouldNotReachTheUsual() throws {
        let tenMarked = Set(9...18)
        let result = evaluate(input(today: entry(0, coldWater: true), marked: tenMarked, hrvDays: 8...30))

        // 23 values - 10 marked = 13 < 14: the guard keeps them in, the signs count as before.
        #expect(sign("hrv", result)?.status == .deviation)
        #expect(sign("hrv", result)?.affected == false)
        #expect(result.level == .red)
        #expect(result.notes.contains(e.guardNote))
    }

    @Test func oneMarkedMorningFewerAndTheGuardLetsGo() throws {
        let nineMarked = Set(10...18)
        let result = evaluate(input(today: entry(0, coldWater: true), marked: nineMarked, hrvDays: 8...30))

        // 23 values - 9 marked = 14: enough, the marked mornings leave the usual and today is affected.
        #expect(sign("hrv", result)?.affected == true)
        #expect(result.level == .green)
        #expect(!result.notes.contains(e.guardNote))
    }

    @Test func theGuardAlsoWatchesTheSpanOfTheUsualHRV() {
        // 22 values over 22 days are a usual; leaving the two oldest marked ones out keeps 20 values but only 20 days.
        let hrv = (8...29).map { DailyValue(day: day(-$0), value: log(60 + Double($0 % 5))) }
        let context = ReadinessContext(wellness: [28, 29].map { entry(-$0, coldWater: true) }, calendar: calendar)

        let checked = ReadinessCalculator.hrvWindowsChecked(day: day(0), values: hrv, context: context, calendar: calendar)

        #expect(checked.guardKeptMarked)
        #expect(checked.baseline.count == 22)
    }

    @Test func withoutAnyMarkedMorningTheWindowsAreAsBefore() {
        let hrv = (8...50).map { DailyValue(day: day(-$0), value: log(60 + Double($0 % 5))) }
        let context = ReadinessContext(wellness: (1...30).map { entry(-$0) }, calendar: calendar)

        let checked = ReadinessCalculator.hrvWindowsChecked(day: day(0), values: hrv, context: context, calendar: calendar)

        #expect(checked.baseline.count == 43)
        #expect(!checked.guardKeptMarked)
    }
}

struct EveningStorageTests {
    private func json<T: Encodable>(_ value: T) throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }

    private func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .secondsSince1970
        return d
    }

    @Test func aCheckInSavedBeforeThePackageDecodesWithTheMarksAbsent() throws {
        let old = #"{"day":1795564800,"fatigue":3,"sleepQuality":4,"soreness":2,"stress":3,"mood":4,"alcohol":"oneOrTwo","lateCaffeine":true}"#

        let entry = try decoder().decode(WellnessEntry.self, from: Data(old.utf8))

        #expect(entry.coldWater == nil && entry.sauna == nil && entry.cycleAffects == nil)
        #expect(entry.alcohol == .oneOrTwo && entry.lateCaffeine == true)
        #expect(EveningContext.marks(of: entry) == [.alcohol])
    }

    @Test func anUnmarkedCheckInEncodesAsBefore() throws {
        let text = try json(entry(0, alcohol: .zero, lateCaffeine: false))

        #expect(!text.contains("coldWater") && !text.contains("sauna") && !text.contains("cycleAffects"))
    }

    @Test func theMarksSurviveAStorageRoundTrip() throws {
        let original = entry(0, coldWater: true, sauna: false, cycle: true)

        let back = try decoder().decode(WellnessEntry.self, from: Data(try json(original).utf8))

        #expect(back == original)
        #expect(back.coldWater == true && back.sauna == false && back.cycleAffects == true)
    }

    @Test func theMarksSurviveABackupAndAnOlderAppStillReadsIt() throws {
        var settings = AppSettings()
        settings.eveningMarks = true
        settings.cycleMark = true
        let contents = BackupContents(createdAt: now, appVersion: "test", settings: settings, wellness: [entry(0, coldWater: true, sauna: true, cycle: true)])

        let data = try BackupArchive.encode(contents)
        let read = try BackupArchive.decode(data).contents

        #expect(read.wellness.first?.coldWater == true)
        #expect(read.wellness.first?.sauna == true)
        #expect(read.wellness.first?.cycleAffects == true)
        #expect(read.settings?.eveningMarks == true && read.settings?.cycleMark == true)

        // A build from before the package knows none of the new keys; the JSON it reads still decodes.
        struct OldEntry: Decodable { var day: Date; var fatigue: Int; var alcohol: AlcoholAmount?; var lateCaffeine: Bool? }
        let newJSON = try json(contents.wellness)
        let old = try decoder().decode([OldEntry].self, from: Data(newJSON.utf8))
        #expect(old.count == 1 && old[0].fatigue == 4)
    }

    @Test func oldSettingsLoadWithBothSwitchesOff() throws {
        let old = #"{"onboardingDone":true,"habitQuestions":true}"#

        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(old.utf8))

        #expect(settings.habitQuestions)
        #expect(!settings.eveningMarks && !settings.cycleMark)
        #expect(!AppSettings().eveningMarks && !AppSettings().cycleMark)
    }

    @Test func aDamagedSwitchValueFallsBackToOff() throws {
        let damaged = #"{"eveningMarks":"yes","cycleMark":[1]}"#

        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(damaged.utf8))

        #expect(!settings.eveningMarks && !settings.cycleMark)
    }
}

struct EveningAnswersTests {
    @Test func oneTapPerItemAndAgainToClear() {
        var answers = EveningAnswers()
        answers.tap(.coldWater)
        #expect(answers.coldWater == true && answers.sauna == nil)
        answers.tap(.sauna)
        #expect(answers.isOn(.coldWater) && answers.isOn(.sauna))
        answers.tap(.coldWater)
        #expect(answers.coldWater == nil && answers.sauna == true)
    }

    @Test func noneOfTheseAnswersBothWithNoAndClearsAgain() {
        var answers = EveningAnswers()
        answers.tapNone()
        #expect(answers.isNone && answers.coldWater == false && answers.sauna == false)
        answers.tap(.sauna)
        #expect(!answers.isNone && answers.sauna == true && answers.coldWater == false)
        answers.tapNone()
        #expect(answers.isNone)
        answers.tapNone()
        #expect(answers == EveningAnswers())
    }

    @Test func aNoIsNotAMark() {
        #expect(EveningContext.marks(of: entry(0, coldWater: false, sauna: false, cycle: false)).isEmpty)
    }
}

struct EveningPrivacyTests {
    private let keys = ["coldWater", "sauna", "cycleAffects", "eveningMarks", "cycleMark"]

    private func text(_ data: Data) -> String { String(decoding: data, as: UTF8.self) }

    @Test func theSharedRecordingCarriesNoMark() throws {
        var record = SessionRecord(kind: .match, startDate: now)
        record.details.diary = MatchDiary()
        let data = try SessionCodec.encode(record.forSharing)
        let shared = text(data)

        for key in keys { #expect(!shared.contains("\"\(key)\""), "\(key)") }
        #expect(!shared.contains("wellness") && !shared.contains("alcohol") && !shared.contains("lateCaffeine"))
    }

    @Test func theCommunityWeekCarriesNoMark() throws {
        let week = SharedWeekStats(playerID: UUID(), weekStart: now, minutes: 90, distanceMeters: 9000, highSpeedMeters: 300,
                                   sprints: 4, topSpeed: 8, accelerations: 10, sessions: 2, matches: 1)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970

        let shared = text(try encoder.encode(week))

        for key in keys { #expect(!shared.contains(key), "\(key)") }
    }

    @Test func theWidgetAndWatchSnapshotShowsAMarkedSignAsLearningAndNamesNoMark() throws {
        let result = evaluate(input(today: entry(0, alcohol: .oneOrTwo, coldWater: true, cycle: true)))
        let snapshot = ReadinessSnapshot(readiness: result, advice: TrainingAdvice(type: .light, reasons: [], tip: ""), nextMatch: nil,
                                         load: LoadTrend(lastSevenDays: 0, usual: nil), checkInDone: true, now: now)

        let shared = text(try snapshot.encoded())

        for key in keys { #expect(!shared.contains(key), "\(key)") }
        #expect(!shared.contains("Affected") && !shared.contains("cold water") && !shared.contains("alcohol"))
        #expect(snapshot.signs.first { $0.id == "hrv" }?.status == .insufficientData)
        #expect(snapshot.signs.first { $0.id == "restingHR" }?.status == .insufficientData)
    }

    @Test func theWatchSettingsCarryNoSwitchAndNoMark() throws {
        var settings = AppSettings()
        settings.eveningMarks = true
        settings.cycleMark = true
        let watch = WatchSettings(settings: settings, maxHeartRate: 190, now: now, calendar: calendar)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970

        let sent = text(try encoder.encode(watch))

        for key in keys { #expect(!sent.contains(key), "\(key)") }
    }

    @Test func thePatternListKeepsItsSize() {
        #expect(PatternTest.Pattern.allCases.count == 13)
    }
}

struct EveningStringsTests {
    @Test func everyLanguageWritesEveryText() {
        for language in AppLanguage.allCases {
            let s = EveningStrings.strings(language)
            let texts = [s.eveningTitle, s.eveningNote, s.coldWater, s.coldWaterHint, s.sauna, s.noneOfThese, s.cycleTap, s.cycleNote,
                         s.eveningSwitch, s.eveningSwitchFooter, s.cycleSwitch, s.cycleSwitchFooter, s.affectedTag, s.sentenceColdWater,
                         s.sentenceColdWaterResting,
                         s.sentenceAlcohol, s.sentenceCycle, s.markColdWater, s.markAlcohol, s.markCycle, s.guardNote, s.shownSauna,
                         s.shownLateCaffeine, s.eveningMatchWithMarks("MARK"), s.yesterdayLine("ITEM")]
            for text in texts { #expect(!text.isEmpty, "\(language)") }
            #expect(s.eveningMatchWithMarks("MARK").contains("MARK") && s.yesterdayLine("ITEM").contains("ITEM"), "\(language)")
            if language != .en {
                #expect(s.sentenceColdWater != e.sentenceColdWater && s.cycleTap != e.cycleTap, "\(language)")
            }
        }
    }

    @Test func theEveningMarkGivesTheSameLightInEveryLanguage() {
        for language in AppLanguage.allCases {
            let result = evaluate(input(today: entry(0, coldWater: true, cycle: true)), language: language)
            let s = EveningStrings.strings(language)
            #expect(result.level == .green, "\(language)")
            #expect(sign("hrv", result)?.detail.contains(s.affectedTag + ". " + s.sentenceColdWater) == true, "\(language)")
        }
    }

    @Test func noTextClaimsMoreThanTheSourcesDo() {
        for language in AppLanguage.allCases {
            let s = EveningStrings.strings(language)
            let all = [s.sentenceColdWater, s.sentenceColdWaterResting, s.sentenceAlcohol, s.sentenceCycle, s.cycleSwitchFooter,
                       s.eveningSwitchFooter]
                .joined(separator: " ").lowercased()
            for banned in ["validated", "diagnos", "injury", "ovalid", "diagnóz", "zranění", "verletzung", "blessure", "lesión", "uraz"] {
                #expect(!all.contains(banned), "\(language): \(banned)")
            }
        }
    }
}

struct EveningReviewTests {
    private func sheets(_ today: WellnessEntry?) -> (hrv: PersonalInsight?, resting: PersonalInsight?, readiness: PersonalInsight?) {
        let i = input(today: today)
        let personal = PersonalInsightInput(today: now, wellness: i.wellness, sleep: i.sleep, morningHRV: i.morningHRV,
                                            morningHeartRate: i.morningHeartRate)
        func sheet(_ id: String) -> PersonalInsight? { PersonalInsights.insight(id, personal, calendar: calendar, language: .en) }
        return (sheet("hrv"), sheet("restingHeartRate"), sheet("readiness"))
    }

    @Test func theRestingDetailOfAMarkedMorningLeavesOutWhatARiseComesWith() {
        let control = evaluate(input())
        let marked = evaluate(input(today: entry(0, coldWater: true)))

        #expect(sign("restingHR", control)?.detail.contains(r.restingAcuteCause) == true)
        #expect(sign("restingHR", marked)?.detail.contains(r.restingAcuteCause) == false)
        #expect(sign("restingHR", marked)?.detail.contains(e.sentenceColdWater) == false)
        #expect(sign("restingHR", marked)?.detail.hasSuffix(e.affectedTag + ". " + e.sentenceColdWaterResting) == true)
    }

    @Test func theHRVSheetOfAMarkedMorningStillSaysBelowUsualAndGivesNoVerdict() throws {
        let t = L10n.insights(.en)
        let control = try #require(sheets(nil).hrv)
        let marked = try #require(sheets(entry(0, coldWater: true)).hrv)

        #expect(control.tone == .caution)
        #expect(control.meaning.first == t.hvMeaningLow)
        #expect(marked.headline == control.headline)
        #expect(marked.tone == .neutral)
        #expect(!marked.meaning.contains(t.hvMeaningLow) && !marked.meaning.contains(t.hvMeaningOK))
        #expect(marked.meaning.contains { $0.contains(e.sentenceColdWater) })
    }

    @Test func theRestingSheetOfAMarkedMorningGivesNoAdvice() throws {
        let t = L10n.insights(.en)
        let control = try #require(sheets(nil).resting)
        let marked = try #require(sheets(entry(0, coldWater: true)).resting)

        #expect(control.tone == .caution)
        #expect(control.improve == [t.rhTipHigh])
        #expect(marked.headline == control.headline)
        #expect(marked.tone == .neutral)
        #expect(marked.improve.isEmpty)
        #expect(!marked.meaning.contains(t.rhMeaningHigh) && !marked.meaning.contains(t.rhMeaningTogether))
        #expect(marked.meaning.contains { $0.contains(e.sentenceColdWaterResting) })
    }

    @Test func theReadinessSheetShowsTheAffectedSignsWithoutAColour() throws {
        let marked = try #require(sheets(entry(0, coldWater: true)).readiness)

        #expect(marked.numbers.first { $0.id == "hrv" }?.tone == .neutral)
        #expect(marked.numbers.first { $0.id == "restingHR" }?.tone == .neutral)
        #expect(marked.numbers.first { $0.id == "wellness" }?.tone == .good)
    }

    /// After three hard days the rest-day rule lifts the ceiling when two signs are known and none is off (HardDays.swift).
    /// A sign shown as affected is not one of them.
    @Test func anAffectedSignIsNoProofOfCopingAfterHardDays() {
        let ledger = HardDayLedger(streak: 3, streakDays: (0..<3).map { HardDay(day: day(-3 + $0), reason: .effort) },
                                   lastSevenDays: 3, usualPerWeek: nil, weekLoad: 0, estimatedSessions: 0, todayIsHard: false)
        let fatigue = FatigueState(at: day(0, hour: 7), internalResidual: 0, internalReference: 527, mechanicalResidual: 0,
                                   mechanicalReference: 0.78, parameters: .typical, typicalMatch: true)
        let memory = TrainingMemory(hardDays: ledger, fatigue: fatigue, limits: .typical, lastMatch: nil, hardWeekday: nil,
                                    loads: [], hasHeartRate: false, hasMatchReference: false)
        func readiness(affected: Bool) -> Readiness {
            ReadinessCalculator.readiness([
                ReadinessComponent(id: "wellness", title: "", status: .normal, detail: ""),
                ReadinessComponent(id: "hrv", title: "", status: .normal, detail: "", affected: affected),
                ReadinessComponent(id: "restingHR", title: "", status: .insufficientData, detail: ""),
            ])
        }

        #expect(RestDayCall.decide(memory, readiness: readiness(affected: false))?.adjustment == .coping)
        #expect(RestDayCall.decide(memory, readiness: readiness(affected: true))?.adjustment == nil)
    }
}

struct EveningDemoTests {
    @Test func theAffectedDemoScreenShowsBothHeartSignsAffectedWithNoColour() {
        let demo = DemoData.affectedMorning(wellness: DemoData.wellness(now: now, calendar: calendar),
                                            hrv: DemoData.morningHRV(now: now, calendar: calendar),
                                            heart: DemoData.morningHeartRate(now: now, calendar: calendar), now: now, calendar: calendar)
        let readiness = ReadinessInput(now: now, wellness: demo.wellness, sleep: DemoData.sleepNights(now: now, calendar: calendar),
                                       restingHeartRate: DemoData.restingHeartRate(now: now, calendar: calendar),
                                       morningHeartRate: demo.heart, morningHRV: demo.hrv)

        let result = evaluate(readiness)

        #expect(sign("hrv", result)?.affected == true)
        #expect(sign("restingHR", result)?.affected == true)
        #expect(result.notes.contains(e.yesterdayLine("sauna, late caffeine")))
    }
}
