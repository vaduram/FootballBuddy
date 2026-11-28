/// What the watch hardware can deliver. The app probes it at runtime and
/// offers only the features the device supports.
public struct DeviceCapabilities: Sendable, Hashable, Codable {
    public var heartRate: Bool
    public var gps: Bool
    /// 800 Hz accelerometer and 200 Hz device motion during a workout.
    public var highRateMotion: Bool

    public init(heartRate: Bool, gps: Bool, highRateMotion: Bool) {
        self.heartRate = heartRate
        self.gps = gps
        self.highRateMotion = highRateMotion
    }

    public var features: [Feature] {
        Feature.allCases.filter(supports)
    }

    public func supports(_ feature: Feature) -> Bool {
        switch feature {
        case .distance, .speedZones, .sprints, .heatmap: gps
        case .heartRate, .heartRateZones: heartRate
        case .kickDetection: highRateMotion
        }
    }
}

public enum Feature: String, CaseIterable, Sendable, Codable {
    case distance
    case speedZones
    case sprints
    case heatmap
    case heartRate
    case heartRateZones
    case kickDetection

    public var title: String {
        switch self {
        case .distance: L10n.s.capabilityDistance
        case .speedZones: L10n.s.capabilitySpeedZones
        case .sprints: L10n.s.capabilitySprints
        case .heatmap: L10n.s.capabilityHeatmap
        case .heartRate: L10n.s.capabilityHeartRate
        case .heartRateZones: L10n.s.capabilityHeartRateZones
        case .kickDetection: L10n.s.capabilityKicks
        }
    }
}
