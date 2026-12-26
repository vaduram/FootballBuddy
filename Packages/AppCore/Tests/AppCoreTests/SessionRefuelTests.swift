@testable import AppCore
import Foundation
import Testing

/// What one session used and the meals that put it back.
struct SessionRefuelTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 2026-11-28 00:00 UTC.
    private let day = Date(timeIntervalSince1970: 1_795_824_000)

    private func advice(startHour: Double = 15, minutes: Double = 90, mass: Double? = 75, nextIn: Double? = 49, effort: Double? = 7,
                        fuel: SessionFuelInputs? = SessionFuelInputs(averageHeartRate: 160, maxHeartRate: 190, vo2max: 50),
                        kind: SessionKind = .training, minor: Bool = false, vegetarian: Bool = false, isRun: Bool = false) -> RecoveryAdvice {
        let start = day.addingTimeInterval(startHour * 3600), end = start.addingTimeInterval(minutes * 60)
        let next = nextIn.map { UpcomingSession(date: end.addingTimeInterval($0 * 3600), timeKnown: true, isMatch: false) }
        return RecoveryNutrition.advice(
            RecoveryContext(sessionID: UUID(), kind: kind, start: start, end: end, activeSeconds: minutes * 60, effort: effort, next: next,
                            bodyMassKg: mass, massSource: .manual, isMinor: minor, vegetarianExamples: vegetarian, fuel: fuel, isRun: isRun),
            calendar: calendar)
    }

    @Test func intensityFollowsTheMeasuredHeartRates() {
        for (heartRate, expected) in [(63.0, 40.0), (76, 60), (89, 80), (92, 85)] {
            #expect(abs(SessionRefuel.intensity(averageHeartRate: heartRate, maxHeartRate: 100) - expected) < 1)
        }
    }

    /// Kaviani 2020: recreational players, 76.6 kg and 56.5 ml/kg/min, used 2.17–2.72 g a minute in a simulated match.
    @Test func aMatchOfRecreationalPlayersLandsInTheMeasuredRange() {
        let perMinute = SessionRefuel.carbohydrate(minutes: 90, intensity: 70, vo2max: 56.5, massKg: 76.6) / 90
        #expect((2.17...2.72).contains(perMinute))
    }

    @Test func harderLongerAndHeavierNeedMore() {
        func grams(_ minutes: Double, _ intensity: Double, _ mass: Double) -> Double {
            SessionRefuel.carbohydrate(minutes: minutes, intensity: intensity, vo2max: 45, massKg: mass)
        }
        #expect(grams(60, 70, 75) > grams(60, 50, 75))
        #expect(grams(90, 60, 75) > grams(60, 60, 75))
        #expect(grams(60, 60, 90) > grams(60, 60, 60))
    }

    @Test func withoutAHeartRateTheEffortDecidesAndTheRangeIsWider() throws {
        let measured = try #require(advice().refuel), rated = try #require(advice(fuel: SessionFuelInputs()).refuel)
        #expect(measured.fromHeartRate && !rated.fromHeartRate)
        func width(_ plan: RefuelPlan) -> Double { Double(plan.carbs.upperBound) / Double(plan.carbs.lowerBound) }
        #expect(width(rated) > width(measured))
        // A heart rate above the known maximum or far too low cannot be used.
        #expect(try #require(advice(fuel: SessionFuelInputs(averageHeartRate: 200, maxHeartRate: 190)).refuel).fromHeartRate == false)
        #expect(try #require(advice(fuel: SessionFuelInputs(averageHeartRate: 50, maxHeartRate: 190)).refuel).fromHeartRate == false)
    }

    @Test func noPlanWithoutABodyMassOrUnderEighteen() {
        #expect(advice(mass: nil).refuel == nil)
        #expect(advice(minor: true).refuel == nil)
        #expect(advice(mass: nil).asksForMass)
        #expect(!advice(minor: true).asksForMass)
        #expect(!advice().asksForMass)
    }

    /// The meals together carry what the card says the session used.
    @Test func theMealsAddUpToTheSession() throws {
        for mass in stride(from: 50.0, through: 110, by: 10) {
            for minutes in stride(from: 15.0, through: 120, by: 15) {
                for effort in [2.0, 5, 9] {
                    for hour in [10.0, 19] {
                        for vegetarian in [false, true] {
                            let plan = try #require(advice(startHour: hour, minutes: minutes, mass: mass, effort: effort, fuel: SessionFuelInputs(),
                                                           vegetarian: vegetarian).refuel)
                            let total = plan.steps.reduce(0) { $0 + $1.meal.carbs }
                            let label = "\(mass) kg \(minutes) min effort \(effort) at \(hour) veg \(vegetarian): \(total) g for \(plan.carbs)"
                            #expect(total >= plan.carbs.lowerBound - 5 && total <= plan.carbs.upperBound + 20, "\(label)")
                            #expect(plan.steps[0].when == .now)
                            #expect(plan.steps[0].meal.protein >= plan.protein.lowerBound, "\(label)")
                            if vegetarian { #expect(!plan.steps.contains { $0.meal.portions.contains { $0.food.isMeat } }) }
                        }
                    }
                }
            }
        }
    }

    @Test func theCzechCardReadsAsMeals() throws {
        let card = L10n.nutrition(.cs).card(advice(startHour: 14, minutes: 90, kind: .match), language: .cs)
        #expect(card.rows.prefix(3).map(\.label) == ["Doplň tenhle zápas", "Teď, do 2 hodin", "Později dnes"])
        #expect(card.rows[1].lines.first?.contains("vařených těstovin") == true)
    }

    @Test func anEveningSessionPutsTheRestIntoBreakfast() throws {
        let evening = try #require(advice(startHour: 18.5).refuel), afternoon = try #require(advice(startHour: 14).refuel)
        #expect(evening.steps.map(\.when).dropFirst().first == .tomorrowBreakfast)
        #expect(afternoon.steps.map(\.when).dropFirst().first == .laterToday)
    }

    @Test func aSessionInThreeHoursGetsHourlyPortions() throws {
        let plan = try #require(advice(nextIn: 3).refuel)
        #expect(plan.steps.map(\.when) == [.now, .afterHours(1), .afterHours(2)].prefix(plan.steps.count).map { $0 })
        #expect(plan.steps.count >= 2)
        #expect(plan.steps[0].meal.protein >= plan.protein.lowerBound)
        #expect(try #require(advice(nextIn: 1).refuel).steps.count == 1)
    }

    @Test func theCardShowsThisSessionAndTheWholeDayMovesToTheWhyScreen() throws {
        let match = advice(kind: .match), s = L10n.nutrition(.en)
        let card = s.card(match, language: .en)
        #expect(card.rows.first?.label == "Put back this match")
        #expect(!card.allText.contains("a day") && !card.allText.contains("in total"))
        #expect(card.row(.protein) == nil && card.row(.examples) == nil && card.row(.fluid) != nil)
        #expect(card.summaryLines.count == 1 + min(3, try #require(match.refuel).steps.count))
        let why = s.why(match, language: .en)
        #expect(why.first?.title == "How much this session used")
        #expect(why.contains { $0.title == "The whole day" && $0.lines.count == 2 })
        #expect(why.last?.lines.contains { $0.hasPrefix("Swain") } == true)
        #expect(s.card(advice(isRun: true), language: .en).title == "After the run")
    }

    @Test func everyMealOfTheCardHasItsPlateWithTheSameAmounts() throws {
        for language in AppLanguage.allCases {
            let s = L10n.nutrition(language)
            for advice in [advice(kind: .match), advice(nextIn: 3), advice(startHour: 19, nextIn: 11)] {
                let plates = s.card(advice, language: language).plates
                #expect((1...4).contains(plates.count))
                for plate in plates {
                    let meal = try #require(plate.meal)
                    #expect(!meal.portions.isEmpty)
                    #expect(plate.lines.contains { $0.contains(s.amounts(meal)) }, "\(language): \(plate.label)")
                }
            }
        }
    }

    @Test func aMorningSessionKeepsItsBreakfastOnce() throws {
        let card = L10n.nutrition(.en).card(advice(startHour: 19, nextIn: 11), language: .en)
        #expect(card.rows.filter { $0.label == "Tomorrow morning" }.count == 1)
        #expect(!card.rows.contains { $0.label == "Tomorrow for breakfast" })
    }

    /// Neutral in every language, like the rest of the card.
    @Test func theTextsStayNeutral() {
        let table = LocalizationAuditTests.tables.first { $0.name == "RefuelStrings" }!
        for language in AppLanguage.allCases {
            var texts = LocalizationAuditTests.texts(table, language).values.map { $0 }
            for kind in SessionKind.allCases {
                for hours in [3.0, 11, 49] {
                    let a = advice(startHour: 18, nextIn: hours, kind: kind), s = L10n.nutrition(language)
                    texts.append(s.card(a, language: language).allText)
                    // The sources keep their published titles.
                    texts += s.why(a, language: language).dropLast().flatMap(\.lines)
                }
            }
            for text in texts {
                #expect(NutritionWordingTests.problems(text, language).isEmpty, "\(language): \(text)")
            }
        }
    }
}

extension LocalizationAuditTests {
    static func fields(of s: RefuelStrings) -> [String: [String]] {
        ["titleAfterRun": [s.titleAfterRun], "replaceTraining": [s.replaceTraining], "replaceMatch": [s.replaceMatch],
         "replaceRun": [s.replaceRun], "amount": [s.amount(Probe.ints[0], Probe.ints[1], Probe.ints[2], Probe.ints[3])],
         "basisHeartRate": [s.basisHeartRate], "basisEffort": [s.basisEffort], "now": [s.now],
         "afterHours": [s.afterHours(Probe.ints[0])] + Probe.counts.map(s.afterHours), "laterToday": [s.laterToday],
         "alsoToday": [s.alsoToday], "tomorrowBreakfast": [s.tomorrowBreakfast], "tomorrowMorning": [s.tomorrowMorning],
         "otherMealsLabel": [s.otherMealsLabel], "otherMeals": [s.otherMeals], "addMass": [s.addMass],
         "whyTitle": [s.whyTitle], "why": s.why, "wholeDayTitle": [s.wholeDayTitle]]
    }
}
