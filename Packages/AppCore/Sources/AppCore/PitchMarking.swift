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

    /// The mean `horizontalAccuracy` of the accepted fixes, in metres, as the watch reported it; `nil` without a fix.
    public var meanReportedAccuracy: Double? {
        fixes.isEmpty ? nil : fixes.compactMap(\.horizontalAccuracy).reduce(0, +) / Double(fixes.count)
    }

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

/// Marking a pitch on the watch: four corners in order around the pitch, fitted to a rectangle (`PitchFit`).
public struct PitchMarking: Sendable {
    public private(set) var corners: [GeoCoordinate] = []
    /// Sum and count of the accuracies of every fix that went into a marked corner.
    private var reportedAccuracySum = 0.0
    private var usedFixes = 0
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
        reportedAccuracySum += current.fixes.compactMap(\.horizontalAccuracy).reduce(0, +)
        usedFixes += current.fixes.count
        corners.append(corner)
        current.reset()
        return true
    }

    /// The rectangle closest to the four marked corners; `nil` until the fourth is marked, and for corners that span none.
    public var fit: PitchFit? {
        isComplete ? PitchFit.rectangle(through: corners) : nil
    }

    /// The pitch to send: the fitted corners, in the order they were marked. `nil` when `PitchProjector` rejects them.
    public func calibration(name: String) -> PitchCalibration? {
        guard let fit else { return nil }
        let pitch = PitchCalibration(name: name, corners: fit.corners)
        guard PitchProjector(calibration: pitch) != nil else { return nil }
        return pitch
    }

    /// The mean accuracy the watch reported for the fixes behind the corners, in metres. Not measured by the app.
    public var meanReportedAccuracy: Double? {
        usedFixes > 0 ? reportedAccuracySum / Double(usedFixes) : nil
    }

    /// After the fourth corner: how far the marked corners were from the rectangle and what the watch reported, each
    /// rounded to a whole metre. Shown as it is; no marking is rejected for it.
    public func resultLine(_ strings: PitchStrings = .current) -> String? {
        guard let fit, let accuracy = meanReportedAccuracy else { return nil }
        return strings.markingResult(Int(fit.residualMeters.rounded()), Int(accuracy.rounded()))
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
