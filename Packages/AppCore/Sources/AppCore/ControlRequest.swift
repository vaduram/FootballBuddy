import Foundation

/// A screen an iPhone control asked for (Morning check-in, Add a training). When the app is not running,
/// the system may run the control's intent in the widget extension, which leaves the request in the App
/// Group; the app opens the screen when it becomes active. A request older than `lifetime` is dropped,
/// so a control that never brought the app up does not open the check-in at a later launch.
public struct ControlRequest: Codable, Equatable, Sendable {
    public enum Screen: String, Codable, CaseIterable, Sendable {
        case checkIn, addTraining
    }

    public static let storageKey = "controlRequest"
    /// Covers a cold launch and unlocking the phone from a Lock Screen control.
    public static let lifetime: TimeInterval = 120

    public let screen: Screen
    public let date: Date

    public init(screen: Screen, date: Date) {
        self.screen = screen
        self.date = date
    }

    /// `nil` when the request is stale, or that far in the future after a clock change.
    public func screen(at now: Date) -> Screen? {
        abs(now.timeIntervalSince(date)) <= Self.lifetime ? screen : nil
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) -> ControlRequest? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(ControlRequest.self, from: data)
    }
}
