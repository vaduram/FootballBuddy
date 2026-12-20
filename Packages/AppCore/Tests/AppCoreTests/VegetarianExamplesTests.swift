@testable import AppCore
import Foundation
import Testing

/// The "Vegetarian examples" switch (docs/research/NUTRITION.md 4.6): it changes only the meal
/// examples, is off by default, and stays on the device.
struct VegetarianExamplesTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let saturday = Date(timeIntervalSince1970: 1_795_824_000)

    private func at(_ hours: Double, day: Int = 0) -> Date {
        saturday.addingTimeInterval(Double(day) * 86_400 + hours * 3600)
    }

    private func timed(_ hours: Double, day: Int) -> UpcomingSession {
        UpcomingSession(date: at(hours, day: day), timeKnown: true, isMatch: false)
    }

    private func context(kind: SessionKind = .training, start: Double, minutes: Double, next: UpcomingSession?,
                         mass: Double?, vegetarian: Bool) -> RecoveryContext {
        RecoveryContext(sessionID: UUID(), kind: kind, start: at(start), end: at(start).addingTimeInterval(minutes * 60),
                        activeSeconds: minutes * 60, effort: 6, matchMinutesToday: kind == .match ? Int(minutes) : nil, next: next,
                        bodyMassKg: mass, massSource: mass == nil ? nil : .manual, bodyTrackingOn: false,
                        vegetarianExamples: vegetarian)
    }

    /// The four windows of `foodExamplesNeverCarryMoreThanTheCardNames`: 3 h to the next session, an
    /// evening before a morning session, a match with training in two days, an ordinary training with the next in three.
    private func contexts(mass: Double?, vegetarian: Bool) -> [RecoveryContext] {
        [
            context(start: 9, minutes: 90, next: timed(12, day: 0), mass: mass, vegetarian: vegetarian),
            context(start: 19, minutes: 90, next: timed(7, day: 1), mass: mass, vegetarian: vegetarian),
            context(kind: .match, start: 15, minutes: 90, next: timed(18, day: 2), mass: mass, vegetarian: vegetarian),
            context(start: 18, minutes: 75, next: timed(18, day: 3), mass: mass, vegetarian: vegetarian),
        ]
    }

    private func english(_ advice: RecoveryAdvice) -> RecoveryCardText { L10n.nutrition(.en).card(advice, language: .en) }

    // MARK: The new foods

    @Test func chickenIsTheOnlyMeatAndTheVegetarianSetNeedsNoNewFood() {
        #expect(Food.allCases.filter(\.isMeat) == [.chicken])
        #expect(Food.allCases.count == 10)
    }

    // MARK: The switch

    @Test func theSwitchIsOffByDefaultAndOlderSettingsLoadWithItOff() throws {
        #expect(NutritionSettings().vegetarianExamples == false)
        let old = try JSONDecoder().decode(NutritionSettings.self, from: Data(#"{"enabled":true,"approximateMassKg":75}"#.utf8))
        #expect(old.vegetarianExamples == false)
        let oldApp = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"nutrition":{"enabled":false}}"#.utf8))
        #expect(oldApp.nutrition.vegetarianExamples == false && !oldApp.nutrition.enabled)
        var on = NutritionSettings()
        on.vegetarianExamples = true
        #expect(try JSONDecoder().decode(NutritionSettings.self, from: JSONEncoder().encode(on)).vegetarianExamples)
        let odd = try JSONDecoder().decode(NutritionSettings.self, from: Data(#"{"vegetarianExamples":"yes"}"#.utf8))
        #expect(odd.vegetarianExamples == false)
    }

    @Test func theSwitchChangesOnlyTheExamples() throws {
        for mass in [nil, 55.0, 75, 100] as [Double?] {
            for (off, on) in zip(contexts(mass: mass, vegetarian: false), contexts(mass: mass, vegetarian: true)) {
                var offAdvice = RecoveryNutrition.advice(off, calendar: calendar)
                var onAdvice = RecoveryNutrition.advice(on, calendar: calendar)
                #expect(onAdvice.vegetarianExamples && !offAdvice.vegetarianExamples)
                #expect(onAdvice.examples.map(\.role) == offAdvice.examples.map(\.role), "\(String(describing: mass))")
                offAdvice.sessionID = onAdvice.sessionID
                offAdvice.examples = []
                onAdvice.examples = []
                offAdvice.vegetarianExamples = true
                #expect(onAdvice == offAdvice)
            }
        }
    }

    @Test func withTheSwitchOffTheOldExamplesStay() throws {
        let match = RecoveryNutrition.advice(contexts(mass: 75, vegetarian: false)[2], calendar: calendar)
        #expect(match.examples.first { $0.role == .meal }?.portions == [Portion(.pasta, 240), Portion(.chicken, 40)])
        let evening = RecoveryNutrition.advice(contexts(mass: 75, vegetarian: false)[1], calendar: calendar)
        #expect(evening.examples.first { $0.role == .meal }?.portions == [Portion(.rice, 270), Portion(.chicken, 60)])
        #expect(match.examples.map(\.role) == [.meal, .light])
    }

    @Test func withTheSwitchOnNoExampleHasMeatEveryRoleHasOneAndTheCapsHold() {
        for mass in stride(from: 35.0, through: 130, by: 5) {
            let about = RecoveryNutrition.aboutCap(RecoveryNutrition.round5(mass))
            let proteinTop = RecoveryNutrition.proteinPerMeal(mass).upperBound
            for (off, on) in zip(contexts(mass: mass, vegetarian: false), contexts(mass: mass, vegetarian: true)) {
                let before = RecoveryNutrition.advice(off, calendar: calendar)
                let advice = RecoveryNutrition.advice(on, calendar: calendar)
                #expect(advice.examples.map(\.role) == before.examples.map(\.role), "\(mass)")
                #expect(!advice.examples.isEmpty)
                for example in advice.examples {
                    #expect(!example.portions.contains { $0.food.isMeat }, "\(mass): \(example)")
                    switch example.role {
                    case .hourly:
                        guard case .hourly(let perHour, _, _, _) = advice.carbs else {
                            Issue.record("hourly example without hourly carbohydrate")
                            continue
                        }
                        #expect(example.carbs <= perHour.upperBound, "\(mass) kg: \(example)")
                    case .meal, .alternative:
                        #expect(example.carbs <= about, "\(mass) kg: \(example)")
                        #expect(example.protein <= proteinTop, "\(mass) kg: \(example)")
                    case .light, .breakfast:
                        #expect(example.carbs <= about, "\(mass) kg: \(example)")
                    }
                    #expect(example.portions.filter { $0.food == .greekYogurt }.allSatisfy { $0.grams <= 400 }, "\(mass) kg: \(example)")
                }
            }
        }
    }

    /// Greek yogurt carries carbohydrate of its own: the starch gives way, not the protein.
    @Test func everyMainMealExampleStaysInsideTheProteinRangeOfTheCard() {
        let steps = stride(from: RecoveryNutrition.manualMassRange.lowerBound,
                           through: RecoveryNutrition.manualMassRange.upperBound, by: RecoveryNutrition.massStepKg)
        for kg in steps {
            let mass = Double(kg)
            let range = RecoveryNutrition.proteinPerMeal(mass)
            for vegetarian in [false, true] {
                for c in contexts(mass: mass, vegetarian: vegetarian) {
                    let examples = RecoveryNutrition.advice(c, calendar: calendar).examples
                    for example in examples where example.role == .meal || example.role == .alternative {
                        #expect(range.contains(example.protein), "\(kg) kg, vegetarian \(vegetarian): \(example)")
                    }
                }
            }
        }
        let evening = RecoveryNutrition.advice(contexts(mass: 75, vegetarian: true)[1], calendar: calendar)
        #expect(evening.examples.first { $0.role == .meal }?.portions == [Portion(.rice, 260), Portion(.greekYogurt, 190)])
    }

    @Test func everyCombinationOfAStarchAndAVegetarianProteinFoodKeepsTheCaps() {
        for mass in stride(from: 35.0, through: 130, by: 5) {
            let carbs = RecoveryNutrition.mealCarbsPerKg * mass
            let protein = RecoveryNutrition.proteinPerKgMid * mass
            let about = RecoveryNutrition.aboutCap(RecoveryNutrition.round5(carbs))
            let proteinTop = RecoveryNutrition.proteinPerMeal(mass).upperBound
            for starch in [Food.rice, .pasta, .potatoes] {
                for plant in [Food.eggs, .greekYogurt] {
                    let example = MealExamples.meal(starch, protein: plant, carbs: carbs, protein: protein, carbsCap: about,
                                                    proteinCap: proteinTop)
                    #expect(example.carbs <= about && example.protein <= proteinTop, "\(mass) kg \(starch) \(plant): \(example)")
                    #expect(example.portions.allSatisfy { $0.amount > 0 && ($0.food.countsPieces || $0.amount % 10 == 0) }, "\(example)")
                }
            }
        }
    }

    @Test func theProteinLineWithoutBodyMassAndTheWhyTableLeaveOutMeatToo() throws {
        let c = context(start: 9, minutes: 90, next: timed(18, day: 3), mass: nil, vegetarian: true)
        let advice = RecoveryNutrition.advice(c, calendar: calendar)
        #expect(advice.examples.isEmpty)
        for language in AppLanguage.allCases {
            let s = L10n.nutrition(language)
            let chicken = s.portion(.chicken, 80).replacingOccurrences(of: "80", with: "").trimmingCharacters(in: .whitespaces)
            let lines = s.card(advice, language: language).rows.flatMap(\.lines) + s.why(advice, language: language).flatMap(\.lines)
            #expect(!lines.contains { $0.contains(chicken) }, "\(language)")
            let yogurt = s.portion(.greekYogurt, MealExamples.proteinPortions(25, vegetarian: true)[1].amount)
            #expect(lines.contains { $0.contains(yogurt) }, "\(language)")
        }
        #expect(MealExamples.proteinPortions(25, vegetarian: false).first?.food == .chicken)
    }

    @Test func theCardNeverMentionsBeingVegetarian() {
        let words = ["vegetarian", "vegetarián", "vegetarisch", "végétarien", "vegetarian", "wegetarian"]
        for language in AppLanguage.allCases {
            let s = L10n.nutrition(language)
            for mass in [nil, 75.0] as [Double?] {
                for c in contexts(mass: mass, vegetarian: true) {
                    let advice = RecoveryNutrition.advice(c, calendar: calendar)
                    for line in s.card(advice, language: language).rows.flatMap(\.lines) {
                        #expect(!words.contains { line.localizedCaseInsensitiveContains($0) }, "\(language): \(line)")
                    }
                }
            }
        }
    }

    // MARK: Nothing leaves the phone

    @Test func theSwitchGoesOnlyIntoThePlayersOwnBackup() throws {
        var settings = AppSettings()
        settings.onboardingDone = true
        settings.nutrition.vegetarianExamples = true
        let now = Date(timeIntervalSince1970: 1_795_870_800)
        let backup = try BackupArchive.encode(BackupContents(createdAt: now, appVersion: "0.1.0", settings: settings))
        #expect(String(decoding: backup, as: UTF8.self).contains("vegetarianExamples"))
        let (restored, _) = try BackupArchive.decode(backup)
        #expect(restored.settings?.nutrition.vegetarianExamples == true)
        let merged = BackupMerge.merge(restored, existingSessionIDs: [], settings: AppSettings(), wellness: [], morningHRV: [],
                                       fixtures: [], warmUps: [], settingsChoice: .replace)
        #expect(merged.settings.nutrition.vegetarianExamples)
    }

    @Test func theWatchTheCommunityAndTheSharedRecordingCarryNothingOfIt() throws {
        var settings = AppSettings()
        settings.onboardingDone = true
        settings.club = "TJ Sokol"
        settings.nutrition.vegetarianExamples = true
        let sent = WatchSettings(settings: settings, maxHeartRate: 190)
        let watch = String(decoding: try JSONEncoder().encode(sent), as: UTF8.self)
        let context = try sent.context().map { "\($0.key)=\($0.value)" }.joined()
        #expect(!watch.localizedCaseInsensitiveContains("vegetarian") && !context.localizedCaseInsensitiveContains("vegetarian"))

        let profile = PlayerShareProfile(handle: "#Martin", country: "CZ", competition: "A", club: "B", position: .midfielder)
        let shared = String(decoding: try JSONEncoder().encode(profile.updated(from: settings)), as: UTF8.self)
        #expect(!shared.localizedCaseInsensitiveContains("vegetarian"))

        let record = DemoData.library(now: Date(timeIntervalSince1970: 1_795_870_800))[0]
        let analysis = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
        let summary = SessionSummary(record: record, analysis: analysis)
        #expect(!String(decoding: try JSONEncoder().encode(summary), as: UTF8.self).localizedCaseInsensitiveContains("vegetarian"))
        #expect(!String(decoding: try SessionCodec.encode(record.forSharing), as: UTF8.self).localizedCaseInsensitiveContains("vegetarian"))
    }

    // MARK: The texts

    @Test func theSwitchTextsExistInEverySixLanguagesAndNameNoHealthClaim() {
        var seen = Set<String>()
        for language in AppLanguage.allCases {
            let s = L10n.nutrition(language)
            #expect(!s.vegetarianToggle.isEmpty && !s.vegetarianFooter.isEmpty, "\(language)")
            seen.insert(s.vegetarianToggle)
            for text in [s.vegetarianToggle, s.vegetarianFooter] {
                #expect(!text.contains("%") && !text.contains(" g ") && !text.contains("mg"), "\(language): \(text)")
            }
            if language == .fr { #expect(!s.vegetarianFooter.contains("vous")) }
        }
        #expect(seen.count == AppLanguage.allCases.count)
    }
}
