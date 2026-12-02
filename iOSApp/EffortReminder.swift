import AppCore
import Foundation
import UserNotifications

/// The effort was skipped on the watch: a reminder half an hour after the session arrives, one at a time for the session
/// that started last (`PhoneReminder.effortChange`). Only for players who already allow notifications; this never asks
/// for permission.
enum EffortReminder {
    private static let delay: TimeInterval = 30 * 60
    /// The session's start in the request, so a later arrival can tell which session is the latest.
    private static let startKey = "sessionStart"

    @MainActor static func schedule(for id: UUID, start: Date) {
        Reminders.enqueue(PhoneReminder.effortPrefix) { await EffortReminder.add(id, start: start) }
    }

    private static func add(_ id: UUID, start: Date) async {
        let center = UNUserNotificationCenter.current()
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let pending = await center.pendingNotificationRequests().map { request in
            (identifier: request.identifier,
             start: (request.content.userInfo[startKey] as? Double).map { Date(timeIntervalSince1970: $0) })
        }
        let change = PhoneReminder.effortChange(pending: pending, session: id, start: start)
        center.removePendingNotificationRequests(withIdentifiers: change.remove)
        guard change.add else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "How hard was it?")
        content.body = String(localized: "Rate the effort of your last session. It counts towards your training load.")
        content.userInfo = [startKey: start.timeIntervalSince1970]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: PhoneReminder.effortIdentifier(id), content: content, trigger: trigger))
    }

    @MainActor static func cancel(_ id: UUID) {
        Reminders.enqueue(PhoneReminder.effortPrefix) {
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [PhoneReminder.effortIdentifier(id)])
        }
    }
}
