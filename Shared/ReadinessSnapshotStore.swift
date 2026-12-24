import AppCore
import Foundation
import WidgetKit

/// Hands the readiness snapshot to the widget extensions through the App Group container.
/// Without the App Group entitlement the container is `nil`: nothing is shared and the widgets
/// show their "open the app" state.
enum ReadinessSnapshotStore {
    static let appGroup = "group.com.martin.footballbuddy"

    fileprivate static var defaults: UserDefaults? {
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) != nil else { return nil }
        return UserDefaults(suiteName: appGroup)
    }

    static var isAvailable: Bool { defaults != nil }

    static func load() -> ReadinessSnapshot? {
        defaults?.data(forKey: ReadinessSnapshot.storageKey).flatMap(ReadinessSnapshot.decode)
    }

    /// Reloads the widgets only when what they show changes (or the day turns), to spare their
    /// refresh budget; a newer timestamp alone is stored silently.
    static func save(_ data: Data) {
        guard let defaults, let new = ReadinessSnapshot.decode(data) else { return }
        let old = defaults.data(forKey: ReadinessSnapshot.storageKey).flatMap(ReadinessSnapshot.decode)
        defaults.set(data, forKey: ReadinessSnapshot.storageKey)
        if let old, old.hasSameContent(as: new) { return }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func save(_ snapshot: ReadinessSnapshot) {
        guard let data = try? snapshot.encoded() else { return }
        save(data)
    }
}

/// The same container for the iPhone's "My week" and "Last session" widgets.
enum PlayerWidgetStore {
    static let weekKind = "FootballBuddyWeek"
    static let lastSessionKind = "FootballBuddyLastSession"

    static func load() -> PlayerWidgetData? {
        ReadinessSnapshotStore.defaults?.data(forKey: PlayerWidgetData.storageKey).flatMap(PlayerWidgetData.decode)
    }

    static func save(_ new: PlayerWidgetData) {
        guard let defaults = ReadinessSnapshotStore.defaults, let data = try? new.encoded() else { return }
        let old = load()
        guard old != new else { return }
        defaults.set(data, forKey: PlayerWidgetData.storageKey)
        if old?.days != new.days { WidgetCenter.shared.reloadTimelines(ofKind: weekKind) }
        if old?.last != new.last { WidgetCenter.shared.reloadTimelines(ofKind: lastSessionKind) }
    }
}
