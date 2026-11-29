@testable import AppCore
import Foundation
import Testing

/// One GPS jump (a single 1-s segment far above the rest) must not set any top-speed figure.
struct RobustTopSpeedTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 15))!
    }

    /// A 90-minute match whose 1-s top speed is a jump (`jump` m/s) and whose 2-s top speed is `held`.
    func match(_ start: Date, jump: Double, held: Double) -> SessionSummary {
        let record = SessionRecord(kind: .match, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = 90 * 60
        s.meters = 9_000
        s.topSpeed = jump
        s.sustainedTopSpeed = held
        return s
    }

    var sessions: [SessionSummary] {
        [match(date(2026, 9, 5), jump: 11.8, held: 7.9), match(date(2026, 9, 12), jump: 8.4, held: 8.2)]
    }

    @Test func seasonBestUsesTheTwoSecondValue() {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let summary = SeasonCalculator.summary(sessions, season: season, calendar: calendar)
        #expect(isClose(summary.topSpeed, 8.2))
    }

    @Test func cardSpeedUsesTheTwoSecondValue() {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let rating = PlayerRatingCalculator.rating(summaries: sessions, season: season, position: .forward,
                                                   now: date(2026, 9, 20), calendar: calendar)
        // The mean of the matches' 2-s peaks: the 11.8 m/s jump counts nowhere.
        #expect(isClose(rating.score(.speed)?.value ?? 0, (7.9 + 8.2) / 2 * 3.6))
    }

    @Test func sharedWeekUsesTheTwoSecondValue() {
        let weekCalendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let weekStart = weekCalendar.dateInterval(of: .weekOfYear, for: date(2026, 9, 5))!.start
        let week = SharedWeekStats.from(sessions, playerID: UUID(), weekStart: weekStart, calendar: weekCalendar)
        #expect(isClose(week.topSpeed, 7.9))
        #expect(isClose(week.matchTotals?.topSpeed ?? 0, 7.9))
    }

    @Test func recordsAndComparisonUseTheTwoSecondValue() throws {
        let record = try #require(Trends.records(sessions, calendar: calendar).first { $0.id == "topSpeed" })
        #expect(isClose(record.value, 8.2 * 3.6))
        let row = try #require(Trends.compare(sessions[0], sessions[1]).first { $0.title == L10n.s.compareTopSpeed })
        #expect(isClose(row.a, 7.9 * 3.6))
    }

    @Test func olderSummariesWithoutTheTwoSecondValueFallBack() {
        var old = match(date(2026, 9, 5), jump: 8, held: 0)
        old.sustainedTopSpeed = nil
        #expect(isClose(old.robustTopSpeed, 8))
    }
}
