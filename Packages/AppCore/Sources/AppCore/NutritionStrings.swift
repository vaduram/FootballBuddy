import Foundation

extension L10n {
    /// Text for the after-training card in the current language.
    public static var nutrition: NutritionStrings { nutrition(.current) }

    public static func nutrition(_ language: AppLanguage) -> NutritionStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

/// Every text of the after-training card (docs/research/NUTRITION.md). No calories, no weight
/// target, no rating of food, nothing about losing weight; `NutritionWordingTests` checks every
/// language. Adding a field forces every language to fill it in.
public struct NutritionStrings: Sendable {
    public let titleAfterTraining: String
    public let titleAfterMatch: String
    public let nextInHours: @Sendable (Int) -> String
    public let nextTomorrowMorning: String
    public let nextTomorrow: String
    public let nextInDays: @Sendable (Int) -> String

    public let carbsLabel: String
    public let proteinLabel: String
    public let mealLabel: String
    public let breakfastLabel: String
    public let examplesLabel: String
    public let fluidLabel: String
    public let saltLabel: String
    public let alcoholLabel: String
    public let sleepLabel: String

    /// Lowest and highest grams per hour.
    public let hourlyUntilNext: @Sendable (Int, Int) -> String
    /// Lowest and highest grams per hour, hours.
    public let hourlyForHours: @Sendable (Int, Int, Int) -> String
    /// Carbohydrate grams, lowest and highest protein grams per hour.
    public let hourlyAlternative: @Sendable (Int, Int, Int) -> String
    public let hourlySnacks: String
    /// Carbohydrate grams, lowest and highest protein grams.
    public let meal: @Sendable (Int, Int, Int) -> String
    /// The plate phrase from `plate`.
    public let mealPlate: @Sendable (String) -> String
    public let usualMeals: @Sendable (String) -> String
    /// "about half of the plate", in the case the sentences above need.
    public let plate: @Sendable (PlateShare) -> String
    public let dailyGrams: @Sendable (BandDays, Int, Int) -> String
    public let firstMeal: @Sendable (Int) -> String
    /// The days, the plate phrase.
    public let dailyPlate: @Sendable (BandDays, String) -> String
    /// Per meal lowest and highest, per day lowest and highest.
    public let proteinGrams: @Sendable (Int, Int, Int, Int) -> String
    /// Lowest and highest per meal, the grams one example carries, the examples joined with `or`.
    public let proteinPlain: @Sendable (Int, Int, Int, String) -> String
    public let proteinEveryMeal: String
    public let breakfast: @Sendable (Int) -> String
    public let breakfastPlain: String

    /// Minutes, the litres range with its unit.
    public let typicalSweat: @Sendable (Int, String) -> String
    public let hotNote: String
    public let coolNote: String
    public let drinkWithMeals: String
    public let learnOwnLoss: String
    public let learnOwnLossTurnOn: String
    /// The litres range with its unit.
    public let ownLoss: @Sendable (String) -> String
    /// The next session is more than a day away.
    public let noRushDrink: String
    /// No next session in the app.
    public let unknownNextDrink: String
    /// The estimated loss is under the scale's resolution (0.2 kg).
    public let smallLossDrink: String
    /// Under a weigh-in: drinks before the second weigh-in hide part of the loss.
    public let weighInDrinksNote: String
    public let saltNote: String
    public let alcoholNote: String
    public let caffeineNote: String

    /// "240 g cooked pasta", "500 ml milk", "2 bananas".
    public let portion: @Sendable (Food, Int) -> String
    public let and: @Sendable ([String]) -> String
    public let or: @Sendable ([String]) -> String
    /// The portions, carbohydrate grams, protein grams.
    public let mealTotals: @Sendable (String, Int, Int) -> String
    public let orExample: @Sendable (String) -> String
    public let notHungry: @Sendable (String) -> String
    public let breakfastExample: @Sendable (String) -> String
    public let hourlyExample: @Sendable (String) -> String

    public let massCheck: String
    public let footerMass: String
    public let footerPlain: String
    public let whyLink: String
    public let whyTitle: String
    public let whyRulesTitle: String
    public let whyRules: [String]
    /// Adults with a known birth year only, like the alcohol and caffeine sentences on the card.
    public let whyAlcohol: String
    public let whyCaffeine: String
    public let whyMinor: [String]
    public let whyFoodsTitle: String
    public let foods100Carbs: @Sendable (String) -> String
    public let foods25Protein: @Sendable (String) -> String
    public let whyFoodSource: String
    public let whySpecialTitle: String
    public let whySpecial: [String]
    public let disclaimerTitle: String
    public let disclaimer: String
    public let sourcesTitle: String
    public let hide: String
    public let showAll: String

    public let settingsTitle: String
    public let settingsToggle: String
    public let settingsFooter: String
    public let massTitle: String
    public let massNotSet: String
    public let massValue: @Sendable (Int) -> String
    public let massFooter: String
    /// The date it was set.
    public let massSetOn: @Sendable (String) -> String
    public let massBackupToggle: String
    public let alcoholToggle: String
    public let vegetarianToggle: String
    public let vegetarianFooter: String
    public let minorSettingsNote: String
    /// The litres range with its unit, the number of weigh-ins (3 or more).
    public let ownLossRate: @Sendable (String, Int) -> String
}

// MARK: - The card as text

/// The card's text: a title, the time to the next session, labelled rows and the footer.
public struct RecoveryCardText: Sendable, Hashable {
    public struct Row: Sendable, Hashable, Identifiable {
        public enum Kind: String, Sendable, Hashable {
            case refuel, now, later, last, carbs, meal, breakfast, protein, examples, fluid, salt, alcohol, sleep
        }

        public var kind: Kind
        public var label: String
        public var lines: [String]
        /// The row's (first) meal, for its picture.
        public var meal: MealExample?
        public var id: Kind { kind }
    }

    public var title: String
    public var headline: String?
    public var rows: [Row]
    /// The three-month check of a manual body mass.
    public var note: String?
    public var footer: String

    public func row(_ kind: Row.Kind) -> Row? { rows.first { $0.kind == kind } }

    /// Today's short version: what to eat first and the first fluid line; with a refuel plan every meal of it.
    public var summaryLines: [String] {
        if let refuel = row(.refuel) {
            return refuel.lines.prefix(1) + rows.filter { [.now, .later, .last].contains($0.kind) }.map { ([$0.label + ":"] + $0.lines).joined(separator: " ") }
        }
        let food = rows.first { [.carbs, .meal].contains($0.kind) }?.lines.first
        return [food, row(.fluid)?.lines.first].compactMap { $0 }
    }

    /// Without Plus: what to drink and the general advice, no meals or grams worked out from the session.
    public var withoutAmounts: RecoveryCardText {
        var copy = self
        // Beside a refuel plan the other meals' row speaks about its portions.
        if row(.refuel) != nil { copy.rows.removeAll { $0.kind == .meal } }
        copy.rows.removeAll { [.refuel, .now, .later, .last, .breakfast, .carbs, .examples].contains($0.kind) }
        return copy
    }

    /// The refuel meals of the next hours and the breakfast after them, in time order, for the plates.
    public var plates: [Row] {
        rows.filter { $0.meal != nil }
    }

    /// Every line, for tests and accessibility.
    public var allText: String {
        ([title, headline, note, footer].compactMap { $0 } + rows.flatMap { [$0.label] + $0.lines }).joined(separator: "\n")
    }
}

public struct RecoveryWhySection: Sendable, Hashable, Identifiable {
    public var title: String
    public var lines: [String]
    public var id: String { title }
}

extension NutritionStrings {
    func litres(_ range: ClosedRange<Double>, language: AppLanguage) -> String {
        L10n.body(language).litres(Format.number(range.lowerBound, digits: 1, language: language),
                                   Format.number(range.upperBound, digits: 1, language: language))
    }

    func example(_ example: MealExample) -> String {
        mealTotals(amounts(example), example.carbs, example.protein)
    }

    /// The foods and how much of each, without the totals.
    public func amounts(_ example: MealExample) -> String {
        and(example.portions.map { portion($0.food, $0.amount) })
    }

    public func headline(_ gap: RecoveryGap) -> String? {
        switch gap {
        case .quick(let hours): nextInHours(hours)
        case .again(_, true, true): nextTomorrowMorning
        case .again(_, true, false): nextTomorrow
        case .again(let hours, false, _): nextInHours(hours)
        case .later(let days?): days == 1 ? nextTomorrow : nextInDays(days)
        case .later(nil): nil
        }
    }

    public func card(_ advice: RecoveryAdvice, language: AppLanguage = .current) -> RecoveryCardText {
        var rows: [RecoveryCardText.Row] = []
        func add(_ kind: RecoveryCardText.Row.Kind, _ label: String, _ lines: [String]) {
            guard !lines.isEmpty else { return }
            rows.append(RecoveryCardText.Row(kind: kind, label: label, lines: lines))
        }

        var dailyLines: [String] = []
        if let daily = advice.daily {
            if let grams = daily.grams {
                dailyLines.append(dailyGrams(daily.days, grams.lowerBound, grams.upperBound))
                if let first = daily.firstMeal { dailyLines.append(firstMeal(first)) }
            } else {
                dailyLines.append(dailyPlate(daily.days, plate(.half)))
            }
        }
        switch advice.carbs {
        case let .hourly(perHour, untilNext, alternative, protein):
            add(.carbs, carbsLabel, [
                untilNext ? hourlyUntilNext(perHour.lowerBound, perHour.upperBound)
                    : hourlyForHours(perHour.lowerBound, perHour.upperBound, RecoveryNutrition.quickHours),
                hourlyAlternative(alternative, protein.lowerBound, protein.upperBound),
            ])
        case .hourlySnacks:
            add(.carbs, carbsLabel, [hourlySnacks])
        case let .meal(carbs, protein):
            add(.meal, mealLabel, [meal(carbs, protein.lowerBound, protein.upperBound)])
            add(.carbs, carbsLabel, dailyLines)
        case .mealPlate(let share):
            add(.meal, mealLabel, [mealPlate(plate(share))])
            add(.carbs, carbsLabel, dailyLines)
        case .usualMeals(let share):
            add(.carbs, carbsLabel, [usualMeals(plate(share))])
        case .daily:
            add(.carbs, carbsLabel, dailyLines)
        }
        if advice.breakfast {
            add(.breakfast, breakfastLabel, [advice.breakfastCarbs.map(breakfast) ?? breakfastPlain])
        }
        if let plan = advice.refuel {
            // The general amounts move to the "Why?" screen; here only what this session asks for.
            rows = refuelRows(plan, advice: advice, language: language)
        } else {
            addGeneralFood()
        }
        add(.fluid, fluidLabel, fluidLines(advice, language: language))
        add(.salt, saltLabel, [saltNote])
        if advice.alcohol { add(.alcohol, alcoholLabel, [alcoholNote]) }
        if advice.caffeineBeforeSleep { add(.sleep, sleepLabel, [caffeineNote]) }

        let title = advice.isRun ? RefuelStrings.strings(language).titleAfterRun : advice.isMatch ? titleAfterMatch : titleAfterTraining
        return RecoveryCardText(title: title, headline: headline(advice.gap),
                                rows: rows, note: advice.massCheckDue ? massCheck : nil,
                                footer: advice.usesMass ? footerMass : footerPlain)

        func addGeneralFood() {
            switch advice.protein {
            case let .grams(perMeal, perDay):
                add(.protein, proteinLabel, [proteinGrams(perMeal.lowerBound, perMeal.upperBound, perDay.lowerBound, perDay.upperBound)])
            case .gramsWithoutMass(let perMeal):
                let grams = RecoveryNutrition.proteinExampleGrams
                let foods = MealExamples.proteinPortions(grams, vegetarian: advice.vegetarianExamples).map { portion($0.food, $0.amount) }
                add(.protein, proteinLabel, [proteinPlain(perMeal.lowerBound, perMeal.upperBound, Int(grams), or(foods))])
            case .everyMeal:
                add(.protein, proteinLabel, [proteinEveryMeal])
            }
            add(.examples, examplesLabel, advice.examples.map { item in
                let text = example(item)
                switch item.role {
                case .meal: return text
                case .alternative: return orExample(text)
                case .light: return notHungry(text)
                case .breakfast: return breakfastExample(text)
                case .hourly: return hourlyExample(text)
                }
            })
        }
    }

    private func refuelRows(_ plan: RefuelPlan, advice: RecoveryAdvice, language: AppLanguage) -> [RecoveryCardText.Row] {
        let s = RefuelStrings.strings(language)
        var rows = [RecoveryCardText.Row(kind: .refuel, label: advice.isRun ? s.replaceRun : advice.isMatch ? s.replaceMatch : s.replaceTraining,
                                         lines: [s.amount(plan.carbs.lowerBound, plan.carbs.upperBound, plan.protein.lowerBound, plan.protein.upperBound),
                                                 plan.fromHeartRate ? s.basisHeartRate : s.basisEffort])]
        for (index, step) in plan.steps.enumerated() where !(advice.breakfast && step.when == .tomorrowBreakfast) {
            let kind: RecoveryCardText.Row.Kind = index == 0 ? .now : index == 1 ? .later : .last
            let lines = [example(step.meal)]
            if let row = rows.firstIndex(where: { $0.kind == kind }) {
                rows[row].lines += lines
            } else {
                rows.append(RecoveryCardText.Row(kind: kind, label: s.label(step.when), lines: lines, meal: step.meal))
            }
        }
        if advice.breakfast {
            let meal = advice.examples.first { $0.role == .breakfast }
            rows.append(RecoveryCardText.Row(kind: .breakfast, label: breakfastLabel,
                                             lines: [advice.breakfastCarbs.map(breakfast) ?? breakfastPlain] + [meal.map(example)].compactMap { $0 },
                                             meal: meal))
        }
        rows.append(RecoveryCardText.Row(kind: .meal, label: s.otherMealsLabel, lines: [s.otherMeals]))
        return rows
    }

    func drinkLine(_ drink: FluidDrink, language: AppLanguage) -> String {
        switch drink {
        case .litres(let range): L10n.body(language).fluidDrink(litres(range, language: language))
        case .nextLater: noRushDrink
        case .nextUnknown: unknownNextDrink
        case .tooSmall: smallLossDrink
        }
    }

    func fluidLines(_ advice: RecoveryAdvice, language: AppLanguage) -> [String] {
        let body = L10n.body(language)
        switch advice.fluid {
        case let .weighed(loss, showsKilograms, drink):
            // The amount stays (BODY_COMPOSITION.md 12); the timing sentence says when it matters.
            let timing: String? = switch drink {
            case .nextLater, .nextUnknown: drinkLine(drink, language: language)
            case .litres, .tooSmall: nil
            }
            return body.fluidLines(loss, showsKilograms: showsKilograms, afterDrink: timing, language: language) + [weighInDrinksNote]
        case let .ownLoss(lost, drink):
            return [ownLoss(litres(lost, language: language)), drinkLine(drink, language: language)]
        case let .typical(range, minutes, weather):
            var first = typicalSweat(minutes, litres(range, language: language))
            switch weather {
            case .hot: first += " " + hotNote
            case .cool: first += " " + coolNote
            case .neutral: break
            }
            return [first, drinkWithMeals, advice.bodyTrackingOn ? learnOwnLoss : learnOwnLossTurnOn]
        }
    }

    /// The "Why?" screen: the rules with their per-kilogram numbers (adults; alcohol and caffeine only
    /// for a known adult), what the grams look like (not under 18, who get no gram amounts), special
    /// cases, the medical note and the sources.
    public func why(_ advice: RecoveryAdvice, language: AppLanguage = .current) -> [RecoveryWhySection] {
        let rules = advice.isMinor ? whyMinor
            : advice.knownAdult ? Array(whyRules.dropLast()) + [whyAlcohol, whyCaffeine] + Array(whyRules.suffix(1)) : whyRules
        var sections: [RecoveryWhySection] = []
        if advice.refuel != nil {
            let s = RefuelStrings.strings(language)
            var general = advice
            general.refuel = nil
            let day = card(general, language: language).rows.filter { [.carbs, .protein].contains($0.kind) }
            sections = [RecoveryWhySection(title: s.whyTitle, lines: s.why),
                        RecoveryWhySection(title: s.wholeDayTitle, lines: day.map { $0.label + ": " + $0.lines.joined(separator: " ") })]
        }
        sections.append(RecoveryWhySection(title: whyRulesTitle, lines: rules))
        if !advice.isMinor {
            let carbs = MealExamples.carbohydrateTable().map { portion($0.food, $0.amount) }
            let protein = MealExamples.proteinTable(vegetarian: advice.vegetarianExamples).map { portion($0.food, $0.amount) }
            sections.append(RecoveryWhySection(title: whyFoodsTitle,
                                               lines: [foods100Carbs(or(carbs)), foods25Protein(or(protein)), whyFoodSource]))
        }
        return sections + [
            RecoveryWhySection(title: whySpecialTitle, lines: whySpecial),
            RecoveryWhySection(title: disclaimerTitle, lines: [disclaimer]),
            RecoveryWhySection(title: sourcesTitle, lines: RecoveryNutrition.references + (advice.refuel == nil ? [] : SessionRefuel.references)),
        ]
    }

    /// The Body screen's line on the player's own sweat loss.
    public func usualLoss(_ range: ClosedRange<Double>, weighIns: Int, language: AppLanguage = .current) -> String {
        ownLossRate(litres(range, language: language), weighIns)
    }
}

extension RecoveryNutrition {
    /// The sources the card's numbers come from (NUTRITION.md chapter 7), as shown on the "Why?" screen.
    public static let references = [
        "Thomas DT, Erdman KA, Burke LM. American College of Sports Medicine Joint Position Statement: Nutrition and athletic performance. Med Sci Sports Exerc 2016;48(3):543–568.",
        "Collins J, Maughan RJ, Gleeson M, et al. UEFA expert group statement on nutrition in elite football. Br J Sports Med 2021;55:416–442.",
        "Jäger R, Kerksick CM, Campbell BI, et al. International Society of Sports Nutrition Position Stand: protein and exercise. J Int Soc Sports Nutr 2017;14:20.",
        "Kerksick CM, Arent S, Schoenfeld BJ, et al. International Society of Sports Nutrition position stand: nutrient timing. J Int Soc Sports Nutr 2017;14:33.",
        "IOC Consensus Statement on Sports Nutrition 2010. J Sports Sci 2011;29(Suppl 1):S3–S4.",
        "Desbrow B, McCormack J, Burke LM, et al. Sports Dietitians Australia position statement: sports nutrition for the adolescent athlete. Int J Sport Nutr Exerc Metab 2014;24(5):570–584.",
        "Barnes KA, Anderson ML, Stofan JR, et al. Normative data for sweating rate, sweat sodium concentration, and sweat sodium loss in athletes. J Sports Sci 2019;37(20):2356–2366.",
        "Maughan RJ, Shirreffs SM, Merson SJ, Horswill CA. Fluid and electrolyte balance in elite male football (soccer) players training in a cool environment. J Sports Sci 2005;23(1):73–79.",
        "Shirreffs SM, Watson P, Maughan RJ. Milk as an effective post-exercise rehydration drink. Br J Nutr 2007;98(1):173–180.",
        "Barnes MJ, Mündel T, Stannard SR. Acute alcohol consumption aggravates the decline in muscle performance following strenuous eccentric exercise. J Sci Med Sport 2010;13(1):189–193.",
        "Barnes MJ, Mündel T, Stannard SR. A low dose of alcohol does not impact skeletal muscle performance after exercise-induced muscle damage. Eur J Appl Physiol 2011;111(4):725–729.",
        "Parr EB, Camera DM, Areta JL, et al. Alcohol ingestion impairs maximal post-exercise rates of myofibrillar protein synthesis. PLoS One 2014;9(2):e88384.",
        "Gardiner C, Weakley J, Burke LM, et al. The effect of caffeine on subsequent sleep: a systematic review and meta-analysis. Sleep Med Rev 2023;69:101764.",
        "Gardiner CL, Weakley J, Burke LM, et al. Dose and timing effects of caffeine on subsequent sleep: a randomized clinical crossover trial. Sleep 2025;48(4):zsae230.",
        "Shcherbina A, Mattsson CM, Waggott D, et al. Accuracy in wrist-worn, sensor-based measurements of heart rate and energy expenditure in a diverse cohort. J Pers Med 2017;7(2):3.",
        "USOC Sport Dietitians and UCCS Sport Nutrition Graduate Program. Athlete's Plate.",
        "USDA Agricultural Research Service. FoodData Central, SR Legacy.",
    ]
}

