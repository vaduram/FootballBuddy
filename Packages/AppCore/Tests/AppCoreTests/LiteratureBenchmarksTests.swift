import AppCore
import Foundation
import Testing

struct LiteratureBenchmarksTests {
    @Test func everyOutfieldPositionHasBothMetrics() {
        for position in [PlayingPosition.defender, .midfielder, .forward] {
            for metric in LiteratureBenchmarks.Metric.allCases {
                let range = LiteratureBenchmarks.range(position: position, metric: metric)
                #expect(range != nil)
                if let range { #expect(range.low < range.high) }
            }
        }
    }

    @Test func goalkeeperAndUnknownPositionGetNothing() {
        let keeper = LiteratureBenchmarks.range(position: .goalkeeper, metric: .metersPerMinute)
        #expect(keeper == nil)
        let unknown = LiteratureBenchmarks.range(position: nil, metric: .distanceKm)
        #expect(unknown == nil)
        let line = LiteratureBenchmarks.matchContext(position: nil, meters: 9000, activeSeconds: 90 * 60, language: .en)
        #expect(line == nil)
    }

    /// The ranges are mean ± SD of Miguel et al. 2022, table 1, merged per app position.
    @Test func rangesMatchThePublishedTable() throws {
        let defender = try #require(LiteratureBenchmarks.range(position: .defender, metric: .metersPerMinute))
        #expect(defender.low == 91 && defender.high == 111)
        let midfielder = try #require(LiteratureBenchmarks.range(position: .midfielder, metric: .distanceKm))
        #expect(midfielder.low == 9.0 && midfielder.high == 11.7)
        let forward = try #require(LiteratureBenchmarks.range(position: .forward, metric: .metersPerMinute))
        #expect(forward.low == 102 && forward.high == 120)
        #expect(forward.source.doi == "10.3390/healthcare10040594")
    }

    @Test func matchContextShowsTheRangeNotARank() throws {
        let line = try #require(LiteratureBenchmarks.matchContext(position: .midfielder, meters: 9360, activeSeconds: 90 * 60,
                                                                  language: .en))
        #expect(line.contains("104 m/min"))
        #expect(line.contains("92–120"))
        #expect(line.contains("midfielders"))
    }

    @Test func shortAppearanceGetsNoContext() {
        let line = LiteratureBenchmarks.matchContext(position: .forward, meters: 2000, activeSeconds: 15 * 60, language: .en)
        #expect(line == nil)
    }

    @Test func seasonContextAveragesMatchesOnly() throws {
        let match = summary(kind: .match, meters: 9000, minutes: 90)
        let training = summary(kind: .training, meters: 6000, minutes: 40)
        let line = try #require(LiteratureBenchmarks.seasonContext(position: .defender, matches: [match, match, training], language: .cs))
        #expect(line.contains("100 m/min"))
        #expect(line.contains("2 zápasů"))
        let none = LiteratureBenchmarks.seasonContext(position: .defender, matches: [training], language: .cs)
        #expect(none == nil)
    }

    @Test func seasonAndMatchLinesSkipMatchesTheCardLeavesOut() throws {
        let real = summary(kind: .match, meters: 9000, minutes: 90)
        var imported = summary(kind: .match, meters: 3000, minutes: 90)
        imported.importedFrom = .fit
        var partial = summary(kind: .match, meters: 3000, minutes: 90)
        partial.gpsShare = 0.5
        let line = try #require(LiteratureBenchmarks.seasonContext(position: .defender, matches: [real, imported, partial], language: .cs))
        #expect(line.contains("100 m/min"), "\(line)")
        #expect(line.contains("1 zápas"), "\(line)")
        #expect(LiteratureBenchmarks.seasonContext(position: .defender, matches: [imported, partial], language: .cs) == nil)
        #expect(LiteratureBenchmarks.matchContext(position: .defender, summary: real, language: .en) != nil)
        #expect(LiteratureBenchmarks.matchContext(position: .defender, summary: imported, language: .en) == nil)
        #expect(LiteratureBenchmarks.matchContext(position: .defender, summary: partial, language: .en) == nil)
    }

    @Test func sourceLineInEveryLanguageCitesTheStudy() {
        for language in AppLanguage.allCases {
            let line = LiteratureBenchmarks.sourceLine(language: language)
            #expect(line.contains("Miguel"))
            #expect(line.contains("Hz"))
        }
    }

    func summary(kind: SessionKind, meters: Double, minutes: Double) -> SessionSummary {
        var speeds: [Double] = []
        let seconds = Int(minutes * 60)
        for _ in 0..<seconds { speeds.append(meters / Double(seconds)) }
        var record = SessionRecord(kind: kind, startDate: Date(timeIntervalSince1970: 0))
        record.locations = Fixture.run(speeds: speeds)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: Double(seconds))]
        var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026)))
        summary.meters = meters
        summary.activeSeconds = minutes * 60
        return summary
    }
}
