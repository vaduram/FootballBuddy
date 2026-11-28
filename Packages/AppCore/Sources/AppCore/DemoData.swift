import Foundation

/// Deterministic synthetic session for previews and CI screenshots:
/// ten minutes of laps around a 100 x 60 m rectangle, 1 Hz GPS, a sprint every 90 s.
public enum DemoData {
    public static let durationSeconds = 600
    public static let maxHeartRate = 190.0
    public static let sprintEvery = 90
    public static let sprintLength = 5

    public static var report: SessionReport {
        SessionReport(locations: locations(), heartRates: heartRates(), maxHeartRate: maxHeartRate)
    }

    public static func locations() -> [LocationSample] {
        let origin = GeoCoordinate(latitude: 50, longitude: 15)
        let metersPerDegree = Geo.earthRadiusMeters * .pi / 180
        var along = 0.0
        return (0...durationSeconds).map { second in
            if second > 0 {
                along += speedKmh(at: second - 1) / 3.6
            }
            let (x, y) = pointOnLap(along)
            let coordinate = GeoCoordinate(
                latitude: origin.latitude + y / metersPerDegree,
                longitude: origin.longitude + x / (metersPerDegree * cos(origin.latitude * .pi / 180))
            )
            return LocationSample(time: Double(second), coordinate: coordinate, horizontalAccuracy: 5)
        }
    }

    public static func heartRates() -> [HeartRateSample] {
        stride(from: 0, through: durationSeconds, by: 5).map { second in
            let t = Double(second)
            let afterSprint = second % sprintEvery
            let boost = second >= sprintEvery && afterSprint < 25 ? 15.0 : 0
            return HeartRateSample(time: t, bpm: 125 + 30 * t / Double(durationSeconds) + 8 * sin(t / 50) + boost)
        }
    }

    static func speedKmh(at second: Int) -> Double {
        if second >= sprintEvery && second % sprintEvery < sprintLength {
            return 27
        }
        return 9 + 5 * sin(Double(second) / 40)
    }

    static func pointOnLap(_ along: Double) -> (x: Double, y: Double) {
        let s = along.truncatingRemainder(dividingBy: 320)
        switch s {
        case ..<100: return (s, 0)
        case ..<160: return (100, s - 100)
        case ..<260: return (260 - s, 60)
        default: return (0, 320 - s)
        }
    }
}
