import Foundation

/// The part of the phone's settings the watch needs, sent as WatchConnectivity application context.
public struct WatchSettings: Codable, Sendable, Equatable {
    public static let contextKey = "settings"
    /// Session IDs the phone has saved, sent in the same application context (it is replaced as a whole).
    public static let ackedKey = "acked"

    public var maxHeartRate: Double
    public var halfMinutes: Int
    /// Record accelerometer windows around possible kicks. Optional: older phones do not send it.
    public var collectMotion: Bool?

    public init(maxHeartRate: Double, halfMinutes: Int, collectMotion: Bool? = nil) {
        self.maxHeartRate = maxHeartRate
        self.halfMinutes = halfMinutes
        self.collectMotion = collectMotion
    }

    public init(settings: AppSettings, maxHeartRate: Double) {
        self.init(maxHeartRate: maxHeartRate, halfMinutes: settings.defaultHalfMinutes, collectMotion: settings.collectKickData)
    }

    /// Application context only carries property-list values, so the settings travel as JSON data.
    public func context() throws -> [String: Any] {
        [Self.contextKey: try JSONEncoder().encode(self)]
    }

    public init?(context: [String: Any]) {
        guard let data = context[Self.contextKey] as? Data,
              let decoded = try? JSONDecoder().decode(WatchSettings.self, from: data) else { return nil }
        self = decoded
    }
}
