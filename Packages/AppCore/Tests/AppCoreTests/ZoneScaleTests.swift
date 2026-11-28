import AppCore
import Testing

struct ZoneScaleTests {
    let speed = ZoneScale.footballSpeedKmh

    @Test(arguments: [
        (0.0, "walk"), (7.19, "walk"), (7.2, "jog"), (19.8, "hsr"), (25.19, "hsr"), (25.2, "sprint"), (40.0, "sprint"),
    ])
    func lowerBoundIsInclusive(kmh: Double, expected: String) throws {
        let index = try #require(speed.bandIndex(for: kmh))
        #expect(speed.bands[index].id == expected)
    }

    @Test func belowFirstBandHasNoZone() {
        #expect(speed.bandIndex(for: -1) == nil)
    }

    @Test func heartRateZonesScaleWithMaximum() {
        #expect(ZoneScale.heartRate(maxHeartRate: 200).bands.map(\.lowerBound) == [0, 120, 140, 160, 180])
    }
}
