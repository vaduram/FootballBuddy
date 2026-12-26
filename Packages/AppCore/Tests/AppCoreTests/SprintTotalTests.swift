import Foundation
import Testing
@testable import AppCore

struct SprintTotalTests {
    @Test func theSummaryKeepsTheMetresOfAllSprints() {
        let record = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_790_000_000), effort: 7, seed: 3)
        let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        let summary = SessionSummary(record: record, analysis: analysis)
        let total = analysis.sprints.reduce(0) { $0 + $1.meters }
        #expect(total > 0)
        #expect(summary.sprintMeters == total)
    }
}
