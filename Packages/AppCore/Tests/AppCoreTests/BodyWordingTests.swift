@testable import AppCore
import Foundation
import Testing

/// Body measurements must read neutral in every language (docs/research/BODY_COMPOSITION.md):
/// no targets or ideal values, no BMI or weight categories, nothing called good or bad, no advice
/// to lose or gain weight.
struct BodyWordingTests {
    /// Whole words, lowercased.
    static let bannedWords: [AppLanguage: Set<String>] = [
        .en: ["ideal", "target", "targets", "goal", "goals", "overweight", "underweight", "obese", "obesity", "healthy",
              "unhealthy", "normal", "good", "bad", "better", "worse", "should", "perfect", "slim", "skinny", "fit", "excess", "diet", "diets", "dieting"],
        .cs: ["ideál", "ideální", "cíl", "cílová", "cílový", "nadváha", "podváha", "obézní", "obezita", "zdravá", "zdravý",
              "normální", "dobrý", "dobrá", "dobré", "dobře", "špatný", "špatná", "špatné", "lepší", "horší", "měl", "měla",
              "musíš", "štíhlý", "přebytečný"],
        .de: ["ideal", "ideale", "idealgewicht", "ziel", "zielgewicht", "übergewicht", "untergewicht", "adipös", "gesund",
              "gesunde", "normal", "normalgewicht", "gut", "gute", "schlecht", "besser", "schlechter", "solltest", "schlank"],
        .fr: ["idéal", "idéale", "objectif", "cible", "surpoids", "obèse", "obésité", "sain", "saine", "normal", "normale",
              "bon", "bonne", "mauvais", "mauvaise", "meilleur", "pire", "devriez", "devrais", "mince"],
        .es: ["ideal", "objetivo", "meta", "sobrepeso", "obeso", "obesa", "obesidad", "sano", "sana", "saludable", "normal",
              "bueno", "buena", "malo", "mala", "mejor", "peor", "deberías", "delgado", "delgada"],
        .pl: ["idealny", "idealna", "idealne", "cel", "celu", "nadwaga", "nadwagi", "otyłość", "niedowaga", "zdrowa",
              "zdrowy", "prawidłowa", "prawidłowy", "dobry", "dobra", "dobre", "zły", "zła", "złe", "lepiej", "gorzej",
              "powinieneś", "szczupły"],
    ]

    /// Word beginnings that turn into weight advice or weight classes in any form.
    static let bannedStems: [AppLanguage: [String]] = [
        .en: ["overweigh", "underweigh", "obes"],
        .cs: ["nadváh", "podváh", "obez", "obéz", "zhubn", "hubnu", "přibr", "dietu", "dieta", "diety"],
        .de: ["übergewicht", "untergewicht", "abnehm", "zunehm", "diät"],
        .fr: ["surpoids", "obés", "maigrir", "mincir", "grossir", "régime"],
        .es: ["sobrepeso", "obes", "adelgaz", "engord", "dieta"],
        .pl: ["nadwag", "otył", "niedowag", "schud", "przyty", "dieta", "diety", "dietę"],
    ]

    /// Phrases, lowercased.
    static let bannedPhrases: [AppLanguage: [String]] = [
        .en: ["lose weight", "gain weight", "weight loss", "fat loss", "burn fat", "ideal weight", "too heavy", "too light"],
        .cs: ["zdravá váha", "zdravou váhu", "spalování tuku"],
        .de: ["fett verbrennen", "fettverbrennung"],
        .fr: ["perdre du poids", "prendre du poids", "poids santé", "brûler les graisses"],
        .es: ["perder peso", "ganar peso", "quemar grasa", "peso saludable"],
        .pl: ["schudnąć", "spalanie tłuszczu", "zdrowa waga"],
    ]

    static func texts(_ language: AppLanguage) -> [String: String] {
        let table = LocalizationAuditTests.tables.first { $0.name == "BodyStrings" }!
        return LocalizationAuditTests.texts(table, language)
    }

    static func words(_ text: String) -> [String] {
        text.lowercased().split { !$0.isLetter }.map(String.init)
    }

    @Test func noTargetsJudgmentsOrWeightAdviceInAnyLanguage() {
        for language in AppLanguage.allCases {
            let banned = Self.bannedWords[language] ?? []
            let stems = (Self.bannedStems[language] ?? []) + ["bmi", "imc"]
            let phrases = Self.bannedPhrases[language] ?? []
            for (key, text) in Self.texts(language).sorted(by: { $0.key < $1.key }) {
                let words = Self.words(text)
                for word in words where banned.contains(word) {
                    Issue.record("BodyStrings.\(key) in \(language) says \"\(word)\": \(text)")
                }
                for word in words {
                    for stem in stems where word.hasPrefix(stem) {
                        Issue.record("BodyStrings.\(key) in \(language) says \"\(word)\": \(text)")
                    }
                }
                for phrase in phrases where text.lowercased().contains(phrase) {
                    Issue.record("BodyStrings.\(key) in \(language) says \"\(phrase)\": \(text)")
                }
            }
        }
    }

    /// The lists above must actually catch the words they are meant for.
    @Test func theWordListsCatchJudgments() {
        let samples: [(AppLanguage, String)] = [
            (.en, "Your ideal weight"), (.cs, "Máš nadváhu"), (.de, "Du solltest abnehmen"), (.fr, "Objectif : perdre du poids"),
            (.es, "Tu peso saludable"), (.pl, "Musisz schudnąć"),
        ]
        for (language, text) in samples {
            let words = Self.words(text)
            let caught = words.contains { (Self.bannedWords[language] ?? []).contains($0) }
                || words.contains { word in (Self.bannedStems[language] ?? []).contains { word.hasPrefix($0) } }
                || (Self.bannedPhrases[language] ?? []).contains { text.lowercased().contains($0) }
            #expect(caught, "\(language): \(text)")
        }
    }

    /// Changes are described the same way up or down: no colour words, no praise for either direction.
    @Test func upAndDownReadAlike() {
        for language in AppLanguage.allCases {
            let s = L10n.body(language)
            let up = Self.words(s.up("qxa", 4)).count
            let down = Self.words(s.down("qxa", 4)).count
            #expect(abs(up - down) <= 1, "\(language): \(s.up("qxa", 4)) / \(s.down("qxa", 4))")
        }
    }

    @Test func numbersUseTheLanguagesDecimalMark() {
        let s = L10n.body(.cs)

        #expect(s.value(.mass, 78.44, language: .cs) == "78,4 kg")
        #expect(s.value(.fatPercentage, 17.24, language: .cs) == "17,2 %")
        #expect(L10n.body(.en).value(.fatPercentage, 17.24, language: .en) == "17.2 %")
    }
}

extension LocalizationAuditTests {
    static func fields(of s: BodyStrings) -> [String: [String]] {
        let (n1, t1, t2) = (Probe.ints[0], Probe.texts[0], Probe.texts[1])
        func text(_ f: (String) -> String) -> [String] { [f(t1)] }
        func texts(_ f: (String, String) -> String) -> [String] { [f(t1, t2)] }
        func count(_ f: (Int) -> String) -> [String] { [f(n1)] + Probe.counts.map(f) }
        func textCount(_ f: (String, Int) -> String) -> [String] { [f(t1, n1)] + Probe.counts.map { f(t1, $0) } }
        return [
            "title": [s.title], "intro": [s.intro], "massTitle": [s.massTitle], "fatTitle": [s.fatTitle],
            "leanTitle": [s.leanTitle], "kg": text(s.kg), "percent": text(s.percent), "litres": texts(s.litres),
            "weekAverage": text(s.weekAverage), "latest": texts(s.latest), "up": textCount(s.up), "down": textCount(s.down),
            "aboutTheSame": textCount(s.aboutTheSame), "needsMore": count(s.needsMore), "legendReadings": [s.legendReadings],
            "legendAverage": [s.legendAverage], "estimateNote": [s.estimateNote], "accuracyTitle": [s.accuracyTitle], "accuracyNote": [s.accuracyNote],
            "tipsTitle": [s.tipsTitle], "tips": s.tips, "noReadings": [s.noReadings], "massOnly": [s.massOnly],
            "fluidTitle": [s.fluidTitle], "fluidHowTo": [s.fluidHowTo], "fluidLoss": texts(s.fluidLoss), "fluidLossShare": text(s.fluidLossShare),
            "fluidNoLoss": [s.fluidNoLoss], "fluidDrink": text(s.fluidDrink), "fluidAboveTwoPercent": [s.fluidAboveTwoPercent],
            "fluidOverDrank": [s.fluidOverDrank], "fluidOverDrankWhy": [s.fluidOverDrankWhy],
            "fluidSource": [s.fluidSource], "morningTitle": [s.morningTitle], "morningDrop": text(s.morningDrop),
            "morningInfoOnly": [s.morningInfoOnly], "settingsToggle": [s.settingsToggle], "settingsFooter": [s.settingsFooter], "compositionToggle": [s.compositionToggle], "compositionFooter": [s.compositionFooter], "compositionNeedsBirthYear": [s.compositionNeedsBirthYear],
            "backupToggle": [s.backupToggle], "backupFooter": [s.backupFooter], "sourceTitle": [s.sourceTitle],
            "sourceAutomatic": [s.sourceAutomatic], "sourceFooter": [s.sourceFooter], "turnOff": [s.turnOff],
            "trendsNoReadings": [s.trendsNoReadings], "minorNote": [s.minorNote],
            "fluidSweat": texts(s.fluidSweat), "drankTitle": [s.drankTitle], "drankNotEntered": [s.drankNotEntered],
            "drankFooter": [s.drankFooter],
        ]
    }
}
