import AppCore
import AppIntents
import Foundation

enum PhoneScreen: String, AppEnum {
    case checkIn, addTraining

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Screen"
    static let caseDisplayRepresentations: [PhoneScreen: DisplayRepresentation] = [
        .checkIn: DisplayRepresentation(title: "Morning check-in"),
        .addTraining: DisplayRepresentation(title: "Add a training"),
    ]

    var request: ControlRequest.Screen {
        switch self {
        case .checkIn: .checkIn
        case .addTraining: .addTraining
        }
    }
}

/// The action of the iOS 18 controls (iOSWidgets/PhoneControls.swift). Apple: a control opens its app with
/// an `OpenIntent` that is a member of both the app and the widget extension. In the app,
/// `PhoneControlRunner` opens the screen; in the extension it leaves the screen in the App Group for the app.
struct PhoneControlIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open screen"
    // Siri and Shortcuts already offer Open morning check-in and Add a training (iOSApp/PhoneIntents.swift).
    static let isDiscoverable = false

    @Parameter(title: "Screen")
    var target: PhoneScreen

    init() {
        target = .checkIn
    }

    init(_ target: PhoneScreen) {
        self.target = target
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        PhoneControlRunner.open(target.request)
        return .result()
    }
}

/// The App Group hand-over of a `ControlRequest`. Without the App Group entitlement there is nothing to
/// share: a control then works only when the system runs its intent in the app.
enum ControlRequestStore {
    private static var defaults: UserDefaults? {
        let group = ReadinessSnapshotStore.appGroup
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil else { return nil }
        return UserDefaults(suiteName: group)
    }

    static func save(_ screen: ControlRequest.Screen, now: Date = Date()) {
        guard let data = try? ControlRequest(screen: screen, date: now).encoded() else { return }
        defaults?.set(data, forKey: ControlRequest.storageKey)
    }

    /// The requested screen, once; `nil` when there is none or it is stale.
    static func take(now: Date = Date()) -> ControlRequest.Screen? {
        guard let defaults, let data = defaults.data(forKey: ControlRequest.storageKey) else { return nil }
        defaults.removeObject(forKey: ControlRequest.storageKey)
        return ControlRequest.decode(data)?.screen(at: now)
    }
}
