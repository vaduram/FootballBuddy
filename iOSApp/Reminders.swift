import AppCore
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
        content.title = String(localized: "Morning check-in")
        content.body = String(localized: "Five quick questions about how you feel today.")
        var time = DateComponents()
        time.hour = hour
        time.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: checkInID, content: content, trigger: trigger))
    }

    private static let warmUpPrefix = "warm-up-"

    /// One-off reminders, rebuilt whenever the warm-up count or the training days change.
    static func scheduleWarmUps(at dates: [Date]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(warmUpPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !dates.isEmpty else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        for date in dates {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "FIFA 11+ warm-up")
            content.body = String(localized: "Training today? Start with the 20-minute FIFA 11+ warm-up.")
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = warmUpPrefix + String(Int(date.timeIntervalSince1970))
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    private static let bedtimePrefix = "bedtime-"

    /// One-off evening reminders, rebuilt whenever sleep, check-ins or fixtures change the bedtime.
    static func scheduleBedtimes(_ items: [(date: Date, body: String)]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(bedtimePrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !items.isEmpty else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        for item in items {
            let content = UNMutableNotificationContent()
            content.title = L10n.plan.reminderTitle
            content.body = item.body
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = bedtimePrefix + String(Int(item.date.timeIntervalSince1970))
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }
}
