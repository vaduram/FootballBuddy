@testable import AppCore
import Foundation
import Testing

/// The weekly load is the last 7 days against the usual 7 days of the four weeks before them.
struct RollingLoadTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// Monday 2026-11-30, 09:00 UTC.
    let monday = Date(timeIntervalSince1970: 1_796_029_200)

    func session(daysAgo: Int, effort: Int?, minutes: Double = 60, kind: SessionKind = .training) -> SessionSummary {
        let start = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: monday))!.addingTimeInterval(7 * 3600)
        var record = SessionRecord(kind: kind, startDate: start)
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        return SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                       context: AnalysisContext(currentYear: 2026)))
    }

    /// Tuesday and Thursday training (5 × 60 = 300 each) and a Sunday match (6 × 90 = 540) for five weeks.
    var steadyWeeks: [SessionSummary] {
        (0..<5).flatMap { week in
            [session(daysAgo: 7 * week + 1, effort: 6, minutes: 90, kind: .match),
             session(daysAgo: 7 * week + 4, effort: 5), session(daysAgo: 7 * week + 6, effort: 5)]
        }
    }

    @Test func mondayDoesNotStartFromZero() throws {
        let trend = ReadinessCalculator.loadTrend(steadyWeeks, now: monday, calendar: calendar)
        #expect(trend.lastSevenDays == 1_140)
        let ratio = try #require(trend.ratio)
        #expect(isClose(ratio, 1))
        #expect(!trend.isWellAbove)
    }

    @Test func usualIsTheMeanOfDaysEightToThirtyFiveBack() {
        let sessions = [
            session(daysAgo: 6, effort: 10),     // day 7 back: inside the last 7 days
            session(daysAgo: 7, effort: 4),      // day 8 back: the first day of the usual window
            session(daysAgo: 34, effort: 8),     // day 35 back: the last day of the usual window
            session(daysAgo: 35, effort: 10),    // day 36 back: outside both
        ]
        let trend = ReadinessCalculator.loadTrend(sessions, now: monday, calendar: calendar)
        let expected: Double? = (240 + 480) / 4
        #expect(trend.lastSevenDays == 600)
        #expect(trend.usual == expected)
    }

    @Test func unratedSessionsCountAsEstimates() {
        let unrated = [session(daysAgo: 0, effort: nil), session(daysAgo: 2, effort: nil), session(daysAgo: 12, effort: nil)]
        let trend = ReadinessCalculator.loadTrend(steadyWeeks + unrated, now: monday, calendar: calendar)
        let rated = ReadinessCalculator.loadTrend(steadyWeeks, now: monday, calendar: calendar)
        #expect(trend.estimated == 2)
        #expect(trend.estimatedInUsual == 1)
        #expect(trend.lastSevenDays == rated.lastSevenDays + 720)
        let expectedUsual: Double? = rated.usual.map { $0 + 90 }
        #expect(trend.usual == expectedUsual)
        #expect(trend.includesEstimate && !rated.includesEstimate)
    }

    @Test func noUsualBeforeTheHistoryReachesTheWholeWindow() {
        let recent = (0..<4).flatMap { week in [session(daysAgo: 7 * week + 1, effort: 6)] }
        let trend = ReadinessCalculator.loadTrend(recent, now: monday, calendar: calendar)
        let none: Double? = nil
        #expect(trend.usual == none)
        #expect(trend.ratio == none)
    }

    @Test func loadInsightMarksTheEstimate() throws {
        let unrated = [session(daysAgo: 0, effort: nil), session(daysAgo: 2, effort: nil)]
        let input = PersonalInsightInput(today: monday, sessions: steadyWeeks + unrated)
        let load = try #require(PersonalInsights.insight("load", input, calendar: calendar, language: .en))
        #expect(load.meaning.contains(L10n.insights(.en).ldIncludesEstimate))
        let sessions = load.numbers.first { $0.id == "sessions" }?.value
        #expect(sessions == "5")
        let czech = try #require(PersonalInsights.insight("load", input, calendar: calendar, language: .cs))
        #expect(czech.meaning.contains(L10n.insights(.cs).ldIncludesEstimate))
    }
}
