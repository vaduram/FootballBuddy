@testable import AppCore
import Foundation
import Testing

private let s1 = Probe.texts[0]

private func probe(_ v: String) -> [String] { [v] }
private func probe(_ f: (String) -> String) -> [String] { [f(s1)] }

extension LocalizationAuditTests {
    static func fields(of s: ExerciseAnimationStrings) -> [String: [String]] {
        [
            "title": probe(s.title), "listNote": probe(s.listNote), "sideView": probe(s.sideView), "frontView": probe(s.frontView),
            "eachSide": probe(s.eachSide), "play": probe(s.play), "pause": probe(s.pause), "speed": probe(s.speed),
            "otherSide": probe(s.otherSide), "scrub": probe(s.scrub), "stillNote": probe(s.stillNote), "howTo": probe(s.howTo),
            "sourcesTitle": probe(s.sourcesTitle), "drawingNote": probe(s.drawingNote), "done": probe(s.done),
            "seconds": probe(s.seconds), "language": probe(s.language.rawValue),
            "phaseLower": probe(s.phaseLower), "phaseRise": probe(s.phaseRise), "phaseHold": probe(s.phaseHold),
            "phasePause": probe(s.phasePause), "phaseStepBack": probe(s.phaseStepBack), "phaseStepIn": probe(s.phaseStepIn),
            "phaseCatch": probe(s.phaseCatch), "phasePushBack": probe(s.phasePushBack), "phaseShift": probe(s.phaseShift),
            "phaseRelease": probe(s.phaseRelease),
            "backSquat": probe(s.backSquat), "backSquatShows": probe(s.backSquatShows),
            "romanianDeadlift": probe(s.romanianDeadlift), "romanianDeadliftShows": probe(s.romanianDeadliftShows),
            "reverseLunge": probe(s.reverseLunge), "reverseLungeShows": probe(s.reverseLungeShows),
            "pushUp": probe(s.pushUp), "pushUpShows": probe(s.pushUpShows),
            "nordicCurl": probe(s.nordicCurl), "nordicCurlShows": probe(s.nordicCurlShows),
            "copenhagenPlank": probe(s.copenhagenPlank), "copenhagenPlankShows": probe(s.copenhagenPlankShows),
            "gluteBridge": probe(s.gluteBridge), "gluteBridgeShows": probe(s.gluteBridgeShows),
            "hipFlexorStretch": probe(s.hipFlexorStretch), "hipFlexorStretchShows": probe(s.hipFlexorStretchShows),
            "cueSquatDown": probe(s.cueSquatDown), "cueSquatBottom": probe(s.cueSquatBottom), "cueSquatUp": probe(s.cueSquatUp),
            "cueRdlDown": probe(s.cueRdlDown), "cueRdlBottom": probe(s.cueRdlBottom), "cueRdlUp": probe(s.cueRdlUp),
            "cueLungeStepBack": probe(s.cueLungeStepBack), "cueLungeLower": probe(s.cueLungeLower),
            "cueLungeBottom": probe(s.cueLungeBottom), "cueLungeRise": probe(s.cueLungeRise),
            "cuePushUpDown": probe(s.cuePushUpDown), "cuePushUpBottom": probe(s.cuePushUpBottom),
            "cuePushUpUp": probe(s.cuePushUpUp), "cuePushUpLine": probe(s.cuePushUpLine),
            "cueNordicLower": probe(s.cueNordicLower), "cueNordicCatch": probe(s.cueNordicCatch),
            "cueNordicPushBack": probe(s.cueNordicPushBack),
            "cueCopenhagenLift": probe(s.cueCopenhagenLift), "cueCopenhagenHold": probe(s.cueCopenhagenHold),
            "cueCopenhagenLower": probe(s.cueCopenhagenLower),
            "cueBridgeUp": probe(s.cueBridgeUp), "cueBridgeHold": probe(s.cueBridgeHold), "cueBridgeDown": probe(s.cueBridgeDown),
            "cueStretchSetup": probe(s.cueStretchSetup), "cueStretchShift": probe(s.cueStretchShift),
            "cueStretchHold": probe(s.cueStretchHold),
        ]
    }
}

struct ExerciseAnimationLocalizationTests {
    /// Technique only: no word for pain or injury in any cue or description (docs/PAIN_LOG.md rules).
    @Test func cuesNeverTalkAboutPainOrInjuries() {
        let words = ["pain", "injur", "hurt", "bolest", "zraněn", "schmerz", "verletz", "douleur", "bless", "dolor", "lesi", "ból", "uraz", "kontuz"]
        for language in AppLanguage.allCases {
            let s = L10n.exerciseAnimation(language)
            let texts = ExerciseCue.allCases.map(s.cue) + ExerciseAnimationID.allCases.map(s.description) + [s.listNote, s.drawingNote]
            for text in texts {
                for word in words {
                    #expect(!text.lowercased().contains(word), "\(language): \(text)")
                }
            }
        }
    }

    @Test func everyPhaseAndExerciseHasItsOwnName() {
        for language in AppLanguage.allCases {
            let s = L10n.exerciseAnimation(language)
            #expect(Set(MovementPhase.allCases.map(s.phase)).count == MovementPhase.allCases.count, "\(language)")
            #expect(Set(ExerciseAnimationID.allCases.map(s.title)).count == ExerciseAnimationID.allCases.count, "\(language)")
            #expect(Set(ExerciseCue.allCases.map(s.cue)).count == ExerciseCue.allCases.count, "\(language)")
        }
    }

    @Test func everyDrawingHasItsTextsInEveryLanguage() {
        for language in AppLanguage.allCases {
            let s = L10n.exerciseAnimation(language)
            for id in ExerciseAnimationID.allCases {
                #expect(!s.title(id).isEmpty && !s.description(id).isEmpty, "\(language) \(id)")
            }
            for cue in ExerciseCue.allCases { #expect(!s.cue(cue).isEmpty, "\(language) \(cue)") }
            for kind in MovementPhase.allCases { #expect(!s.phase(kind).isEmpty, "\(language) \(kind)") }
        }
        // A translation is not the English text left in place.
        for (cue, text) in GymAnimationTexts.cues {
            for language in AppLanguage.allCases where language != .en {
                #expect(text.text(language) != text.en, "\(language) \(cue)")
            }
        }
    }

    /// French addresses the player with "tu".
    @Test func frenchSaysTu() {
        let s = L10n.exerciseAnimation(.fr)
        let texts = ExerciseCue.allCases.map(s.cue) + [s.listNote, s.stillNote]
        for text in texts {
            let words = text.lowercased().split { !$0.isLetter }
            #expect(!words.contains("vous") && !words.contains("votre") && !words.contains("vos"), "\(text)")
        }
    }
}
