import Testing
@testable import AppCore

struct ZoneBarTests {
    @Test func barsAreMeasuredAgainstTheLongestZone() {
        let bars = ZoneBar.bars(zones: 5, seconds: [0, 15, 1200, 4055, 125])
        #expect(bars.map(\.number) == [1, 2, 3, 4, 5])
        #expect(bars.map(\.time) == ["0:00", "0:15", "20:00", "1:07:35", "2:05"])
        #expect(bars[0].fraction == 0)
        #expect(bars[3].fraction == 1)
        #expect(abs(bars[2].fraction - 1200.0 / 4055) < 1e-9)
    }

    @Test func missingTimeIsAnEmptyBar() {
        let bars = ZoneBar.bars(zones: 5, seconds: [])
        #expect(bars.count == 5)
        #expect(bars.allSatisfy { $0.fraction == 0 && $0.seconds == 0 })
        #expect(ZoneBar.bars(zones: 0, seconds: [1]).isEmpty)
    }
}
