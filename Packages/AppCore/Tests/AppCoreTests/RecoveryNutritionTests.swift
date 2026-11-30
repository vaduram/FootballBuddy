@testable import AppCore
import Foundation
import Testing

/// The after-training card (docs/research/NUTRITION.md 3.1–3.5): every rule, the document's
/// examples A–C, the under-18 and no-body-mass modes, and where the card shows. Optional values
/// are compared with named constants (the Windows compiler trips over literals there).
struct RecoveryNutritionTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 2026-11-28 00:00 UTC, a Saturday.
    private let saturday = Date(timeIntervalSince1970: 1_795_824_000)
    private let scale = HealthSource(id: "com.example.scale", name: "Scale", isAppleWatch: false)

    private func at(_ hours: Double, day: Int = 0) -> Date {
        saturday.addingTimeInterval(Double(day) * 86_400 + hours * 3600)
    }

    private func context(kind: SessionKind = .training, start: Double, minutes: Double, day: Int = 0,
                         next: UpcomingSession? = nil, mass: Double? = 75, effort: Double? = 6) -> RecoveryContext {
        RecoveryContext(sessionID: UUID(), kind: kind, start: at(start, day: day),
                        end: at(start, day: day).addingTimeInterval(minutes * 60), activeSeconds: minutes * 60, effort: effort,
                        matchMinutesToday: kind == .match ? Int(minutes) : nil, next: next, bodyMassKg: mass,
                        massSource: mass == nil ? nil : .manual, bodyTrackingOn: false)
    }

    private func timed(_ hours: Double, day: Int, match: Bool = false) -> UpcomingSession {
        UpcomingSession(date: at(hours, day: day), timeKnown: true, isMatch: match)
    }

    private func loss(_ kg: Double, pre: Double = 75) -> SweatLoss {
        SweatLoss(sessionID: UUID(), before: BodyReading(metric: .mass, date: at(14), value: pre, source: scale),
                  after: BodyReading(metric: .mass, date: at(17), value: pre - kg, source: scale))
    }

    private func summary(start: Date, minutes: Double, kind: SessionKind = .training) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: start)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                        context: AnalysisContext(currentYear: 2026)))
    }

    private func english(_ advice: RecoveryAdvice) -> RecoveryCardText {
        L10n.nutrition(.en).card(advice, language: .en)
    }

    private func lines(_ text: RecoveryCardText, _ kind: RecoveryCardText.Row.Kind) -> [String] {
        text.row(kind)?.lines ?? []
    }

    private func first(_ text: RecoveryCardText, _ kind: RecoveryCardText.Row.Kind) -> String {
        lines(text, kind).first ?? ""
    }

    private func last(_ text: RecoveryCardText, _ kind: RecoveryCardText.Row.Kind) -> String {
        lines(text, kind).last ?? ""
    }

    // MARK: Gap to the next session

    @Test func gapBoundariesAreEightAndTwentyFourHours() {
        let end = at(10)
        func gap(_ minutes: Double) -> RecoveryGap {
            RecoveryNutrition.gap(end: end, next: UpcomingSession(date: end.addingTimeInterval(minutes * 60), timeKnown: true,
                                                                  isMatch: false), calendar: calendar)
        }

        #expect(gap(7 * 60 + 59) == .quick(hours: 8))
        #expect(gap(8 * 60) == .again(hours: 8, tomorrow: false, morning: false))
        #expect(gap(23 * 60 + 59) == .again(hours: 24, tomorrow: true, morning: true))
        #expect(gap(24 * 60) == .later(days: 1))
        #expect(RecoveryNutrition.gap(end: end, next: nil, calendar: calendar) == .later(days: nil))
    }

    @Test func aSessionKnownOnlyByItsDayCountsByTheCalendarDay() {
        let tomorrow = UpcomingSession(date: calendar.startOfDay(for: at(0, day: 1)), timeKnown: false, isMatch: false)
        let inThreeDays = UpcomingSession(date: calendar.startOfDay(for: at(0, day: 3)), timeKnown: false, isMatch: false)

        #expect(RecoveryNutrition.gap(end: at(20), next: tomorrow, calendar: calendar) == .again(hours: 0, tomorrow: true, morning: false))
        #expect(RecoveryNutrition.gap(end: at(20), next: inThreeDays, calendar: calendar) == .later(days: 3))
    }

    // MARK: Example A: 75 kg, 90-minute match, training in 2 days

    @Test func exampleAAfterAMatchWithTrainingInTwoDays() throws {
        var c = context(kind: .match, start: 15, minutes: 90, next: timed(18, day: 2))
        c.temperatureC = 22

        let advice = RecoveryNutrition.advice(c, calendar: calendar)

        let daily = try #require(advice.daily)
        let grams = try #require(daily.grams)
        let firstMeal = try #require(daily.firstMeal)
        #expect(advice.gap == .later(days: 2))
        #expect(advice.carbs == .daily)
        #expect(daily.days == .todayAndTomorrow)
        #expect(grams == 450...600)
        #expect(firstMeal == 75)
        #expect(advice.protein == .grams(perMeal: 25...30, perDay: 90...120))
        #expect(advice.fluid == .typical(litres: 0.8...2.3, minutes: 90, weather: .neutral))
        #expect(advice.alcohol)
        #expect(!advice.caffeineBeforeSleep)

        let text = english(advice)
        let headline = try #require(text.headline)
        #expect(text.title == "After the match")
        #expect(headline == "Next session in 2 days")
        #expect(lines(text, .carbs) == ["Today and tomorrow about 450–600 g a day.", "Start within 2 hours with a meal of about 75 g."])
        #expect(lines(text, .protein) == ["25–30 g in each of 3–4 meals a day, about 90–120 g in total. One of the meals shortly before bed."])
        #expect(first(text, .fluid) == "In 90 minutes players usually sweat 0.8–2.3 L.")
        #expect(!lines(text, .alcohol).isEmpty)
        #expect(!lines(text, .salt).isEmpty)
        let czech = L10n.nutrition(.cs).card(advice, language: .cs)
        #expect(first(czech, .carbs) == "Dnes i zítra asi 450–600 g za den.")
        #expect(first(czech, .fluid) == "Za 90 minut hráči obvykle vypotí 0,8–2,3 l.")
    }

    @Test func exampleAWithAWeighInDrinksOnePointFiveToOnePointEightLitres() {
        var c = context(kind: .match, start: 15, minutes: 90, next: timed(18, day: 2))
        c.weighIn = loss(1.2)

        let advice = RecoveryNutrition.advice(c, calendar: calendar)
        let fluid = lines(english(advice), .fluid)

        guard case .weighed(_, let showsKilograms) = advice.fluid else {
            Issue.record("expected the weigh-in")
            return
        }
        #expect(showsKilograms)
        #expect(fluid.contains { $0.contains("1.5–1.8 L") })
        #expect(fluid.contains { $0.contains("1.2 kg lighter") })
    }

    @Test func exampleAFoodExamplesAddUpFromTheRoundedPortions() throws {
        let advice = RecoveryNutrition.advice(context(kind: .match, start: 15, minutes: 90, next: timed(18, day: 2)), calendar: calendar)

        let meal = try #require(advice.examples.first { $0.role == .meal })
        let light = try #require(advice.examples.first { $0.role == .light })
        #expect(meal.portions == [Portion(.pasta, 240), Portion(.chicken, 40)])
        #expect(meal.carbs == 74)
        #expect(meal.protein == 26)
        #expect(light.portions == [Portion(.milk, 500), Portion(.banana, 2)])
        let text = english(advice)
        #expect(first(text, .examples) == "240 g cooked pasta and 40 g chicken breast (74 g carbohydrate, 26 g protein)")
        #expect(last(text, .examples) == "Not hungry? 500 ml milk and 2 bananas (80 g carbohydrate, 20 g protein)")
    }

    // MARK: Example B: evening training, morning session next day

    @Test func exampleBEveningTrainingWithAMorningSession() throws {
        var c = context(start: 19, minutes: 90, day: 3, next: timed(7, day: 4), effort: 7)
        c.temperatureC = 12
        c.bedtime = at(23, day: 3)

        let advice = RecoveryNutrition.advice(c, calendar: calendar)

        let breakfastCarbs = try #require(advice.breakfastCarbs)
        #expect(advice.gap == .again(hours: 11, tomorrow: true, morning: true))
        #expect(advice.carbs == .meal(carbs: 75, protein: 25...30))
        #expect(advice.breakfast)
        #expect(breakfastCarbs == 75)
        #expect(advice.daily == nil)
        #expect(advice.fluid == .typical(litres: 0.8...2.3, minutes: 90, weather: .cool))
        #expect(advice.caffeineBeforeSleep)
        #expect(!advice.alcohol)
        #expect(advice.examples.map(\.role) == [.meal, .alternative, .breakfast])

        let text = english(advice)
        let headline = try #require(text.headline)
        #expect(headline == "Next session tomorrow morning")
        #expect(lines(text, .meal) == ["A meal with about 75 g carbohydrate and 25–30 g protein."])
        #expect(lines(text, .breakfast) == ["1–2 hours before training, a light breakfast with about 75 g carbohydrate."])
        #expect(first(text, .fluid) == "In 90 minutes players usually sweat 0.8–2.3 L. That holds even in cool weather.")
        #expect(!lines(text, .sleep).isEmpty)
        let breakfast = try #require(advice.examples.first { $0.role == .breakfast })
        #expect(breakfast.portions == [Portion(.oats, 50), Portion(.milk, 300), Portion(.banana, 1)])
        #expect(breakfast.carbs == 76)
        #expect(breakfast.protein == 18)
    }

    @Test func caffeineSentenceOnlyWithinNineHoursOfBedtime() {
        var early = context(start: 10, minutes: 60, next: timed(18, day: 2))
        early.bedtime = at(23)
        var late = early
        late.bedtime = at(19.9)

        #expect(!RecoveryNutrition.advice(early, calendar: calendar).caffeineBeforeSleep)
        #expect(RecoveryNutrition.advice(late, calendar: calendar).caffeineBeforeSleep)
    }

    // MARK: Example C: two sessions a day

    @Test func exampleCThreeHoursToTheNextSession() throws {
        let advice = RecoveryNutrition.advice(context(start: 9, minutes: 90, next: timed(13.5, day: 0)), calendar: calendar)

        #expect(advice.gap == .quick(hours: 3))
        #expect(advice.carbs == .hourly(perHour: 75...90, untilNext: true, alternative: 60, alternativeProtein: 15...30))
        let hourly = try #require(advice.examples.first)
        #expect(hourly.portions == [Portion(.milk, 500), Portion(.banana, 1), Portion(.bread, 40)])
        #expect(hourly.carbs == 72)
        #expect(hourly.protein == 22)
        let text = english(advice)
        let headline = try #require(text.headline)
        #expect(headline == "Next session in about 3 hours")
        #expect(lines(text, .carbs) == ["About 75–90 g every hour until your next session, in small snacks.",
                                        "Too much to eat? 60 g carbohydrate with 15–30 g protein an hour works too."])
    }

    @Test func aGapOverFourHoursRefuelsForFourHoursOnly() {
        let advice = RecoveryNutrition.advice(context(start: 8, minutes: 60, next: timed(16, day: 0)), calendar: calendar)

        guard case .hourly(_, let untilNext, _, _) = advice.carbs else {
            Issue.record("expected hourly refuelling")
            return
        }
        #expect(!untilNext)
    }

    // MARK: Day bands

    @Test func dayAfterTheMatchNeedsSixtyMinutesPlayed() throws {
        var short = context(kind: .match, start: 15, minutes: 90, next: timed(18, day: 3))
        short.matchMinutesToday = 59
        var full = short
        full.matchMinutesToday = 60

        let daily = try #require(RecoveryNutrition.advice(short, calendar: calendar).daily)
        #expect(!RecoveryNutrition.tomorrowHeavy(short))
        #expect(RecoveryNutrition.tomorrowHeavy(full))
        #expect(daily.days == .today)
    }

    @Test func trainingDayClassFollowsEffortAndDuration() {
        #expect(RecoveryNutrition.today(context(start: 18, minutes: 75, effort: 6)) == .moderate)
        #expect(RecoveryNutrition.today(context(start: 18, minutes: 75, effort: 4)) == .light)
        #expect(RecoveryNutrition.today(context(start: 18, minutes: 40, effort: 8)) == .light)
        #expect(RecoveryNutrition.today(context(start: 18, minutes: 60, effort: nil)) == .moderate)
        var double = context(start: 18, minutes: 40, effort: 3)
        double.sessionsToday = 2
        #expect(RecoveryNutrition.today(double) == .heavy)
        var dayBefore = context(start: 18, minutes: 40, effort: 3)
        dayBefore.matchTomorrow = true
        #expect(RecoveryNutrition.today(dayBefore) == .heavy)
    }

    @Test func ordinaryDaysShowNoDailyTotal() {
        let advice = RecoveryNutrition.advice(context(start: 18, minutes: 75, next: timed(18, day: 3)), calendar: calendar)

        #expect(advice.daily == nil)
        #expect(advice.carbs == .usualMeals(.third))
    }

    @Test func theDayBeforeAMatchDayShowsTomorrowsBand() throws {
        var c = context(start: 18, minutes: 75, next: timed(18, day: 3))
        c.matchInTwoDays = true

        let daily = try #require(RecoveryNutrition.advice(c, calendar: calendar).daily)
        let grams = try #require(daily.grams)

        #expect(daily.days == .tomorrow)
        #expect(grams == 450...600)
    }

    // MARK: Without body mass and under 18

    @Test func withoutBodyMassTheCardUsesThePlateAndAbsoluteProtein() throws {
        let advice = RecoveryNutrition.advice(context(kind: .match, start: 15, minutes: 90, next: timed(18, day: 2), mass: nil),
                                              calendar: calendar)

        let daily = try #require(advice.daily)
        #expect(daily.grams == nil)
        #expect(advice.protein == .gramsWithoutMass(perMeal: 20...30))
        #expect(advice.examples.isEmpty)
        #expect(!advice.usesMass)
        let text = english(advice)
        #expect(lines(text, .carbs) == ["Today and tomorrow: starchy food (rice, pasta, potatoes or bread) on about half of the plate at each meal."])
        #expect(first(text, .protein).hasSuffix("About 25 g is 80 g chicken breast, 4 eggs or 250 g Greek yogurt."))
        #expect(text.footer.hasPrefix("From UEFA (2021) and ACSM (2016) guidance. "))
    }

    @Test func plateShareFollowsTheDay() {
        let light = RecoveryNutrition.advice(context(start: 18, minutes: 30, next: timed(18, day: 3), mass: nil), calendar: calendar)
        let next = RecoveryNutrition.advice(context(start: 7, minutes: 75, next: timed(18, day: 0), mass: nil), calendar: calendar)

        #expect(light.carbs == .usualMeals(.quarter))
        #expect(next.carbs == .mealPlate(.third))
    }

    @Test func underEighteenGetsNoPerKilogramAmountsAlcoholOrCaffeine() {
        let c = RecoveryContext(sessionID: UUID(), kind: .match, start: at(15), end: at(16.5), activeSeconds: 5400,
                                matchMinutesToday: 90, next: timed(18, day: 2), weighIn: loss(1.2),
                                ownLossPerHour: 0.6...0.9, bodyMassKg: 60, massSource: .manual, isMinor: true,
                                bedtime: at(21), alcoholNote: true, massCheckDue: true)

        let advice = RecoveryNutrition.advice(c, calendar: calendar)

        #expect(!advice.usesMass)
        #expect(advice.protein == .everyMeal)
        #expect(!advice.alcohol)
        #expect(!advice.caffeineBeforeSleep)
        #expect(!advice.massCheckDue)
        #expect(advice.examples.isEmpty)
        guard case .weighed(_, let showsKilograms) = advice.fluid else {
            Issue.record("expected the weigh-in")
            return
        }
        #expect(!showsKilograms)
        for language in AppLanguage.allCases {
            let text = L10n.nutrition(language).card(advice, language: language).allText
            #expect(!text.contains("/kg"), "\(language): \(text)")
            #expect(!text.contains(" kg"), "\(language): \(text)")
            #expect(!text.contains(" g "), "\(language): \(text)")
        }
    }

    @Test func noAlcoholRowWhenSwitchedOffOrAfterTraining() {
        var match = context(kind: .match, start: 15, minutes: 90, next: timed(18, day: 2))
        match.alcoholNote = false
        let training = context(start: 18, minutes: 90, next: timed(18, day: 2))

        #expect(!RecoveryNutrition.advice(match, calendar: calendar).alcohol)
        #expect(!RecoveryNutrition.advice(training, calendar: calendar).alcohol)
    }

    @Test func theCardNeverPrintsTheBodyMass() {
        for mass in stride(from: 50.0, through: 110, by: 5) {
            let advice = RecoveryNutrition.advice(context(kind: .match, start: 15, minutes: 90, next: timed(18, day: 2), mass: mass),
                                                  calendar: calendar)
            for language in AppLanguage.allCases {
                let text = L10n.nutrition(language).card(advice, language: language).allText
                #expect(!text.contains("\(Int(mass)) kg"), "\(language) \(mass): \(text)")
            }
        }
    }

    // MARK: Fluids

    @Test func feltHeatAddsTheHeatSentence() {
        var hot = context(start: 15, minutes: 60, next: timed(18, day: 2))
        hot.temperatureC = 25
        var mild = hot
        mild.temperatureC = 24
        var unknown = hot
        unknown.temperatureC = nil

        #expect(RecoveryNutrition.advice(hot, calendar: calendar).fluid == .typical(litres: 0.5...1.5, minutes: 60, weather: .hot))
        #expect(RecoveryNutrition.advice(mild, calendar: calendar).fluid == .typical(litres: 0.5...1.5, minutes: 60, weather: .neutral))
        #expect(RecoveryNutrition.advice(unknown, calendar: calendar).fluid == .typical(litres: 0.5...1.5, minutes: 60, weather: .neutral))
    }

    @Test func withoutWeighingTheCardInvitesAWeighIn() {
        var off = context(start: 15, minutes: 60, next: timed(18, day: 2))
        var on = off
        on.bodyTrackingOn = true
        off.bodyTrackingOn = false

        let invite = last(english(RecoveryNutrition.advice(off, calendar: calendar)), .fluid)
        let plain = last(english(RecoveryNutrition.advice(on, calendar: calendar)), .fluid)

        #expect(invite.contains("Settings → Body measurements"))
        #expect(plain == "How much you lose shows when you weigh yourself before and after a session.")
    }

    @Test func ownLossReplacesTheTypicalRangeAndDrinksOnlyWithinADay() {
        var soon = context(start: 18, minutes: 90, next: timed(10, day: 1))
        soon.ownLossPerHour = 0.6...0.9
        var later = soon
        later.next = timed(18, day: 3)

        #expect(RecoveryNutrition.advice(soon, calendar: calendar).fluid == .ownLoss(litres: 0.9...1.4, drink: 1.1...2.1))
        #expect(RecoveryNutrition.advice(later, calendar: calendar).fluid == .ownLoss(litres: 0.9...1.4, drink: nil))
    }

    @Test func ownLossNeedsThreeWeighedSessionsAndTakesTheQuartiles() throws {
        let sessions = [-10, -5, -2].map { summary(start: at(18, day: $0), minutes: 60) }
        var readings: [BodyReading] = []
        for (session, kg) in zip(sessions, [0.6, 0.8, 1.2]) {
            readings.append(BodyReading(metric: .mass, date: session.startDate.addingTimeInterval(-1800), value: 76, source: scale))
            readings.append(BodyReading(metric: .mass, date: session.startDate.addingTimeInterval(3600 + 900), value: 76 - kg, source: scale))
        }

        let two = RecoveryNutrition.ownLossPerHour(sessions: Array(sessions.prefix(2)), readings: readings, choice: .automatic,
                                                   calendar: calendar)
        let three = try #require(RecoveryNutrition.ownLossPerHour(sessions: sessions, readings: readings, choice: .automatic,
                                                                  calendar: calendar))
        let excluded = RecoveryNutrition.ownLossPerHour(sessions: sessions, readings: readings, choice: .automatic,
                                                        excluding: sessions[0].id, calendar: calendar)

        #expect(two == nil)
        #expect(excluded == nil)
        #expect(three.weighIns == 3)
        #expect(abs(three.litresPerHour.lowerBound - 0.7) < 1e-9)
        #expect(abs(three.litresPerHour.upperBound - 1.0) < 1e-9)
    }

    // MARK: Body mass

    @Test func bodyMassComesFromTheScaleThenTheManualBandRoundedToFiveKilos() throws {
        var settings = AppSettings()
        settings.birthYear = 1992
        settings.nutrition.approximateMassKg = 80
        let now = at(12)
        let week = [72.0, 72.4, 72.6].enumerated().map { i, value in
            BodyReading(metric: .mass, date: at(7, day: -i), value: value, source: scale)
        }
        let old = [BodyReading(metric: .mass, date: at(7, day: -20), value: 77.6, source: scale)]
        let stale = [BodyReading(metric: .mass, date: at(7, day: -40), value: 90, source: scale)]

        let manualOnly = try #require(RecoveryNutrition.bodyMass(settings: settings, readings: week, now: now, calendar: calendar))
        settings.body.enabled = true
        let mean = try #require(RecoveryNutrition.bodyMass(settings: settings, readings: week, now: now, calendar: calendar))
        let recent = try #require(RecoveryNutrition.bodyMass(settings: settings, readings: old, now: now, calendar: calendar))
        let fallback = try #require(RecoveryNutrition.bodyMass(settings: settings, readings: stale, now: now, calendar: calendar))
        settings.birthYear = 2010
        let minor = RecoveryNutrition.bodyMass(settings: settings, readings: week, now: now, calendar: calendar)

        #expect(manualOnly.kg == 80)
        #expect(manualOnly.source == .manual)
        #expect(mean.kg == 70)
        #expect(mean.source == .scale)
        #expect(recent.kg == 80)
        #expect(recent.source == .scale)
        #expect(fallback.kg == 80)
        #expect(fallback.source == .manual)
        #expect(minor == nil)
    }

    @Test func roundingFollowsTheDocument() {
        #expect(RecoveryNutrition.roundedMass(72.4) == 70)
        #expect(RecoveryNutrition.roundedMass(72.5) == 75)
        #expect(RecoveryNutrition.round5(22.5) == 25)
        #expect(RecoveryNutrition.round5(22.4) == 20)
        #expect(RecoveryNutrition.round25(437.5) == 450)
        #expect(RecoveryNutrition.round1(0.75) == 0.8)
        #expect(RecoveryNutrition.round1(2.25) == 2.3)
    }

    @Test func aManualBandAsksForACheckAfterThreeMonths() {
        var settings = AppSettings()
        settings.birthYear = 1992
        settings.nutrition.approximateMassKg = 75
        settings.nutrition.approximateMassSetAt = at(0, day: -100)
        let window = BodySessionWindow(id: UUID(), start: at(15), end: at(16.5))
        func context(_ settings: AppSettings) -> RecoveryContext {
            RecoveryNutrition.context(window: window, kind: .training, activeSeconds: 5400, effort: 6, minutesPlayed: nil,
                                      temperatureC: nil, sessions: [], schedule: WeeklySchedule(sessions: []), fixtures: [],
                                      manualNextMatch: nil, readings: [], settings: settings, bedtime: nil, now: at(17),
                                      calendar: calendar)
        }

        let due = context(settings)
        settings.nutrition.approximateMassSetAt = at(0, day: -10)
        let fresh = context(settings)

        #expect(due.massCheckDue)
        #expect(!fresh.massCheckDue)
        #expect(english(RecoveryNutrition.advice(due, calendar: calendar)).note != nil)
    }

    @Test func contextCountsMatchesAndSessionsAroundTheDay() {
        var settings = AppSettings()
        settings.birthYear = 1992
        let morning = summary(start: at(9), minutes: 60)
        let window = BodySessionWindow(id: UUID(), start: at(18), end: at(19.5))
        let fixture = AppCore.Fixture(kickoff: at(15, day: 2), opponent: "FK Dubina", isHome: true)
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 1, startMinutes: 10 * 60)])

        let c = RecoveryNutrition.context(window: window, kind: .training, activeSeconds: 5400, effort: 6, minutesPlayed: nil,
                                          temperatureC: nil, sessions: [morning], schedule: schedule, fixtures: [fixture],
                                          manualNextMatch: nil, readings: [], settings: settings, bedtime: nil, now: at(20),
                                          calendar: calendar)

        let sunday = at(10, day: 1)
        #expect(c.sessionsToday == 2)
        #expect(c.sessionsTomorrow == 1)
        #expect(c.matchInTwoDays)
        #expect(!c.matchTomorrow)
        #expect(c.next == UpcomingSession(date: sunday, timeKnown: true, isMatch: false))
    }

    // MARK: The next session

    @Test func nextSessionComesFromScheduleFixturesAndRecordings() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 2, startMinutes: 18 * 60), TeamSession(weekday: 4, startMinutes: nil)])
        let fixture = AppCore.Fixture(kickoff: at(15, day: 7), opponent: "FK Dubina", isHome: true)
        let end = at(16.75)

        let next = RecoveryNutrition.nextSession(after: end, excluding: UUID(), sessions: [], schedule: schedule, fixtures: [fixture],
                                                 manualMatch: nil, calendar: calendar)
        let afterMonday = RecoveryNutrition.nextSession(after: at(20, day: 2), excluding: UUID(), sessions: [], schedule: schedule,
                                                        fixtures: [fixture], manualMatch: nil, calendar: calendar)
        let recorded = summary(start: at(10, day: 1), minutes: 60)
        let history = RecoveryNutrition.nextSession(after: end, excluding: UUID(), sessions: [recorded], schedule: schedule,
                                                    fixtures: [fixture], manualMatch: nil, calendar: calendar)

        let monday = UpcomingSession(date: at(18, day: 2), timeKnown: true, isMatch: false)
        let wednesday = UpcomingSession(date: calendar.startOfDay(for: at(0, day: 4)), timeKnown: false, isMatch: false)
        let sunday = UpcomingSession(date: at(10, day: 1), timeKnown: true, isMatch: false)
        #expect(next == monday)
        #expect(afterMonday == wednesday)
        #expect(history == sunday)
    }

    @Test func aWeeklySessionWithoutATimeIsIgnoredOnTheSameDay() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 7, startMinutes: nil)])

        let next = RecoveryNutrition.nextSession(after: at(10), excluding: UUID(), sessions: [], schedule: schedule, fixtures: [],
                                                 manualMatch: nil, calendar: calendar)

        let nextSaturday = calendar.startOfDay(for: at(0, day: 7))
        #expect(next?.date == nextSaturday)
    }

    // MARK: Where the card shows

    @Test func todayKeepsTheCardUntilMidnightOrAfterAnEveningSessionUntilMorning() {
        #expect(RecoveryNutrition.todayVisibleUntil(end: at(16.75), calendar: calendar) == at(0, day: 1))
        #expect(RecoveryNutrition.todayVisibleUntil(end: at(20.5), calendar: calendar) == at(11, day: 1))
        #expect(RecoveryNutrition.showsOnSummary(end: at(10), now: at(10, day: 2)))
        #expect(!RecoveryNutrition.showsOnSummary(end: at(10), now: at(10.1, day: 2)))
    }

    @Test func theDismissedCardStaysClosed() {
        let session = summary(start: at(18), minutes: 90)
        var settings = NutritionSettings()

        let shown = RecoveryNutrition.todaySession([session], settings: settings, now: at(23), calendar: calendar)
        let nextMorning = RecoveryNutrition.todaySession([session], settings: settings, now: at(10.9, day: 1), calendar: calendar)
        let noon = RecoveryNutrition.todaySession([session], settings: settings, now: at(11, day: 1), calendar: calendar)
        settings.dismissedSessionID = session.id
        let dismissed = RecoveryNutrition.todaySession([session], settings: settings, now: at(23), calendar: calendar)
        settings = NutritionSettings()
        settings.enabled = false
        let off = RecoveryNutrition.todaySession([session], settings: settings, now: at(23), calendar: calendar)

        let id = session.id
        #expect(shown?.id == id)
        #expect(nextMorning?.id == id)
        #expect(noon == nil)
        #expect(dismissed == nil)
        #expect(off == nil)
    }

    // MARK: Settings and backups

    @Test func settingsWithoutTheNutritionBlockGetTheDefaults() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        let odd = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"nutrition":{"enabled":"yes","approximateMassKg":75}}"#.utf8))

        let seventyFive = 75
        #expect(old.nutrition == NutritionSettings())
        #expect(odd.nutrition.enabled)
        #expect(odd.nutrition.approximateMassKg == seventyFive)
    }

    @Test func backupsCarryTheApproximateMassOnlyWhenIncluded() {
        var settings = AppSettings()
        settings.nutrition.approximateMassKg = 75
        settings.nutrition.approximateMassSetAt = at(0)

        let stripped = settings.withoutNutritionMassUnlessIncluded()
        settings.nutrition.massInBackups = true
        let kept = settings.withoutNutritionMassUnlessIncluded()

        let seventyFive = 75
        #expect(stripped.nutrition.approximateMassKg == nil)
        #expect(stripped.nutrition.approximateMassSetAt == nil)
        #expect(kept.nutrition.approximateMassKg == seventyFive)
    }

    // MARK: Food tables

    @Test func whatOneHundredGramsOfCarbohydrateAndTwentyFiveOfProteinLookLike() {
        #expect(MealExamples.carbohydrateTable() == [Portion(.rice, 355), Portion(.pasta, 325), Portion(.potatoes, 500),
                                                      Portion(.bread, 200), Portion(.oats, 150), Portion(.banana, 4)])
        #expect(MealExamples.proteinTable() == [Portion(.chicken, 80), Portion(.eggs, 4), Portion(.greekYogurt, 250), Portion(.milk, 750)])
    }

    // MARK: Drinks during the session (BODY_COMPOSITION.md 5 decision 10)

    @Test func drinksDuringTheSessionTurnTheLossIntoSweat() throws {
        var weighed = loss(1.2)
        weighed.drankLitres = 0.6

        let adult = L10n.body(.en).fluidLines(weighed, showsKilograms: true, language: .en)
        let minor = L10n.body(.en).fluidLines(weighed, showsKilograms: false, language: .en)
        let czech = L10n.body(.cs).fluidLines(weighed, showsKilograms: true, language: .cs)
        let sweat = try #require(weighed.sweatLitres)
        let drink = try #require(weighed.fluidLitres)

        #expect(abs(sweat - 1.8) < 1e-9)
        #expect(abs(drink.lowerBound - 1.5) < 1e-9 && abs(drink.upperBound - 1.8) < 1e-9)
        #expect(adult.contains("Sweat in the session: about 1.8 L (drunk during it: 0.6 L)."))
        #expect(czech.contains("Pot během jednotky: asi 1,8 l (během ní vypito 0,6 l)."))
        #expect(!minor.contains { $0.hasPrefix("Sweat") })
    }

    @Test func theWeighInPicksUpTheDrinksFromTheDetails() throws {
        var record = SessionRecord(kind: .training, startDate: at(18))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 3600)]
        record.details.drankLitres = 0.5
        let readings = [BodyReading(metric: .mass, date: at(17.5), value: 76, source: scale),
                        BodyReading(metric: .mass, date: at(19.25), value: 75, source: scale)]

        let fromRecord = try #require(Hydration.sweatLoss(record.bodySessionWindow, readings: readings, choice: .automatic,
                                                          calendar: calendar))
        let summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                               context: AnalysisContext(currentYear: 2026)))
        let fromSummary = try #require(Hydration.sweatLoss(summary.bodySessionWindow, readings: readings, choice: .automatic,
                                                           calendar: calendar))

        let half = 0.5
        #expect(fromRecord.drankLitres == half)
        #expect(fromSummary.drankLitres == half)
    }

    @Test func theDetailsSheetSavesTheDrinksOnlyWhenChanged() {
        let original = SessionDetails(name: "Training")
        var edited = original
        edited.drankLitres = 0.5
        var current = original
        current.drankLitres = 0.3

        let saved = SessionDetailsEdit.apply(original: original, edited: edited, to: original)
        let untouched = SessionDetailsEdit.apply(original: original, edited: original, to: current)

        let half = 0.5, earlier = 0.3
        #expect(saved.drankLitres == half)
        #expect(untouched.drankLitres == earlier)
    }
}
