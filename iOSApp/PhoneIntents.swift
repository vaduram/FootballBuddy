import AppCore
import AppIntents
import Foundation

struct TodayPlanIntent: AppIntent {
    static let title: LocalizedStringResource = "Get today's plan"
    static let description = IntentDescription("Says what Football Buddy suggests for today, your next match and whether the morning check-in is still open.")
    // Training and readiness are health-related: Siri asks to unlock the iPhone first.
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        var snapshot: ReadinessSnapshot?
        if let model = AppModel.current, model.settings.onboardingDone {
            // Launched in the background for Siri, the model has not read last night's sleep yet.
            await model.refreshHealth()
            snapshot = model.readinessSnapshot
        }
        let answer = IntentAnswers.todayPlan(snapshot, now: Date(), calendar: .current)
        return .result(dialog: "\(answer)")
    }
}

struct LastSessionIntent: AppIntent {
    static let title: LocalizedStringResource = "Get last session"
    static let description = IntentDescription("Says when your last match or training was, how long you played, the distance, sprints and top speed.")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let answer = IntentAnswers.lastSession(AppModel.current?.summaries ?? [], now: Date(), calendar: .current)
        return .result(dialog: "\(answer)")
    }
}

struct CheckInIntent: AppIntent {
    static let title: LocalizedStringResource = "Open morning check-in"
    static let description = IntentDescription("Opens the five check-in questions on the Today screen.")

    @MainActor
    func perform() async throws -> some IntentResult {
        PhoneControlRunner.open(.checkIn)
        return .result()
    }
}

struct AddTrainingIntent: AppIntent {
    static let title: LocalizedStringResource = "Add a training"
    static let description = IntentDescription("Opens Add a training with the workouts today allows.")

    @MainActor
    func perform() async throws -> some IntentResult {
        PhoneControlRunner.open(.addTraining)
        return .result()
    }
}

/// Morning check-in and Add a training from Siri, Shortcuts and the controls (`PhoneControlIntent`).
/// Before the model exists the screen waits in the App Group, as a request from the widget extension does.
enum PhoneControlRunner {
    @MainActor
    static func open(_ screen: ControlRequest.Screen) {
        guard let model = AppModel.current else {
            ControlRequestStore.save(screen)
            return
        }
        model.showScreen(screen)
    }
}

extension AppModel {
    /// Before the onboarding is done nothing opens: the screen would pop up once it ends, as a stale control request
    /// would (`ControlRequest.lifetime`).
    func showScreen(_ screen: ControlRequest.Screen) {
        guard settings.onboardingDone else { return }
        switch screen {
        case .checkIn:
            tab = .today
            showCheckIn = true
        case .addTraining:
            // The trainings live on the Training tab now.
            tab = .training
            trainingPath = [.addTraining]
        }
    }

    /// A quick action that launched the app, or a control whose intent ran in the widget extension while the app was not running.
    func openRequestedScreen() {
        if let action = launchAction {
            launchAction = nil
            perform(action)
        }
        guard let screen = ControlRequestStore.take() else { return }
        showScreen(screen)
    }
}

// Apple's recommended way to keep the deprecated (iOS 26) property without a warning.
@available(*, deprecated)
extension CheckInIntent {
    static var openAppWhenRun: Bool { true }
}

@available(*, deprecated)
extension AddTrainingIntent {
    static var openAppWhenRun: Bool { true }
}

struct FootballBuddyShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: TodayPlanIntent(), phrases: [
            "What's my plan today in \(.applicationName)",
            "What should I do today in \(.applicationName)",
            "Today's plan in \(.applicationName)",
        ], shortTitle: "Today's plan", systemImageName: "sun.max")
        AppShortcut(intent: CheckInIntent(), phrases: [
            "Log my morning check-in with \(.applicationName)",
            "Start my check-in in \(.applicationName)",
        ], shortTitle: "Morning check-in", systemImageName: "checklist")
        AppShortcut(intent: AddTrainingIntent(), phrases: [
            "Add a training in \(.applicationName)",
            "Add an extra training in \(.applicationName)",
        ], shortTitle: "Add a training", systemImageName: "plus.circle")
        AppShortcut(intent: LastSessionIntent(), phrases: [
            "How was my last session in \(.applicationName)",
            "My last session in \(.applicationName)",
        ], shortTitle: "Last session", systemImageName: "figure.run")
    }

    static let shortcutTileColor: ShortcutTileColor = .lime
}
