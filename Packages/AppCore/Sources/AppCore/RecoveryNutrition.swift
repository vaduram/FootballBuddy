import Foundation

// The "After training" card: fluids, carbohydrate and protein after a session, driven by the time to
// the next session (story #300). Evidence: docs/research/NUTRITION.md; what is live and every app
// default: docs/research/algorithms/IMPLEMENTED_NUTRITION.md. No calories, no weight target, no
// rating of food, nothing about losing weight; under 18 no per-kilogram amounts, alcohol or caffeine.

public struct NutritionSettings: Codable, Sendable, Hashable {
    /// The card on the session summary and on Today (NUTRITION.md 4.5/2: on, body mass opt-in).
    public var enabled = true
    /// Optional approximate body mass in 5 kg steps, set once by the player; used only for grams.
    public var approximateMassKg: Int?
    /// When the player set it, for a check after three months.
    public var approximateMassSetAt: Date?
    /// The approximate body mass goes into backup files only when the player asks for it.
    public var massInBackups = false
    /// The neutral alcohol sentence after matches (4.5/5 a).
    public var alcoholNote = true
    /// Meal examples without meat (NUTRITION.md 4.6). A food preference: it changes only the examples,
    /// stays on the device and in the player's own backup.
    public var vegetarianExamples = false
    /// The session whose card the player closed on Today.
    public var dismissedSessionID: UUID?

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = NutritionSettings()
        enabled = (try? c.decodeIfPresent(Bool.self, forKey: .enabled)) ?? d.enabled
        approximateMassKg = try? c.decodeIfPresent(Int.self, forKey: .approximateMassKg)
        approximateMassSetAt = try? c.decodeIfPresent(Date.self, forKey: .approximateMassSetAt)
        massInBackups = (try? c.decodeIfPresent(Bool.self, forKey: .massInBackups)) ?? d.massInBackups
        alcoholNote = (try? c.decodeIfPresent(Bool.self, forKey: .alcoholNote)) ?? d.alcoholNote
        vegetarianExamples = (try? c.decodeIfPresent(Bool.self, forKey: .vegetarianExamples)) ?? d.vegetarianExamples
        dismissedSessionID = try? c.decodeIfPresent(UUID.self, forKey: .dismissedSessionID)
    }
}

extension AppSettings {
    /// What a backup file carries: the approximate body mass only when the player included it.
    public func withoutNutritionMassUnlessIncluded() -> AppSettings {
        guard !nutrition.massInBackups else { return self }
        var copy = self
        copy.nutrition.approximateMassKg = nil
        copy.nutrition.approximateMassSetAt = nil
        return copy
    }
}

// MARK: - Constants

public enum RecoveryNutrition {
    // Sourced (NUTRITION.md chapter 1).
    /// Next demanding session within 8 h: 1–1.2 g/kg carbohydrate per hour for the first 4 h [N1].
    public static let quickCarbsPerKgHour: ClosedRange<Double> = 1.0...1.2
    public static let quickHours = 4
    /// When that is too much to eat: 0.8 g/kg carbohydrate with 0.2–0.4 g/kg protein per hour [N4][N1].
    public static let quickAlternativeCarbsPerKgHour = 0.8
    public static let quickAlternativeProteinPerKgHour: ClosedRange<Double> = 0.2...0.4
    /// Protein per meal: 0.3–0.4 g/kg covers ACSM and UEFA [N1][N2]; 3–4 meals a day.
    public static let proteinPerKgMeal: ClosedRange<Double> = 0.3...0.4
    /// Four such meals: the lower half of ACSM 1.2–2.0 g/kg a day [N1].
    public static let proteinPerKgDay: ClosedRange<Double> = 1.2...1.6
    /// Without body mass: the overlap of IOC 15–25 g, UEFA 20–25 g and ISSN 20–40 g [N5][N2][N3].
    public static let proteinPerMealWithoutMass = 20...30
    /// What one example portion of protein foods carries, in the protein line without body mass.
    public static let proteinExampleGrams = 25.0
    /// Daily carbohydrate (g/kg): light day [N1]; about an hour of training with one match a week: UEFA's
    /// "3–6 g/kg may be sufficient" [N2] (decision C17, replacing the ACSM 5–7); match, MD-1, MD+1 within 72 h of
    /// the next match, and double days [N2] (UEFA, elite players).
    public static func dailyCarbsPerKg(_ day: CarbDay) -> ClosedRange<Double> {
        switch day {
        case .light: 3...5
        case .moderate: 3...6
        case .heavy: 6...8
        }
    }
    /// Typical sweat without weighing: soccer 0.94 ± 0.38 L/h, rounded to cover about 80 % of players [N16].
    public static let typicalSweatLitresPerHour: ClosedRange<Double> = 0.5...1.5

    // App defaults (NUTRITION.md 3.1 and 4.2: our choices, not tested thresholds).
    /// The first meal and the breakfast before a morning session: ~1 g/kg, the first hour of [N1].
    public static let mealCarbsPerKg = 1.0
    public static let quickGapHours = 8.0
    public static let againGapHours = 24.0
    /// MD+1 gets the match-day band only after at least this many minutes played (4.5/4) and only when the next
    /// match is within 72 hours of the match (decision C17; our reading of note 12, since an amateur's next
    /// training is 2–3 days away).
    public static let dayAfterMatchMinutes = 60
    /// Moderate training: effort ≥ 5 and ≥ 45 min (3.1 rule 2).
    public static let moderateEffort = 5.0
    public static let moderateMinutes = 45.0
    /// "More in the heat" from this feels-like temperature; "even in cool weather" below the second.
    public static let hotFeelsLikeC = 25.0
    public static let coolTemperatureC = 15.0
    /// Caffeine sentence when bedtime is less than this many hours after the session [S59] (8.8 h).
    public static let caffeineHoursBeforeBed = 9.0
    /// A next session before noon counts as a morning one (breakfast line).
    public static let morningBeforeHour = 12
    public static let massStepKg = 5
    public static let manualMassRange = 40...130
    /// A scale reading older than this is not used without a 7-day average.
    public static let scaleMassMaxAgeDays = 30.0
    /// Own sweat loss: from at least 3 weigh-in pairs (3.1 rule 4), the newest 10.
    public static let minimumWeighInsForOwnLoss = 3
    public static let ownLossRecentWeighIns = 10
    /// Sessions shorter than this are left out of the own-loss rate.
    public static let ownLossMinimumMinutes = 20.0
    /// The summary shows the card while the session ended at most this long ago.
    public static let summaryWindowHours = 48.0
    /// After a session ending at or after this hour, Today keeps the card until the next morning.
    public static let eveningEndHour = 18
    public static let todayUntilHourAfterEvening = Hydration.morningHours.upperBound
    /// The manual body mass asks to be checked after three months [B45].
    public static let massCheckDays = 90.0
    /// A food example may carry at most this share more than an "about" amount on the card; an hourly
    /// example stays inside the hourly range.
    public static let exampleMarginShare = 0.1

    // NUTRITION.md 4.5 decisions, the recommended answer as one switch each.
    /// 4.5/8: the daily carbohydrate total only on match, MD-1, MD+1 and double days.
    public static let dailyTotalOnlyOnHeavyDays = true
    /// 3.1 rule 6: the alcohol sentence only after matches.
    public static let alcoholOnlyAfterMatches = true
    /// 4.5/12: litres from the player's own earlier weigh-ins for sessions without weighing.
    public static let ownLossForUnweighedSessions = true
    /// 4.5/1 (b): body mass from the Body module or a manual 5 kg band.
    public static let manualMassAllowed = true
}

// MARK: - Inputs

/// How hard the day is for carbohydrate (NUTRITION.md 1.2).
public enum CarbDay: String, Sendable, Hashable, CaseIterable {
    case light, moderate, heavy
}

public enum MassSource: String, Sendable, Hashable {
    /// The Body module (7-day mean or a recent reading), rounded to 5 kg.
    case scale
    /// The player's approximate band from Settings.
    case manual
}

/// The next football session or match after the one just played.
public struct UpcomingSession: Sendable, Hashable {
    /// The start, or the start of the day when only the day is known.
    public var date: Date
    public var timeKnown: Bool
    public var isMatch: Bool

    public init(date: Date, timeKnown: Bool, isMatch: Bool) {
        self.date = date
        self.timeKnown = timeKnown
        self.isMatch = isMatch
    }
}

public struct RecoveryContext: Sendable, Hashable {
    public var sessionID: UUID
    public var kind: SessionKind
    public var start: Date
    public var end: Date
    public var activeSeconds: Double
    /// Rated effort, or the one the app estimates from heart rate or the usual load per minute.
    public var effort: Double?
    /// Minutes played in a match today (this one or an earlier recorded one); `nil` without a known match.
    public var matchMinutesToday: Int?
    /// Minutes played in a recorded match the day before; `nil` without one. From 60 today is MD+1.
    public var matchMinutesYesterday: Int?
    public var matchToday: Bool
    public var matchTomorrow: Bool
    public var matchInTwoDays: Bool
    /// A match three days after the day the session started (with the two flags before it: within 72 h of a match today).
    public var matchInThreeDays: Bool
    /// Football sessions on the day the session started, this one included, and on the next day.
    public var sessionsToday: Int
    public var sessionsTomorrow: Int
    public var next: UpcomingSession?
    /// Felt temperature during the session, °C.
    public var temperatureC: Double?
    public var weighIn: SweatLoss?
    /// Litres per hour the player lost in earlier weighed sessions (lower to upper quartile).
    public var ownLossPerHour: ClosedRange<Double>?
    /// Rounded to 5 kg; `nil` without one and always under 18.
    public var bodyMassKg: Double?
    public var massSource: MassSource?
    public var isMinor: Bool
    /// The player's birth year is known and says 18 or older: only then the alcohol and caffeine sentences.
    public var knownAdult: Bool
    public var bedtime: Date?
    public var bodyTrackingOn: Bool
    public var alcoholNote: Bool
    public var vegetarianExamples: Bool
    public var massCheckDue: Bool
    /// What the refuel plan of this session is estimated from; `nil` leaves the plan out.
    public var fuel: SessionFuelInputs?
    /// A run instead of football: only the title changes.
    public var isRun: Bool

    public init(sessionID: UUID, kind: SessionKind, start: Date, end: Date, activeSeconds: Double, effort: Double? = nil,
                matchMinutesToday: Int? = nil, matchMinutesYesterday: Int? = nil, matchToday: Bool = false,
                matchTomorrow: Bool = false, matchInTwoDays: Bool = false, matchInThreeDays: Bool = false, sessionsToday: Int = 1, sessionsTomorrow: Int = 0,
                next: UpcomingSession? = nil, temperatureC: Double? = nil, weighIn: SweatLoss? = nil,
                ownLossPerHour: ClosedRange<Double>? = nil, bodyMassKg: Double? = nil, massSource: MassSource? = nil,
                isMinor: Bool = false, birthYearKnown: Bool = true, bedtime: Date? = nil, bodyTrackingOn: Bool = false,
                alcoholNote: Bool = true, vegetarianExamples: Bool = false, massCheckDue: Bool = false,
                fuel: SessionFuelInputs? = nil, isRun: Bool = false) {
        self.sessionID = sessionID
        self.kind = kind
        self.start = start
        self.end = end
        self.activeSeconds = activeSeconds
        self.effort = effort
        self.matchMinutesToday = matchMinutesToday
        self.matchMinutesYesterday = matchMinutesYesterday
        self.matchToday = matchToday || kind == .match
        self.matchTomorrow = matchTomorrow
        self.matchInTwoDays = matchInTwoDays
        self.matchInThreeDays = matchInThreeDays
        self.sessionsToday = max(1, sessionsToday)
        self.sessionsTomorrow = sessionsTomorrow
        self.next = next
        self.temperatureC = temperatureC
        self.weighIn = weighIn
        self.ownLossPerHour = ownLossPerHour
        self.bodyMassKg = isMinor ? nil : bodyMassKg
        self.massSource = isMinor || bodyMassKg == nil ? nil : massSource
        self.isMinor = isMinor
        self.knownAdult = birthYearKnown && !isMinor
        self.bedtime = bedtime
        self.bodyTrackingOn = bodyTrackingOn
        self.alcoholNote = alcoholNote
        self.vegetarianExamples = vegetarianExamples
        self.massCheckDue = massCheckDue && !isMinor
        self.fuel = fuel
        self.isRun = isRun
    }
}

// MARK: - Output

public enum RecoveryGap: Sendable, Hashable {
    /// Under 8 h: refuel every hour.
    case quick(hours: Int)
    /// 8–24 h: the next meal and, before a morning session, breakfast.
    case again(hours: Int, tomorrow: Bool, morning: Bool)
    /// Over 24 h; `days` counts calendar days, `nil` when no next session is known.
    case later(days: Int?)

    public var isQuick: Bool { if case .quick = self { true } else { false } }
}

public enum PlateShare: String, Sendable, Hashable, CaseIterable {
    case quarter, third, half
}

public enum BandDays: String, Sendable, Hashable, CaseIterable {
    case today, tomorrow, todayAndTomorrow
}

public enum CarbAdvice: Sendable, Hashable {
    /// Grams every hour for `hours` hours (`untilNext`: the next session comes first), and the
    /// lighter alternative with protein.
    case hourly(perHour: ClosedRange<Int>, untilNext: Bool, alternative: Int, alternativeProtein: ClosedRange<Int>)
    case hourlySnacks
    /// The next meal within 2 h.
    case meal(carbs: Int, protein: ClosedRange<Int>)
    case mealPlate(PlateShare)
    case usualMeals(PlateShare)
    /// The daily band says it all (match, MD-1, MD+1 or a double day after a longer gap).
    case daily
}

public struct DailyBand: Sendable, Hashable {
    public var days: BandDays
    /// Grams a day, `nil` without body mass (then only the plate share).
    public var grams: ClosedRange<Int>?
    public var firstMeal: Int?
}

public enum ProteinAdvice: Sendable, Hashable {
    case grams(perMeal: ClosedRange<Int>, perDay: ClosedRange<Int>)
    case gramsWithoutMass(perMeal: ClosedRange<Int>)
    /// Under 18: protein in every meal, no amounts.
    case everyMeal
}

public enum FluidWeather: String, Sendable, Hashable {
    case hot, cool, neutral
}

/// What the fluid row says about drinking after a loss.
public enum FluidDrink: Sendable, Hashable {
    /// The next session is within a day: about this much over the next hours.
    case litres(ClosedRange<Double>)
    /// The next session is more than a day away: usual meals and drinks.
    case nextLater
    /// No next session is known: usual meals and drinks.
    case nextUnknown
    /// The loss is under the scale's resolution: nothing extra to drink.
    case tooSmall
}

public enum FluidAdvice: Sendable, Hashable {
    /// The weigh-in keeps its 1.25–1.5 L per kg; `.nextLater` and `.nextUnknown` add when it matters.
    case weighed(SweatLoss, showsKilograms: Bool, drink: FluidDrink)
    /// Estimated from the player's own weigh-ins; litres to drink only when the next session is within a day.
    case ownLoss(litres: ClosedRange<Double>, drink: FluidDrink)
    /// The honest range for players in general.
    case typical(litres: ClosedRange<Double>, minutes: Int, weather: FluidWeather)
}

public struct RecoveryAdvice: Sendable, Hashable {
    public var sessionID: UUID
    public var isMatch: Bool
    public var gap: RecoveryGap
    public var today: CarbDay
    public var tomorrowHeavy: Bool
    public var carbs: CarbAdvice
    public var daily: DailyBand?
    /// Breakfast before a morning session; `breakfastCarbs` is `nil` without body mass.
    public var breakfast: Bool
    public var breakfastCarbs: Int?
    public var protein: ProteinAdvice
    public var fluid: FluidAdvice
    public var alcohol: Bool
    public var caffeineBeforeSleep: Bool
    public var examples: [MealExample]
    /// The examples (and the protein foods named without a body mass) leave out meat.
    public var vegetarianExamples: Bool
    public var massSource: MassSource?
    public var isMinor: Bool
    /// A known adult: the alcohol and caffeine lines of the "Why" screen too.
    public var knownAdult: Bool
    public var bodyTrackingOn: Bool
    public var massCheckDue: Bool
    /// This session's carbohydrate as meals; `nil` without a body mass and under 18.
    public var refuel: RefuelPlan?
    public var isRun = false

    /// An approximate body mass would turn the plate advice into portions.
    public var asksForMass: Bool { !isMinor && !usesMass }

    public var usesMass: Bool { massSource != nil }
}

// MARK: - Rules

extension RecoveryNutrition {
    public static func advice(_ c: RecoveryContext, calendar: Calendar) -> RecoveryAdvice {
        let mass = c.isMinor ? nil : c.bodyMassKg
        let gap = Self.gap(end: c.end, next: c.next, start: c.start, calendar: calendar)
        let today = Self.today(c)
        let tomorrowHeavy = Self.tomorrowHeavy(c)
        let heavyDays = today == .heavy || tomorrowHeavy
        let showsDaily = heavyDays || !dailyTotalOnlyOnHeavyDays
        let share: PlateShare = switch today {
        case .heavy: .half
        case .moderate: .third
        case .light: .quarter
        }

        var carbs: CarbAdvice
        var daily: DailyBand?
        var breakfast = false
        var examples: [MealExample] = []
        let days: BandDays = today == .heavy ? (tomorrowHeavy ? .todayAndTomorrow : .today) : (tomorrowHeavy ? .tomorrow : .today)
        let dailyDay: CarbDay = heavyDays ? .heavy : today
        // The examples never carry more than the amounts the card names.
        let vegetarian = c.vegetarianExamples
        func meal(_ starch: Food, _ proteinFood: Food, mass: Double) -> MealExample {
            mealExample(starch, proteinFood, carbs: mealCarbsPerKg * mass, mass: mass)
        }

        switch gap {
        case .quick(let hours):
            if let mass {
                let alternative = round5(quickAlternativeCarbsPerKgHour * mass)
                let perHour = round5(quickCarbsPerKgHour.lowerBound * mass)...round5(quickCarbsPerKgHour.upperBound * mass)
                carbs = .hourly(perHour: perHour, untilNext: hours <= quickHours, alternative: alternative,
                                alternativeProtein: round5(quickAlternativeProteinPerKgHour.lowerBound * mass)...round5(quickAlternativeProteinPerKgHour.upperBound * mass))
                examples = [MealExamples.hourly(carbs: mealCarbsPerKg * mass, cap: perHour.upperBound)]
            } else {
                carbs = .hourlySnacks
            }
        case .again(_, let tomorrow, let morning):
            if let mass {
                carbs = .meal(carbs: round5(mealCarbsPerKg * mass), protein: proteinPerMeal(mass))
                examples = [meal(.rice, vegetarian ? .greekYogurt : .chicken, mass: mass), meal(.potatoes, .eggs, mass: mass)]
            } else {
                carbs = .mealPlate(share)
            }
            if showsDaily {
                daily = DailyBand(days: days, grams: mass.map { dailyGrams(dailyDay, mass: $0) }, firstMeal: nil)
            }
            if tomorrow && morning {
                breakfast = true
                if let mass {
                    examples.append(MealExamples.breakfast(carbs: mealCarbsPerKg * mass, cap: aboutCap(round5(mealCarbsPerKg * mass))))
                }
            }
        case .later:
            if showsDaily {
                daily = DailyBand(days: days, grams: mass.map { dailyGrams(dailyDay, mass: $0) },
                                  firstMeal: mass.map { round5(mealCarbsPerKg * $0) })
                carbs = .daily
                if let mass {
                    examples = [meal(.pasta, vegetarian ? .greekYogurt : .chicken, mass: mass),
                                MealExamples.light(carbs: mealCarbsPerKg * mass, cap: aboutCap(round5(mealCarbsPerKg * mass)))]
                }
            } else {
                carbs = .usualMeals(share)
                if let mass {
                    examples = [meal(.pasta, vegetarian ? .greekYogurt : .chicken, mass: mass)]
                }
            }
        }

        let protein: ProteinAdvice
        if c.isMinor {
            protein = .everyMeal
        } else if let mass {
            protein = .grams(perMeal: proteinPerMeal(mass),
                             perDay: round5(proteinPerKgDay.lowerBound * mass)...round5(proteinPerKgDay.upperBound * mass))
        } else {
            protein = .gramsWithoutMass(perMeal: proteinPerMealWithoutMass)
        }

        let caffeine = c.knownAdult && c.bedtime.map { $0.timeIntervalSince(c.end) < caffeineHoursBeforeBed * 3600 } == true
        let alcohol = c.knownAdult && c.alcoholNote && (!alcoholOnlyAfterMatches || c.kind == .match)

        return RecoveryAdvice(
            sessionID: c.sessionID, isMatch: c.kind == .match, gap: gap, today: today, tomorrowHeavy: tomorrowHeavy,
            carbs: carbs, daily: daily, breakfast: breakfast,
            breakfastCarbs: breakfast ? mass.map { round5(mealCarbsPerKg * $0) } : nil,
            protein: protein, fluid: fluid(c, gap: gap), alcohol: alcohol, caffeineBeforeSleep: caffeine,
            examples: c.isMinor ? [] : examples, vegetarianExamples: c.vegetarianExamples, massSource: mass == nil ? nil : c.massSource, isMinor: c.isMinor,
            knownAdult: c.knownAdult, bodyTrackingOn: c.bodyTrackingOn, massCheckDue: c.massCheckDue && c.massSource == .manual,
            refuel: mass.flatMap { mass in
                c.fuel.flatMap { SessionRefuel.plan($0, context: c, massKg: mass, gap: gap, calendar: calendar) }
            },
            isRun: c.isRun
        )
    }

    static func mealExample(_ starch: Food, _ proteinFood: Food, carbs: Double, mass: Double) -> MealExample {
        MealExamples.meal(starch, protein: proteinFood, carbs: carbs, protein: proteinPerKgMid * mass,
                          carbsCap: aboutCap(round5(carbs)), proteinCap: proteinPerMeal(mass).upperBound,
                          proteinFloor: proteinPerMeal(mass).lowerBound)
    }

    /// The most an example may carry for an "about" amount on the card.
    static func aboutCap(_ grams: Int) -> Int {
        Int((Double(grams) * (1 + exampleMarginShare) + 1e-9).rounded(.down))
    }

    /// The time to the next session; a session known only by its day counts by the calendar day. Days
    /// count from the day the session started, so after a session that ended past midnight the day it
    /// ended is "tomorrow".
    public static func gap(end: Date, next: UpcomingSession?, start: Date? = nil, calendar: Calendar) -> RecoveryGap {
        guard let next else { return .later(days: nil) }
        let anchor = calendar.startOfDay(for: start ?? end)
        let days = calendar.dateComponents([.day], from: anchor, to: calendar.startOfDay(for: next.date)).day ?? 0
        guard next.timeKnown else {
            guard days >= 1 else { return .later(days: nil) }
            return days == 1 ? .again(hours: 0, tomorrow: true, morning: false) : .later(days: days)
        }
        let hours = next.date.timeIntervalSince(end) / 3600
        if hours < quickGapHours { return .quick(hours: max(1, Int(hours.rounded()))) }
        if hours < againGapHours {
            return .again(hours: Int(hours.rounded()), tomorrow: days == 1,
                          morning: days == 1 && calendar.component(.hour, from: next.date) < morningBeforeHour)
        }
        return .later(days: max(days, 1))
    }

    /// Today's carbohydrate day: match day, the day before a match, the day after one with ≥ 60 min played
    /// when the next match is within 72 h, and double days are heavy; then effort and duration decide between
    /// moderate and light (NUTRITION.md 3.1 rules 2 and 3, 4.5/4).
    public static func today(_ c: RecoveryContext) -> CarbDay {
        let dayAfterMatch = (c.matchMinutesYesterday ?? 0) >= dayAfterMatchMinutes && c.matchInTwoDays
        if c.matchToday || c.matchTomorrow || dayAfterMatch || c.sessionsToday >= 2 { return .heavy }
        let minutes = c.activeSeconds / 60
        let effort = c.effort ?? moderateEffort
        return effort >= moderateEffort && minutes >= moderateMinutes ? .moderate : .light
    }

    /// Tomorrow is MD+1 after ≥ 60 min played with the next match within 72 h, a match, MD-1 or a double day (3.1 rule 3).
    public static func tomorrowHeavy(_ c: RecoveryContext) -> Bool {
        let dayAfterMatch = c.matchToday && (c.matchMinutesToday ?? 0) >= dayAfterMatchMinutes && c.matchInThreeDays
        return dayAfterMatch || c.matchTomorrow || c.matchInTwoDays || c.sessionsTomorrow >= 2
    }

    /// Drinking up a loss is urgent only when the next session is within a day [B39]; a session known
    /// only as "tomorrow" counts as within a day. `nil` when it is urgent.
    static func drinkTiming(_ gap: RecoveryGap) -> FluidDrink? {
        switch gap {
        case .quick, .again: nil
        case .later(let days): days == nil ? .nextUnknown : .nextLater
        }
    }

    static func fluid(_ c: RecoveryContext, gap: RecoveryGap) -> FluidAdvice {
        let timing = drinkTiming(gap)
        if let loss = c.weighIn {
            let drink: FluidDrink = if let litres = loss.fluidLitres { timing ?? .litres(litres) } else { .tooSmall }
            return .weighed(loss, showsKilograms: !c.isMinor, drink: drink)
        }
        let hours = max(c.activeSeconds, 60) / 3600
        if ownLossForUnweighedSessions, !c.isMinor, let rate = c.ownLossPerHour {
            let low = round1(rate.lowerBound * hours), high = max(low, round1(rate.upperBound * hours))
            let drink: FluidDrink = if let timing {
                timing
            } else if high >= Hydration.minimumLossKg - Hydration.slack {
                .litres(round1(low * Hydration.replacementPerKg.lowerBound)...max(round1(low * Hydration.replacementPerKg.lowerBound),
                                                                                 round1(high * Hydration.replacementPerKg.upperBound)))
            } else {
                .tooSmall
            }
            return .ownLoss(litres: low...high, drink: drink)
        }
        let weather: FluidWeather = switch c.temperatureC {
        case let t? where t >= hotFeelsLikeC: .hot
        case let t? where t < coolTemperatureC: .cool
        default: .neutral
        }
        let low = round1(typicalSweatLitresPerHour.lowerBound * hours)
        return .typical(litres: low...max(low, round1(typicalSweatLitresPerHour.upperBound * hours)),
                        minutes: Int((c.activeSeconds / 60).rounded()), weather: weather)
    }

    static let proteinPerKgMid = (proteinPerKgMeal.lowerBound + proteinPerKgMeal.upperBound) / 2

    static func proteinPerMeal(_ mass: Double) -> ClosedRange<Int> {
        round5(proteinPerKgMeal.lowerBound * mass)...round5(proteinPerKgMeal.upperBound * mass)
    }

    static func dailyGrams(_ day: CarbDay, mass: Double) -> ClosedRange<Int> {
        let band = dailyCarbsPerKg(day)
        return round25(band.lowerBound * mass)...round25(band.upperBound * mass)
    }

    /// Per meal or hour to 5 g, per day to 25 g, litres to 0.1 L (3.1 rule 9). Halves round up.
    static func round5(_ grams: Double) -> Int { Int((grams / 5 + 1e-9).rounded()) * 5 }
    static func round25(_ grams: Double) -> Int { Int((grams / 25 + 1e-9).rounded()) * 25 }
    static func round1(_ litres: Double) -> Double { (litres * 10 + 1e-9).rounded() / 10 }
}

// MARK: - Building the context from the app's data

extension RecoveryNutrition {
    /// The body mass grams are computed from, rounded to 5 kg: the Body module's 7-day mean (≥ 3
    /// readings), else its reading of the last 30 days, else the player's band; never under 18.
    public static func bodyMass(settings: AppSettings, readings: [BodyReading], now: Date,
                                calendar: Calendar) -> (kg: Double, source: MassSource)? {
        guard !BodyComposition.isMinor(birthYear: settings.birthYear, now: now, calendar: calendar) else { return nil }
        if settings.body.enabled {
            let daily = BodySourceSelector.trendReadings(readings, metric: .mass, choice: settings.body.source, calendar: calendar)
                .filter { $0.date <= now }
            if let mean = BodyTrends.average(daily, endingOn: now, calendar: calendar) {
                return (roundedMass(mean), .scale)
            }
            if let last = daily.last, now.timeIntervalSince(last.date) <= scaleMassMaxAgeDays * 86_400 {
                return (roundedMass(last.value), .scale)
            }
        }
        if manualMassAllowed, let manual = settings.nutrition.approximateMassKg, manual > 0 {
            return (roundedMass(Double(manual)), .manual)
        }
        return nil
    }

    public static func roundedMass(_ kg: Double) -> Double {
        (kg / Double(massStepKg)).rounded() * Double(massStepKg)
    }

    /// Lower and upper quartile of the player's net loss per hour of play from the newest weigh-in
    /// pairs (at least 3), leaving `excluding` out. Litres ≈ kilograms [N1].
    public static func ownLossPerHour(sessions: [SessionSummary], readings: [BodyReading], choice: HealthSourceChoice,
                                      excluding: UUID? = nil, calendar: Calendar) -> (litresPerHour: ClosedRange<Double>, weighIns: Int)? {
        var rates: [Double] = []
        for session in sessions.sorted(by: { $0.startDate > $1.startDate })
        where session.id != excluding && session.activeSeconds >= ownLossMinimumMinutes * 60 {
            guard let loss = Hydration.sweatLoss(session.bodySessionWindow, readings: readings, choice: choice, calendar: calendar)
            else { continue }
            rates.append(max(0, loss.lossKg) / (session.activeSeconds / 3600))
            if rates.count == ownLossRecentWeighIns { break }
        }
        guard rates.count >= minimumWeighInsForOwnLoss,
              let low = Stats.percentile(rates, 0.25), let high = Stats.percentile(rates, 0.75) else { return nil }
        return (low...high, rates.count)
    }

    /// The first football session or match after `end`: recorded sessions, the team's week, fixtures
    /// and the manual next-match date. A weekly session or a fixture without a time counts from the day
    /// after the session started on (on that day it may be the one just played), so after a session
    /// that ended past midnight the day it ended still counts.
    public static func nextSession(after end: Date, excluding id: UUID, started start: Date? = nil, sessions: [SessionSummary],
                                   schedule: WeeklySchedule, fixtures: [Fixture], manualMatch: Date?,
                                   calendar: Calendar) -> UpcomingSession? {
        let firstDay = calendar.startOfDay(for: start ?? end)
        var candidates: [UpcomingSession] = sessions.filter { $0.id != id && $0.startDate > end }
            .map { UpcomingSession(date: $0.startDate, timeKnown: true, isMatch: $0.kind == .match) }
        for offset in 0...8 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: firstDay) else { continue }
            for team in schedule.sessions(on: day, calendar: calendar) {
                if let slotStart = schedule.start(of: team, on: day, calendar: calendar) {
                    if slotStart > end { candidates.append(UpcomingSession(date: slotStart, timeKnown: true, isMatch: false)) }
                } else if offset >= 1 {
                    candidates.append(UpcomingSession(date: day, timeKnown: false, isMatch: false))
                }
            }
        }
        for fixture in fixtures {
            if fixture.hasKickoffTime {
                if fixture.kickoff > end { candidates.append(UpcomingSession(date: fixture.kickoff, timeKnown: true, isMatch: true)) }
            } else if fixture.kickoff(in: calendar) > firstDay {
                candidates.append(UpcomingSession(date: fixture.kickoff(in: calendar), timeKnown: false, isMatch: true))
            }
        }
        if let manualMatch {
            let day = calendar.startOfDay(for: manualMatch)
            if manualMatch != day, manualMatch > end {
                candidates.append(UpcomingSession(date: manualMatch, timeKnown: true, isMatch: true))
            } else if manualMatch == day, day > firstDay {
                candidates.append(UpcomingSession(date: day, timeKnown: false, isMatch: true))
            }
        }
        return candidates.min { a, b in
            let da = calendar.startOfDay(for: a.date), db = calendar.startOfDay(for: b.date)
            if da != db { return da < db }
            if a.timeKnown != b.timeKnown { return a.timeKnown }
            return a.date < b.date
        }
    }

    /// Everything the rules need about one session. "Today" is the day the session started, so a
    /// session that ended past midnight belongs to the evening it started in.
    public static func context(window: BodySessionWindow, kind: SessionKind, activeSeconds: Double, effort: Double?,
                               minutesPlayed: Int?, temperatureC: Double?, sessions: [SessionSummary], schedule: WeeklySchedule,
                               fixtures: [Fixture], manualNextMatch: Date?, readings: [BodyReading], settings: AppSettings,
                               bedtime: Date?, fuel: SessionFuelInputs? = nil, isRun: Bool = false, now: Date,
                               calendar: Calendar) -> RecoveryContext {
        let end = window.end
        let day = calendar.startOfDay(for: window.start)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: day) ?? day
        let inTwoDays = calendar.date(byAdding: .day, value: 2, to: day) ?? day
        let inThreeDays = calendar.date(byAdding: .day, value: 3, to: day) ?? day
        func sameDay(_ a: Date, _ b: Date) -> Bool { calendar.isDate(a, inSameDayAs: b) }
        func minutes(_ match: SessionSummary) -> Int { match.diary?.minutesPlayed ?? Int((match.activeSeconds / 60).rounded()) }
        let matchDates = fixtures.map { $0.kickoff(in: calendar) } + [manualNextMatch].compactMap { $0 }
            + sessions.filter { $0.kind == .match }.map(\.startDate)

        let recordedToday = sessions.filter { sameDay($0.startDate, day) && $0.id != window.id }
        let plannedLaterToday = schedule.sessions(on: day, calendar: calendar)
            .compactMap { schedule.start(of: $0, on: day, calendar: calendar) }.filter { $0 > end }.count
            + fixtures.filter { $0.hasKickoffTime && sameDay($0.kickoff, day) && $0.kickoff > end }.count
        let recordedTomorrow = sessions.filter { sameDay($0.startDate, tomorrow) }.count
        let plannedTomorrow = schedule.sessions(on: tomorrow, calendar: calendar).count
            + fixtures.filter { sameDay($0.kickoff(in: calendar), tomorrow) }.count

        var matchMinutes: Int?
        if kind == .match {
            matchMinutes = minutesPlayed ?? Int((activeSeconds / 60).rounded())
        } else if let earlier = recordedToday.first(where: { $0.kind == .match }) {
            matchMinutes = minutes(earlier)
        }
        let minutesYesterday = sessions.filter { $0.kind == .match && $0.id != window.id && sameDay($0.startDate, yesterday) }
            .map(minutes).max()

        let isMinor = BodyComposition.isMinor(birthYear: settings.birthYear, now: now, calendar: calendar)
        let mass = bodyMass(settings: settings, readings: readings, now: now, calendar: calendar)
        let weighIn = BodyComposition.sweatLoss(settings: settings.body, session: window, readings: readings, calendar: calendar)
        let own = settings.body.enabled
            ? ownLossPerHour(sessions: sessions, readings: readings, choice: settings.body.source, excluding: window.id, calendar: calendar)
            : nil
        let checkDue = mass?.source == .manual && settings.nutrition.approximateMassSetAt
            .map { now.timeIntervalSince($0) > massCheckDays * 86_400 } == true

        return RecoveryContext(
            sessionID: window.id, kind: kind, start: window.start, end: end, activeSeconds: activeSeconds, effort: effort,
            matchMinutesToday: matchMinutes, matchMinutesYesterday: minutesYesterday,
            matchToday: kind == .match || matchDates.contains { sameDay($0, day) },
            matchTomorrow: matchDates.contains { sameDay($0, tomorrow) },
            matchInTwoDays: matchDates.contains { sameDay($0, inTwoDays) },
            matchInThreeDays: matchDates.contains { sameDay($0, inThreeDays) },
            sessionsToday: 1 + recordedToday.count + plannedLaterToday,
            sessionsTomorrow: max(recordedTomorrow, plannedTomorrow),
            next: nextSession(after: end, excluding: window.id, started: window.start, sessions: sessions, schedule: schedule,
                              fixtures: fixtures, manualMatch: manualNextMatch, calendar: calendar),
            temperatureC: temperatureC, weighIn: weighIn, ownLossPerHour: own?.litresPerHour,
            bodyMassKg: mass?.kg, massSource: mass?.source, isMinor: isMinor, birthYearKnown: settings.birthYear != nil,
            bedtime: bedtime, bodyTrackingOn: settings.body.enabled, alcoholNote: settings.nutrition.alcoholNote,
            vegetarianExamples: settings.nutrition.vegetarianExamples,
            massCheckDue: checkDue, fuel: fuel, isRun: isRun
        )
    }

    // MARK: Where the card shows

    /// The summary shows the card for sessions that ended at most 48 hours ago.
    public static func showsOnSummary(end: Date, now: Date) -> Bool {
        now.timeIntervalSince(end) <= summaryWindowHours * 3600
    }

    /// Today shows it until midnight, after an evening session (ending at 18:00 or later, or past
    /// midnight) until 11:00 the next morning by the clock (3.1 rule 10).
    public static func todayVisibleUntil(end: Date, start: Date? = nil, calendar: Calendar) -> Date {
        let day = calendar.startOfDay(for: start ?? end)
        guard let nextDay = calendar.date(byAdding: .day, value: 1, to: day) else { return end }
        let evening = calendar.component(.hour, from: end) >= eveningEndHour || end >= nextDay
        guard evening else { return nextDay }
        return calendar.date(bySettingHour: todayUntilHourAfterEvening, minute: 0, second: 0, of: nextDay) ?? nextDay
    }

    /// The latest session whose card Today still shows, unless the player closed it.
    public static func todaySession(_ summaries: [SessionSummary], settings: NutritionSettings, now: Date,
                                    calendar: Calendar) -> SessionSummary? {
        guard settings.enabled, let latest = summaries.max(by: { $0.startDate < $1.startDate }),
              latest.id != settings.dismissedSessionID else { return nil }
        let window = latest.bodySessionWindow
        guard now < todayVisibleUntil(end: window.end, start: window.start, calendar: calendar) else { return nil }
        return latest
    }
}

extension SessionDetails {
    /// What the player felt: their own noted temperature, else the looked-up felt temperature.
    public var feltTemperatureC: Double? {
        temperatureC ?? weather?.apparentTemperatureC ?? weather?.temperatureC
    }
}

// MARK: - Food examples

/// Plain foods with USDA FoodData Central SR Legacy values per 100 g [N23].
public enum Food: String, Sendable, Hashable, CaseIterable {
    case rice, pasta, potatoes, bread, oats, banana, milk, chicken, eggs, greekYogurt

    /// Carbohydrate (by difference) and protein, g per 100 g.
    public var per100g: (carbs: Double, protein: Double) {
        switch self {
        case .rice: (28.17, 2.69)
        case .pasta: (30.86, 5.8)
        case .potatoes: (20.01, 1.71)
        case .bread: (49.42, 8.85)
        case .oats: (67.7, 13.15)
        case .banana: (22.84, 1.09)
        case .milk: (4.8, 3.3)
        case .chicken: (0, 31.02)
        case .eggs: (0.72, 12.56)
        case .greekYogurt: (3.94, 9.95)
        }
    }

    public var fdcID: Int {
        switch self {
        case .rice: 168878
        case .pasta: 169737
        case .potatoes: 170440
        case .bread: 174924
        case .oats: 173904
        case .banana: 173944
        case .milk: 171267
        case .chicken: 171477
        case .eggs: 171287
        case .greekYogurt: 170903
        }
    }

    /// Grams of one piece or one millilitre (NUTRITION.md 3.5: banana ~120 g, egg ~50 g, milk 1.03 g/ml).
    public var gramsPerUnit: Double {
        switch self {
        case .banana: 120
        case .eggs: 50
        case .milk: 1.03
        default: 1
        }
    }

    /// Meat; the examples leave it out when the player asks for vegetarian ones.
    public var isMeat: Bool { self == .chicken }

    /// Bananas and eggs come in pieces, milk in millilitres, the rest in grams.
    public var countsPieces: Bool { self == .banana || self == .eggs }
}

public struct Portion: Sendable, Hashable {
    public var food: Food
    /// Grams, millilitres for milk, pieces for bananas and eggs.
    public var amount: Int

    public init(_ food: Food, _ amount: Int) {
        self.food = food
        self.amount = amount
    }

    public var grams: Double { Double(amount) * food.gramsPerUnit }
    public var carbs: Double { grams * food.per100g.carbs / 100 }
    public var protein: Double { grams * food.per100g.protein / 100 }
}

public struct MealExample: Sendable, Hashable {
    public enum Role: String, Sendable, Hashable {
        /// A main meal; `light` is the one for a small appetite, `breakfast` before a morning session,
        /// `hourly` one hour's refuelling.
        case meal, alternative, light, breakfast, hourly
    }

    public var role: Role
    public var portions: [Portion]
    public var carbs: Int { Int(portions.reduce(0) { $0 + $1.carbs }.rounded()) }
    public var protein: Int { Int(portions.reduce(0) { $0 + $1.protein }.rounded()) }
}

/// Portions sized to the grams on the card, rounded to 10 g; the totals shown are computed from the
/// rounded portions, so they are what the plate really carries. They never carry more than the card
/// names: the top of the hourly range, an "about" amount plus `RecoveryNutrition.exampleMarginShare`,
/// the top of the protein range per meal.
public enum MealExamples {
    /// A starch and a protein food: the starch carries the carbohydrate, the protein food tops the
    /// protein up to `protein` grams. Smaller portions when that would carry more than the caps; a
    /// protein food that carries carbohydrate too (Greek yogurt) then takes it from the starch, so the
    /// example stays at `proteinFloor` or above when it can.
    static func meal(_ starch: Food, protein proteinFood: Food, carbs: Double, protein: Double, carbsCap: Int,
                     proteinCap: Int, proteinFloor: Int = 0) -> MealExample {
        let role: MealExample.Role = proteinFood == .eggs ? .alternative : .meal
        let step = proteinFood.countsPieces ? 1 : 10
        func example(_ starchGrams: Int) -> MealExample {
            let fromStarch = Double(starchGrams) * starch.per100g.protein / 100
            let missing = max(0, protein - fromStarch)
            let amount = proteinFood.countsPieces
                ? max(1, Int((missing / (proteinFood.gramsPerUnit * proteinFood.per100g.protein / 100)).rounded()))
                : max(10, round10(missing / proteinFood.per100g.protein * 100))
            return MealExample(role: role, portions: [Portion(starch, starchGrams), Portion(proteinFood, amount)])
        }
        let primary = example(round10(carbs / starch.per100g.carbs * 100))
        let starchGrams = primary.portions[0].amount, amount = primary.portions[1].amount
        let smaller = stride(from: starchGrams, through: max(10, starchGrams - 30), by: -10).flatMap { grams in
            stride(from: amount, through: step, by: -step).map {
                MealExample(role: role, portions: [Portion(starch, grams), Portion(proteinFood, $0)])
            }
        }
        return capped(primary, smaller, carbs: carbsCap, protein: proteinCap, proteinFloor: proteinFloor)
    }

    /// Small appetite after a match: half a litre of milk and bananas [N2][N19]; less milk when that
    /// would carry more than `cap`.
    static func light(carbs: Double, cap: Int) -> MealExample {
        let milk = Portion(.milk, 500)
        let bananas = max(1, Int(((carbs - milk.carbs) / Portion(.banana, 1).carbs).rounded()))
        let primary = MealExample(role: .light, portions: [milk, Portion(.banana, bananas)])
        let smaller = [500, 400, 300, 250, 200].flatMap { ml in
            (1...4).map { MealExample(role: .light, portions: [Portion(.milk, ml), Portion(.banana, $0)]) }
        }
        return capped(primary, smaller, carbs: cap)
    }

    /// Oats, 300 ml milk and a banana; the oats carry the rest of the carbohydrate. Less milk and
    /// fewer oats when that would carry more than `cap`.
    static func breakfast(carbs: Double, cap: Int) -> MealExample {
        let milk = Portion(.milk, 300), banana = Portion(.banana, 1)
        let oats = max(30, round10((carbs - milk.carbs - banana.carbs) / Food.oats.per100g.carbs * 100))
        let primary = MealExample(role: .breakfast, portions: [Portion(.oats, oats), milk, banana])
        let smaller = [1, 0].flatMap { bananas in
            [300, 250, 200].flatMap { ml in
                stride(from: 10, through: max(10, oats), by: 10).map {
                    MealExample(role: .breakfast,
                                portions: [Portion(.oats, $0), Portion(.milk, ml)] + (bananas > 0 ? [Portion(.banana, bananas)] : []))
                }
            }
        }
        return capped(primary, smaller, carbs: cap)
    }

    /// One hour's refuelling: milk, a banana and bread (40 g slices). Less milk, no banana or no bread
    /// when that would carry more than `cap`, the top of the hourly range.
    static func hourly(carbs: Double, cap: Int) -> MealExample {
        let milk = Portion(.milk, 500), banana = Portion(.banana, 1)
        let slice = Portion(.bread, 40)
        let slices = max(1, Int(((carbs - milk.carbs - banana.carbs) / slice.carbs).rounded()))
        let primary = MealExample(role: .hourly, portions: [milk, banana, Portion(.bread, 40 * slices)])
        let smaller = [1, 0].flatMap { bananas in
            [500, 400, 300, 250, 200].flatMap { ml in
                (0...slices).map {
                    MealExample(role: .hourly, portions: [Portion(.milk, ml)] + (bananas > 0 ? [Portion(.banana, bananas)] : [])
                                + ($0 > 0 ? [Portion(.bread, 40 * $0)] : []))
                }
            }
        }
        return capped(primary, smaller, carbs: cap)
    }

    /// `primary` when it carries at most `carbs` and `protein` grams; otherwise the smaller example
    /// that comes closest to the caps from below (one with `proteinFloor` grams of protein or more
    /// when there is one), or the smallest of all when none fits.
    static func capped(_ primary: MealExample, _ smaller: [MealExample], carbs: Int, protein: Int = .max,
                       proteinFloor: Int = 0) -> MealExample {
        func fits(_ example: MealExample) -> Bool { example.carbs <= carbs && example.protein <= protein }
        if fits(primary) { return primary }
        let fitting = smaller.filter(fits)
        let reaching = fitting.filter { $0.protein >= proteinFloor }
        if let best = (reaching.isEmpty ? fitting : reaching).max(by: { ($0.carbs, $0.protein) < ($1.carbs, $1.protein) }) {
            return best
        }
        return ([primary] + smaller).min { ($0.carbs, $0.protein) < ($1.carbs, $1.protein) } ?? primary
    }

    /// The amount of each food that carries `grams` of protein (eggs in pieces), for the line without body mass.
    public static func proteinPortions(_ grams: Double, vegetarian: Bool = false) -> [Portion] {
        let meat = vegetarian ? [] : [Portion(.chicken, round10(grams / Food.chicken.per100g.protein * 100))]
        return meat + [Portion(.eggs, Int((grams / (Food.eggs.gramsPerUnit * Food.eggs.per100g.protein / 100)).rounded())),
                       Portion(.greekYogurt, round10(grams / Food.greekYogurt.per100g.protein * 100))]
    }

    /// What 100 g of carbohydrate or 25 g of protein looks like (the "Why?" table of NUTRITION.md 3.5).
    public static func carbohydrateTable(_ grams: Double = 100) -> [Portion] {
        [Food.rice, .pasta, .potatoes, .bread, .oats].map { Portion($0, round5Grams(grams / $0.per100g.carbs * 100)) }
            + [Portion(.banana, Int((grams / Portion(.banana, 1).carbs).rounded()))]
    }

    public static func proteinTable(_ grams: Double = 25, vegetarian: Bool = false) -> [Portion] {
        proteinPortions(grams, vegetarian: vegetarian) + [Portion(.milk, Int((grams / (Food.milk.gramsPerUnit * Food.milk.per100g.protein / 100) / 50).rounded()) * 50)]
    }

    static func round10(_ grams: Double) -> Int { Int((grams / 10).rounded()) * 10 }
    static func round5Grams(_ grams: Double) -> Int { Int((grams / 5).rounded()) * 5 }
}
