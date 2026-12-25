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
    /// A refused call reports nothing, so the lock is checked and asked for again, this many times at most.
    private static let maxAttempts = 5
    private static var attempt: Task<Void, Never>?

    /// `sessionRuns`: HealthKit reports the workout as running. That comes a moment after a start or a resume returns.
    static func lock(when sessionRuns: @escaping @MainActor () -> Bool) {
        cancel()
        let device = WKInterfaceDevice.current()
        guard device.waterResistanceRating != .ipx7 else { return }
        attempt = Task {
            let deadline = Date(timeIntervalSinceNow: patience)
            var attempts = 0
            while !Task.isCancelled, Date() < deadline {
                if WKApplication.shared().applicationState == .active, sessionRuns() {
                    if device.isWaterLockEnabled || attempts == maxAttempts { return }
                    device.enableWaterLock()
                    attempts += 1
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    /// The activity was paused, is at half-time or ended.
    static func cancel() {
        attempt?.cancel()
        attempt = nil
    }
}
