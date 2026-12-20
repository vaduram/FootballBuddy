@testable import AppCore
import Foundation
import Testing

/// The watch during play (package B8, decision C22): haptic direction, tempo clicks off by default, live sprints, the referee
/// notice, Water Lock and the wording of the notices.
struct WatchPlayTests {
    @Test func aHeartRateBelowTheBandPlaysDownAndAboveItPlaysUp() {
        #expect(GuidedHaptic(.below) == .down)
        #expect(GuidedHaptic(.above) == .up)
        #expect(GuidedHaptic(.inRange) == nil)
        #expect(GuidedHaptic(.noSignal) == nil)
    }

    @Test func theNudgerStillSaysWhichSideAndTheHapticFollowsAppleNotTheAdvice() {
        var nudger = GuidedNudger()
        var low: GuidedHeartStatus?
        for tick in 0...1_000 where low == nil {
            let t = Double(tick) / 5
            low = nudger.check(150, target: 171...181, elapsedInBlock: 200 + t, blockSeconds: 240, now: t)
        }
        #expect(low == .below)
        #expect(low.flatMap(GuidedHaptic.init) == .down)
        var other = GuidedNudger()
        var high: GuidedHeartStatus?
        for tick in 0...1_000 where high == nil {
            let t = Double(tick) / 5
            high = other.check(195, target: 171...181, elapsedInBlock: 200 + t, blockSeconds: 240, now: t)
        }
        #expect(high == .above)
        #expect(high.flatMap(GuidedHaptic.init) == .up)
    }

    @Test func theClickRhythmIsOffUntilThePlayerTurnsItOn() {
        #expect(GuidedOptions().paceHaptics == .off)
        #expect(PaceHaptics.pattern(.speedUp, style: GuidedOptions().paceHaptics).isEmpty)
        var options = GuidedOptions()
        options.paceHaptics = .rhythm
        let back = GuidedOptions.decode(options.encoded())
        #expect(back.paceHaptics == .rhythm)
    }

    @Test func optionsStoredBeforeTheChangeLoadAndTheOldDefaultDoesNotSwitchTheRhythmOn() {
        let old = GuidedOptions.decode(Data(#"{"p":{"easyRun":9},"h":"rhythm","r":true,"t":115}"#.utf8))
        #expect(old.paceHaptics == .off)
        #expect(old.pace(for: .easyRun) == 9)
        #expect(old.restByHeartRate)
        #expect(old.restTargetBpm == 115)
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

    @Test func waterLockIsForMatchesAndOnlyWhenChosen() {
        #expect(!WatchPlayPolicy.locksScreen(.match, optionOn: nil))
        #expect(!WatchPlayPolicy.locksScreen(.match, optionOn: false))
        #expect(WatchPlayPolicy.locksScreen(.match, optionOn: true))
        #expect(!WatchPlayPolicy.locksScreen(.training, optionOn: true))
    }

    @Test func waterLockIsOffByDefaultAndTravelsToTheWatch() throws {
        var app = AppSettings()
        #expect(!app.waterLockInMatch)
        #expect(WatchSettings(settings: app, maxHeartRate: 190).waterLockInMatch == false)
        app.waterLockInMatch = true
        let settings = WatchSettings(settings: app, maxHeartRate: 190)
        let decoded = try #require(WatchSettings(context: try settings.context()))
        #expect(decoded.waterLockInMatch == true)
        let oldApp = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(!oldApp.waterLockInMatch)
        let oldWatch = try JSONDecoder().decode(WatchSettings.self, from: Data(#"{"maxHeartRate":190,"halfMinutes":45}"#.utf8))
        #expect(oldWatch.waterLockInMatch == nil)
        #expect(!WatchPlayPolicy.locksScreen(.match, optionOn: oldWatch.waterLockInMatch))
    }

    @Test func theNoticesNeverSayTheWatchIsAllowedNorToCoverIt() {
        for language in AppLanguage.allCases {
            let s = WatchPlayStrings.strings(language)
            let all = [s.referee, s.refereeLink, s.aboutIs, s.aboutNotMedical, s.goalkeeperWear, s.waterLockNote].joined(separator: " ").lowercased()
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
}
