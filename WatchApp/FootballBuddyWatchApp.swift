import AppCore
import HealthKit
import SwiftUI
import UserNotifications
import WatchKit

@main
struct FootballBuddyWatchApp: App {
    @WKApplicationDelegateAdaptor private var delegate: WatchAppDelegate
    @State private var controller = WorkoutController()
    @State private var fitnessTest = FitnessTestController()
    @State private var guided = GuidedWorkoutController()
    @State private var gym = GymWatchController()
    @State private var kicks = KickRecorderController()

    var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environment(controller)
                .environment(fitnessTest)
                .environment(guided)
                .environment(gym)
                .environment(kicks)
                .tint(Theme.accent)
                .toggleStyle(SwitchStyle())
                .task {
                    // The strap belongs to the match controller; a fitness test or a guided workout borrows its readings.
                    let test = fitnessTest
                    let workout = controller
                    let guidedWorkout = guided
                    let gymSession = gym
                    let kickRecorder = kicks
                    workout.onStrapHeartRate = { [weak test, weak guidedWorkout] bpm, date in
                        test?.addStrapHeartRate(bpm, at: date)
                        guidedWorkout?.addStrapHeartRate(bpm, at: date)
                    }
                    test.prepareStrap = { [weak workout] in workout?.prepareStrapForFitnessTest() }
                    guidedWorkout.prepareStrap = { [weak workout] in workout?.prepareStrapForFitnessTest() }
                    guidedWorkout.watchMaxHeartRate = { [weak workout] in workout?.maxHeartRate }
                    guidedWorkout.watchEffortScale = { [weak workout] in workout?.effortScale }
                    guidedWorkout.isOtherWorkoutOpen = { [weak workout, weak test, weak gymSession, weak kickRecorder] in
                        (workout?.hasOpenSession ?? false) || (test?.blocksStart ?? false) || (gymSession?.blocksStart ?? false)
                            || (kickRecorder?.blocksStart ?? false)
                    }
                    guidedWorkout.closeOtherFinished = { [weak test] in test?.closeFinished() }
                    gymSession.isOtherWorkoutOpen = { [weak workout, weak test, weak guidedWorkout, weak kickRecorder] in
                        (workout?.hasOpenSession ?? false) || (test?.blocksStart ?? false) || (guidedWorkout?.blocksStart ?? false)
                            || (kickRecorder?.blocksStart ?? false)
                    }
                    kickRecorder.isOtherWorkoutOpen = { [weak workout, weak test, weak guidedWorkout, weak gymSession] in
                        (workout?.hasOpenSession ?? false) || (test?.blocksStart ?? false) || (guidedWorkout?.blocksStart ?? false)
                            || (gymSession?.blocksStart ?? false)
                    }
                    // In the order WatchRootView shows them. A result screen does not count (H4): a start closes it.
                    workout.openFlow = { [weak guidedWorkout, weak test, weak gymSession, weak kickRecorder] in
                        // A gym session is a workout of its own kind; the busy message of the guided workout fits it.
                        if guidedWorkout?.blocksStart == true || gymSession?.blocksStart == true || kickRecorder?.blocksStart == true { return .guidedWorkout }
                        if test?.blocksStart == true { return .fitnessTest }
                        return nil
                    }
                    workout.closeFinishedFlows = { [weak guidedWorkout, weak test, weak kickRecorder] in
                        kickRecorder?.close()
                        guidedWorkout?.closeFinished()
                        test?.closeFinished()
                    }
                }
        }
        // Completed when the closure returns, so it waits until the phone's data is in (PhoneSync.receivePending).
        .backgroundTask(.watchConnectivity) { [controller] _ in
            await controller.receivePhoneData()
        }
    }
}

/// The system relaunches the app after a crash during a workout. The controller rebuilds the
/// session from its journal on launch and reattaches to the HealthKit session, so nothing more is needed here.
final class WatchAppDelegate: NSObject, WKApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching() {
        UNUserNotificationCenter.current().delegate = self
        TrainingPromptScheduler.registerCategories()
    }

    func handleActiveWorkoutRecovery() {}

    /// "Start on watch" on the phone (`HKHealthStore.startWatchApp`). The system "launches or wakes the corresponding
    /// Watch app in the background and calls this method" (WKApplicationDelegate docs); the guided controller prepares
    /// a workout session to bring the app to the front (WORKOUTS.md §5.3). The plan comes through WatchConnectivity.
    func handle(_ workoutConfiguration: HKWorkoutConfiguration) {
        // A gym session carries the weights activity type; the guided library workouts never do.
        if workoutConfiguration.activityType == GymHealthConfiguration.configuration.activityType {
            Task { @MainActor in GymLaunchInbox.deliver() }
        } else {
            Task { @MainActor in GuidedLaunchInbox.deliver(workoutConfiguration) }
        }
    }

    /// "Start training" / "Start match" on a training-time prompt starts recording.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        if let kind = TrainingPromptScheduler.kindToStart(response) {
            Task { @MainActor in PromptInbox.deliver(kind) }
        }
        completionHandler()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

struct WatchRootView: View {
    @Environment(WorkoutController.self) private var controller
    @Environment(FitnessTestController.self) private var fitnessTest
    @Environment(GuidedWorkoutController.self) private var guided
    @Environment(GymWatchController.self) private var gym
    @Environment(KickRecorderController.self) private var kicks
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var controller = controller
        Group {
            if gym.isActive {
                GymWatchRootView()
            } else if guided.isActive {
                GuidedRootView()
            } else if fitnessTest.isActive {
                FitnessTestRootView()
            } else if kicks.isActive {
                KickRecorderRootView()
            } else {
                switch controller.screen {
                case .start: StartView()
                case .setup: SetupView()
                case .refereeNotice: RefereeNoticeView()
                case .workout: WorkoutPagesView()
                case .halftime: HalftimeView()
                case .effort: EffortView()
                case .finished: FinishedView()
                case .pitchMarking: PitchMarkingView()
                case .strap: StrapView()
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                controller.appDidEnterBackground()
                guided.appDidEnterBackground()
            } else if phase == .active {
                controller.appDidBecomeActive()
                guided.appDidBecomeActive()
                controller.resendPendingTransfers()
                controller.askHealthAheadOfStart()
            }
        }
        .alert("Battery low", isPresented: $controller.batteryWarning) {
            Button("OK") {}
        } message: {
            Text("The session is saved automatically before the watch switches off.")
        }
        .modifier(ResumeTrackingAlert(isPresented: $controller.askToResume) { controller.resumeTracking() })
    }
}
