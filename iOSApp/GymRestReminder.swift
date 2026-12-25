import AppCore
import Foundation
import UserNotifications

/// The end of a gym rest while the phone is locked or shows something else: one notification with what comes next.
/// Only for players who already allow notifications; this never asks for permission.
enum GymRestReminder {
    /// The ring is in front and buzzes by itself, so the notification stays quiet.
    @MainActor static var ringOnScreen = false

    @MainActor static func schedule(ends: Date, body: String) {
        Reminders.enqueue(PhoneReminder.gymRestIdentifier) { await GymRestReminder.add(ends: ends, body: body) }
    }

    private static func add(ends: Date, body: String) async {
        let center = UNUserNotificationCenter.current()
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let left = ends.timeIntervalSinceNow
        guard left > 1 else { return }
        let content = UNMutableNotificationContent()
        content.title = L10n.gym.restOver
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: PhoneReminder.gymRestIdentifier, content: content, trigger: trigger))
    }

    /// Also takes away the one already shown: with the next set under way it says nothing new.
    @MainActor static func cancel() {
        Reminders.enqueue(PhoneReminder.gymRestIdentifier) {
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [PhoneReminder.gymRestIdentifier])
            center.removeDeliveredNotifications(withIdentifiers: [PhoneReminder.gymRestIdentifier])
        }
    }
}
