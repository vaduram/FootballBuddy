import AppCore
import AppIntents
import Foundation

enum StartStyle: String, AppEnum {
    case auto, match, training

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Session"
    static let caseDisplayRepresentations: [StartStyle: DisplayRepresentation] = [
        .auto: DisplayRepresentation(title: "Match or training", subtitle: "Match near kick-off, else training"),
        .match: DisplayRepresentation(title: "Match", subtitle: "Halves from your settings"),
        .training: DisplayRepresentation(title: "Training", subtitle: "Open session"),
    ]

    var quickStart: QuickStartStyle {
        switch self {
        case .auto: .auto
        case .match: .match
        case .training: .training
        }
    }
}

/// Settings > Action Button > Workout > Football Buddy on Apple Watch Ultra; First Press lists the styles.
struct StartSessionIntent: StartWorkoutIntent {
    static let title: LocalizedStringResource = "Start session"
    static let description = IntentDescription("Starts recording on this watch: the match kicking off now, otherwise a training.")
    static var suggestedWorkouts: [StartSessionIntent] {
        [StartSessionIntent(style: .auto), StartSessionIntent(style: .match), StartSessionIntent(style: .training)]
    }

    @Parameter(title: "Session")
    var workoutStyle: StartStyle

    init() {
        workoutStyle = .auto
    }

    var displayRepresentation: DisplayRepresentation {
        StartStyle.caseDisplayRepresentations[workoutStyle] ?? DisplayRepresentation(title: "Session")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        // A press during a session is not a request for a second one.
        try IntentStart.run(workoutStyle.quickStart, quietWhenBusy: true)
        return .result()
    }
}

struct StartMatchIntent: AppIntent {
    static let title: LocalizedStringResource = "Start match"
    static let description = IntentDescription("Starts recording a match on this watch.")

    @MainActor
    func perform() async throws -> some IntentResult {
        try IntentStart.run(.match, quietWhenBusy: false)
        return .result()
    }
}

struct StartTrainingIntent: AppIntent {
    static let title: LocalizedStringResource = "Start training"
    static let description = IntentDescription("Starts recording a training on this watch.")

    @MainActor
    func perform() async throws -> some IntentResult {
        try IntentStart.run(.training, quietWhenBusy: false)
        return .result()
    }
}

// Apple's recommended way to keep the deprecated (watchOS 26) property without a warning.
@available(*, deprecated)
extension StartMatchIntent {
    static var openAppWhenRun: Bool { true }
}

@available(*, deprecated)
extension StartTrainingIntent {
    static var openAppWhenRun: Bool { true }
}

struct PauseSessionIntent: PauseWorkoutIntent {
    static let title: LocalizedStringResource = "Pause session"

    @MainActor
    func perform() async throws -> some IntentResult {
        WorkoutController.current?.pauseFromIntent()
        return .result()
    }
}

struct ResumeSessionIntent: ResumeWorkoutIntent {
    static let title: LocalizedStringResource = "Resume session"

    @MainActor
    func perform() async throws -> some IntentResult {
        WorkoutController.current?.resumeFromIntent()
        return .result()
    }
}

enum IntentStart {
    @MainActor
    static func run(_ style: QuickStartStyle, quietWhenBusy: Bool) throws {
        guard let controller = WorkoutController.current else { return }
        let decision = controller.startFromIntent(style)
        if decision == .busy && quietWhenBusy { return }
        if let message = QuickStart.message(decision) {
            throw IntentMessage(text: message)
        }
    }
}

struct IntentMessage: Error, CustomLocalizedStringResourceConvertible {
    let text: String
    var localizedStringResource: LocalizedStringResource { "\(text)" }
}

/// Siri on the watch needs the phrase word for word (no flexible matching on Apple Watch).
struct WatchShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartMatchIntent(), phrases: [
            "Start a match in \(.applicationName)",
            "Record a match with \(.applicationName)",
        ], shortTitle: "Start match", systemImageName: "soccerball")
        AppShortcut(intent: StartTrainingIntent(), phrases: [
            "Start a training in \(.applicationName)",
            "Record a training with \(.applicationName)",
        ], shortTitle: "Start training", systemImageName: "figure.run")
    }
}
