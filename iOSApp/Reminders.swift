import AppCore
import Foundation
import UserNotifications

/// The iPhone's reminders; their identifiers and what a tap opens are in AppCore (`PhoneReminder`). Each kind is rebuilt
/// whole: its pending requests are removed, then the new ones added.
enum Reminders {
    /// The rebuilds of one kind run one after another. They await between removing and adding, so two overlapping ones
    /// (a restore, new fixtures right after launch) would both remove first and both add, keeping an outdated reminder
    /// next to the new one.
    @MainActor private static var queues: [String: Task<Void, Never>] = [:]

    @MainActor static func enqueue(_ kind: String, _ work: @escaping @Sendable () async -> Void) {
        let previous = queues[kind]
        queues[kind] = Task {
            await previous?.value
            await work()
        }
    }

    /// The daily morning check-in reminder: the check-in only helps when it is filled in regularly. `ask` when the player
    /// turns it on; the top-up when the app opens (`ask: false`) never shows the permission prompt.
    @MainActor static func scheduleCheckIn(hour: Int?, ask: Bool) {
        enqueue(PhoneReminder.checkInIdentifier) { await Reminders.addCheckIn(hour: hour, ask: ask) }
    }

    private static func addCheckIn(hour: Int?, ask: Bool) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [PhoneReminder.checkInIdentifier])
        guard let hour else { return }
        if ask {
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return }
        } else {
            let status = await center.notificationSettings().authorizationStatus
            guard status == .authorized || status == .provisional else { return }
        }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Morning check-in")
        content.body = String(localized: "Five quick questions about how you feel today.")
        var time = DateComponents()
        time.hour = hour
        time.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: PhoneReminder.checkInIdentifier, content: content, trigger: trigger))
    }

    /// One-off reminders, rebuilt whenever the warm-up count or the training days change. One the evening before an early
    /// training (L13) says "tomorrow morning".
    @MainActor static func scheduleWarmUps(_ reminders: [FIFA11Plus.WarmUpReminder]) {
        enqueue(PhoneReminder.warmUpPrefix) { await Reminders.addWarmUps(reminders) }
    }

    private static func addWarmUps(_ reminders: [FIFA11Plus.WarmUpReminder]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.warmUpPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !reminders.isEmpty else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        for reminder in reminders {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "FIFA 11+ warm-up")
            content.body = reminder.eveningBefore
                ? String(localized: "Training tomorrow morning? Start with the 20-minute FIFA 11+ warm-up.")
                : String(localized: "Training today? Start with the 20-minute FIFA 11+ warm-up.")
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = PhoneReminder.identifier(PhoneReminder.warmUpPrefix, at: reminder.date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    /// One-off evening reminders, rebuilt whenever sleep, check-ins or fixtures change the bedtime.
    @MainActor static func scheduleBedtimes(_ items: [(date: Date, body: String)]) {
        enqueue(PhoneReminder.bedtimePrefix) { await Reminders.addBedtimes(items) }
    }

    private static func addBedtimes(_ items: [(date: Date, body: String)]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.bedtimePrefix) }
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
            let id = PhoneReminder.identifier(PhoneReminder.bedtimePrefix, at: item.date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    /// One-off Sunday reminders with a fixed text: no numbers that could be stale by Sunday, nothing from the
    /// pain log. The reminder is on by default, so until the player allows notifications it is delivered
    /// quietly (provisional) instead of asking at launch; `ask` (turned on in Settings) shows the prompt.
    @MainActor static func scheduleWeeklyReview(at dates: [Date], ask: Bool) {
        enqueue(PhoneReminder.weeklyReviewPrefix) { await Reminders.addWeeklyReview(at: dates, ask: ask) }
    }

    private static func addWeeklyReview(at dates: [Date], ask: Bool) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(PhoneReminder.weeklyReviewPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !dates.isEmpty else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status != .denied else { return }
        if status == .notDetermined || (ask && status == .provisional) {
            let options: UNAuthorizationOptions = ask ? [.alert, .sound] : [.alert, .sound, .provisional]
            let granted = (try? await center.requestAuthorization(options: options)) ?? false
            guard granted else { return }
        }

        let strings = L10n.weekReview
        for date in dates {
            let content = UNMutableNotificationContent()
            content.title = strings.title
            content.body = strings.notificationBody
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            let id = PhoneReminder.identifier(PhoneReminder.weeklyReviewPrefix, at: date)
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }
}

/// Opens the screen a tapped reminder belongs to. Set as the delegate at launch, so a tap that started
/// the app is not lost; it waits until the model is there.
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationRouter()

    @MainActor private var pending: String?
    @MainActor var onOpen: ((String) -> Void)? {
        didSet { flush() }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let identifier = response.notification.request.identifier
        Task { @MainActor in
            self.pending = identifier
            self.flush()
            completionHandler()
        }
    }

    /// A reminder that comes while the app is open still shows. With a delegate that leaves this out, iOS behaves as if
    /// it passed no options and the reminder is silent (UNUserNotificationCenterDelegate documentation).
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    @MainActor private func flush() {
        guard let pending, let onOpen else { return }
        self.pending = nil
        onOpen(pending)
    }
}

extension AppModel {
    /// `ask` when the player turns the reminder on or picks its hour. The top-up each time the app opens puts it back after
    /// notifications were allowed later in iOS Settings, after the phone was restored and in a newly chosen app language.
    func rescheduleCheckInReminder(ask: Bool = false) {
        guard !demo else { return }
        Reminders.scheduleCheckIn(hour: settings.checkInReminderHour, ask: ask)
    }

    /// U2: whether iOS Settings has notifications for the app turned off. Read each time the app becomes active, so the row
    /// in Settings goes when the player comes back with notifications allowed (and appears after a refused prompt).
    func refreshNotificationStatus() {
        guard !demo else { return }
        Task { @MainActor [weak self] in
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            self?.notificationsDenied = status == .denied
        }
    }

    /// A tapped reminder opens its screen. Before the onboarding is done nothing opens, as for Siri and the controls.
    func openNotification(_ identifier: String) {
        guard settings.onboardingDone, let reminder = PhoneReminder(identifier: identifier) else { return }
        switch reminder {
        case .checkIn:
            tab = .today
            if todayCheckIn == nil { showCheckIn = true }
        case .warmUp:
            tab = .today
            // As on Today: no warm-up on a day marked ill or after a pain-log emergency or head knock. The evening reminder
            // before an early training (L13) opens Today only, so "Done" is not logged on the evening before.
            if hasTeamTrainingToday && !painBlocksSuggestions && !readiness.ill { showWarmUp = true }
        case .bedtime:
            tab = .today
            todayPath = [.bedtime]
        case .weeklyReview:
            tab = .today
            todayPath = [.weekReview]
        case .effort(let id):
            tab = .sessions
            // A session deleted since leaves the player on the list.
            sessionsPath = summary(id) == nil ? [] : [.summary(id), .details(id)]
        case .guidedEffort(let workout, let end):
            tab = .today
            // Rated meanwhile (Done on the workout's page) or undone: Today only.
            guidedEffort = activityLog.first {
                $0.awaitsEffort && $0.workout == workout && Calendar.current.isDate($0.day, inSameDayAs: end)
            }.map { GuidedEffortTarget(entry: $0) }
        }
    }
}
