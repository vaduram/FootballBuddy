@testable import AppCore
import Foundation
import Testing

/// The watch during play (package B8, decision C22, taps on by default since 22 Dec 2026): live sprints, the referee
/// notice, Water Lock and the wording of the notices.
struct WatchPlayTests {
    @Test func aHeartRateBelowTheBandSaysSpeedUpAndAboveItSlowDown() {
        var nudger = GuidedNudger()
        var low: HeartTap?
        for tick in 0...1_000 where low == nil {
            let t = Double(tick) / 5
            low = nudger.check(150, target: 171...181, elapsedInBlock: 200 + t, blockSeconds: 240, now: t)
        }
        #expect(low?.status == .below)
        #expect(low?.cue == .speedUp)
        var other = GuidedNudger()
        var high: HeartTap?
        for tick in 0...1_000 where high == nil {
            let t = Double(tick) / 5
            high = other.check(195, target: 171...181, elapsedInBlock: 200 + t, blockSeconds: 240, now: t)
        }
        #expect(high?.status == .above)
        #expect(high?.cue == .slowDown)
    }

    @Test func paceTapsAreOnUntilThePlayerTurnsThemOff() {
        #expect(GuidedOptions().paceHaptics == .taps)
        var options = GuidedOptions()
        options.paceHaptics = .off
        let back = GuidedOptions.decode(options.encoded())
        #expect(back.paceHaptics == .off)
    }

    @Test func optionsStoredBeforeTheChangeLoadAndTheOldDefaultDoesNotSwitchTheTapsOff() {
        // "h2" held the old default, off, on most watches: not read any more, so the taps are on.
        let old = GuidedOptions.decode(Data(#"{"p":{"easyRun":9},"h":"rhythm","h2":"off","r":true,"t":115}"#.utf8))
        #expect(old.paceHaptics == .taps)
        #expect(old.pace(for: .easyRun) == 9)
        #expect(old.restByHeartRate)
        #expect(old.restTargetBpm == 115)
        let chosen = GuidedOptions.decode(Data(#"{"h3":"off"}"#.utf8))
        #expect(chosen.paceHaptics == .off)
    }

    @Test func liveSprintsShowInTrainingOnly() {
        #expect(!WatchPlayPolicy.showsLiveSprints(.match))
        #expect(WatchPlayPolicy.showsLiveSprints(.training))
    }

    @Test func theRefereeNoticeComesBeforeTheFirstMatchOnly() {
        #expect(WatchPlayPolicy.needsRefereeNotice(.match, alreadySeen: false))
        #expect(!WatchPlayPolicy.needsRefereeNotice(.match, alreadySeen: true))
        #expect(!WatchPlayPolicy.needsRefereeNotice(.training, alreadySeen: false))
    }

    @Test func waterLockFollowsTheOption() {
        #expect(WatchPlayPolicy.locksScreen(optionOn: true))
        #expect(!WatchPlayPolicy.locksScreen(optionOn: false))
        #expect(!WatchPlayPolicy.locksScreen(optionOn: nil))
    }

    @Test func aGuidedRunLocksOnlyWhenNoStepWaitsForATap() {
        func block(_ seconds: Int?, meters: Int? = nil, kcal: Int? = nil) -> GuidedBlock {
            GuidedBlock(kind: .work, part: .main, step: 0, seconds: seconds, meters: meters, kcal: kcal)
        }
        let timed = block(60), far = block(nil, meters: 400), energy = block(nil, kcal: 100), open = block(nil)
        #expect(WatchPlayPolicy.locksScreen(.running, blocks: [timed, far, energy], optionOn: true))
        #expect(WatchPlayPolicy.locksScreen(.cycling, blocks: [timed], optionOn: true))
        // An open goal and an open end: only End is left to press.
        #expect(WatchPlayPolicy.locksScreen(.running, blocks: [open], optionOn: true))
        #expect(WatchPlayPolicy.locksScreen(.running, blocks: [timed, open], optionOn: true))
        #expect(!WatchPlayPolicy.locksScreen(.running, blocks: [open, timed], optionOn: true))
        #expect(!WatchPlayPolicy.locksScreen(.gym, blocks: [timed], optionOn: true))
        #expect(!WatchPlayPolicy.locksScreen(.running, blocks: [timed], optionOn: false))
        #expect(!WatchPlayPolicy.locksScreen(.running, blocks: [timed], optionOn: nil))
    }

    @Test func waterLockIsOnByDefaultAndTravelsToTheWatch() throws {
        var app = AppSettings()
        #expect(app.waterLock)
        #expect(WatchSettings(settings: app, maxHeartRate: 190).waterLock == true)
        app.waterLock = false
        #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(app)).waterLock == false)
        let decoded = try #require(WatchSettings(context: try WatchSettings(settings: app, maxHeartRate: 190).context()))
        #expect(decoded.waterLock == false)
        // The match-only option was off by default, so its stored `false` says nothing.
        let oldApp = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"waterLockInMatch":false}"#.utf8))
        #expect(oldApp.waterLock)
        let oldWatch = try JSONDecoder().decode(WatchSettings.self, from: Data(#"{"maxHeartRate":190,"halfMinutes":45}"#.utf8))
        #expect(oldWatch.waterLock == nil)
    }

    @Test func theNoticesNeverSayTheWatchIsAllowedNorToCoverIt() {
        for language in AppLanguage.allCases {
            let s = WatchPlayStrings.strings(language)
            let all = [s.referee, s.refereeLink, s.aboutIs, s.aboutNotMedical, s.goalkeeperWear, s.goalkeeperNote, s.waterLockNote].joined(separator: " ").lowercased()
            for word in ["allowed is", "permitted", "cover", "hide", "povolen", "zakry", "erlaubt ist", "verdeck", "versteck", "est autorisé",
                         "cach", "permitid", "ocult", "dozwolon", "zasłoń", "ukry"] {
                #expect(!all.contains(word), "\(language): \(word)")
            }
            #expect(s.referee.contains("4"), "\(language) names Law 4")
        }
    }

    @Test func theNoticesNameNoNationalAssociation() {
        for language in AppLanguage.allCases {
            let s = WatchPlayStrings.strings(language)
            let all = [s.referee, s.refereeLink, s.aboutNotMedical].joined(separator: " ")
            for name in ["FAČR", "FACR", "DFB", "FA ", "FIFA", "IFAB"] {
                #expect(!all.contains(name), "\(language): \(name)")
            }
        }
    }

    @Test func theGoalkeeperNoteShowsOnlyForTheGoalkeeperPosition() {
        for language in AppLanguage.allCases {
            let s = WatchPlayStrings.strings(language)
            #expect(s.positionNote(for: .goalkeeper) == s.goalkeeperNote, "\(language)")
            #expect(!s.goalkeeperNote.isEmpty)
            for position in PlayingPosition.allCases where position != .goalkeeper {
                #expect(s.positionNote(for: position) == nil, "\(language) \(position)")
            }
            #expect(s.positionNote(for: nil) == nil, "\(language) no position")
        }
        #expect(WatchPlayPolicy.showsGoalkeeperNote(.goalkeeper))
        #expect(!WatchPlayPolicy.showsGoalkeeperNote(nil))
    }

    @Test func theOutfieldTextsAreTheOnesTheAppShowedBeforeTheNote() {
        #expect(WatchPlayStrings.en.referee == "The Laws of the Game (Law 4) do not allow players electronic devices other than tracking systems approved by the competition. In a league match the referee decides whether you may wear the watch, so ask before kick-off. The app also works without the watch: the effort rating and the diary after the match.")
        #expect(WatchPlayStrings.cs.referee == "Pravidla fotbalu (pravidlo 4) hráčům nedovolují elektronická zařízení jiná než sledovací systémy schválené soutěží. V ligovém zápase rozhoduje rozhodčí, jestli hodinky smíš mít na ruce, proto se zeptej před výkopem. Aplikace funguje i bez hodinek: hodnocení úsilí a deník po zápase.")
        #expect(WatchPlayStrings.en.goalkeeperWear == "Goalkeepers: consider a heart rate chest strap and the watch off your hand during matches.")
        #expect(MatchDayStrings.en.watchRules == "Check your competition's rules about wearing a watch.")
        #expect(MatchDayStrings.cs.watchRules == "Zjisti, co o nošení hodinek říkají pravidla tvé soutěže.")
    }

    @Test func theGoalkeeperNoteHasNoNumberNoRiskWordNoPlaceToCarryTheWatchAndNothingAboutButtons() {
        let forbidden = ["danger", "risk", "nebezp", "rizik", "gefähr", "risiko", "dangereu", "risque", "peligro", "riesgo", "niebezpiecz", "ryzyk",
                         "validat", "diagnos", "pocket", "bag", "kapsa", "kapse", "tasche", "poche", "bolsillo", "kieszeń", "chest", "hrud", "brust",
                         "poitrine", "pecho", "pierś", "strap", "pás", "gurt", "ceinture", "banda", "pas piersiowy",
                         "button", "tlačít", "taste", "bouton", "botón", "przycisk", "mark", "značk"]
        for language in AppLanguage.allCases {
            let note = WatchPlayStrings.strings(language).goalkeeperNote
            #expect(!note.contains { $0.isNumber }, "\(language) carries a number")
            let lower = note.lowercased()
            for word in forbidden {
                #expect(!lower.contains(word), "\(language): \(word)")
            }
            #expect(!lower.contains("%") && !lower.contains("×"), "\(language)")
        }
    }

    @Test func theWatchIsNotToldThePositionSoItsNoticeStaysTheSameForEveryPlayer() throws {
        var app = AppSettings()
        app.position = .goalkeeper
        let data = try JSONEncoder().encode(WatchSettings(settings: app, maxHeartRate: 190))
        let keys = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any]).keys
        #expect(!keys.contains { $0.lowercased().contains("position") })
    }
}
