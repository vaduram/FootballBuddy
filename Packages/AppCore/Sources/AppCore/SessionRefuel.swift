import Foundation

// What to eat to put back the carbohydrate one session used, as meals. The estimate and its checks:
// docs/research/algorithms/IMPLEMENTED_NUTRITION.md, chapter 7.

/// What the estimate reads from one session.
public struct SessionFuelInputs: Sendable, Hashable {
    public var averageHeartRate: Double?
    public var maxHeartRate: Double?
    /// ml/kg/min from the watch.
    public var vo2max: Double?

    public init(averageHeartRate: Double? = nil, maxHeartRate: Double? = nil, vo2max: Double? = nil) {
        self.averageHeartRate = averageHeartRate
        self.maxHeartRate = maxHeartRate
        self.vo2max = vo2max
    }
}

public struct RefuelStep: Sendable, Hashable {
    public enum When: Sendable, Hashable {
        case now
        case afterHours(Int)
        case laterToday, alsoToday
        case tomorrowBreakfast, tomorrowMorning
    }

    public var when: When
    public var meal: MealExample
}

public struct RefuelPlan: Sendable, Hashable {
    /// Grams of carbohydrate the session used, rounded to 5 g.
    public var carbs: ClosedRange<Int>
    /// Grams for the first meal.
    public var protein: ClosedRange<Int>
    public var fromHeartRate: Bool
    public var steps: [RefuelStep]
}

public enum SessionRefuel {
    // App defaults (our choices, not tested thresholds).
    public static let defaultVO2max = 45.0
    public static let plausibleVO2max: ClosedRange<Double> = 20...85
    public static let heartRateMargin = 0.2
    public static let effortMargin = 0.3
    /// Sessions ending from this hour on (or after midnight) put the rest into the next day's breakfast.
    public static let lateEndHour = 19
    static let maxDessertBananas = 2

    /// Share of VO2max in percent from the share of maximal heart rate: the line through 63, 76, 89 and
    /// 92 % HRmax at 40, 60, 80 and 85 % VO2max (Swain 1994).
    static func intensity(averageHeartRate: Double, maxHeartRate: Double) -> Double {
        min(100, max(20, (averageHeartRate / maxHeartRate * 100 - 37) / 0.65))
    }

    static func intensity(effort: Double) -> Double { min(90, 35 + 5 * max(0, effort)) }

    /// Grams of carbohydrate used in `minutes` at `intensity` % VO2max; the carbohydrate share comes from
    /// the respiratory exchange ratio modelled by Rothschild 2022.
    static func carbohydrate(minutes: Double, intensity: Double, vo2max: Double, massKg: Double) -> Double {
        let litresPerMinute = vo2max * massKg / 1000 * intensity / 100
        let ratio = 0.846 + 0.001 * intensity - 0.0004 * minutes / 2
        let share = min(1, max(0, (ratio - 0.707) / 0.293))
        return litresPerMinute * 5 * share / 4 * minutes
    }

    static func estimate(_ inputs: SessionFuelInputs, minutes: Double, effort: Double?,
                         massKg: Double) -> (grams: Double, fromHeartRate: Bool) {
        let vo2max = inputs.vo2max.flatMap { plausibleVO2max.contains($0) ? $0 : nil } ?? defaultVO2max
        if let average = inputs.averageHeartRate, let highest = inputs.maxHeartRate, highest > 0,
           average >= highest * 0.4, average <= highest {
            return (carbohydrate(minutes: minutes, intensity: intensity(averageHeartRate: average, maxHeartRate: highest),
                                 vo2max: vo2max, massKg: massKg), true)
        }
        return (carbohydrate(minutes: minutes, intensity: intensity(effort: effort ?? RecoveryNutrition.moderateEffort),
                             vo2max: vo2max, massKg: massKg), false)
    }

    static func plan(_ inputs: SessionFuelInputs, context c: RecoveryContext, massKg: Double, gap: RecoveryGap,
                     calendar: Calendar) -> RefuelPlan? {
        let minutes = c.activeSeconds / 60
        guard minutes >= 1 else { return nil }
        let (grams, fromHeartRate) = estimate(inputs, minutes: minutes, effort: c.effort, massKg: massKg)
        let margin = fromHeartRate ? heartRateMargin : effortMargin
        let low = max(5, RecoveryNutrition.round5(grams * (1 - margin)))
        let late = calendar.component(.hour, from: c.end) >= lateEndHour || !calendar.isDate(c.start, inSameDayAs: c.end)
        return RefuelPlan(carbs: low...max(low + 5, RecoveryNutrition.round5(grams * (1 + margin))),
                          protein: gap.isQuick ? hourlyProtein(massKg) : RecoveryNutrition.proteinPerMeal(massKg), fromHeartRate: fromHeartRate,
                          steps: steps(grams, massKg: massKg, gap: gap, late: late, vegetarian: c.vegetarianExamples))
    }

    private static func hourlyProtein(_ massKg: Double) -> ClosedRange<Int> {
        let perKg = RecoveryNutrition.quickAlternativeProteinPerKgHour
        return RecoveryNutrition.round5(perKg.lowerBound * massKg)...RecoveryNutrition.round5(perKg.upperBound * massKg)
    }

    /// The grams as meals of at most about 1 g/kg each, so the first two hours stay eatable.
    static func steps(_ grams: Double, massKg: Double, gap: RecoveryGap, late: Bool, vegetarian: Bool) -> [RefuelStep] {
        let portion = RecoveryNutrition.mealCarbsPerKg * massKg
        let banana = Portion(.banana, 1).carbs
        let dessert = (Double(maxDessertBananas) + 0.5) * banana

        if case .quick(let hours) = gap {
            let most = RecoveryNutrition.quickCarbsPerKgHour.upperBound * massKg
            let count = max(1, min(hours, 3, Int((grams / most).rounded(.up))))
            let each = min(grams / Double(count), most)
            return (0..<count).map {
                let snack = MealExamples.hourly(carbs: each, cap: cap(each))
                return RefuelStep(when: $0 == 0 ? .now : .afterHours($0), meal: snack)
            }
        }

        func withBananas(_ meal: MealExample, for carbs: Double) -> MealExample {
            let count = min(maxDessertBananas, Int((carbs / banana).rounded()))
            guard count > 0 else { return meal }
            return MealExample(role: meal.role, portions: meal.portions + [Portion(.banana, count)])
        }
        func meal(_ starch: Food, _ proteinFood: Food, _ carbs: Double) -> MealExample {
            RecoveryNutrition.mealExample(starch, proteinFood, carbs: carbs, mass: massKg)
        }

        let first = min(grams, portion)
        var rest = grams - first
        let yogurt = Portion(.greekYogurt, MealExamples.round10(Double(RecoveryNutrition.proteinPerMeal(massKg).lowerBound)
                                                                / Food.greekYogurt.per100g.protein * 100 + 5))
        let now = first < banana * 0.65 ? MealExample(role: .meal, portions: [yogurt])
            : first < banana * 1.5 ? MealExample(role: .meal, portions: [Portion(.banana, 1), yogurt])
            : meal(.pasta, vegetarian ? .greekYogurt : .chicken, first)
        if rest <= dessert { return [RefuelStep(when: .now, meal: withBananas(now, for: rest))] }

        var steps = [RefuelStep(when: .now, meal: now)]
        let second = min(rest, portion)
        rest -= second
        if late {
            steps.append(RefuelStep(when: .tomorrowBreakfast, meal: MealExamples.breakfast(carbs: second, cap: cap(second))))
            if rest > banana / 2 { steps.append(RefuelStep(when: .tomorrowMorning, meal: snack(rest, portion: portion))) }
        } else if rest <= dessert {
            steps.append(RefuelStep(when: .laterToday, meal: withBananas(meal(.potatoes, .eggs, second), for: rest)))
        } else {
            steps.append(RefuelStep(when: .laterToday, meal: meal(.potatoes, .eggs, second)))
            steps.append(RefuelStep(when: .alsoToday, meal: snack(rest, portion: portion)))
        }
        return steps
    }

    private static func cap(_ grams: Double) -> Int { RecoveryNutrition.aboutCap(RecoveryNutrition.round5(grams)) }

    /// Bananas alone for a small rest, milk with bananas for more, bread with them for the most.
    private static func snack(_ grams: Double, portion: Double) -> MealExample {
        let banana = Portion(.banana, 1).carbs
        if grams < banana * 1.5 { return MealExample(role: .light, portions: [Portion(.banana, 1)]) }
        if grams <= 85 { return MealExamples.light(carbs: grams, cap: cap(grams)) }
        let most = min(grams, 1.5 * portion)
        var example = MealExamples.hourly(carbs: most, cap: cap(most))
        example.role = .light
        return example
    }

    public static let references = [
        "Swain DP, Abernathy KS, Smith CS, Lee SJ, Bunn SA. Target heart rates for the development of cardiorespiratory fitness. Med Sci Sports Exerc 1994;26(1):112–116.",
        "Rothschild JA, Kilding AE, Stewart T, Plews DJ. Factors influencing substrate oxidation during submaximal cycling: a modelling analysis. Sports Med 2022;52(11):2775–2795.",
        "Kaviani M, Chilibeck PD, Gall S, Jochim J, Zello GA. The effects of low- and high-glycemic index sport nutrition bars on metabolism and performance in recreational soccer players. Nutrients 2020;12(4):982.",
        "Rothschild JA, Hofmeyr S, McLaren SJ, Maunder E. A novel method to predict carbohydrate and energy expenditure during endurance exercise using measures of training load. Sports Med 2025;55(3):753–774.",
    ]
}
