@testable import AppCore
import Foundation
import Testing

/// Decisions O8 and O9: every consumer of a list of matches gets the same four counted matches out of one shared season
/// that also holds an imported match, a partly tracked one, a short one and one without GPS.
struct MatchExclusionConsumersTests {
    static let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)

    static func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 9, day: day, hour: 15))!
    }

    static func match(_ day: Int, km: Double = 10, minutes: Double = 90, gpsShare: Double? = 1,
                      importedFrom: ActivityFileFormat? = nil) -> SessionSummary {
        let record = SessionRecord(kind: .match, startDate: date(day))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = minutes * 60
        s.meters = km * 1000
        s.highSpeedMeters = 600
        s.standardHighSpeedMeters = 600
        s.standardSprintMeters = 120
        s.sprints = 5
        s.standardSprints = 5
        s.topSpeed = 8
        s.sustainedTopSpeed = 8
        s.gpsShare = gpsShare
        s.importedFrom = importedFrom
        return s
    }

    /// Four counted matches on 7–10 Sep, then four that O8/O9 leave out, all in one calendar week.
    static let season: [SessionSummary] = [
        match(7), match(8), match(9), match(10),
        match(11, km: 20, importedFrom: .fit),
        match(11, km: 5, gpsShare: 0.5),
        match(12, km: 3, minutes: 20),
        match(12, km: 0, gpsShare: nil),
    ]

    @Test func theSharedSeasonHoldsFourCountedMatches() {
        #expect(Self.season.count == 8)
        #expect(SeasonCalculator.qualifyingMatches(Self.season).count == 4)
    }

    @Test func theCardAndPer90CountFourMatches() throws {
        let window = Season.containing(Self.date(7), calendar: Self.calendar)
        let summary = SeasonCalculator.summary(Self.season, season: window, calendar: Self.calendar)
        #expect(summary.matches == 8)
        #expect(try #require(summary.per90).appearances == 4)
        let rating = PlayerRatingCalculator.rating(summaries: Self.season, season: window, position: .midfielder,
                                                   now: Self.date(20), calendar: Self.calendar)
        #expect(rating.matches == 4)
    }

    @Test(arguments: RunningTrend.Metric.allCases)
    func everyRunningTrendCountsFourMatches(_ metric: RunningTrend.Metric) throws {
        let trend = try #require(RunningTrendCalculator.trend(metric, summaries: Self.season))
        #expect(trend.matches == 4)
    }

    @Test func theWeeklyShareHoldsFourMatches() throws {
        let weekStart = try #require(Self.calendar.dateInterval(of: .weekOfYear, for: Self.date(7))).start
        let week = SharedWeekStats.from(Self.season, playerID: UUID(), weekStart: weekStart, calendar: Self.calendar)
        let totals = try #require(week.matchTotals)
        #expect(isClose(totals.minutes, 360))
        #expect(isClose(totals.distanceMeters, 40_000))
    }

    /// 40 km in 360 min is 111 m/min; with the four left-out matches pooled in it would read 121.
    @Test func theComparisonWithTheStudiesPoolsFourMatches() throws {
        let line = try #require(LiteratureBenchmarks.seasonContext(position: .midfielder, matches: Self.season, language: .en))
        withKnownIssue("#440: the season-against-studies line pools matches that O8/O9 leave out") {
            #expect(line.contains("111 m/min") && line.contains("4 "), "\(line)")
        }
    }
}
