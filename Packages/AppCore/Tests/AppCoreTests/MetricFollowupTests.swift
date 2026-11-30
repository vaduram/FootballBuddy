@testable import AppCore
import Foundation
import Testing

/// Follow-ups to the metric scenario sweeps (#257–#261): sentences that must agree with the numbers they quote and
/// with the rule that produced them, in every language.
struct MetricFollowupTests {
    let calendar = AdviceWorld.calendar
    let now = AdviceWorld.now

    func day(_ offset: Int, hour: Int = 0) -> Date { AdviceWorld.day(offset, hour: hour) }

    func memory(loads: [SessionLoad]) -> TrainingMemory {
        var memory = AdviceWorld.memory(streak: 0, fatigueIndex: 0)
        memory.loads = loads
        return memory
    }

    // MARK: Week budget in a sharpen or ease-in week (TargetLoad)

    /// Wednesday with 900 done since Monday: 900 + 1.25 × 450 = 1463 against 1.3 × 1500 × factor. Under 1.0 the
    /// limit sits below the usual week, so the sentence has to quote the limit, never "against your usual 1500".
    @Test func reducedPlanWeekQuotesTheLimitNotTheUsualWeek() throws {
        let loads = [LoadScenario.load(end: day(-2, hour: 19), load: 450, intensity: .moderate),
                     LoadScenario.load(end: day(-1, hour: 19), load: 450, intensity: .moderate)]
        for focus in [PlanFocus.sharpen, .easeIn] {
            let factor = WeeklyBudget.planFactor(focus)
            let context = TargetContext(memory: memory(loads: loads), usualWeek: 1500, planFactor: factor)
            let target = try #require(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now,
                                                      calendar: calendar, context: context))
            let budget = try #require(target.budget)
            #expect(budget.lowered)
            let limit = Int(budget.limit.rounded()), projected = Int(budget.projected.rounded())
            #expect(projected == 1463 && limit == Int((1.3 * 1500 * factor).rounded()))
            for language in AppLanguage.allCases {
                let line = try #require(target.basisLines(language: language).last)
                #expect(line == L10n.planning(language).budgetOverPlan(projected, limit), "\(focus) \(language): \(line)")
                #expect(!line.contains("1500"), "\(focus) \(language): \(line)")
            }
        }
    }

    @Test func ordinaryWeekStillQuotesTheUsualWeek() throws {
        let loads = [LoadScenario.load(end: day(-2, hour: 19), load: 900, intensity: .hard),
                     LoadScenario.load(end: day(-1, hour: 19), load: 900, intensity: .hard)]
        let context = TargetContext(memory: memory(loads: loads), usualWeek: 1500, planFactor: 1)
        let target = try #require(TargetLoad.plan(for: .main, readiness: .green, sessions: [], matchDays: [], now: now,
                                                  calendar: calendar, context: context))
        let budget = try #require(target.budget)
        #expect(budget.lowered && !budget.planGoal)
        #expect(target.basisLines(language: .en).last == L10n.load(.en).budgetLowered(Int(budget.projected.rounded()), 1500))
    }

    // MARK: "Room for your hardest session" only on a main day (DayPlanner)

    func advice(toMatch: Int, readiness: ReadinessLevel = .green, nightHours: Double? = nil,
                load: LoadTrend = LoadTrend(lastSevenDays: 1000, usual: 1000), language: AppLanguage) -> TrainingAdvice {
        let c = DayContext(today: now, lastMatch: day(-6, hour: 15), nextMatch: day(toMatch, hour: 15),
                           readiness: AdviceWorld.readiness(readiness), lastNightHours: nightHours, load: load)
        return DayPlanner.advise(c, calendar: calendar, language: language)
    }

    @Test func roomForTheHardestSessionGoesWhenALaterStepLowersTheDay() {
        for language in AppLanguage.allCases {
            let room = L10n.strings(language).reasonMatchInDays(4, "")
            let plain = L10n.load(language).reasonMatchInDaysPlain(4, "")
            let main = advice(toMatch: 4, language: language)
            #expect(main.type == .main && main.reasons.contains(room), "\(language): \(main.reasons)")
            let lowered = [advice(toMatch: 4, load: LoadTrend(lastSevenDays: 1500, usual: 1000), language: language),
                           advice(toMatch: 4, readiness: .orange, language: language),
                           advice(toMatch: 4, readiness: .red, language: language),
                           advice(toMatch: 4, nightHours: 5, language: language)]
            for advice in lowered {
                #expect(advice.type != .main)
                #expect(!advice.reasons.contains(room), "\(language) \(advice.type): \(advice.reasons)")
                #expect(advice.reasons.contains(plain), "\(language) \(advice.type): \(advice.reasons)")
            }
        }
    }

    @Test func painStepDownAlsoDropsTheRoomForTheHardestSession() {
        let pain = AdviceWorld.pain(2)
        let main = advice(toMatch: 4, language: .en)
        let adjusted = pain.adjust(main, now: now, calendar: calendar, language: .en)
        #expect(main.type == .main && adjusted.type != .main)
        #expect(!adjusted.reasons.contains(L10n.strings(.en).reasonMatchInDays(4, "")), "\(adjusted.reasons)")
    }

    // MARK: Hard-day texts (LoadStrings)

    func manyHardDaysMemory() -> TrainingMemory {
        var memory = AdviceWorld.memory(streak: 0, fatigueIndex: 0)
        memory.hardDays.lastSevenDays = 5
        memory.hardDays.usualPerWeek = 2
        return memory
    }

    /// "even if the load looks normal" only when the load card does not say well above; without a usual week it says neither.
    @Test func manyHardDaysLineFitsTheLoadBesideIt() throws {
        let m = manyHardDaysMemory()
        let cases: [(LoadTrend, KeyPath<LoadStrings, @Sendable (Int, String) -> String>)] = [
            (LoadTrend(lastSevenDays: 2000, usual: 1000), \.manyHardDaysLoadHigh),
            (LoadTrend(lastSevenDays: 1300, usual: 1000), \.manyHardDays),
            (LoadTrend(lastSevenDays: 500, usual: 1000), \.manyHardDays),
            (LoadTrend(lastSevenDays: 500, usual: nil), \.manyHardDaysPlain),
        ]
        for language in AppLanguage.allCases {
            let l = L10n.load(language)
            for (load, key) in cases {
                let lines = m.ledgerLines(load: load, language: language)
                #expect(lines.contains(l[keyPath: key](5, "2")), "\(language) \(load): \(lines)")
            }
            let high = m.ledgerLines(load: LoadTrend(lastSevenDays: 2000, usual: 1000), language: language)
            #expect(!high.contains(l.manyHardDays(5, "2")))
        }
        #expect(!m.ledgerLines(load: LoadTrend(lastSevenDays: 2000, usual: 1000), language: .en).joined().contains("looks normal"))
    }

    /// The guide quotes the player's own limits (1–4 with a personal fit), never a fixed "two" and "three".
    @Test func dayAdviceAndHardDayGuideQuoteThePersonalLimits() throws {
        for limits in [StreakLimits(light: 1, recovery: 2), StreakLimits(light: 3, recovery: 4), .typical] {
            for language in AppLanguage.allCases {
                let guide = MetricGuide.all(in: language, limits: limits)
                let advice = try #require(guide.first { $0.id == "dayAdvice" })
                let hardDays = try #require(guide.first { $0.id == "hardDays" })
                let addendum = L10n.load(language).dayAdviceAddendum(limits.light, limits.recovery)
                #expect(advice.howItWorks.contains(addendum), "\(language)")
                for text in [addendum, hardDays.howItWorks] {
                    #expect(text.contains("\(limits.light)") && text.contains("\(limits.recovery)"), "\(language) \(limits): \(text)")
                }
                let otherDigits = Set("0123456789").subtracting("\(limits.light)\(limits.recovery)")
                #expect(!addendum.contains { otherDigits.contains($0) }, "\(language) \(limits): \(addendum)")
            }
            let english = MetricGuide.all(in: .en, limits: limits).first { $0.id == "dayAdvice" }?.howItWorks ?? ""
            #expect(!english.contains("Two hard days") && !english.contains("three, or more"))
        }
    }
}
