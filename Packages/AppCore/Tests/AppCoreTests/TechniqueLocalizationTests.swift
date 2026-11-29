@testable import AppCore
import Foundation
import Testing

private let (i1, i2) = (Probe.ints[0], Probe.ints[1])
private let (s1, s2) = (Probe.texts[0], Probe.texts[1])

private func probe(_ v: String) -> [String] { [v] }
private func probe(_ f: (Int) -> String) -> [String] { [f(i1)] + Probe.counts.map(f) }
private func probe(_ f: (String) -> String) -> [String] { [f(s1)] }
private func probe(_ f: (Int, Int) -> String) -> [String] { [f(i1, i2), f(1, 4), f(2, 4), f(5, 22)] }
private func probe(_ f: (String, String) -> String) -> [String] { [f(s1, s2)] }
private func probe(_ f: (String, Int, Int) -> String) -> [String] { [f(s1, i1, i2)] }
private func probe(_ f: (String, String, Int) -> String) -> [String] { [f(s1, s2, i1)] + Probe.counts.map { f(s1, s2, $0) } }
private func probe(_ f: (TechniqueConfidence) -> String) -> [String] { TechniqueConfidence.allCases.map(f) }

extension LocalizationAuditTests {
    static func fields(of s: TechniqueStrings) -> [String: [String]] {
        [
            "title": probe(s.title), "beta": probe(s.beta), "zoneSteps": probe(s.zoneSteps), "confidence": probe(s.confidence),
            "footAheadTitle": probe(s.footAheadTitle), "footAheadSeen": probe(s.footAheadSeen), "aheadOfHips": probe(s.aheadOfHips),
            "exampleFrame": probe(s.exampleFrame), "footAheadWhy": probe(s.footAheadWhy), "footAheadCue": probe(s.footAheadCue),
            "noHint": probe(s.noHint), "lowFrameRate": probe(s.lowFrameRate), "zoneNotSeen": probe(s.zoneNotSeen),
            "runnerTooSmall": probe(s.runnerTooSmall), "lowConfidence": probe(s.lowConfidence), "tooFewSteps": probe(s.tooFewSteps),
            "stepRate": probe(s.stepRate), "stepLength": probe(s.stepLength), "trunkLean": probe(s.trunkLean),
            "measuredNote": probe(s.measuredNote), "seenTitle": probe(s.seenTitle), "whyTitle": probe(s.whyTitle),
            "tryTitle": probe(s.tryTitle), "confidenceTitle": probe(s.confidenceTitle), "confidenceNote": probe(s.confidenceNote),
            "seeFrame": probe(s.seeFrame), "frameNote": probe(s.frameNote), "figureNote": probe(s.figureNote),
            "limits": probe(s.limits), "setupNote": probe(s.setupNote), "done": probe(s.done),
        ]
    }
}

struct TechniqueLocalizationTests {
    /// The hints talk about speed: no word for injury in what a hint says, in any language.
    @Test func hintsNeverTalkAboutInjuries() {
        let words = ["injur", "hamstring", "zraněn", "verletz", "bless", "lesi", "kontuz", "uraz", "ischio"]
        for language in AppLanguage.allCases {
            let s = L10n.technique(language)
            let hint = TechniqueHint(check: .footAhead, confidence: .high, value: 11, threshold: 5, steps: 5, flagged: 4,
                                     frameTime: 4.1, distance: 24, aheadOfHips: 0.31)
            let texts = TechniqueCheck.allCases.flatMap { [s.title($0), s.why($0), s.cue($0)] } + [s.seen(hint, language: language), s.noHint]
            for text in texts {
                for word in words {
                    #expect(!text.lowercased().contains(word), "\(language): \(text)")
                }
            }
        }
    }

    @Test func seenTextCarriesTheNumbers() {
        let hint = TechniqueHint(check: .footAhead, confidence: .medium, value: 9.4, threshold: 5, steps: 5, flagged: 4,
                                 frameTime: 4.126, distance: 24.3, aheadOfHips: 0.314)
        for language in AppLanguage.allCases {
            let s = L10n.technique(language)
            let seen = s.seen(hint, language: language)
            #expect(seen.contains("9°") && seen.contains("4") && seen.contains("5") && seen.contains("31 cm"), "\(language): \(seen)")
            #expect(s.example(hint, language: language).contains("24 m"), "\(language)")
        }
        #expect(L10n.technique(.cs).example(hint, language: .cs).contains("4,13"))
    }

    @Test func noticesNameTheReason() {
        let s = L10n.technique(.en)
        let few = SprintTechnique(notice: .tooFewSteps, analysedFPS: 120, stepsFound: 2)
        #expect(s.notice(few, recordedFPS: 240)?.contains("2; 3 are needed") == true)
        let slow = SprintTechnique(notice: .lowFrameRate, analysedFPS: 60)
        #expect(s.notice(slow, recordedFPS: 60)?.contains("60 fps") == true)
        #expect(s.notice(SprintTechnique(analysedFPS: 120), recordedFPS: 240) == nil)
        let measured = SprintTechnique(analysedFPS: 120, steps: 4, stepRate: 4.36, stepLength: 1.96, trunkLean: 7.2)
        #expect(s.measured(measured, language: .en) == "4.4 steps/s · 1.96 m per step · trunk 7° forward")
    }
}
