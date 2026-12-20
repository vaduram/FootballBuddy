import AppCore
import Foundation
import Observation

/// The reminder counts and the thinning rule's memory (P36). They live in UserDefaults on this phone only: not in the settings,
/// so in no backup and no export, and nothing here is ever sent anywhere. The demo screens show made-up counts and never write them.
@MainActor
@Observable
final class ReminderEngagementStore {
    static let shared = ReminderEngagementStore()
    private static let key = "reminderEngagement"

    private(set) var value: ReminderEngagement
    var isDemo = false

    private init() {
        let saved = UserDefaults.standard.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(ReminderEngagement.self, from: $0) }
        value = saved ?? ReminderEngagement()
    }

    func update(_ change: (inout ReminderEngagement) -> Void) {
        var copy = value
        change(&copy)
        value = copy
        guard !isDemo, let data = try? JSONEncoder().encode(copy) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
    }

    func thinned(_ kind: ReminderKind, _ dates: [Date]) -> [Date] {
        value.thinned(kind, dates)
    }

    func isThinned(_ kind: ReminderKind) -> Bool {
        value.isThinned(kind)
    }

    /// Replaces what waits for `kind`: the identifiers go with the dates they were scheduled for.
    func setPending(_ kind: ReminderKind, identifiers: [(identifier: String, fires: Date)]) {
        update { $0.setPending(kind, identifiers) }
    }

    /// A tap on a delivered reminder.
    func tapped(identifier: String, firedAt: Date) {
        update { $0.acted(identifier: identifier, firedAt: firedAt, now: Date()) }
    }
}
