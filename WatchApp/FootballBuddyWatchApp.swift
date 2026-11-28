import SwiftUI
import WatchKit

@main
struct FootballBuddyWatchApp: App {
    @WKApplicationDelegateAdaptor private var delegate: WatchAppDelegate
    @State private var controller = WorkoutController()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environment(controller)
                .tint(Theme.accent)
        }
    }
}

/// The system relaunches the app after a crash during a workout. The controller rebuilds the
/// session from its journal on launch and reattaches to the HealthKit session, so nothing more is needed here.
final class WatchAppDelegate: NSObject, WKApplicationDelegate {
    func handleActiveWorkoutRecovery() {}
}

struct WatchRootView: View {
    @Environment(WorkoutController.self) private var controller

    var body: some View {
        @Bindable var controller = controller
        Group {
            switch controller.screen {
            case .start: StartView()
            case .setup: SetupView()
            case .workout: WorkoutPagesView()
            case .halftime: HalftimeView()
            case .effort: EffortView()
            case .finished: FinishedView()
            case .pitchMarking: PitchMarkingView()
            case .strap: StrapView()
            }
        }
        .alert("Battery low", isPresented: $controller.batteryWarning) {
            Button("OK") {}
        } message: {
            Text("The session is saved automatically before the watch switches off.")
        }
    }
}
