@testable import AppCore
import Foundation
import Testing

/// The load card counts estimates and marks them, and reads the advice's loads (decision Z6, 4 Dec 2026).
struct LoadCardEstimateTests {
    let calendar = LoadScenario.calendar()
    let now = LoadScenario.now
    let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190)

    func day(_ offset: Int, hour: Double = 18) -> Date {
        calendar.startOfDay(for: now).addingTimeInterval(Double(offset) * 86_400 + hour * 3600)
    }

    /// Rated 6 × 75 = 450 every third day from 33 to 9 days ago: a usual week of 9 × 450 / 4.
    var history: [SessionSummary] {
        stride(from: -33, through: -9, by: 3).map { LoadScenario.summary(start: day($0), effort: 6, minutes: 75) }
    }

    @Test func theCardCountsEstimatesAndSaysSo() throws {
        let rated = LoadScenario.summary(start: day(-5), effort: 6, minutes: 75)
        let fromHeartRate = LoadScenario.summary(start: day(-3), effort: nil, minutes: 75, profile: LoadScenario.steady(160, seconds: 4500))
        let fromDuration = LoadScenario.summary(start: day(-1), effort: nil, minutes: 75)
        let sessions = history + [rated, fromHeartRate, fromDuration]
        let trend = ReadinessCalculator.loadTrend(sessions, calibration: calibration, extras: [], now: now, calendar: calendar)

        let heartRateLoad = calibration.load(fromHeartRate)
        #expect(heartRateLoad.source == .heartRate)
        #expect(calibration.load(fromDuration).source == .duration)
        #expect(isClose(trend.lastSevenDays, 450 + heartRateLoad.load + 450))
        #expect(isClose(trend.usual ?? -1, 9 * 450 / 4))
        #expect(trend.estimated == 2 && trend.estimatedInUsual == 0 && trend.includesEstimate)

        // The advice's loads give the same card, and the under-load check the same usual week.
        let memory = TrainingMemory.build(sessions: sessions, calibration: calibration, now: now, calendar: calendar)
        let card = ReadinessCalculator.loadTrend(loads: memory.loads, activity: sessions.map(\.startDate), now: now, calendar: calendar)
        #expect(isClose(card.lastSevenDays, trend.lastSevenDays) && isClose(card.usual ?? -1, trend.usual ?? -2))
        #expect(card.estimated == trend.estimated && card.estimatedInUsual == trend.estimatedInUsual && card.pause == trend.pause)
        #expect(isClose(TrainingAdjustment.usualWeek(memory.loads, now: now, calendar: calendar), trend.usual ?? -1))

        for language in AppLanguage.allCases {
            let insight = try #require(PersonalInsights.insight("load", PersonalInsightInput(today: now, sessions: sessions, load: trend),
                                                                calendar: calendar, language: language))
            #expect(insight.meaning.contains(L10n.insights(language).ldIncludesEstimate), "\(language)")
            let week = insight.numbers.first { $0.id == "week" }?.value
            let shown: String? = "\(Int(trend.lastSevenDays.rounded()))"
            #expect(week == shown)
        }
    }

    @Test func aRatedHistoryHasNoMark() {
        let trend = ReadinessCalculator.loadTrend(history + [LoadScenario.summary(start: day(-2), effort: 7, minutes: 60)],
                                                  calibration: calibration, extras: [], now: now, calendar: calendar)
        #expect(trend.estimated == 0 && trend.estimatedInUsual == 0 && !trend.includesEstimate)
        #expect(isClose(trend.lastSevenDays, 420))
    }

    @Test func anEstimateInTheUsualWeeksAlsoMarksTheCard() {
        let unrated = LoadScenario.summary(start: day(-20), effort: nil, minutes: 75)
        let trend = ReadinessCalculator.loadTrend(history + [unrated, LoadScenario.summary(start: day(-2), effort: 7, minutes: 60)],
                                                  calibration: calibration, extras: [], now: now, calendar: calendar)
        #expect(trend.estimated == 0 && trend.estimatedInUsual == 1 && trend.includesEstimate)
        #expect(isClose(trend.usual ?? -1, (9 * 450 + 6 * 75) / 4))
    }

    /// Extras count on the day they started, as in the planner's memory (`SessionLoad.start`).
    @Test func extrasCountOnTheDayTheyStarted() {
        let afterMidnight = ActivityLogEntry(day: day(-6, hour: 0.5), kind: .gymStrength, done: true, minutes: 60, effort: 5)
        let trend = ReadinessCalculator.loadTrend(history, calibration: calibration, extras: [afterMidnight], now: now, calendar: calendar)
        #expect(isClose(trend.lastSevenDays, 0))
        #expect(isClose(trend.usual ?? -1, (9 * 450 + 300) / 4))
    }
}
