@testable import AppCore
import Foundation
import Testing

/// Phrases no text may contain in any language: describe, never predict or prevent injuries.
let forbiddenClaimPhrases: [AppLanguage: [String]] = [
    .en: ["injury risk", "risk of injury", "prevents injur", "will prevent", "danger zone", "red zone", "won't get injured"],
    .cs: ["riziko zranění", "zabrání zranění", "předchází zranění", "nezraníš", "nebezpečná zóna", "červená zóna"],
    .de: ["verletzungsrisiko", "verhindert verletzungen", "gefahrenzone", "rote zone", "verletzt dich nicht"],
    .fr: ["risque de blessure", "prévient les blessures", "zone de danger", "zone rouge", "tu ne te blesseras"],
    .es: ["riesgo de lesión", "previene lesiones", "zona de peligro", "zona roja", "no te lesionarás"],
    .pl: ["ryzyko kontuzji", "zapobiega kontuzjom", "strefa zagrożenia", "czerwona strefa", "nie doznasz kontuzji"],
]

struct LocalizationTests {
    /// A test runner has no localizations, so the default stays English on macOS, Linux and Windows.
    @Test func testRunnerDefaultsToEnglish() {
        let language = AppLanguage.current
        #expect(language == .en)
    }

    @Test func languageCodes() {
        let czech = AppLanguage(code: "cs-CZ")
        let german = AppLanguage(code: "de_AT")
        let portuguese = AppLanguage(code: "pt-BR")
        #expect(czech == .cs)
        #expect(german == .de)
        #expect(portuguese == nil)
    }

    @Test func everyLanguageExplainsTheSameMetrics() {
        let english = MetricGuide.all(in: .en)
        for language in AppLanguage.allCases {
            let texts = MetricGuide.all(in: language)
            #expect(texts.map(\.id) == english.map(\.id), "\(language)")
            for (e, en) in zip(texts, english) {
                let parts = [e.title, e.summary, e.what, e.why, e.howItWorks, e.whatToDo, e.limits, e.evidence]
                #expect(parts.allSatisfy { !$0.isEmpty }, "\(language) \(e.id)")
                if language != .en {
                    #expect(e.what != en.what, "\(language) \(e.id) is not translated")
                }
            }
        }
    }

    @Test func warmUpAndHintsAreComplete() {
        let english = L10n.strings(.en)
        for language in AppLanguage.allCases {
            let s = L10n.strings(language)
            #expect(s.warmUpExercises.map(\.count) == english.warmUpExercises.map(\.count), "\(language)")
            #expect(Set(s.hintsByCountry.keys) == Set(english.hintsByCountry.keys), "\(language)")
            #expect(FIFA11Plus.exercises(in: language).count == 15)
        }
    }

    @Test func czechAndGermanInterpolations() {
        let cs = L10n.strings(.cs), de = L10n.strings(.de), pl = L10n.strings(.pl)
        let inFiveDays = cs.reasonMatchInDays(5, " (\(cs.fixtureHome("FK Dubina")))")
        let inThreeDays = cs.reasonMatchInDays(3, "")
        let checkIn = cs.checkInDetail(14, 18, cs.itemFatigue)
        let sleep = cs.sleepDetail(cs.hours(370), cs.hours(455))
        let germanDay = de.reasonMatchInDays(1, "")
        let germanHours = de.hours(444)
        #expect(inFiveDays == "Zápas za 5 dní (doma proti FK Dubina): prostor pro nejtěžší trénink.")
        #expect(inThreeDays.hasPrefix("Zápas za 3 dny:"))
        #expect(checkIn == "Dnes 14/25, obvykle 18. Nejníž: únava.")
        #expect(sleep == "Poslední noc 6 h 10 min, obvykle 7 h 35 min.")
        #expect(germanDay.hasPrefix("Spiel in 1 Tag:"))
        #expect(germanHours == "7 Std. 24 Min.")
        let plural = [1, 2, 5, 12, 22].map(pl.sessionsCount)
        #expect(plural == ["1 jednostka", "2 jednostki", "5 jednostek", "12 jednostek", "22 jednostki"])
    }

    @Test func numbersUseTheLanguagesDecimalSeparator() {
        let english = Format.speedKmh(2.5, language: .en)
        let czech = Format.speedKmh(2.5, language: .cs)
        let german = Format.kilometers(9_840, language: .de)
        let polish = Format.number(7.5, digits: 1, language: .pl)
        let defaultSpeed = Format.speedKmh(2.5)
        #expect(english == "9.0 km/h")
        #expect(czech == "9,0 km/h")
        #expect(german == "9,84 km")
        #expect(polish == "7,5")
        #expect(defaultSpeed == "9.0 km/h")
    }

    @Test func sessionAndMarkTitlesAreTranslated() {
        let czech = L10n.strings(.cs)
        let german = L10n.strings(.de)
        #expect(czech.kindMatch == "Zápas")
        #expect(czech.markShot == "Střela")
        #expect(german.kindTraining == "Training")
        #expect(german.markGoal == "Tor")
        let english = SessionKind.match.title
        #expect(english == "Match")
    }

    @Test func dayPlannerSpeaksCzech() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let today = Date(timeIntervalSince1970: 1_795_608_000)
        let context = DayContext(today: today, lastMatch: nil, nextMatch: today.addingTimeInterval(2 * 86_400),
                                 readiness: Readiness(level: .green, components: []), lastNightHours: 5.5,
                                 load: LoadTrend(lastSevenDays: 0, usual: nil), nextMatchLabel: "doma proti FK Dubina")

        let czech = DayPlanner.advise(context, calendar: calendar, language: .cs)
        let english = DayPlanner.advise(context, calendar: calendar)

        #expect(czech.type == english.type)
        #expect(czech.reasons.first == "Zápas za dva dny (doma proti FK Dubina).")
        #expect(czech.reasons.contains("Krátká noc (5 h 30 min): dnes kratší a lehčí trénink."))
        #expect(czech.type.title(in: .cs) == "Lehký trénink")
        #expect(english.reasons.first == "Match in two days (doma proti FK Dubina).")
    }

    @Test func thresholdsReachEveryLanguage() {
        let czech = MetricGuide.all(in: .cs).first { $0.id == "sleep" }?.howItWorks ?? ""
        let german = MetricGuide.all(in: .de).first { $0.id == "load" }?.howItWorks ?? ""
        let polish = MetricGuide.all(in: .pl).first { $0.id == "hrv" }?.howItWorks ?? ""
        #expect(czech.contains("méně než 7 hodin"))
        #expect(german.contains("130 %"))
        #expect(polish.contains("± 0,5"))
    }

    /// docs/research/SPORTS_SCIENCE.md 3.4 and 9.1 in every language: describe, never predict or prevent injuries.
    @Test func noInjuryPredictionClaimsInAnyLanguage() {
        for language in AppLanguage.allCases {
            let s = L10n.strings(language)
            let metricText = MetricGuide.all(in: language)
                .flatMap { [$0.summary, $0.what, $0.why, $0.howItWorks, $0.whatToDo, $0.limits, $0.evidence] }
            let other = [s.reasonOneSignOff, s.reasonSeveralSignsOff, s.reasonLoadWellAbove, s.warmUpTip,
                         s.detailMain, s.detailRecovery, s.recoveryRestingOff, s.recoveryHRVOff]
            let text = (metricText + other).joined(separator: " ").lowercased()
            for phrase in forbiddenClaimPhrases[language] ?? [] {
                #expect(!text.contains(phrase), "\(language) says \"\(phrase)\"")
            }
        }
    }
}
