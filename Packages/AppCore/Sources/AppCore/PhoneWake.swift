import Foundation

/// The live message the watch sends with a queued file: only it makes iOS run the phone app in the background
/// (docs/AUTOMATION.md); a queued file alone waits until the app is opened.
public enum PhoneWake {
    private static let key = "wake"
    public static var message: [String: Any] { [key: true] }

    /// How long the phone waits for the files behind the message, and in its own background refresh (design choices; iOS gives
    /// roughly half a minute and may take it back earlier).
    public static let waitSeconds = 20.0
    public static let refreshSeconds = 15.0

    public static func isWake(_ message: [String: Any]) -> Bool {
        message[key] as? Bool == true
    }

    /// The base of the application context, which is replaced as a whole. Before the player opened the app the phone has no
    /// Health data (they cannot be read while it is locked), so its settings and readiness would lack the resting heart rate
    /// and sleep: the watch then keeps what it was sent last.
    public static func contextBase(opened: Bool, fresh: [String: Any], last: [String: Any]) -> [String: Any] {
        opened ? fresh : last
    }
}
