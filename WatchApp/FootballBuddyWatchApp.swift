import SwiftUI
import WatchKit

@main
struct FootballBuddyWatchApp: App {
    @WKApplicationDelegateAdaptor private var delegate: WatchAppDelegate
    @State private var controller = WorkoutController()
    @State private var fitnessTest = FitnessTestController()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environment(controller)
                .environment(fitnessTest)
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
    @Environment(FitnessTestController.self) private var fitnessTest

    var body: some View {
        if fitnessTest.isActive {
            FitnessTestRootView()
        } else {
            screen
        }
    }

    @ViewBuilder private var screen: some View {
        switch controller.screen {
        case .start: StartView()
        case .setup: SetupView()
        case .workout: WorkoutPagesView()
        case .halftime: HalftimeView()
        case .finished: FinishedView()
        case .pitchMarking: PitchMarkingView()
        case .strap: StrapView()
        }
    }
}
