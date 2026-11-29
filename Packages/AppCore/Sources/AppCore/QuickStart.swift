import Foundation

/// What a start from Siri, the Shortcuts app or the Action button records on the watch.
public enum QuickStartStyle: String, Sendable, CaseIterable {
    /// The match the start screen offers now (kick-off from the fixtures), otherwise a training.
    case auto
    case match
    case training
}

public enum QuickStartDecision: Sendable, Equatable {
    case start(SessionKind)
    /// A session, fitness test, guided workout or pitch marking is open on the watch.
    case busy
    /// `BatteryGuard` would save and end the session at its first check.
    case batteryLow
}

public enum QuickStart {
    /// `batteryLevel` is 0...1, negative when unknown.
    public static func decide(_ style: QuickStartStyle, matches: [WatchMatch], now: Date, idle: Bool,
                              batteryLevel: Double, charging: Bool) -> QuickStartDecision {
        guard idle else { return .busy }
        var battery = BatteryGuard()
        if battery.check(level: batteryLevel, charging: charging) == .saveAndEnd { return .batteryLow }
        switch style {
        case .auto: return .start(FixtureAutofill.currentMatch(matches, now: now) == nil ? .training : .match)
        case .match: return .start(.match)
        case .training: return .start(.training)
        }
    }

    /// What the watch says when it does not start; `nil` when it starts.
    public static func message(_ decision: QuickStartDecision, language: AppLanguage = .current) -> String? {
        let t = IntentStrings.strings(language)
        switch decision {
        case .start: return nil
        case .busy: return t.watchBusy
        case .batteryLow: return t.watchBatteryLow
        }
    }
}
