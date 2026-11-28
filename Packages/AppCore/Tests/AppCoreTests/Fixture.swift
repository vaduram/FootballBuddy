import AppCore

enum Fixture {
    static let origin = GeoCoordinate(latitude: 50, longitude: 15)
    static let metersPerDegreeLatitude = Geo.earthRadiusMeters * .pi / 180

    static func north(_ meters: Double) -> GeoCoordinate {
        GeoCoordinate(latitude: origin.latitude + meters / metersPerDegreeLatitude, longitude: origin.longitude)
    }

    /// A straight run north with 1 Hz fixes; `speeds[i]` (m/s) applies from second i to i + 1.
    static func run(speeds: [Double], accuracy: Double? = 5) -> [LocationSample] {
        var position = 0.0
        var samples = [LocationSample(time: 0, coordinate: north(0), horizontalAccuracy: accuracy)]
        for (index, speed) in speeds.enumerated() {
            position += speed
            samples.append(LocationSample(time: Double(index + 1), coordinate: north(position), horizontalAccuracy: accuracy))
        }
        return samples
    }
}

func isClose(_ a: Double, _ b: Double, tolerance: Double = 1e-6) -> Bool {
    abs(a - b) <= tolerance
}
