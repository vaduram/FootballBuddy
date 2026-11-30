import AppCore
import AppIntents
import SwiftUI
import WidgetKit

/// Control Center, the Lock Screen and the Action button (iOS 18): a tap opens the app on the morning
/// check-in, as "Open morning check-in" does in Siri.
@available(iOS 18.0, *)
struct CheckInControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "FootballBuddyCheckIn") {
            ControlWidgetButton(action: PhoneControlIntent(.checkIn)) {
                Label("Morning check-in", systemImage: "checklist")
                    .controlWidgetActionHint("Start check-in")
            }
            .tint(Theme.accent)
        }
        .displayName("Morning check-in")
        .description("Opens the morning check-in in Football Buddy.")
    }
}

@available(iOS 18.0, *)
struct AddTrainingControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "FootballBuddyAddTraining") {
            ControlWidgetButton(action: PhoneControlIntent(.addTraining)) {
                Label("Add a training", systemImage: "plus.circle")
                    .controlWidgetActionHint("Add a training")
            }
            .tint(Theme.accent)
        }
        .displayName("Add a training")
        .description("Opens Add a training in Football Buddy.")
    }
}

/// The extension can't reach the app's model. When the system runs `PhoneControlIntent` here (the app is
/// not running), the screen waits in the App Group until the app becomes active.
enum PhoneControlRunner {
    @MainActor
    static func open(_ screen: ControlRequest.Screen) {
        ControlRequestStore.save(screen)
    }
}
