import AppIntents
import SwiftUI
import WidgetKit

/// Control Center, the Smart Stack and the Action button on Apple Watch Ultra (watchOS 26): a tap opens the app
/// and starts recording, as "Start a match" does in Siri.
@available(watchOS 26.0, *)
struct StartMatchControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "FootballBuddyStartMatch") {
            ControlWidgetButton(action: StartControlIntent(.match)) {
                Label("Start match", systemImage: "soccerball")
                    .controlWidgetActionHint("Start match")
            }
            .tint(Theme.accent)
        }
        .displayName("Start match")
        .description("Opens Football Buddy and starts recording a match.")
    }
}

@available(watchOS 26.0, *)
struct StartTrainingControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "FootballBuddyStartTraining") {
            ControlWidgetButton(action: StartControlIntent(.training)) {
                Label("Start training", systemImage: "figure.run")
                    .controlWidgetActionHint("Start training")
            }
            .tint(Theme.accent)
        }
        .displayName("Start training")
        .description("Opens Football Buddy and starts recording a training.")
    }
}

/// `StartControlIntent` opens the app and runs there (WatchApp/WatchIntents.swift); the extension only
/// needs it to describe the controls.
enum StartControlRunner {
    static func start(_ style: StartStyle) throws {}
}
