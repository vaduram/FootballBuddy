@testable import AppCore
import Foundation
import Testing

/// Scenarios a player really runs into; each checks the insight the app picks and its key numbers.
struct PersonalInsightsTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// Saturday 2026-11-28, 10:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_860_000)

    func day(_ offset: Int, hour: Int = 0) -> Date {
        let start = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
        return calendar.date(byAdding: .hour, value: hour, to: start)!
    }

    /// 60 mornings of 20–21 points; `low` maps a day offset to (fatigue, soreness) for that morning.
    func wellness(days: Int = 60, low: [Int: (Int, Int)] = [:]) -> [WellnessEntry] {
        (0..<days).map { back in
            let offset = -back
            let mood = back % 2 == 0 ? 4 : 5
            let (fatigue, soreness) = low[offset] ?? (4, 4)
            return WellnessEntry(day: day(offset), fatigue: fatigue, sleepQuality: 4, soreness: soreness, stress: 4, mood: mood)
        }
    }

    func session(_ offset: Int, kind: SessionKind, effort: Int? = 6, minutes: Double = 60, hour: Int = 8) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: day(offset, hour: hour))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                       context: AnalysisContext(currentYear: 2026)))
    }

    func nights(_ days: Int = 40, hours: (Int) -> Double = { _ in 7.8 }) -> [SleepNight] {
        (0..<days).map { SleepNight(day: day(-$0), asleepSeconds: hours(-$0) * 3600) }
    }

    func insight(_ id: String, _ input: PersonalInsightInput, _ language: AppLanguage = .en) -> PersonalInsight {
        PersonalInsights.insight(id, input, calendar: calendar, language: language)!
    }

    // MARK: Scenarios

    /// Matches on the eight last Fridays; the morning after each is low, two days after it is back.
    var postMatchInput: PersonalInsightInput {
        let matchDays = [-50, -43, -36, -29, -22, -15, -8, -1]
        var low: [Int: (Int, Int)] = [:]
        for m in matchDays { low[m + 1] = (2, 2) }
        let sessions = matchDays.map { session($0, kind: .match, effort: 8, minutes: 90, hour: 15) }
        return PersonalInsightInput(today: now, wellness: wellness(days: 80, low: low), sleep: nights(), sessions: sessions)
    }

    /// The dip is as deep as after the earlier matches, so it is expected, not off.
    @Test func postMatchDipIsExplainedByTheMatchAndShowsThePattern() {
        let input = postMatchInput
        let checkIn = insight("checkIn", input)

        #expect(checkIn.tone == .neutral)
        #expect(checkIn.headline.hasPrefix("Today 16/25. Your usual the day after a match is"))
        #expect(checkIn.headline.hasSuffix("as expected."))
        #expect(checkIn.meaning.contains { $0.hasPrefix("Your last match was yesterday") })
        #expect(checkIn.meaning.contains(L10n.insights(.en).ciAfterMatch))
        let fatigue = checkIn.numbers.first { $0.id == "item0" }
        let fatigueValue = fatigue?.value ?? ""
        let fatigueLow = fatigue?.tone == .caution
        #expect(fatigueValue == "2/5")
        #expect(fatigueLow)
        let returnPattern = checkIn.patterns.first { $0.text.hasPrefix("After a match your check-in is back") }
        let returnSample = returnPattern?.sampleSize ?? 0
        #expect(returnSample == 7)
        #expect(checkIn.patterns.contains { $0.text.hasPrefix("The morning after a match you're on average") && $0.text.hasSuffix("Clear in your data.") })
        #expect(!checkIn.patterns.contains { $0.text.contains("low mornings in the last 4 weeks came within two days of a match") })
        let hint = PersonalInsights.rowHint(component: "wellness", input, calendar: calendar, language: .en) ?? ""
        #expect(hint == "Fatigue 2/5 – usually 4")
    }

    @Test func shortSleepWeekAsksForEarlierBedtimes() {
        let input = PersonalInsightInput(today: now, sleep: nights { $0 > -5 ? 6.2 : 7.8 })
        let sleep = insight("sleep", input)

        #expect(sleep.tone == .caution)
        #expect(sleep.headline == "Below your usual night: 6 h 12 min (usually 7 h 48 min)")
        #expect(sleep.watchOut.contains("5 short nights in a row."))
        #expect(sleep.watchOut.contains { $0.hasPrefix("This week you sleep") })
        let firstTip = sleep.improve.first ?? ""
        #expect(firstTip == L10n.insights(.en).slTipEarlier)
        let short = sleep.numbers.first { $0.id == "short" }?.value ?? ""
        #expect(short == "5 of 7")
        let hint = PersonalInsights.rowHint(component: "sleep", input, calendar: calendar, language: .en) ?? ""
        #expect(hint == "5 of the last 7 nights under 7 h")
    }

    @Test func risingRestingHeartRateIsFlagged() {
        var values = (7...40).map { DailyValue(day: day(-$0), value: $0 % 2 == 0 ? 51 : 53) }
        values += (0...6).map { DailyValue(day: day(-$0), value: Double(60 - $0)) }
        let input = PersonalInsightInput(today: now, restingHeartRate: values)
        let resting = insight("restingHeartRate", input)

        #expect(resting.tone == .caution)
        #expect(resting.headline == "Higher than usual: 57 bpm (usually 52)")
        // Apple's value for today counts only from 14:00, so the 7 days end yesterday.
        #expect(resting.watchOut == ["Up 3 bpm over the last 7 days."])
        #expect(resting.improve == [L10n.insights(.en).rhTipHigh])
        let hint = PersonalInsights.rowHint(component: "restingHR", input, calendar: calendar, language: .en) ?? ""
        #expect(hint == "Up 3 bpm over the last 7 days.")
    }

    @Test func steadyPlayerIsGreenWithNothingToWatch() {
        let resting = (0...40).map { DailyValue(day: day(-$0), value: $0 % 2 == 0 ? 51 : 53) }
        let input = PersonalInsightInput(today: now, wellness: wellness(), sleep: nights(), restingHeartRate: resting)
        let readiness = insight("readiness", input)
        let checkIn = insight("checkIn", input)

        #expect(readiness.headline == L10n.insights(.en).rdGreen)
        #expect(readiness.tone == .good)
        #expect(readiness.numbers.map(\.id) == ["wellness", "sleep", "restingHR"])
        #expect(readiness.watchOut.isEmpty)
        #expect(checkIn.tone == .good)
        let firstMeaning = checkIn.meaning.first ?? ""
        let noHint = PersonalInsights.rowHint(component: "wellness", input, calendar: calendar, language: .en) == nil
        #expect(firstMeaning == L10n.insights(.en).ciInRange)
        #expect(noHint)
    }

    @Test func firstWeekSaysWhatIsMissing() {
        let input = PersonalInsightInput(today: now, wellness: wellness(days: 3), sleep: nights(3),
                                         sessions: [session(-2, kind: .training)])
        let checkIn = insight("checkIn", input)
        let sleep = insight("sleep", input)
        let resting = insight("restingHeartRate", input)
        let hrv = insight("hrv", input)
        let load = insight("load", input)

        #expect(checkIn.headline == "Learning your usual: 8 more check-ins")
        #expect(sleep.headline == "Learning your usual night: 12 more nights")
        #expect(resting.tone == .learning)
        #expect(hrv.headline == L10n.insights(.en).hvNone)
        #expect(load.headline == L10n.insights(.en).ldLearning)
        #expect(load.improve.contains("Your usual week appears after 4 weeks of sessions: 4 more weeks."))
    }

    @Test func heavyCongestedWeekWithMissingRatings() {
        var sessions: [SessionSummary] = []
        for week in 1...4 {
            sessions += [session(-7 * week - 2, kind: .training, effort: 5), session(-7 * week - 4, kind: .training, effort: 5)]
        }
        sessions += [session(-10, kind: .training, effort: nil), session(-5, kind: .training, effort: 6),
                     session(-3, kind: .match, effort: 8, minutes: 90), session(0, kind: .match, effort: 8, minutes: 90)]
        let input = PersonalInsightInput(today: now, sessions: sessions)
        let load = insight("load", input)

        #expect(load.tone == .caution)
        #expect(load.headline.hasPrefix("Heavy week:"))
        #expect(load.watchOut.contains("Two matches within 3 days: in between only recovery and activation."))
        let firstImprove = load.improve.first ?? ""
        #expect(firstImprove.hasPrefix("1 of your last"))
        #expect(load.patterns.contains { $0.text.hasPrefix("Matches make up") })
    }

    @Test func czechRendersTheSameInsight() {
        let checkIn = insight("checkIn", postMatchInput, .cs)
        let sleep = insight("sleep", PersonalInsightInput(today: now, sleep: nights { $0 > -5 ? 6.2 : 7.8 }), .cs)

        #expect(checkIn.headline.hasPrefix("Dnes 16/25."))
        #expect(checkIn.headline.hasSuffix("podle očekávání."))
        #expect(checkIn.meaning.contains { $0.hasPrefix("Poslední zápas: včera") })
        #expect(checkIn.patterns.contains { $0.text.hasPrefix("Po zápase se ti dotazník vrací k normálu zhruba za") })
        #expect(sleep.watchOut.contains("5 krátkých nocí po sobě."))
        let short = sleep.numbers.first { $0.id == "short" }?.value ?? ""
        #expect(short == "5 z 7")
    }

    /// The `explain` demo screen shows the readiness insight of the demo player: it must have something to say.
    /// From noon on: the demo's match today kicks off at 10:00, and before it has started it is not a played match yet, so
    /// the night before it does not count (this failed between midnight and 10:00 on a real clock).
    @Test(arguments: TestClocks.days.filter { $0.hour >= 12 })
    func demoPlayerHasPersonalPatterns(_ clock: ClockCase) {
        let local = clock.calendar
        let now = clock.now
        let sessions = DemoData.library(now: now, calendar: local).map {
            SessionSummary(record: $0, analysis: SessionAnalysis(record: $0, settings: AppSettings(), context: AnalysisContext(currentYear: 2026)))
        }
        let input = PersonalInsightInput(
            today: now, wellness: DemoData.wellness(now: now, calendar: local), sleep: DemoData.sleepNights(now: now, calendar: local),
            restingHeartRate: DemoData.restingHeartRate(now: now, calendar: local), morningHRV: DemoData.morningHRV(now: now, calendar: local),
            sessions: sessions, fixtures: DemoData.fixtures(now: now, calendar: local)
        )
        let checkIn = PersonalInsights.insight("checkIn", input, calendar: local, language: .en)!
        let sleep = PersonalInsights.insight("sleep", input, calendar: local, language: .en)!
        let readiness = PersonalInsights.insight("readiness", input, calendar: local, language: .en)!

        // Twelve matches are enough for the tested patterns, and the demo builds no difference into them: none is clear.
        #expect(checkIn.patterns.allSatisfy { $0.sampleSize >= PersonalInsights.minimumPatternSample })
        #expect(!sleep.patterns.isEmpty)
        #expect(sleep.patterns.allSatisfy { !$0.text.hasSuffix(L10n.readiness(.en).patternClear) })
        #expect(!readiness.patterns.isEmpty)
        #expect(readiness.numbers.count == 4)
    }

    /// A recording under 3 hours is no night, so it neither joins the before-a-match group nor drags its average.
    @Test func aFragmentIsNoNightForTheSleepBeforeAMatchPattern() {
        let matchDays = [-64, -57, -50, -43, -36, -29, -22, -15, -8]
        let sessions = matchDays.map { session($0, kind: .match, effort: 8, minutes: 90, hour: 15) }
        func pattern(_ hours: @escaping (Int) -> Double) -> InsightPattern? {
            let input = PersonalInsightInput(today: now, wellness: wellness(), sleep: nights(70, hours: hours), sessions: sessions)
            return insight("sleep", input).patterns.first { $0.text.hasPrefix("Before matches you sleep") }
        }
        let whole = pattern { $0 == -8 ? 6.0 : 7.8 }
        let withFragment = pattern { $0 == -8 ? 1.5 : 7.8 }
        #expect(whole?.sampleSize == 9)
        #expect(withFragment?.sampleSize == 8)
    }

    /// Rated matches and unrated trainings: the match share counts the trainings' estimates, as the load above it does.
    @Test func matchShareOfLoadCountsEstimatedSessions() {
        let matches = [-3, -10, -17, -24].map { session($0, kind: .match, effort: 7, minutes: 90, hour: 15) }
        let trainings = [-1, -5, -7, -8, -12, -14, -19, -22].map { session($0, kind: .training, effort: nil, minutes: 75) }
        let sessions = matches + trainings
        let memory = TrainingMemory.build(sessions: sessions, calibration: LoadCalibration(maxHeartRate: 190), now: now, calendar: calendar)
        let input = PersonalInsightInput(today: now, wellness: wellness(), sleep: nights(), sessions: sessions, memory: memory)
        let share = insight("load", input).patterns.first { $0.text.contains("of your load") }
        #expect(share != nil)
        #expect(share?.text.contains("100 %") == false)
    }

    @Test func everyLanguageProducesEveryInsightWithoutForbiddenClaims() {
        let inputs = [postMatchInput, PersonalInsightInput(today: now, sleep: nights { $0 > -5 ? 6.2 : 7.8 }),
                      PersonalInsightInput(today: now)]
        for language in AppLanguage.allCases {
            var texts = [L10n.insights(language).patternNote]
            for input in inputs {
                let all = PersonalInsights.all(input, calendar: calendar, language: language)
                #expect(all.map(\.id) == PersonalInsights.ids, "\(language)")
                for insight in all {
                    #expect(!insight.headline.isEmpty, "\(language) \(insight.id)")
                    texts += [insight.headline] + insight.meaning + insight.watchOut + insight.improve + insight.patterns.map(\.text)
                    texts += insight.numbers.flatMap { [$0.label, $0.value, $0.usual ?? ""] }
                }
            }
            let text = texts.joined(separator: " ").lowercased()
            for phrase in forbiddenClaimPhrases[language] ?? [] {
                #expect(!text.contains(phrase), "\(language) says \"\(phrase)\"")
            }
        }
    }
}
