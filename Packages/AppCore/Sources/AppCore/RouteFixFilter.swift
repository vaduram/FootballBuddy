import Foundation

/// Which GPS fixes may go into the workout route in Health: those the recording keeps, and no worse than 50 m
/// (Apple's guidance for route data, STORAGE_TRANSFER_BATTERY.md 3.1).
public enum RouteFixFilter {
    public static let maxAccuracyMeters = 50.0

    /// `secondsSinceStart` is the fix's time minus the session start; a negative value is a cached fix from before it.
    public static func keeps(horizontalAccuracy: Double, secondsSinceStart: Double) -> Bool {
        horizontalAccuracy >= 0 && horizontalAccuracy <= maxAccuracyMeters && secondsSinceStart >= 0
    }
}
