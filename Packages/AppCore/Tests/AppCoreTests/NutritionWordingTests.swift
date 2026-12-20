@testable import AppCore
import Foundation
import Testing

/// The after-training card must read neutral in every language (NUTRITION.md 1.8 and 3.6): nothing
/// about losing or gaining weight, no energy counting, no "must" or "ideal", no burnt-off food.
struct NutritionWordingTests {
    /// Whole words, lowercased.
    static let bannedWords: [AppLanguage: Set<String>] = [
        .en: ["calorie", "calories", "kcal", "ideal", "perfect", "must", "should", "burn", "burned", "burnt", "diet", "dieting",
              "junk", "cheat", "unhealthy", "overweight", "underweight", "target"],
        .cs: ["kalorie", "kalorií", "kcal", "ideální", "ideál", "musíš", "měl", "měla", "spálil", "spálila", "spálíš", "dieta",
              "dietu", "nezdravé", "nezdravý", "nadváha", "cíl"],
        .de: ["kalorien", "kalorie", "kcal", "ideal", "ideale", "musst", "solltest", "verbrannt", "verbrennst", "ungesund",
              "übergewicht", "ziel"],
        .fr: ["calories", "calorie", "kcal", "idéal", "idéale", "dois", "devrais", "devriez", "brûlé", "brûlées", "malsain",
              "surpoids", "objectif", "vous", "votre", "vos"],
        .es: ["calorías", "caloría", "kcal", "ideal", "debes", "deberías", "quemado", "quemaste", "insano", "sobrepeso", "objetivo"],
        .pl: ["kalorie", "kalorii", "kcal", "idealny", "idealna", "musisz", "powinieneś", "powinnaś", "spaliłeś", "niezdrowe",
              "nadwaga", "cel"],
    ]

    /// Word beginnings that turn into weight advice in any form.
    static let bannedStems: [AppLanguage: [String]] = [
        .en: ["overweigh", "underweigh", "obes", "slim"],
        .cs: ["zhubn", "hubnu", "přibr", "kalori", "obez"],
        .de: ["abnehm", "zunehm", "diät", "kalori"],
        .fr: ["maigrir", "mincir", "grossir", "régime", "calori"],
        .es: ["adelgaz", "engord", "dieta", "calorí"],
        .pl: ["schud", "przyty", "dieta", "diety", "dietę", "kalori"],
    ]

    static let bannedPhrases: [AppLanguage: [String]] = [
        .en: ["lose weight", "gain weight", "weight loss", "fat loss", "burn fat", "ideal weight", "clean eating"],
        .cs: ["spalování tuku", "zdravá váha"],
        .de: ["fett verbrennen", "fettverbrennung"],
        .fr: ["perdre du poids", "prendre du poids", "brûler les graisses"],
        .es: ["perder peso", "ganar peso", "quemar grasa"],
        .pl: ["schudnąć", "spalanie tłuszczu"],
    ]

    static func words(_ text: String) -> [String] {
        text.lowercased().split { !$0.isLetter }.map(String.init)
    }

    static func problems(_ text: String, _ language: AppLanguage) -> [String] {
        let words = Self.words(text)
        var found = words.filter { (bannedWords[language] ?? []).contains($0) }
        for word in words {
            for stem in bannedStems[language] ?? [] where word.hasPrefix(stem) { found.append(word) }
        }
        found += (bannedPhrases[language] ?? []).filter { text.lowercased().contains($0) }
        return found
    }

    /// Cards for the main situations: with and without body mass, after a match and after training,
    /// every gap, under 18.
    static func sampleCards(_ language: AppLanguage) -> [String] {
        let start = Date(timeIntervalSince1970: 1_795_878_000)
        var texts: [String] = []
        for kind in SessionKind.allCases {
            for gapHours in [3.0, 12, 49] {
                for mass in [75.0, nil] {
                    for minor in [false, true] {
                        let next = UpcomingSession(date: start.addingTimeInterval((1.5 + gapHours) * 3600), timeKnown: true, isMatch: false)
                        let c = RecoveryContext(sessionID: UUID(), kind: kind, start: start, end: start.addingTimeInterval(5400),
                                                activeSeconds: 5400, effort: 7, matchMinutesToday: kind == .match ? 90 : nil,
                                                next: next, temperatureC: 27, bodyMassKg: mass, massSource: .manual, isMinor: minor,
                                                bedtime: start.addingTimeInterval(6 * 3600), massCheckDue: true)
                        let advice = RecoveryNutrition.advice(c, calendar: Calendar(identifier: .gregorian))
                        let s = L10n.nutrition(language)
                        texts.append(s.card(advice, language: language).allText)
                        texts.append(s.why(advice, language: language).flatMap { [$0.title] + $0.lines }.joined(separator: "\n"))
                    }
                }
            }
        }
        return texts
    }

    @Test func noWeightAdviceEnergyCountingOrJudgmentsInAnyLanguage() {
        let table = LocalizationAuditTests.tables.first { $0.name == "NutritionStrings" }!
        for language in AppLanguage.allCases {
            for (key, text) in LocalizationAuditTests.texts(table, language).sorted(by: { $0.key < $1.key }) {
                for problem in Self.problems(text, language) {
                    Issue.record("NutritionStrings.\(key) in \(language) says \"\(problem)\": \(text)")
                }
            }
            for text in Self.sampleCards(language) {
                for problem in Self.problems(text, language) {
                    Issue.record("card in \(language) says \"\(problem)\": \(text)")
                }
            }
        }
    }

    @Test func theWordListsCatchWhatTheyAreFor() {
        let samples: [(AppLanguage, String)] = [
            (.en, "Burn 500 calories to lose weight"), (.cs, "Musíš zhubnout"), (.de, "Du solltest abnehmen"),
            (.fr, "Vous devriez maigrir"), (.es, "Quema calorías para adelgazar"), (.pl, "Musisz schudnąć"),
        ]
        for (language, text) in samples {
            #expect(!Self.problems(text, language).isEmpty, "\(language): \(text)")
        }
    }

    /// Bananas and eggs are counted; Czech "vejce" is the same for 1 and 2.
    @Test func piecesUseTheLanguagesPlurals() {
        for language in AppLanguage.allCases {
            let s = L10n.nutrition(language)
            for food in [Food.banana, .eggs] {
                let one = s.portion(food, 1).replacingOccurrences(of: "1", with: "#")
                let two = s.portion(food, 2).replacingOccurrences(of: "2", with: "#")
                let five = s.portion(food, 5).replacingOccurrences(of: "5", with: "#")
                if !(language == .cs && food == .eggs) {
                    #expect(one != two, "\(language) \(food): \(one) / \(two)")
                }
                if language == .cs || language == .pl {
                    #expect(two != five, "\(language) \(food): \(two) / \(five)")
                }
            }
        }
    }

    @Test func numbersUseTheLanguagesDecimalMark() throws {
        let c = RecoveryContext(sessionID: UUID(), kind: .training, start: Date(timeIntervalSince1970: 0),
                                end: Date(timeIntervalSince1970: 5400), activeSeconds: 5400)
        let advice = RecoveryNutrition.advice(c, calendar: Calendar(identifier: .gregorian))

        let czech = try #require(L10n.nutrition(.cs).card(advice, language: .cs).row(.fluid)?.lines.first)
        let english = try #require(L10n.nutrition(.en).card(advice, language: .en).row(.fluid)?.lines.first)
        #expect(czech.contains("0,8–2,3 l"))
        #expect(english.contains("0.8–2.3 L"))
    }

    @Test func everyCardEndsWithTheGeneralAdviceNote() {
        for language in AppLanguage.allCases {
            let s = L10n.nutrition(language)
            #expect(s.footerMass.contains("UEFA (2021)") && s.footerMass.contains("ACSM (2016)"), "\(language)")
            #expect(s.footerPlain.contains("UEFA (2021)") && s.footerPlain.contains("ACSM (2016)"), "\(language)")
            #expect(s.whyRules.count == L10n.nutrition(.en).whyRules.count, "\(language)")
            #expect(s.whyMinor.count == L10n.nutrition(.en).whyMinor.count, "\(language)")
            #expect(s.whySpecial.count == L10n.nutrition(.en).whySpecial.count, "\(language)")
        }
    }
}

extension LocalizationAuditTests {
    static func fields(of s: NutritionStrings) -> [String: [String]] {
        let (n1, n2, n3, n4, t1, t2, t3) = (Probe.ints[0], Probe.ints[1], Probe.ints[2], Probe.ints[3], Probe.texts[0], Probe.texts[1],
                                            Probe.texts[2])
        func text(_ f: (String) -> String) -> [String] { [f(t1)] }
        func count(_ f: (Int) -> String) -> [String] { [f(n1)] + Probe.counts.map(f) }
        func two(_ f: (Int, Int) -> String) -> [String] { [f(n1, n2)] }
        func three(_ f: (Int, Int, Int) -> String) -> [String] { [f(n1, n2, n3)] }
        func list(_ f: ([String]) -> String) -> [String] { [f([t1, t2, t3]), f([t1])] }
        return [
            "titleAfterTraining": [s.titleAfterTraining], "titleAfterMatch": [s.titleAfterMatch],
            "nextInHours": count(s.nextInHours), "nextTomorrowMorning": [s.nextTomorrowMorning], "nextTomorrow": [s.nextTomorrow],
            "nextInDays": count(s.nextInDays),
            "carbsLabel": [s.carbsLabel], "proteinLabel": [s.proteinLabel], "mealLabel": [s.mealLabel],
            "breakfastLabel": [s.breakfastLabel], "examplesLabel": [s.examplesLabel], "fluidLabel": [s.fluidLabel],
            "saltLabel": [s.saltLabel], "alcoholLabel": [s.alcoholLabel], "sleepLabel": [s.sleepLabel],
            "hourlyUntilNext": two(s.hourlyUntilNext), "hourlyForHours": three(s.hourlyForHours),
            "hourlyAlternative": three(s.hourlyAlternative), "hourlySnacks": [s.hourlySnacks], "meal": three(s.meal),
            "mealPlate": text(s.mealPlate), "usualMeals": text(s.usualMeals), "plate": PlateShare.allCases.map(s.plate),
            "dailyGrams": BandDays.allCases.map { s.dailyGrams($0, n1, n2) }, "firstMeal": count(s.firstMeal),
            "dailyPlate": BandDays.allCases.map { s.dailyPlate($0, t1) },
            "proteinGrams": [s.proteinGrams(n1, n2, n3, n4)], "proteinPlain": [s.proteinPlain(n1, n2, n3, t1)],
            "proteinEveryMeal": [s.proteinEveryMeal], "breakfast": count(s.breakfast), "breakfastPlain": [s.breakfastPlain],
            "typicalSweat": [s.typicalSweat(n1, t1)] + Probe.counts.map { s.typicalSweat($0, t1) },
            "hotNote": [s.hotNote], "coolNote": [s.coolNote], "drinkWithMeals": [s.drinkWithMeals],
            "learnOwnLoss": [s.learnOwnLoss], "learnOwnLossTurnOn": [s.learnOwnLossTurnOn], "ownLoss": text(s.ownLoss),
            "noRushDrink": [s.noRushDrink], "unknownNextDrink": [s.unknownNextDrink], "smallLossDrink": [s.smallLossDrink],
            "weighInDrinksNote": [s.weighInDrinksNote], "saltNote": [s.saltNote], "alcoholNote": [s.alcoholNote], "caffeineNote": [s.caffeineNote],
            "portion": Food.allCases.flatMap { food in [s.portion(food, n1)] + Probe.counts.map { s.portion(food, $0) } },
            "and": list(s.and), "or": list(s.or), "mealTotals": [s.mealTotals(t1, n1, n2)],
            "orExample": text(s.orExample), "notHungry": text(s.notHungry), "breakfastExample": text(s.breakfastExample),
            "hourlyExample": text(s.hourlyExample),
            "massCheck": [s.massCheck], "footerMass": [s.footerMass], "footerPlain": [s.footerPlain], "whyLink": [s.whyLink],
            "whyTitle": [s.whyTitle], "whyRulesTitle": [s.whyRulesTitle], "whyRules": s.whyRules, "whyMinor": s.whyMinor,
            "whyAlcohol": [s.whyAlcohol], "whyCaffeine": [s.whyCaffeine],
            "whyFoodsTitle": [s.whyFoodsTitle], "foods100Carbs": text(s.foods100Carbs), "foods25Protein": text(s.foods25Protein),
            "whyFoodSource": [s.whyFoodSource], "whySpecialTitle": [s.whySpecialTitle], "whySpecial": s.whySpecial,
            "disclaimerTitle": [s.disclaimerTitle], "disclaimer": [s.disclaimer], "sourcesTitle": [s.sourcesTitle],
            "hide": [s.hide], "showAll": [s.showAll],
            "settingsTitle": [s.settingsTitle], "settingsToggle": [s.settingsToggle], "settingsFooter": [s.settingsFooter],
            "massTitle": [s.massTitle], "massNotSet": [s.massNotSet], "massValue": count(s.massValue), "massFooter": [s.massFooter],
            "massSetOn": text(s.massSetOn), "massBackupToggle": [s.massBackupToggle], "alcoholToggle": [s.alcoholToggle],
            "vegetarianToggle": [s.vegetarianToggle], "vegetarianFooter": [s.vegetarianFooter],
            "minorSettingsNote": [s.minorSettingsNote],
            "ownLossRate": [s.ownLossRate(t1, n1)] + Probe.counts.map { s.ownLossRate(t1, $0) },
        ]
    }
}
