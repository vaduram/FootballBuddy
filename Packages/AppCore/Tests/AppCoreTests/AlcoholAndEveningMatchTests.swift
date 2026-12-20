@testable import AppCore
import Foundation
import Testing

// The alcohol pattern on the next morning's heart rate and HRV, the comparison among the nights after matches, and the
// morning after an evening match. docs/research/algorithms/READINESS.md, sections 3.2 and 3.9.

private let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    c.locale = Locale(identifier: "en_US")
    return c
}()

/// Wednesday 2026-11-25 12:00 UTC
private let now = Date(timeIntervalSince1970: 1_795_608_000)
private let r = L10n.readiness(.en)

private func day(_ offset: Int, hour: Int = 0) -> Date {
    let start = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    return calendar.date(byAdding: .hour, value: hour, to: start)!
}

private func entry(_ offset: Int, total: Int = 20, alcohol: AlcoholAmount? = nil) -> WellnessEntry {
    let items = (0..<5).map { total / 5 + ($0 < total % 5 ? 1 : 0) }
    return WellnessEntry(day: day(offset), fatigue: items[0], sleepQuality: items[1], soreness: items[2], stress: items[3],
                         mood: items[4], alcohol: alcohol)
}

private func night(_ offset: Int, _ hours: Double) -> SleepNight {
    SleepNight(day: day(offset), asleepSeconds: hours * 3600)
}

private func match(_ offset: Int, hour: Int = 19) -> PlayedMatch { PlayedMatch(kickoff: day(offset, hour: hour)) }

private func habits(_ wellness: [WellnessEntry], nights: [SleepNight] = [], matches: [PlayedMatch] = [], hrv: [DailyValue] = [],
                    heart: [DailyValue] = [], language: AppLanguage = .en) -> HabitPattern {
    HabitPatterns.all(wellness: wellness, nights: nights, today: now, calendar: calendar, language: language, matches: matches,
                      morningHRV: hrv, restingHeartRate: heart).first { $0.kind == .alcohol }!
}

struct AlcoholPatternTests {
    /// Alcohol on days 3, 7, ... 31: resting heart rate about 7 bpm up and HRV 13 % lower the next morning, sleep the same.
    let drinks = Set([3, 7, 11, 15, 19, 23, 27, 31])

    var wellness: [WellnessEntry] { (1...34).map { entry(-$0, alcohol: drinks.contains($0) ? .oneOrTwo : .zero) } }
    var evenSleep: [SleepNight] { (1...34).map { night(-$0, 7.5) } }
    var hrv: [DailyValue] { (1...90).map { DailyValue(day: day(-$0), value: log(drinks.contains($0) ? 52 : 60 + Double($0 % 3))) } }
    var heart: [DailyValue] { (1...90).map { DailyValue(day: day(-$0), value: drinks.contains($0) ? 58 : 51 + Double($0 % 2)) } }

    @Test func theHeadlineIsTheNextMorningsHeartRateEvenWhenSleepLengthIsTheSame() {
        let alcohol = habits(wellness, nights: evenSleep, hrv: hrv, heart: heart)

        #expect(alcohol.metric == .morningHeartRate)
        #expect(alcohol.hasEnoughData)
        #expect(alcohol.nightsWith == 8)
        #expect(alcohol.nightsWithout == 26)
        #expect(alcohol.text.hasPrefix("Next-morning heart rate after alcohol: 7 bpm higher than without (8 mornings and 26 mornings)."))
        #expect(!alcohol.afterMatch)
    }

    @Test func hrvIsASecondLineWithoutItsOwnVerdict() throws {
        let alcohol = habits(wellness, nights: evenSleep, hrv: hrv, heart: heart)

        let line = try #require(alcohol.lines.first { $0.hasPrefix("Next-morning HRV after alcohol:") })
        #expect(line.hasSuffix("lower than without (8 mornings and 26 mornings)."))
        for text in alcohol.lines {
            #expect(!text.contains(r.patternHint) && !text.contains(L10n.plan(.en).habitSame), "\(text)")
        }
        #expect(!alcohol.lines.contains { $0.hasPrefix("Next-morning heart rate") })
        #expect(!alcohol.lines.contains(r.habitAlcoholSleepWeak))
        #expect(alcohol.lines.last == r.habitContextAlcohol)
    }

    @Test func aHeartRateDifferenceUnderTwoBeatsIsNoClearDifference() {
        let small = (1...90).map { DailyValue(day: day(-$0), value: drinks.contains($0) ? 52.5 : 51 + Double($0 % 2)) }

        let alcohol = habits(wellness, nights: evenSleep, heart: small)

        #expect(alcohol.metric == .morningHeartRate)
        #expect(alcohol.text.hasSuffix(L10n.plan(.en).habitSame))
    }

    @Test func withoutHeartRateSleepLengthIsTheFallbackAndSaysItShowsAlcoholPoorly() {
        let hours = (1...34).map { night(-$0, drinks.contains($0) ? 6.8 : 7.8) }

        let alcohol = habits(wellness, nights: hours)

        #expect(alcohol.metric == .sleepHours)
        #expect(alcohol.text.hasPrefix("Sleep: after alcohol 6 h 48 min (8 nights), without 7 h 48 min (26 nights)."))
        let lines = alcohol.lines
        #expect(lines.suffix(2) == [r.habitAlcoholSleepWeak, r.habitContextAlcohol])
    }

    @Test func tooFewHeartRateMorningsFallBackToSleep() {
        let few = (1...90).filter { $0 <= 20 }.map { DailyValue(day: day(-$0), value: drinks.contains($0) ? 58 : 51 + Double($0 % 2)) }
        let hours = (1...34).map { night(-$0, 7.5) }

        let alcohol = habits(wellness, nights: hours, heart: few)

        #expect(alcohol.metric == .sleepHours)
    }

    @Test func withoutTheWatchTheCheckInIsTheFallbackWithoutTheSleepLengthLine() {
        let alcohol = habits((1...34).map { entry(-$0, alcohol: drinks.contains($0) ? .oneOrTwo : .zero) })

        #expect(alcohol.metric == .sleepQuality)
        #expect(!alcohol.lines.contains(r.habitAlcoholSleepWeak))
    }

    @Test func theDoseSplitCarriesNoVerdictEither() {
        let light = Set([3, 9, 15, 21, 27, 33, 39, 45]), heavy = Set([5, 11, 17, 23, 29, 35, 41, 47])
        let wellness = (1...50).map { k in entry(-k, alcohol: light.contains(k) ? .oneOrTwo : heavy.contains(k) ? .threeOrMore : .zero) }
        let nights = (1...50).map { night(-$0, light.contains($0) ? 7.4 : heavy.contains($0) ? 6.4 : 8) }
        let heart = (1...100).map { DailyValue(day: day(-$0), value: light.contains($0) ? 55 : heavy.contains($0) ? 60 : 51 + Double($0 % 2)) }

        let alcohol = habits(wellness, nights: nights, heart: heart)

        #expect(alcohol.metric == .morningHeartRate)
        #expect(alcohol.lines.contains { $0.hasPrefix("Next-morning heart rate after 3 or more drinks:") })
        for text in alcohol.lines {
            #expect(!text.contains(r.patternHint) && !text.contains(L10n.plan(.en).habitSame), "\(text)")
        }
    }

    @Test func everyLanguageWritesTheNewAlcoholTexts() {
        for language in AppLanguage.allCases {
            let alcohol = habits(wellness, nights: evenSleep, hrv: hrv, heart: heart, language: language)
            #expect(alcohol.metric == .morningHeartRate)
            #expect(!alcohol.text.isEmpty)
            let fallback = habits(wellness, nights: (1...34).map { night(-$0, drinks.contains($0) ? 6.8 : 7.8) }, language: language)
            #expect(fallback.lines.contains(L10n.readiness(language).habitAlcoholSleepWeak))
        }
    }
}

struct AlcoholAfterMatchTests {
    /// A match every third day for 90 days; `drinkAfter` says on which of the mornings after them alcohol was logged.
    func season(drinkAfter: (Int) -> Bool, plainDrinks: Set<Int> = []) -> (wellness: [WellnessEntry], matches: [PlayedMatch], heart: [DailyValue]) {
        let matchDays = Array(stride(from: -2, to: -89, by: -3))
        var afterMatch = [Int: Int]()
        for (i, m) in matchDays.enumerated() { afterMatch[m + 1] = i }
        let wellness = (1...88).map { k -> WellnessEntry in
            if let i = afterMatch[-k] { return entry(-k, alcohol: drinkAfter(i) ? .oneOrTwo : .zero) }
            return entry(-k, alcohol: plainDrinks.contains(k) ? .oneOrTwo : .zero)
        }
        let heart = (1...130).map { k -> DailyValue in
            let value: Double
            if let i = afterMatch[-k] { value = drinkAfter(i) ? 59 : 52 } else { value = plainDrinks.contains(k) ? 55 : 51 + Double(k % 2) }
            return DailyValue(day: day(-k), value: value)
        }
        return (wellness, matchDays.map { match($0) }, heart)
    }

    @Test func nightsAfterAMatchWithAlcoholAreComparedWithNightsAfterAMatchWithout() {
        let s = season(drinkAfter: { $0 % 2 == 0 })

        let alcohol = habits(s.wellness, matches: s.matches, heart: s.heart)

        #expect(alcohol.afterMatch)
        #expect(alcohol.metric == .morningHeartRate)
        #expect(alcohol.nightsWith == 15)
        #expect(alcohol.nightsWithout == 14)
        #expect(alcohol.text.hasPrefix("Next-morning heart rate after a match with alcohol: 7 bpm higher than without (15 mornings and 14 mornings)."))
        #expect(alcohol.lines.first == r.habitAfterMatchOnly)
    }

    @Test func belowTheMinimumTheOtherMorningsStayAndALineSaysHowManyNightsAreMissing() {
        let s = season(drinkAfter: { $0 < 5 })

        let alcohol = habits(s.wellness, matches: s.matches, heart: s.heart)

        #expect(!alcohol.afterMatch)
        #expect(!alcohol.hasEnoughData)
        #expect(alcohol.text.hasPrefix("Not enough mornings yet: at least 8 with and 8 without (now 0 and "))
        #expect(alcohol.lines == ["Not enough mornings after matches yet: at least 8 with alcohol and 8 without (now 5 and 24)."])
    }

    /// One match a week: 90 days never hold 8 and 8 mornings after matches, so the other mornings must stay the pattern.
    @Test func aPlayerWhoDrinksAfterEveryMatchKeepsTheComparisonOfTheOtherMornings() {
        let plain = Set(stride(from: 3, through: 30, by: 3))
        let s = season(drinkAfter: { _ in true }, plainDrinks: plain)

        let alcohol = habits(s.wellness, matches: s.matches, heart: s.heart)

        #expect(!alcohol.afterMatch)
        #expect(alcohol.hasEnoughData)
        #expect(alcohol.metric == .morningHeartRate)
        #expect(alcohol.text.hasPrefix("Next-morning heart rate after alcohol:"))
        #expect(alcohol.lines.first == "Not enough mornings after matches yet: at least 8 with alcohol and 8 without (now 29 and 0).")
        #expect(!alcohol.lines.contains(r.habitAfterMatchOnly))
    }

    @Test func atTheMinimumTheComparisonIsShown() {
        let s = season(drinkAfter: { $0 < 8 })

        let alcohol = habits(s.wellness, matches: s.matches, heart: s.heart)

        #expect(alcohol.afterMatch)
        #expect(alcohol.hasEnoughData)
        #expect(alcohol.nightsWith == 8)
    }

    @Test func oneLessThanTheMinimumIsStillMissing() {
        let s = season(drinkAfter: { $0 < 7 })

        let alcohol = habits(s.wellness, matches: s.matches, heart: s.heart)

        #expect(!alcohol.afterMatch)
        #expect(!alcohol.hasEnoughData)
        #expect(alcohol.lines.first?.hasSuffix("(now 7 and 22).") == true)
    }

    @Test func whenMostAlcoholIsAwayFromMatchesTheOtherMorningsAreCompared() {
        let plain = Set(stride(from: 3, through: 30, by: 3))
        let s = season(drinkAfter: { $0 == 0 || $0 == 1 }, plainDrinks: plain)

        let alcohol = habits(s.wellness, matches: s.matches, heart: s.heart)

        #expect(!alcohol.afterMatch)
        #expect(alcohol.text.contains("after alcohol"))
        #expect(!alcohol.lines.contains(r.habitAfterMatchOnly))
    }

    @Test func aSeasonWithoutMatchesIsAsBefore() {
        let drinks = Set([3, 7, 11, 15, 19, 23, 27, 31])
        let wellness = (1...34).map { entry(-$0, alcohol: drinks.contains($0) ? .oneOrTwo : .zero) }

        let alcohol = habits(wellness, nights: (1...34).map { night(-$0, drinks.contains($0) ? 6.8 : 7.8) })

        #expect(!alcohol.afterMatch)
        #expect(alcohol.nightsWith == 8)
        #expect(alcohol.nightsWithout == 26)
    }

    @Test func everyLanguageWritesTheMissingNightsText() {
        let s = season(drinkAfter: { $0 < 5 })
        for language in AppLanguage.allCases {
            let alcohol = habits(s.wellness, matches: s.matches, heart: s.heart, language: language)
            #expect(!alcohol.afterMatch)
            #expect(alcohol.lines.first?.contains("8") == true, "\(language): \(alcohol.lines)")
            #expect(alcohol.lines == [L10n.readiness(language).habitNeedMoreAfterMatch(5, 24, 8)])
        }
    }
}

struct EveningMatchMorningTests {
    /// A calm month, then four mornings with the resting heart rate 10 bpm up and the HRV about 25 % down; a match yesterday.
    func input(kickoffHour: Int = 19, checkIn: Int = 20, alcohol: AlcoholAmount? = nil, match: Bool = true) -> ReadinessInput {
        let wellness = (1...30).map { entry(-$0, total: 20) } + [entry(0, total: checkIn, alcohol: alcohol)]
        let hrv = (8...50).map { DailyValue(day: day(-$0), value: log(60 + Double($0 % 5))) }
            + (0...3).map { DailyValue(day: day(-$0), value: log(45)) }
        let heart = (8...40).map { DailyValue(day: day(-$0), value: 50 + Double($0 % 3)) }
            + (0...3).map { DailyValue(day: day(-$0), value: 62) }
        return ReadinessInput(now: now, wellness: wellness, sleep: (0...30).map { night(-$0, 7.8) }, morningHeartRate: heart, morningHRV: hrv,
                              matches: match ? [PlayedMatch(kickoff: day(-1, hour: kickoffHour))] : [])
    }

    func component(_ id: String, _ readiness: Readiness) -> ReadinessComponent? { readiness.components.first { $0.id == id } }

    @Test func aHeartRateAndHRVDeviationAloneDoNotTurnTheLightRedAfterAnEveningMatch() throws {
        let control = ReadinessCalculator.evaluate(input(match: false), calendar: calendar, language: .en)
        let evening = ReadinessCalculator.evaluate(input(), calendar: calendar, language: .en)

        #expect(control.level == .red)
        #expect(component("restingHR", control)?.status == .deviation)
        #expect(component("hrv", control)?.status == .deviation)
        #expect(evening.level == .orange)
        #expect(component("restingHR", evening)?.status == .deviation)
        let hrv = try #require(component("hrv", evening))
        #expect(hrv.status == .expected)
        #expect(hrv.detail.hasSuffix(r.hrvExpectedAfterEveningMatch))
        #expect(hrv.findings.contains(.belowUsual))
        #expect(evening.notes.contains(r.eveningMatchExpected))
    }

    @Test func aBadQuestionnaireStillCountsAfterAnEveningMatch() {
        let evening = ReadinessCalculator.evaluate(input(checkIn: 8), calendar: calendar, language: .en)

        #expect(component("wellness", evening)?.status == .deviation)
        #expect(evening.level == .red)
    }

    @Test func aShortNightStillCountsAfterAnEveningMatch() {
        var short = input()
        short.sleep = (1...30).map { night(-$0, 7.8) } + [night(0, 5.0)]

        let evening = ReadinessCalculator.evaluate(short, calendar: calendar, language: .en)

        #expect(component("sleep", evening)?.status == .deviation)
        #expect(evening.level == .red)
    }

    @Test func anAfternoonMatchChangesNothing() {
        let afternoon = ReadinessCalculator.evaluate(input(kickoffHour: 15), calendar: calendar, language: .en)

        #expect(afternoon.level == .red)
        #expect(component("hrv", afternoon)?.status == .deviation)
        #expect(!afternoon.notes.contains(r.eveningMatchExpected))
    }

    @Test func aKickoffFromSixInTheEveningIsTheLine() {
        #expect(ReadinessCalculator.evaluate(input(kickoffHour: 18), calendar: calendar, language: .en).level == .orange)
        #expect(ReadinessCalculator.evaluate(input(kickoffHour: 17), calendar: calendar, language: .en).level == .red)
    }

    /// Package D2: alcohol logged for the evening makes the heart signs "affected" (EveningContext.swift), so they no longer
    /// decide the light; the evening-match softening above stays as it was for a morning without a mark.
    @Test func withAlcoholLoggedBothFactsAreShownAndTheHeartSignsAreAffected() {
        let evening = ReadinessCalculator.evaluate(input(alcohol: .oneOrTwo), calendar: calendar, language: .en)

        #expect(evening.level == .green)
        #expect(component("hrv", evening)?.affected == true)
        #expect(component("restingHR", evening)?.affected == true)
        #expect(evening.notes.contains(r.eveningMatchWithAlcohol))
        #expect(!evening.notes.contains(r.eveningMatchExpected))
    }

    @Test func withNoAlcoholLoggedTheMatchSentenceStands() {
        let evening = ReadinessCalculator.evaluate(input(alcohol: AlcoholAmount.zero), calendar: calendar, language: .en)

        #expect(evening.level == .orange)
        #expect(evening.notes.contains(r.eveningMatchExpected))
    }

    @Test func theSentenceShowsEvenWhenTheNumbersAreInTheUsualRange() {
        let calm = ReadinessInput(now: now, wellness: (1...30).map { entry(-$0) } + [entry(0)], sleep: (0...30).map { night(-$0, 7.8) },
                                  matches: [PlayedMatch(kickoff: day(-1, hour: 20))])

        let evening = ReadinessCalculator.evaluate(calm, calendar: calendar, language: .en)

        #expect(evening.level == .green)
        #expect(evening.notes.contains(r.eveningMatchExpected))
    }

    @Test func thePastMorningLevelsAndTheNumberAgreeWithTheLight() throws {
        let data = input()
        let readiness = ReadinessCalculator.evaluate(data, calendar: calendar, language: .en)

        let levels = ReadinessCalculator.levels(data, on: [day(0)], calendar: calendar)
        let score = try #require(ReadinessScoring.score(readiness, input: data, calendar: calendar))

        #expect(levels[day(0)] == .orange)
        #expect(ReadinessScoring.band(.orange)?.contains(score.value) == true)
    }

    @Test func everyLanguageWritesTheMorningSentences() {
        for language in AppLanguage.allCases {
            let text = L10n.readiness(language)
            let evening = ReadinessCalculator.evaluate(input(), calendar: calendar, language: language)
            #expect(evening.notes.contains(text.eveningMatchExpected))
            let both = ReadinessCalculator.evaluate(input(alcohol: .threeOrMore), calendar: calendar, language: language)
            #expect(both.notes.contains(text.eveningMatchWithAlcohol))
        }
    }
}
