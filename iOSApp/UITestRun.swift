import AppCore
import Foundation
import SwiftData

/// A run started by the UI tests (docs/UI_TESTS.md): the demo's guards stay on, so nothing touches Health, notifications or the
/// watch, but the app starts empty and writes to a store of its own. `-demo -uitest-store` opens it, `-uitest-reset` empties it
/// first, `-uitest-onboarded` skips the first-run questions.
struct UITestRun {
    let onboarded: Bool

    init?(arguments: [String]) {
        guard arguments.contains("-demo"), arguments.contains("-uitest-store") else { return nil }
        onboarded = arguments.contains("-uitest-onboarded")
        if arguments.contains("-uitest-reset") {
            try? FileManager.default.removeItem(at: Self.folder)
            UserDefaults.standard.removeObject(forKey: AppModel.formHalfKey)
        }
        try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
    }

    private static let folder = URL.applicationSupportDirectory.appending(path: "UITests", directoryHint: .isDirectory)

    var painLogFile: URL { Self.folder.appending(path: "PainLog.store") }

    /// A test that would silently run on an empty memory store proves nothing about saving, so this one may stop the app.
    func openStores() -> Persistence.Stores {
        let configuration = ModelConfiguration("UITests", schema: PersistenceSchema.schema,
                                               url: Self.folder.appending(path: "FootballBuddy.store"), cloudKitDatabase: .none)
        do {
            return Persistence.stores(container: try ModelContainer(for: PersistenceSchema.schema, configurations: configuration))
        } catch {
            fatalError("The UI tests' store could not be opened: \(error)")
        }
    }

    /// The settings of a first launch; a later launch reads the saved ones.
    var firstSettings: AppSettings {
        var settings = AppSettings()
        guard onboarded else { return settings }
        settings.onboardingDone = true
        settings.tourSeen = true
        settings.sleepProfile.needAsked = true
        settings.lookupConsentAnswered = Date()
        settings.kickNoticeAnswered = Date()
        return settings
    }
}
