import SwiftUI

@main
struct FootballBuddyWatchApp: App {
    @State private var controller = WorkoutController()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environment(controller)
                .tint(Theme.accent)
        }
    }
}

struct WatchRootView: View {
    @Environment(WorkoutController.self) private var controller

    var body: some View {
        switch controller.screen {
        case .start: StartView()
        case .setup: SetupView()
        case .workout: WorkoutPagesView()
        case .halftime: HalftimeView()
        case .finished: FinishedView()
        case .pitchMarking: PitchMarkingView()
        }
    }
}
