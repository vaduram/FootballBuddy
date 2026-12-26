@testable import AppCore
import Foundation
import Testing

struct HeatThumbnailTests {
    private func map(_ columns: Int, _ rows: Int, _ value: (Int, Int) -> Double) -> Heatmap {
        Heatmap(columns: columns, rows: rows, values: (0..<rows).flatMap { row in (0..<columns).map { value($0, row) } })
    }

    @Test func aMapOfItsOwnSizeKeepsEveryCell() throws {
        let map = map(12, 8) { column, row in Double((column + row) % 16) / 15 }
        let small = try #require(HeatThumbnail(map)?.heatmap)
        // The busiest cell here is 15/15.
        for (a, b) in zip(map.values, small.values) { #expect(abs(a - b) < 1e-9) }
    }

    @Test func everySizeOfPitchKeepsThePlaceOfTheBusiestSpot() throws {
        for (columns, rows) in [(3, 2), (6, 4), (13, 9), (21, 14), (24, 18)] {
            for (atColumn, atRow) in [(0, 0), (columns - 1, 0), (0, rows - 1), (columns - 1, rows - 1), (columns / 2, rows / 2)] {
                let small = try #require(HeatThumbnail(map(columns, rows) { $0 == atColumn && $1 == atRow ? 1 : 0 })?.heatmap)
                let index = try #require(small.values.firstIndex(of: 1))
                let u = (Double(index % 12) + 0.5) / 12, v = (Double(index / 12) + 0.5) / 8
                #expect(abs(u - (Double(atColumn) + 0.5) / Double(columns)) <= 0.5 / Double(columns) + 0.5 / 12)
                #expect(abs(v - (Double(atRow) + 0.5) / Double(rows)) <= 0.5 / Double(rows) + 0.5 / 8)
            }
        }
    }

    @Test func evenPlayStaysEven() throws {
        for (columns, rows) in [(3, 2), (13, 9), (21, 14)] {
            let small = try #require(HeatThumbnail(map(columns, rows) { _, _ in 1 })?.heatmap)
            #expect(small.values.allSatisfy { $0 == 1 }, "\(columns) x \(rows)")
        }
    }

    @Test func anEmptyMapAndABrokenTextGiveNoPicture() throws {
        #expect(HeatThumbnail(map(12, 8) { _, _ in 0 }) == nil)
        for text in ["", "ff", String(repeating: "z", count: 96), String(repeating: "f", count: 97)] {
            let broken = try JSONDecoder().decode(HeatThumbnail.self, from: Data("{\"cells\":\"\(text)\"}".utf8))
            #expect(broken.heatmap == nil)
        }
    }

    @Test func aMatchSummaryCarriesItAndAnOldOneStillLoads() throws {
        let record = try #require(DemoData.library(now: Date(timeIntervalSince1970: 1_795_870_800)).first { $0.kind == .match })
        let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        let summary = SessionSummary(record: record, analysis: analysis)
        #expect(summary.heat == analysis.heatmap.flatMap(HeatThumbnail.init))
        #expect(summary.heat != nil)
        let data = try JSONEncoder().encode(summary)
        #expect(try JSONDecoder().decode(SessionSummary.self, from: data).heat == summary.heat)
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["heat"] = nil
        object["analysisVersion"] = 17
        let old = try JSONDecoder().decode(SessionSummary.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(old.heat == nil && old.isOutdated)
    }
}
