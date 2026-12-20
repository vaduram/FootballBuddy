@testable import AppCore
import Foundation
import Testing

/// The match-day card (package D3a): the steps for every distance to the kickoff, the two fixtures of one day, a fixture without
/// a time, the switch, and the player's own words through storage and backup. Saturday 5 December 2026, UTC.
struct MatchDayTests {
    let calendar = AdviceWorld.calendar
    let kickoff = AdviceWorld.calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 15))!

    var on: MatchDaySettings {
        var s = MatchDaySettings()
        s.enabled = true
        return s
    }

    func steps(before: TimeInterval, kickoff at: Date? = nil, settings: MatchDaySettings? = nil, done: Bool = false,
               competitive: Bool = false, timed: Bool = true) -> [MatchDayStep] {
        let k = at ?? kickoff
        return MatchDayCard.steps(now: k.addingTimeInterval(-before), kickoff: k, hasKickoffTime: timed, competitive: competitive,
                                  checkInDone: done, settings: settings ?? on, calendar: calendar)
    }

    func minutes(_ m: Double) -> TimeInterval { m * 60 }
    func hours(_ h: Double) -> TimeInterval { h * 3600 }

    // MARK: The evening before and the morning

    @Test func twentySixHoursBeforeThereIsNothingYet() {
        #expect(steps(before: hours(26)).isEmpty)
    }

    @Test func theEveningBeforeAsksForTheBiggerSideDish() {
        #expect(steps(before: hours(20)) == [.eveningBefore])
        let at17 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 17))!
        let at1659 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 16, minute: 59))!
        func stepsAt(_ now: Date) -> [MatchDayStep] {
            MatchDayCard.steps(now: now, kickoff: kickoff, hasKickoffTime: true, competitive: false, checkInDone: false,
                               settings: on, calendar: calendar)
        }
        #expect(stepsAt(at17) == [.eveningBefore])
        #expect(stepsAt(at1659).isEmpty)
    }

    @Test func theMorningStartsWithTheCheckInAndNeverWithAVerdict() {
        let morning = steps(before: hours(5))
        #expect(morning == [.checkIn, .meal, .drink, .tried])
        #expect(steps(before: hours(5), done: true) == [.meal, .drink, .tried])
        for minute in stride(from: 24 * 60, to: 0, by: -1) {
            #expect(steps(before: minutes(Double(minute))).allSatisfy { $0 != .afterMatch && $0 != .eveningAfter })
        }
    }

    @Test func theMealAndTheDrinkLeaveWhenTheirHoursAreOver() {
        #expect(steps(before: hours(4)) == [.checkIn, .meal, .drink, .tried, .goalAndCue])
        #expect(steps(before: hours(3)) == [.checkIn, .meal, .drink, .tried, .goalAndCue])
        #expect(steps(before: minutes(179)) == [.checkIn, .drink, .tried, .goalAndCue])
        #expect(steps(before: hours(2)) == [.checkIn, .drink, .tried, .goalAndCue])
        #expect(steps(before: minutes(119)) == [.checkIn, .goalAndCue])
    }

    // MARK: The last 90 minutes

    @Test func theRoutineShowsFrom90MinutesAndOnlyWhenThePlayerWroteOne() {
        var routine = on
        routine.routine = "Boots, music off, three breaths"
        #expect(steps(before: minutes(91), settings: routine) == [.checkIn, .goalAndCue])
        #expect(steps(before: minutes(90), settings: routine) == [.routine, .goalAndCue, .breathing, .warmUp])
        #expect(steps(before: minutes(80), settings: routine) == [.routine, .goalAndCue, .breathing, .warmUp])
        #expect(steps(before: minutes(80)) == [.goalAndCue, .breathing, .warmUp])
        var blank = on
        blank.routine = "  \n "
        #expect(steps(before: minutes(80), settings: blank) == [.goalAndCue, .breathing, .warmUp])
    }

    @Test func theWarmUpStepEndsTenMinutesBeforeKickoff() {
        #expect(steps(before: minutes(20)) == [.goalAndCue, .breathing, .warmUp])
        #expect(steps(before: minutes(11)).contains(.warmUp))
        #expect(steps(before: minutes(10)) == [.goalAndCue, .breathing])
        #expect(steps(before: minutes(1)) == [.goalAndCue, .breathing])
    }

    @Test func noWarmUpStepOnADayWithoutTrainingSuggestions() {
        let result = MatchDayCard.steps(now: kickoff.addingTimeInterval(-minutes(80)), kickoff: kickoff, hasKickoffTime: true,
                                        competitive: false, checkInDone: true, warmUpAllowed: false, settings: on, calendar: calendar)
        #expect(result == [.goalAndCue, .breathing])
    }

    @Test func aCompetitiveMatchAddsTheLineAboutWearingAWatch() {
        #expect(steps(before: hours(3), competitive: true) == [.checkIn, .drink, .tried, .goalAndCue].inserted(.meal, at: 1))
        #expect(steps(before: minutes(120), competitive: true) == [.checkIn, .drink, .tried, .watchRules, .goalAndCue])
        #expect(steps(before: minutes(121), competitive: true) == [.checkIn, .drink, .tried, .goalAndCue])
        #expect(steps(before: minutes(80), competitive: true) == [.watchRules, .goalAndCue, .breathing, .warmUp])
        #expect(!steps(before: minutes(80)).contains(.watchRules))
    }

    // MARK: The match and after it

    @Test func theCardIsEmptyDuringTheMatch() {
        for after in [0.0, 60, 119.9] {
            #expect(steps(before: -minutes(after)).isEmpty)
        }
    }

    @Test func afterTheMatchTheCardHandsOver() {
        #expect(steps(before: -hours(2)) == [.afterMatch])
        #expect(steps(before: -hours(5)) == [.afterMatch])
    }

    @Test func afterALateKickoffTheEveningSentenceComes() {
        let late = calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 19))!
        #expect(steps(before: -hours(2), kickoff: late) == [.afterMatch, .eveningAfter])
        let afternoon = calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 17, minute: 59))!
        #expect(steps(before: -hours(2), kickoff: afternoon) == [.afterMatch])
        #expect(MatchDayStrings.en.text(.eveningAfter, .en) == L10n.readiness(.en).eveningMatchExpected)
    }

    @Test func theDayAfterTheCardIsGone() {
        let nextMorning = calendar.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 8))!
        #expect(MatchDayCard.steps(now: nextMorning, kickoff: kickoff, hasKickoffTime: true, competitive: false, checkInDone: false,
                                   settings: on, calendar: calendar).isEmpty)
    }

    // MARK: A fixture without a time, the switch, the limit

    @Test func aFixtureWithoutATimeKeepsTheStepsThatNeedNoClock() {
        let noon = calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 12))!
        func steps(_ hour: Int, done: Bool = false, competitive: Bool = false, settings: MatchDaySettings? = nil) -> [MatchDayStep] {
            let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: hour))!
            return MatchDayCard.steps(now: now, kickoff: noon, hasKickoffTime: false, competitive: competitive, checkInDone: done,
                                      settings: settings ?? on, calendar: calendar)
        }
        #expect(steps(8) == [.checkIn, .tried, .goalAndCue, .breathing])
        #expect(steps(22, done: true) == [.tried, .goalAndCue, .breathing])
        #expect(steps(8, done: true, competitive: true) == [.tried, .goalAndCue, .breathing, .watchRules])
        var routine = on
        routine.routine = "My routine"
        #expect(!steps(8, settings: routine).contains(.routine))
        let evening = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 19))!
        #expect(MatchDayCard.steps(now: evening, kickoff: noon, hasKickoffTime: false, competitive: false, checkInDone: false,
                                   settings: on, calendar: calendar) == [.eveningBefore])
    }

    @Test func theCardSwitchedOffShowsNothing() {
        for minute in [-300, -120, 0, 20, 80, 150, 250, 400, 1200, 1560] {
            #expect(steps(before: minutes(Double(minute)), settings: MatchDaySettings()).isEmpty)
        }
        let fixture = AppCore.Fixture(kickoff: kickoff, opponent: "Dubina", isHome: true)
        #expect(MatchDayCard.plan(now: kickoff.addingTimeInterval(-hours(3)), fixtures: [fixture], settings: MatchDaySettings(),
                                  checkInDone: false, competitive: { _ in true }, calendar: calendar) == nil)
    }

    @Test func neverMoreThanFiveStepsAndNeverAnEmptyCardForThePlan() {
        var full = on
        full.routine = "Routine"
        full.processGoal = "Goal"
        full.cueWord = "Calm"
        for minute in stride(from: 1560, through: -400, by: -1) {
            for competitive in [false, true] {
                let result = steps(before: minutes(Double(minute)), settings: full, competitive: competitive)
                #expect(result.count <= MatchDayCard.maxSteps, "\(minute) min, competitive \(competitive): \(result)")
            }
        }
    }

    // MARK: Which match

    @Test func twoFixturesOnOneDayTheCardFollowsTheFirstThenTheSecond() {
        let early = AppCore.Fixture(id: "a", kickoff: kickoff.addingTimeInterval(-hours(5)), opponent: "A", isHome: true)
        let late = AppCore.Fixture(id: "b", kickoff: kickoff.addingTimeInterval(hours(2)), opponent: "B", isHome: false)
        func focus(_ now: Date) -> String? { MatchDayCard.focus(fixtures: [late, early], now: now, calendar: calendar)?.id }
        #expect(focus(early.kickoff.addingTimeInterval(-hours(1))) == "a")
        #expect(focus(early.kickoff.addingTimeInterval(hours(1))) == "a")
        #expect(focus(early.kickoff.addingTimeInterval(hours(2))) == "b")
        #expect(focus(late.kickoff.addingTimeInterval(hours(2))) == "b")
        #expect(focus(early.kickoff.addingTimeInterval(-hours(20))) == "a")
    }

    @Test func tomorrowsFixtureIsTheFocusOnlyWhenNothingIsOnToday() {
        let tomorrow = AppCore.Fixture(id: "t", kickoff: kickoff, opponent: "T", isHome: true)
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 18))!
        #expect(MatchDayCard.focus(fixtures: [tomorrow], now: now, calendar: calendar)?.id == "t")
        let inTwoDays = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 18))!
        #expect(MatchDayCard.focus(fixtures: [tomorrow], now: inTwoDays, calendar: calendar) == nil)
        let plan = MatchDayCard.plan(now: now, fixtures: [tomorrow], settings: on, checkInDone: false, competitive: { _ in false },
                                     calendar: calendar)
        #expect(plan?.steps == [.eveningBefore])
    }

    @Test func theOfferComesOnAMatchDayUntilTheCardIsOnOrTurnedDownForGood() {
        let fixture = AppCore.Fixture(kickoff: kickoff, opponent: "Dubina", isHome: true)
        let morning = kickoff.addingTimeInterval(-hours(6))
        func offers(_ settings: MatchDaySettings, now: Date? = nil, fixtures: [AppCore.Fixture]? = nil) -> Bool {
            MatchDayCard.offers(now: now ?? morning, fixtures: fixtures ?? [fixture], settings: settings, calendar: calendar)
        }
        #expect(offers(MatchDaySettings()))
        #expect(!offers(on))
        var turnedDown = MatchDaySettings()
        turnedDown.offerDismissed = true
        #expect(!offers(turnedDown))
        #expect(!offers(MatchDaySettings(), now: kickoff.addingTimeInterval(-hours(30))))
        #expect(!offers(MatchDaySettings(), now: kickoff.addingTimeInterval(hours(3))))
        let allDay = AppCore.Fixture(kickoff: calendar.startOfDay(for: kickoff), hasKickoffTime: false, opponent: "Dubina", isHome: true)
        #expect(offers(MatchDaySettings(), now: kickoff.addingTimeInterval(hours(5)), fixtures: [allDay]))
    }

    // MARK: The player's own words

    @Test func theWordsAreCutAtTheirLimitsAndShownAsWritten() throws {
        var s = on
        s.routine = String(repeating: "a", count: 500)
        let data = try JSONEncoder().encode(s)
        let back = try JSONDecoder().decode(MatchDaySettings.self, from: data)
        #expect(back.routine.count == MatchDaySettings.routineLimit)
        #expect(MatchDaySettings.clipped("a\nb", limit: 10) == "a\nb")
        #expect(MatchDaySettings.clipped(String(repeating: "x", count: 100), limit: MatchDaySettings.goalLimit).count == 80)
    }

    @Test func deleteAllDataTakesTheWordsAndLeavesTheSwitch() {
        var s = marked.matchDay
        s.offerDismissed = true
        s.clearWords()
        #expect(s.routine.isEmpty && s.processGoal.isEmpty && s.cueWord.isEmpty)
        #expect(!s.hasRoutine && !s.hasGoalOrCue)
        #expect(s.enabled && s.offerDismissed)
    }

    @Test func settingsSavedBeforeTheCardLoadWithItOff() throws {
        var settings = AppSettings()
        settings.onboardingDone = true
        settings.club = "TJ Sokol"
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(settings)) as? [String: Any])
        #expect(json["matchDay"] != nil)
        json.removeValue(forKey: "matchDay")
        let old = try JSONDecoder().decode(AppSettings.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.matchDay == MatchDaySettings())
        #expect(old.club == "TJ Sokol")
        for broken in [5, "x", ["enabled": "yes", "routine": 7]] as [Any] {
            json["matchDay"] = broken
            let loaded = try JSONDecoder().decode(AppSettings.self, from: JSONSerialization.data(withJSONObject: json))
            #expect(loaded.matchDay.routine.isEmpty && !loaded.matchDay.enabled)
        }
    }

    @Test func anOldBackupRestoresAndANewOneKeepsTheWords() throws {
        let now = Date(timeIntervalSince1970: 1_795_870_800)
        var settings = AppSettings()
        settings.onboardingDone = true
        settings.matchDay.enabled = true
        settings.matchDay.routine = "Boots on\nthree breaths"
        settings.matchDay.processGoal = "Look up before every pass"
        settings.matchDay.cueWord = "Calm"
        let backup = BackupContents(createdAt: now, appVersion: "0.1.0", settings: settings)
        let (restored, skipped) = try BackupArchive.decode(BackupArchive.encode(backup))
        #expect(skipped == 0)
        #expect(restored.settings?.matchDay == settings.matchDay)

        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(settings)) as? [String: Any])
        json.removeValue(forKey: "matchDay")
        let old = try JSONDecoder().decode(AppSettings.self, from: JSONSerialization.data(withJSONObject: json))
        let (oldRestored, oldSkipped) = try BackupArchive.decode(BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", settings: old)))
        #expect(oldSkipped == 0)
        #expect(oldRestored.settings?.matchDay == MatchDaySettings())

        let merged = BackupMerge.merge(restored, existingSessionIDs: [], settings: AppSettings(), wellness: [], morningHRV: [],
                                       fixtures: [], warmUps: [], settingsChoice: .replace)
        #expect(merged.settings.matchDay.routine == "Boots on\nthree breaths")
    }

    @Test func theCardChangesNoAnalysisValue() {
        var changed = AppSettings()
        changed.matchDay.enabled = true
        changed.matchDay.routine = "x"
        #expect(!AppSettings.changesAnalysis(from: AppSettings(), to: changed))
    }

    // MARK: Nothing leaves the phone

    static let marker = "ZQXROUTINEMARKER"

    var marked: AppSettings {
        var s = AppSettings()
        s.onboardingDone = true
        s.club = "TJ Sokol"
        s.matchDay.enabled = true
        s.matchDay.routine = Self.marker + " routine"
        s.matchDay.processGoal = Self.marker + " goal"
        s.matchDay.cueWord = Self.marker
        return s
    }

    func text(_ data: Data) -> String { String(decoding: data, as: UTF8.self) }

    @Test func theWordsGoOnlyIntoThePlayersOwnBackup() throws {
        let settings = marked
        let now = Date(timeIntervalSince1970: 1_795_870_800)
        let backup = try BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", settings: settings))
        #expect(text(backup).contains(Self.marker))
        let iCloudCopy = try BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", settings: settings).withoutPainLog())
        #expect(text(iCloudCopy).contains(Self.marker))
    }

    @Test func theWatchTheCommunityAndTheSharedRecordingCarryNothingOfIt() throws {
        let settings = marked
        let sent = WatchSettings(settings: settings, maxHeartRate: 190)
        let watch = text(try JSONEncoder().encode(sent))
        let context = try sent.context().map { "\($0.key)=\($0.value)" }.joined()
        #expect(!watch.contains(Self.marker) && !context.contains(Self.marker))
        #expect(!watch.contains("matchDay") && !context.contains("matchDay"))

        let profile = PlayerShareProfile(handle: "#Martin", country: "CZ", competition: "A", club: "B", position: .midfielder)
        #expect(!text(try JSONEncoder().encode(profile.updated(from: settings))).contains(Self.marker))

        let record = try #require(DemoData.library(now: Date(timeIntervalSince1970: 1_795_870_800)).first)
        let analysis = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
        let summary = SessionSummary(record: record, analysis: analysis)
        #expect(!text(try JSONEncoder().encode(summary)).contains(Self.marker))
        #expect(!text(try SessionCodec.encode(record.forSharing)).contains(Self.marker))
    }

    // MARK: The texts

    @Test func theTextsKeepTheirNumbersAndNameNoDoseAndNoClaim() {
        let forbidden = ["mg", "kcal", "g/kg", "ml/kg", "%", "kalori", "calorie", "caloría", "Kalorie", "kalorie"]
        for language in AppLanguage.allCases {
            let s = MatchDayStrings.strings(language)
            #expect(s.routineHint.contains("\(MatchDayCard.routineFromMinutes)"), "routineHint \(language)")
            #expect(s.meal.contains("3") && s.meal.contains("4"), "meal \(language)")
            #expect(s.warmUp.contains("10") && s.warmUp.contains("15"), "warmUp \(language)")
            for step in MatchDayStep.allCases {
                let sentence = s.text(step, language)
                #expect(!sentence.isEmpty)
                for word in forbidden { #expect(!sentence.contains(word), "\(step) \(language): \(word)") }
            }
            for sentence in [s.offer, s.settingsFooter, s.privacy, s.routineHint] {
                for word in forbidden { #expect(!sentence.contains(word), "\(language): \(word)") }
            }
        }
    }
}

extension Array where Element == MatchDayStep {
    func inserted(_ step: MatchDayStep, at index: Int) -> [MatchDayStep] {
        var copy = self
        copy.insert(step, at: index)
        return copy
    }
}

extension LocalizationAuditTests {
    static func fields(of s: MatchDayStrings) -> [String: [String]] {
        [
            "title": [s.title],
            "eveningBefore": [s.eveningBefore],
            "checkIn": [s.checkIn],
            "checkInAction": [s.checkInAction],
            "meal": [s.meal],
            "drink": [s.drink],
            "tried": [s.tried],
            "routineTitle": [s.routineTitle],
            "goalLabel": [s.goalLabel],
            "cueLabel": [s.cueLabel],
            "goalPrompt": [s.goalPrompt],
            "breathing": [s.breathing],
            "breathingAction": [s.breathingAction],
            "warmUp": [s.warmUp],
            "warmUpAction": [s.warmUpAction],
            "watchRules": [s.watchRules],
            "watchRulesAction": [s.watchRulesAction],
            "afterMatch": [s.afterMatch],
            "afterMatchAction": [s.afterMatchAction],
            "offer": [s.offer],
            "offerTurnOn": [s.offerTurnOn],
            "offerDismiss": [s.offerDismiss],
            "editRow": [s.editRow],
            "editTitle": [s.editTitle],
            "routineHint": [s.routineHint],
            "routinePlaceholder": [s.routinePlaceholder],
            "goalHeader": [s.goalHeader],
            "goalPlaceholder": [s.goalPlaceholder],
            "cueHeader": [s.cueHeader],
            "cuePlaceholder": [s.cuePlaceholder],
            "privacy": [s.privacy],
            "settingsToggle": [s.settingsToggle],
            "settingsFooter": [s.settingsFooter],
            "settingsRoutineRow": [s.settingsRoutineRow],
        ]
    }
}
