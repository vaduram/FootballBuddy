import Foundation
import Testing
@testable import AppCore

struct UsualRangeTests {
    private func session(_ day: Int, _ kind: SessionKind = .match, km: Double, gps: Double? = 1) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: Date(timeIntervalSince1970: Double(day) * 86_400))
        var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                              context: AnalysisContext(currentYear: 2026)))
        summary.meters = km * 1000
        summary.gpsShare = gps
        return summary
    }

    private func range(_ earlier: [SessionSummary], today: Int = 100) -> UsualRange? {
        let now = session(today, km: 10)
        return UsualRange.matches(before: now, in: earlier + [now]) { $0.meters / 1000 }
    }

    @Test func needsFiveEarlierMatches() {
        let four = (1...4).map { session($0, km: 9) }
        #expect(range(four) == nil)
        #expect(range(four + [session(5, .training, km: 9), session(6, km: 9, gps: 0.1), session(120, km: 9)]) == nil)
        #expect(range(four + [session(5, km: 9)]) == UsualRange(low: 9, high: 9))
    }

    @Test func isTheMiddleHalfOfTheLastTen() {
        let old = (1...5).map { session($0, km: 1) }
        let recent = (0...9).map { session(20 + $0, km: Double($0)) }
        #expect(range(old + recent) == UsualRange(low: 2.25, high: 6.75))
    }

    @Test func trackKeepsTheValueInside() {
        let usual = UsualRange(low: 8, high: 10)
        #expect(abs(usual.track(9).value - 0.5) < 1e-9)
        #expect(usual.track(30).value == 1)
        #expect(usual.track(0).value == 0)
        let flat = UsualRange(low: 0, high: 0).track(0)
        #expect(flat.low <= flat.high && (0...1).contains(flat.value))
    }
}
