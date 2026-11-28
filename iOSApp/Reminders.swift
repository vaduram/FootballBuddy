import Foundation
import UserNotifications

/// The daily morning check-in reminder: the check-in only helps when it is filled in regularly.
enum Reminders {
    private static let checkInID = "morning-check-in"

    static func scheduleCheckIn(hour: Int?) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [checkInID])
        guard let hour else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        let content = UNMutableNotificationContent()
        content.title = "Morning check-in"
        content.body = "Five quick questions about how you feel today."
        var time = DateComponents()
        time.hour = hour
        time.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: checkInID, content: content, trigger: trigger))
    }
}
