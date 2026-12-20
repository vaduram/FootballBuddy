@testable import AppCore
import Foundation
import Testing

/// Half-time on the watch (package D3b): the two optional lines, the one vibration, the switch and the wording.
struct HalfTimeTipsTests {
    private func input(on: Bool? = true, kind: SessionKind = .match, state: SessionRecorder.State = .betweenPeriods(next: 1),
                       seconds: TimeInterval = 420, prompt: Bool = false, played: Bool = false) -> HalfTimeTips.NudgeInput {
        HalfTimeTips.NudgeInput(optionOn: on, kind: kind, state: state, secondsSinceHalfTime: seconds, breakPromptOpen: prompt,
                                alreadyPlayed: played)
    }

    // MARK: Lines

    @Test func theSwitchIsOffByDefaultAndWithoutItThereAreNoLines() {
        #expect(!AppSettings().halfTimeTips)
        #expect(HalfTimeTips.lines(optionOn: nil, kind: .match, secondsSinceHalfTime: 0).isEmpty)
        #expect(HalfTimeTips.lines(optionOn: false, kind: .match, secondsSinceHalfTime: 600).isEmpty)
    }

    @Test func aMatchWithTheSwitchOnShowsTheDrinkLineThenTheWarmUpLine() {
        #expect(HalfTimeTips.lines(optionOn: true, kind: .match, secondsSinceHalfTime: 0) == [.drink, .warmUp(now: false)])
    }

    @Test func aTrainingNeverShowsTheLines() {
        #expect(HalfTimeTips.lines(optionOn: true, kind: .training, secondsSinceHalfTime: 0).isEmpty)
        #expect(HalfTimeTips.lines(optionOn: true, kind: .training, secondsSinceHalfTime: 900).isEmpty)
    }

    @Test func theWarmUpLineIsMarkedNowFromTheSeventhMinute() {
        #expect(HalfTimeTips.lines(optionOn: true, kind: .match, secondsSinceHalfTime: 419.9).last == .warmUp(now: false))
        #expect(HalfTimeTips.lines(optionOn: true, kind: .match, secondsSinceHalfTime: 420).last == .warmUp(now: true))
        #expect(HalfTimeTips.lines(optionOn: true, kind: .match, secondsSinceHalfTime: 1500).last == .warmUp(now: true))
    }

    @Test func aNegativeTimeIsTheStartOfTheBreak() {
        #expect(HalfTimeTips.lines(optionOn: true, kind: .match, secondsSinceHalfTime: -5) == [.drink, .warmUp(now: false)])
    }

    // MARK: The nudge

    @Test func theNudgeComesAtSevenMinutesAndNotASecondBefore() {
        #expect(HalfTimeTips.nudgeAfter == 420)
        #expect(!HalfTimeTips.shouldNudge(input(seconds: 419)))
        #expect(!HalfTimeTips.shouldNudge(input(seconds: 419.9)))
        #expect(HalfTimeTips.shouldNudge(input(seconds: 420)))
        #expect(HalfTimeTips.shouldNudge(input(seconds: 430)))
    }

    @Test func noNudgeWithoutTheSwitchOrInATraining() {
        #expect(!HalfTimeTips.shouldNudge(input(on: nil)))
        #expect(!HalfTimeTips.shouldNudge(input(on: false)))
        #expect(!HalfTimeTips.shouldNudge(input(kind: .training)))
    }

    @Test func noNudgeDuringPlayOnlyInTheBreak() {
        let notBreak: [SessionRecorder.State] = [.ready, .running(period: 0), .running(period: 1), .paused(period: 0), .paused(period: 1)]
        for state in notBreak {
            #expect(!HalfTimeTips.shouldNudge(input(state: state, seconds: 600)), "\(state)")
        }
        #expect(HalfTimeTips.shouldNudge(input(state: .betweenPeriods(next: 1), seconds: 600)))
    }

    @Test func noNudgeOnceTheSecondHalfStartedOrTheSessionEnded() {
        var recorder = SessionRecorder(kind: .match, startDate: Date(timeIntervalSince1970: 0), plannedPeriods: 2)
        recorder.start(at: 0)
        recorder.endPeriod(at: 2700)
        #expect(HalfTimeTips.shouldNudge(input(state: recorder.state, seconds: 450)))
        recorder.startNextPeriod(at: 3000)
        #expect(!HalfTimeTips.shouldNudge(input(state: recorder.state, seconds: 450)))
        recorder.endPeriod(at: 5000)
        recorder.finish(at: 5000)
        #expect(recorder.state == .finished)
        #expect(!HalfTimeTips.shouldNudge(input(state: recorder.state, seconds: 450)))
    }

    @Test func noNudgeWhileTheBreakPromptIsUnanswered() {
        #expect(!HalfTimeTips.shouldNudge(input(seconds: 600, prompt: true)))
        #expect(HalfTimeTips.shouldNudge(input(seconds: 600, prompt: false)))
    }

    @Test func noNudgeAfterTheTwentiethMinute() {
        #expect(HalfTimeTips.shouldNudge(input(seconds: 1199)))
        #expect(!HalfTimeTips.shouldNudge(input(seconds: 1200)))
        #expect(!HalfTimeTips.shouldNudge(input(seconds: 4000)))
    }

    @Test func theNudgePlaysOnceInABreakWhateverTheTicks() {
        var played = false
        var count = 0
        for second in stride(from: 0.0, through: 1800, by: 10) {
            if HalfTimeTips.shouldNudge(input(seconds: second, played: played)) {
                played = true
                count += 1
            }
        }
        #expect(count == 1)
        #expect(!HalfTimeTips.shouldNudge(input(seconds: 430, played: true)))
    }

    // MARK: The switch on its way to the watch

    @Test func theSwitchTravelsToTheWatchWithTheOtherSettings() throws {
        var app = AppSettings()
        #expect(WatchSettings(settings: app, maxHeartRate: 190).halfTimeTips == false)
        app.halfTimeTips = true
        let sent = WatchSettings(settings: app, maxHeartRate: 190)
        let received = try #require(WatchSettings(context: try sent.context()))
        #expect(received.halfTimeTips == true)
        #expect(received == sent)
    }

    @Test func anOlderPhoneSendsNoSwitchAndTheWatchShowsNothing() throws {
        let old = try JSONDecoder().decode(WatchSettings.self, from: Data(#"{"maxHeartRate":190,"halfMinutes":45}"#.utf8))
        #expect(old.halfTimeTips == nil)
        #expect(HalfTimeTips.lines(optionOn: old.halfTimeTips, kind: .match, secondsSinceHalfTime: 0).isEmpty)
        #expect(!HalfTimeTips.shouldNudge(input(on: old.halfTimeTips)))
    }

    @Test func anOlderWatchIgnoresTheNewKeyAndKeepsTheRest() throws {
        let json = #"{"maxHeartRate":187,"halfMinutes":40,"halfTimeTips":true,"waterLockInMatch":true}"#
        let decoded = try JSONDecoder().decode(WatchSettings.self, from: Data(json.utf8))
        #expect(decoded.maxHeartRate == 187 && decoded.halfMinutes == 40 && decoded.waterLockInMatch == true)
        let wrongType = try JSONDecoder().decode(WatchSettings.self, from: Data(#"{"maxHeartRate":187,"halfMinutes":40,"halfTimeTips":"yes"}"#.utf8))
        #expect(wrongType.halfTimeTips == nil)
        #expect(wrongType.maxHeartRate == 187)
    }

    @Test func settingsSavedBeforeTheSwitchStillLoadWithItOff() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(!old.halfTimeTips)
        var on = AppSettings()
        on.halfTimeTips = true
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(on))
        #expect(back.halfTimeTips)
    }

    // MARK: Wording

    @Test func theLinesAreFilledInEveryLanguageAndNameNoAmount() throws {
        let amount = try Regex(#"\d\s?(g|gr|gram|kcal|ml|l)\b"#)
        let blocked = ["injur", "zraně", "verletz", "blessur", "lesion", "kontuz", "diagn", "kalori", "calor", "kcal", "weight", "hmotn", "gewicht", "poids", "peso", "waga"]
        for language in AppLanguage.allCases {
            let s = HalfTimeTipStrings.strings(language)
            for text in [s.switchTitle, s.switchNote, s.drink, s.warmUp, s.now] {
                #expect(!text.trimmingCharacters(in: .whitespaces).isEmpty, "\(language)")
                #expect(text.firstMatch(of: amount) == nil, "\(language): \(text)")
                for word in blocked { #expect(!text.lowercased().contains(word), "\(language): \(word) in \(text)") }
            }
            #expect(s.warmUp.contains("3"), "\(language) names the three minutes")
            #expect(s.text(for: .drink) == s.drink && s.text(for: .warmUp(now: true)) == s.warmUp)
        }
    }

    /// The watch wraps the lines and scrolls; these caps keep the longest language to a few lines at 41 mm (see the report).
    @Test func theLinesStayShortInEveryLanguage() {
        for language in AppLanguage.allCases {
            let s = HalfTimeTipStrings.strings(language)
            #expect(s.drink.count <= 60, "\(language) drink \(s.drink.count)")
            #expect(s.warmUp.count <= 60, "\(language) warmUp \(s.warmUp.count)")
            #expect(s.now.count <= 12, "\(language) now \(s.now.count)")
        }
    }

    @Test func theFrenchLinesAddressThePlayerWithTu() {
        let s = HalfTimeTipStrings.strings(.fr)
        #expect(s.drink.contains("Bois") && s.drink.contains("tu"))
        #expect(s.switchNote.contains("ta vitesse"))
    }
}
