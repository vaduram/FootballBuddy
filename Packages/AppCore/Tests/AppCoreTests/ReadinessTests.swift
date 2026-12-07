@testable import AppCore
import Foundation
import Testing

private let calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()

/// Wednesday 2026-11-25 12:00 UTC
private let now = Date(timeIntervalSince1970: 1_795_608_000)

private func day(_ offset: Int) -> Date {
    calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
}

struct WellnessComponentTests {
    func entries(baseline: Int, count: Int, today: Int?) -> [WellnessEntry] {
        var result = (1...count).map { i -> WellnessEntry in
            let v = i % 2 == 0 ? baseline / 5 : baseline / 5 + 1
            return WellnessEntry(day: day(-i), fatigue: v, sleepQuality: v, soreness: v, stress: v, mood: v)
        }
        if let today {
            result.append(WellnessEntry(day: day(0), fatigue: today, sleepQuality: today, soreness: today, stress: today, mood: today))
        }
        return result
    }

    @Test func noCheckInToday() {
        let c = ReadinessCalculator.wellness(today: now, entries: entries(baseline: 20, count: 12, today: nil), calendar: calendar)
        #expect(c.status == .insufficientData)
    }

    @Test func tooShortHistoryKeepsLearning() {
        let c = ReadinessCalculator.wellness(today: now, entries: entries(baseline: 20, count: 5, today: 2), calendar: calendar)
        #expect(c.status == .insufficientData)
        #expect(c.detail.contains("5 of 10"))
    }

    @Test func lowCheckInIsADeviation() {
        let c = ReadinessCalculator.wellness(today: now, entries: entries(baseline: 20, count: 16, today: 2), calendar: calendar)
        #expect(c.status == .deviation)
    }

    @Test func usualCheckInIsNormal() {
        let c = ReadinessCalculator.wellness(today: now, entries: entries(baseline: 20, count: 16, today: 4), calendar: calendar)
        #expect(c.status == .normal)
    }
}

struct SleepAndRestingTests {
    func nights(usualHours: Double, count: Int, lastNight: Double?) -> [SleepNight] {
        var result = (1...count).map { SleepNight(day: day(-$0), asleepSeconds: usualHours * 3600) }
        if let lastNight { result.append(SleepNight(day: day(0), asleepSeconds: lastNight * 3600)) }
        return result
    }

    @Test func sixHoursOrLessCountsEvenWithoutBaseline() {
        let c = ReadinessCalculator.sleep(today: now, nights: nights(usualHours: 8, count: 3, lastNight: 5.9), calendar: calendar)
        #expect(c.status == .deviation)
    }

    @Test func wellBelowPersonalMedian() {
        let c = ReadinessCalculator.sleep(today: now, nights: nights(usualHours: 8.5, count: 20, lastNight: 6.8), calendar: calendar)
        #expect(c.status == .deviation)
    }

    @Test func usualNightIsNormal() {
        let c = ReadinessCalculator.sleep(today: now, nights: nights(usualHours: 8, count: 20, lastNight: 7.8), calendar: calendar)
        #expect(c.status == .normal)
        #expect(c.detail == "Last night 7 h 48 min, usually 8 h 0 min.")
    }

    func resting(baseline: [Double], recent: [Double]) -> [DailyValue] {
        let old = baseline.enumerated().map { DailyValue(day: day(-7 - $0.offset), value: $0.element) }
        let new = recent.enumerated().map { DailyValue(day: day(-$0.offset), value: $0.element) }
        return old + new
    }

    @Test func elevatedRestingHeartRate() {
        let base = (0..<20).map { 52 + Double($0 % 3) }
        let c = ReadinessCalculator.restingHeartRate(today: now, days: resting(baseline: base, recent: [58, 59, 57, 58]), calendar: calendar)
        #expect(c.status == .deviation)
    }

    @Test func usualRestingHeartRate() {
        let base = (0..<20).map { 52 + Double($0 % 3) }
        let c = ReadinessCalculator.restingHeartRate(today: now, days: resting(baseline: base, recent: [53, 52, 54, 53]), calendar: calendar)
        #expect(c.status == .normal)
    }

    @Test func hrvOnlyForPlayersWhoMeasure() {
        #expect(ReadinessCalculator.hrv(today: now, values: [], calendar: calendar) == nil)
    }

    @Test func lowHRVWeekIsADeviation() throws {
        let usual = (8..<40).map { DailyValue(day: day(-$0), value: log(60 + Double($0 % 5))) }
        let lowWeek = (0..<4).map { DailyValue(day: day(-$0), value: log(45)) }

        let c = try #require(ReadinessCalculator.hrv(today: now, values: usual + lowWeek, calendar: calendar))

        #expect(c.status == .deviation)
        #expect(c.detail.hasPrefix("7-day average 45 ms"))
    }

    @Test func usualHRVWeekIsNormal() throws {
        let usual = (8..<40).map { DailyValue(day: day(-$0), value: log(60 + Double($0 % 5))) }
        let week = (0..<4).map { DailyValue(day: day(-$0), value: log(62)) }

        let c = try #require(ReadinessCalculator.hrv(today: now, values: usual + week, calendar: calendar))

        #expect(c.status == .normal)
    }

    @Test func levelsCountDeviations() {
        let ok = ReadinessComponent(id: "a", title: "", status: .normal, detail: "")
        let off = ReadinessComponent(id: "b", title: "", status: .deviation, detail: "")
        let none = ReadinessComponent(id: "c", title: "", status: .insufficientData, detail: "")

        #expect(ReadinessCalculator.readiness([ok, none]).level == .green)
        #expect(ReadinessCalculator.readiness([ok, off]).level == .orange)
        #expect(ReadinessCalculator.readiness([off, off, ok]).level == .red)
        #expect(ReadinessCalculator.readiness([none]).level == .unknown)
    }
}

struct LoadTrendTests {
    func summary(daysAgo: Int, load effort: Int) -> SessionSummary {
        var record = SessionRecord(kind: .training, startDate: day(-daysAgo))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 3600)]
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026)))
    }

    @Test func noUsualWeekBeforeFourWeeksOfHistory() {
        let trend = ReadinessCalculator.loadTrend([summary(daysAgo: 0, load: 5), summary(daysAgo: 8, load: 5)], now: now)
        #expect(trend.usual == nil)
        #expect(!trend.isWellAbove)
    }

    @Test func wellAboveUsualWeek() {
        let calendarUTC = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let history = [29, 22, 15, 8].map { summary(daysAgo: $0, load: 5) }
        let thisWeek = [summary(daysAgo: 0, load: 8), summary(daysAgo: 1, load: 7)]

        let trend = ReadinessCalculator.loadTrend(history + thisWeek, now: now, calendar: calendarUTC)

        #expect(trend.usual == 300)
        #expect(trend.lastSevenDays == 900)
        #expect(trend.isWellAbove)
    }
}

struct DayPlannerTests {
    let green = Readiness(level: .green, components: [])
    let steady = LoadTrend(lastSevenDays: 0, usual: nil)

    func advise(last: Int? = nil, next: Int? = nil, readiness: Readiness? = nil, sleep: Double? = nil, load: LoadTrend? = nil) -> TrainingAdvice {
        DayPlanner.advise(DayContext(
            today: now, lastMatch: last.map(day), nextMatch: next.map(day),
            readiness: readiness ?? green, lastNightHours: sleep, load: load ?? steady
        ), calendar: calendar)
    }

    @Test func weekAroundAMatch() {
        #expect(advise(next: 0).type == .matchDay)
        #expect(advise(last: -1).type == .recovery)
        #expect(advise(last: -2).type == .light)
        #expect(advise(next: 4).type == .main)
        #expect(advise(next: 3).type == .main)
        #expect(advise(next: 2).type == .moderate)
        #expect(advise(next: 1).type == .activation)
    }

    /// The planned date stays set after the match, so a match recorded today means it was played.
    @Test func afterTodaysMatchIsRecoveryNotMatchDay() {
        let advice = advise(last: 0, next: 0)

        #expect(advice.type == .recovery)
        #expect(advice.reasons.contains("You played a match today."))
    }

    @Test func readinessLowersTheDay() {
        #expect(advise(next: 4, readiness: Readiness(level: .orange, components: [])).type == .moderate)
        #expect(advise(next: 4, readiness: Readiness(level: .red, components: [])).type == .light)
    }

    @Test func shortNightKeepsItEasy() {
        let advice = advise(next: 4, sleep: 5.5)
        #expect(advice.type == .light)
        #expect(advice.reasons.contains { $0.hasPrefix("Short night") })
    }

    @Test func highWeekCapsAtModerate() {
        let advice = advise(next: 4, load: LoadTrend(lastSevenDays: 900, usual: 300))
        #expect(advice.type == .moderate)
    }

    @Test func congestedMatchesOnlyRecovery() {
        #expect(advise(last: -2, next: 2).type == .recovery)
        #expect(advise(last: -3, next: 1).type == .activation)
    }

    @Test func everyAdviceSaysWhy() {
        for advice in [advise(), advise(last: -1), advise(next: 1)] {
            #expect(!advice.reasons.isEmpty)
        }
    }
}
