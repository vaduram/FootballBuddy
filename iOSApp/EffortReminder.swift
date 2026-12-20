import AppCore
import Foundation
import UserNotifications

/// The effort was skipped on the watch: a reminder half an hour after the session or the guided workout (H10) arrives, one at a time for the session
/// that started last (`PhoneReminder.effortChange`). Only for players who already allow notifications; this never asks
/// for permission.
enum EffortReminder {
    private static let delay: TimeInterval = 30 * 60
    /// The session's start in the request, so a later arrival can tell which session is the latest.
    private static let startKey = "sessionStart"

    @MainActor static func schedule(for id: UUID, start: Date) {
        schedule(identifier: PhoneReminder.effortIdentifier(id), start: start)
    }

    /// H10: a guided workout the watch logged without an effort. Its start orders it among the sessions' reminders: one
    /// "How hard was it?" stays, for what started last.
    @MainActor static func scheduleGuided(_ workout: WorkoutID, end: Date, minutes: Int) {
        schedule(identifier: PhoneReminder.guidedEffortIdentifier(workout, end: end), start: end.addingTimeInterval(-Double(minutes) * 60))
    }

    @MainActor private static func schedule(identifier: String, start: Date) {
        Reminders.enqueue(PhoneReminder.effortPrefix) { await EffortReminder.add(identifier, start: start) }
    }

    private static func add(_ identifier: String, start: Date) async {
        let center = UNUserNotificationCenter.current()
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let pending = await center.pendingNotificationRequests().map { request in
            (identifier: request.identifier,
             start: (request.content.userInfo[startKey] as? Double).map { Date(timeIntervalSince1970: $0) })
        }
        let change = PhoneReminder.effortChange(pending: pending, own: identifier, start: start)
        center.removePendingNotificationRequests(withIdentifiers: change.remove)
        let taken = change.remove
        await MainActor.run { ReminderEngagementStore.shared.update { $0.removePending(identifiers: taken) } }
        guard change.add else { return }
        // P36: while the player leaves these alone, a rating reminder comes only every sixth day or so.
        let fires = Date().addingTimeInterval(delay)
        // No reminder in the hour before a kickoff from the schedule: the rating waits for the Sessions tab.
        let kickoffs = await MainActor.run { Reminders.kickoffs }
        guard !QuietBeforeKickoff.apply(.effort, to: [fires], kickoffs: kickoffs, now: Date()).isEmpty else { return }
        let skipped = await MainActor.run { ReminderEngagementStore.shared.thinned(.effort, [fires]).isEmpty }
        guard !skipped else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "How hard was it?")
        content.body = String(localized: "Rate the effort of your last session. It counts towards your training load.")
        content.userInfo = [startKey: start.timeIntervalSince1970]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        await MainActor.run { ReminderEngagementStore.shared.update { $0.addPending(.effort, identifier: identifier, fires: fires) } }
    }

    @MainActor static func cancel(_ id: UUID) {
        cancel(identifier: PhoneReminder.effortIdentifier(id))
    }

    @MainActor static func cancelGuided(_ workout: WorkoutID, end: Date) {
        cancel(identifier: PhoneReminder.guidedEffortIdentifier(workout, end: end))
    }

    @MainActor private static func cancel(identifier: String) {
        Reminders.enqueue(PhoneReminder.effortPrefix) {
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
            await MainActor.run { ReminderEngagementStore.shared.update { $0.removePending(identifiers: [identifier]) } }
        }
    }
}
