@testable import AppCore
import Testing

struct ReadinessBreakdownTests {
    private func sign(_ id: String, _ status: ComponentStatus, affected: Bool = false) -> ReadinessComponent {
        ReadinessComponent(id: id, title: id, status: status, detail: "", affected: affected)
    }

    private func score(_ contributions: [ScoreContribution]) -> ReadinessScore {
        ReadinessScore(value: 50, level: .orange, contributions: contributions, provisional: false, judged: 3, signs: 4)
    }

    @Test func onlyLostPointsStayOnTheCard() {
        let breakdown = ReadinessBreakdown(
            score: score([ScoreContribution(id: "wellness", points: -35, off: true),
                          ScoreContribution(id: "sleep", points: -2), ScoreContribution(id: "restingHR", points: 2)]),
            components: [sign("wellness", .deviation), sign("sleep", .normal), sign("restingHR", .normal),
                         sign("hrv", .insufficientData)])
        #expect(breakdown.took.map(\.id) == ["wellness", "sleep"])
        #expect(breakdown.usual == ["restingHR"])
        #expect(breakdown.notJudged == ["hrv"])
        #expect(breakdown.largest == "wellness")
        #expect(breakdown.headline(language: .en) == "Took the most: check-in")
        #expect(breakdown.foldedLines(language: .en) == ["As usual: resting heart rate", "Not judged today: HRV"])
    }

    @Test func nothingLostSaysSo() {
        let breakdown = ReadinessBreakdown(score: score([ScoreContribution(id: "wellness", points: 3),
                                                         ScoreContribution(id: "sleep", points: 0)]),
                                           components: [sign("wellness", .normal), sign("sleep", .expected)])
        #expect(breakdown.took.isEmpty)
        #expect(breakdown.largest == nil)
        #expect(breakdown.headline(language: .en) == "Nothing took points away")
        #expect(breakdown.foldedLines(language: .en) == ["As usual: check-in and sleep"])
    }

    @Test func withoutANumberTheSignsThatAreOffAreListed() {
        let breakdown = ReadinessBreakdown(score: nil, components: [
            sign("sleep", .deviation), sign("wellness", .normal), sign("restingHR", .deviation, affected: true),
        ])
        #expect(breakdown.took.map(\.id) == ["sleep"])
        #expect(breakdown.usual == ["wellness"])
        #expect(breakdown.notJudged == ["restingHR"])
        #expect(breakdown.largest == nil)
    }
}

extension LocalizationAuditTests {
    static func fields(of s: ReadinessBreakdownStrings) -> [String: [String]] {
        ["tookMost": [s.tookMost(Probe.texts[0])], "nothingTook": [s.nothingTook], "asUsual": [s.asUsual(Probe.texts[0])],
         "notJudged": [s.notJudged(Probe.texts[0])], "provisional": [s.provisional]]
    }
}
