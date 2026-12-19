import Foundation

/// Weighted mean of GPS fixes taken while the player stands on a corner flag. It smooths the noise of single fixes, not an offset they all share, so the corner can stay off by that offset.
public struct CornerAverager: Sendable {
    public let maxAccuracy: Double
    public let requiredFixes: Int
    public private(set) var fixes: [LocationSample] = []

    public init(maxAccuracy: Double = 10, requiredFixes: Int = 5) {
        self.maxAccuracy = maxAccuracy
        self.requiredFixes = requiredFixes
    }

    public mutating func add(_ fix: LocationSample) {
        guard let accuracy = fix.horizontalAccuracy, accuracy > 0, accuracy <= maxAccuracy else { return }
        fixes.append(fix)
    }

    public mutating func reset() {
        fixes.removeAll()
    }

    public var isReady: Bool { fixes.count >= requiredFixes }

    /// Inverse-variance weighted mean of the accepted fixes.
    public var estimate: GeoCoordinate? {
        guard !fixes.isEmpty else { return nil }
        var latitude = 0.0, longitude = 0.0, total = 0.0
        for fix in fixes {
            let accuracy = fix.horizontalAccuracy ?? maxAccuracy
            let weight = 1 / (accuracy * accuracy)
            latitude += fix.coordinate.latitude * weight
            longitude += fix.coordinate.longitude * weight
            total += weight
        }
        return GeoCoordinate(latitude: latitude / total, longitude: longitude / total)
    }
}

/// Marking a pitch on the watch: four corners in order around the pitch.
public struct PitchMarking: Sendable {
    public private(set) var corners: [GeoCoordinate] = []
    public var current = CornerAverager()

    public init() {}

    public var nextCornerIndex: Int { corners.count }
    public var isComplete: Bool { corners.count == 4 }

    public mutating func add(_ fix: LocationSample) {
        guard !isComplete else { return }
        current.add(fix)
    }

    /// Takes the averaged position of the current corner; false while there are too few good fixes.
    @discardableResult
    public mutating func markCorner() -> Bool {
        guard !isComplete, current.isReady, let corner = current.estimate else { return false }
        corners.append(corner)
        current.reset()
        return true
    }

    public func calibration(name: String) -> PitchCalibration? {
        guard isComplete else { return nil }
        let pitch = PitchCalibration(name: name, corners: corners)
        guard PitchProjector(calibration: pitch) != nil else { return nil }
        return pitch
    }

    /// Sent to the phone as WatchConnectivity user info.
    public static let userInfoKey = "pitch"

    public static func userInfo(_ pitch: PitchCalibration) throws -> [String: Any] {
        [userInfoKey: try JSONEncoder().encode(pitch)]
    }

    public static func pitch(fromUserInfo userInfo: [String: Any]) -> PitchCalibration? {
        guard let data = userInfo[userInfoKey] as? Data else { return nil }
        return try? JSONDecoder().decode(PitchCalibration.self, from: data)
    }
}
