import Foundation
import WatchKit

/// Water Lock during an activity, so a sleeve, sweat or a tackle cannot press Pause or End. Apple: it can be enabled only "when
/// the app is running in the foreground during an active workout or location session", on a watch whose `waterResistanceRating`
/// is `.wr50`, and "remains active until the user unlocks it. You can't programmatically unlock the watch." The rating also has
/// `.wr100` (Apple Watch Ultra), which that sentence does not name; the call is made there too and only `.ipx7` is left out.
@MainActor
enum ScreenLock {
    /// A start with the wrist down or from the iPhone waits for the screen this long; later the player may be about to press something.
    private static let patience: TimeInterval = 60
    private static var waitsUntil: Date?

    /// Only after the workout session has started.
    static func lock() {
        guard WKInterfaceDevice.current().waterResistanceRating != .ipx7 else { return }
        guard WKApplication.shared().applicationState == .active else {
            waitsUntil = Date(timeIntervalSinceNow: patience)
            return
        }
        waitsUntil = nil
        WKInterfaceDevice.current().enableWaterLock()
    }

    static func becameActive() {
        guard let until = waitsUntil else { return }
        waitsUntil = nil
        if Date() < until { lock() }
    }

    /// The activity was paused or is at half-time.
    static func cancel() { waitsUntil = nil }
}
