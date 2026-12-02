import AppCore
import Foundation
import UserNotifications

/// A "Start training / match" tap from a prompt, handed from the notification delegate to the controller.
@MainActor
enum PromptInbox {
    static let notification = Notification.Name("FootballBuddyStartFromPrompt")
    static var pending: SessionKind?

    static func deliver(_ kind: SessionKind) {
        pending = kind
        NotificationCenter.default.post(name: notification, object: nil)
    }
}

/// Local notifications at team training time and shortly before kick-off. watchOS lets a third-party
/// app start a workout only after the player taps, so the prompt offers the start instead of doing it.
enum TrainingPromptScheduler {
    static let trainingCategory = "training-prompt"
    static let matchCategory = "match-prompt"
    static let startAction = "start"
    static let notNowAction = "not-now"

    static func registerCategories() {
        let s = L10n.schedule()
        let notNow = UNNotificationAction(identifier: notNowAction, title: s.actionNotNow, options: [])
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: trainingCategory,
                                   actions: [UNNotificationAction(identifier: startAction, title: s.actionStartTraining, options: [.foreground]), notNow],
                                   intentIdentifiers: []),
            UNNotificationCategory(identifier: matchCategory,
                                   actions: [UNNotificationAction(identifier: startAction, title: s.actionStartMatch, options: [.foreground]), notNow],
                                   intentIdentifiers: []),
        ])
    }

    /// Replaces the pending prompts with the ones the phone's latest settings call for.
    static func update(with settings: WatchSettings) async {
        let center = UNUserNotificationCenter.current()
        let prompts = TrainingPrompts.plan(now: Date(), sessions: settings.teamSessions ?? [],
                                           matches: settings.upcomingMatches ?? [], teamPause: settings.teamPause,
                                           calendar: .current)
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(TrainingPrompts.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard !prompts.isEmpty else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }
        registerCategories()
        for prompt in prompts {
            let content = UNMutableNotificationContent()
            content.title = prompt.title
            content.body = prompt.body
            content.sound = .default
            content.categoryIdentifier = prompt.kind == .match ? matchCategory : trainingCategory
            content.userInfo = ["kind": prompt.kind.rawValue]
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: prompt.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: prompt.id, content: content, trigger: trigger))
        }
    }

    /// A session has started: the prompts due in the next hours would only interrupt it.
    static func withdrawPrompts(sessionStart: Date) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map { request in
            (id: request.identifier, fireDate: (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate())
        }
        let ids = TrainingPrompts.idsToWithdraw(pending: pending, sessionStart: sessionStart)
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    /// The kind to start for a tapped "Start" action; `nil` for "Not now", a dismissal or a plain tap.
    static func kindToStart(_ response: UNNotificationResponse) -> SessionKind? {
        guard response.notification.request.identifier.hasPrefix(TrainingPrompts.idPrefix),
              response.actionIdentifier == startAction else { return nil }
        return (response.notification.request.content.userInfo["kind"] as? String).flatMap(SessionKind.init(rawValue:)) ?? .training
    }
}
