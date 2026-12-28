import Foundation

/// The parts of the app that belong to Football Buddy Plus once it is sold (docs/PLUS.md). Recording, today's readiness and
/// advice, warnings, the pain log, supplements and the player's own data are never on this list.
public enum PlusFeature: String, CaseIterable, Codable, Identifiable, Sendable {
    case trainingPlan, season, readinessDetail, replay, gymProgress, ownRuns, testTrends, longMobility, meals, watchScreen, widgets

    public var id: String { rawValue }
}

/// Who may use what. While Plus is not sold, everybody may use everything.
public struct PlusAccess: Sendable, Equatable {
    /// THE switch: `true` starts selling Plus. Everything in docs/PLUS.md has to be ready first.
    public static let isSelling = false
    /// Trends a player sees without Plus.
    public static let freeTrendWeeks = 4

    public var selling: Bool
    public var subscribed: Bool
    /// Played with the app before Plus was sold (`AppSettings.plusEarly`) and keeps everything.
    public var early: Bool

    public init(selling: Bool = PlusAccess.isSelling, subscribed: Bool = false, early: Bool = false) {
        self.selling = selling
        self.subscribed = subscribed
        self.early = early
    }

    public var hasPlus: Bool { !selling || subscribed || early }

    public func allows(_ feature: PlusFeature) -> Bool { hasPlus }

    /// What the watch and the widgets have to keep closed; empty while everything is open.
    public var locked: [PlusFeature] { PlusFeature.allCases.filter { !allows($0) } }
}

extension AppSettings {
    /// Was here before Plus was sold. A backup from that time has no mark yet, and its player is past the onboarding.
    public var keepsPlus: Bool { plusEarly ?? onboardingDone }

    /// At the first launch that sells Plus: whoever is past the onboarding was here before and keeps everything.
    /// - Returns: whether something changed.
    @discardableResult
    public mutating func markPlusEarly(selling: Bool = PlusAccess.isSelling) -> Bool {
        guard selling, plusEarly == nil else { return false }
        plusEarly = onboardingDone
        return true
    }
}

extension PlusAccess {
    /// A tester who switched "without Plus" on sees the app and the shop as a new player will, whatever they had before.
    public static func access(selling: Bool, subscribed: Bool, early: Bool, testingWithoutPlus: Bool) -> PlusAccess {
        PlusAccess(selling: selling || testingWithoutPlus, subscribed: subscribed, early: early && !testingWithoutPlus)
    }
}

extension GymSuggestion {
    /// Without Plus: last time's weight instead of a heavier one. A lighter one (missed reps, a long break) stays with its reason.
    public var withoutRaise: GymSuggestion {
        guard let load, let change, change > 0 else { return self }
        return GymSuggestion(load: ((load - change) * 10).rounded() / 10, reps: reps, seconds: seconds, reason: .noLoad)
    }
}
