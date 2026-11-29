import AppCore
import Foundation
import UserNotifications

/// The effort was skipped on the watch: one reminder half an hour after the session arrives.
/// Only for players who already allow notifications; this never asks for permission.
enum EffortReminder {
    private static let prefix = "effort-"
    private static let delay: TimeInterval = 30 * 60

    static func schedule(for id: UUID) async {
        let center = UNUserNotificationCenter.current()
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "How hard was it?")
        content.body = String(localized: "Rate the effort of your last session. It counts towards your training load.")
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: prefix + id.uuidString, content: content, trigger: trigger))
    }

    static func cancel(_ id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [prefix + id.uuidString])
    }
}
