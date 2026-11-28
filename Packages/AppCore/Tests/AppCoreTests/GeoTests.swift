import AppCore
import Testing

struct GeoTests {
    @Test func distanceAlongMeridianEqualsArcLength() {
        #expect(isClose(Geo.distanceMeters(Fixture.north(0), Fixture.north(100)), 100))
    }

    @Test func oneDegreeOfLongitudeOnEquator() {
        let distance = Geo.distanceMeters(
            GeoCoordinate(latitude: 0, longitude: 0),
            GeoCoordinate(latitude: 0, longitude: 1)
        )
        #expect(isClose(distance, 111_195.08, tolerance: 0.01))
    }

    @Test func distanceIsSymmetric() {
        let a = GeoCoordinate(latitude: 50.1, longitude: 14.4)
        let b = GeoCoordinate(latitude: 49.2, longitude: 16.6)
        #expect(isClose(Geo.distanceMeters(a, b), Geo.distanceMeters(b, a)))
    }
}
