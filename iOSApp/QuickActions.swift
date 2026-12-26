import AppCore
import UIKit

/// The menu under the app's icon on the Home Screen. iOS shows at most four.
enum QuickAction: String, CaseIterable {
    case checkIn, addTraining, homeStrength, pain

    private var title: String {
        switch self {
        case .checkIn: String(localized: "Morning check-in")
        case .addTraining: String(localized: "Add a training")
        case .homeStrength: HomeStrengthStrings.strings(.current).title
        case .pain: L10n.pain.logPain
        }
    }

    private var symbol: String {
        switch self {
        case .checkIn: "checklist"
        case .addTraining: "plus"
        case .homeStrength: "figure.strengthtraining.functional"
        case .pain: "bandage"
        }
    }

    /// Set again at every opening, so that a changed app language reaches the menu.
    @MainActor
    static func publish() {
        UIApplication.shared.shortcutItems = allCases.map {
            UIApplicationShortcutItem(type: $0.rawValue, localizedTitle: $0.title, localizedSubtitle: nil,
                                      icon: UIApplicationShortcutIcon(systemImageName: $0.symbol))
        }
    }
}

extension AppModel {
    /// Before the onboarding is done nothing opens, as for Siri and the controls.
    func perform(_ action: QuickAction) {
        guard settings.onboardingDone else { return }
        switch action {
        case .checkIn: showScreen(.checkIn)
        case .addTraining: showScreen(.addTraining)
        case .homeStrength:
            tab = .training
            trainingPath = [settings.homeStrength.isOn ? .homeStrength : .homeStrengthSetup]
        case .pain: painSheet = .entry(nil)
        }
    }
}

/// SwiftUI has no way in for quick actions; only the scene's delegate gets them.
final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem) async -> Bool {
        guard let action = QuickAction(rawValue: shortcutItem.type), let model = AppModel.current else { return false }
        model.perform(action)
        return true
    }
}
