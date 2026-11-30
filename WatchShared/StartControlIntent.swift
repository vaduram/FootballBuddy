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
}

/// The action of the watchOS 26 controls (WatchComplication/StartControls.swift). Apple: a control opens its
/// app with an `OpenIntent` that is a member of both the app and the widget extension. The system runs it in
/// the app, whose `StartControlRunner` starts recording; the extension's does nothing.
struct StartControlIntent: OpenIntent {
    static let title: LocalizedStringResource = "Start session"
    // Siri and Shortcuts already offer Start match and Start training (WatchIntents.swift).
    static let isDiscoverable = false

    @Parameter(title: "Session")
    var target: StartStyle

    init() {
        target = .auto
    }

    init(_ target: StartStyle) {
        self.target = target
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try StartControlRunner.start(target)
        return .result()
    }
}
