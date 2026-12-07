import Foundation

/// What a start from Siri, the Shortcuts app or the Action button records on the watch.
public enum QuickStartStyle: String, Sendable, CaseIterable {
    /// The match the start screen offers now (kick-off from the fixtures), otherwise a training.
    case auto
    case match
    case training
}

/// What is open on the watch besides the start screen. A start from Siri, a control or a training prompt
/// records nothing over it: the watch keeps showing it.
public enum WatchActivity: Sendable, Equatable, CaseIterable {
    /// A match or training records, or its effort question or pitch marking is open.
    case session
    /// On screen (the list, a plan, waiting for the plan from the phone), holding a prepared workout session, running, or
    /// with its result not sent yet. Its result screen, with the result sent, does not count (H4): a start closes it.
    case guidedWorkout
    /// On screen (the choice, the intro, the cone check, the stage question) or running. Its result screen does not count
    /// (H4): a start closes it.
    case fitnessTest
}

public enum QuickStartDecision: Sendable, Equatable {
    case start(SessionKind)
    case busy(WatchActivity)
    /// `BatteryGuard` would save and end the session at its first check.
    case batteryLow
}

public enum QuickStart {
    /// `open`: what is open on the watch, `nil` on the start screen. `batteryLevel` is 0...1, negative when unknown.
    public static func decide(_ style: QuickStartStyle, matches: [WatchMatch], now: Date, open: WatchActivity?,
                              batteryLevel: Double, charging: Bool) -> QuickStartDecision {
        if let open { return .busy(open) }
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
        case .busy(.session): return t.watchBusy
        case .busy(.guidedWorkout): return t.watchGuidedOpen
        case .busy(.fitnessTest): return t.watchFitnessTestOpen
        case .batteryLow: return t.watchBatteryLow
        }
    }
}
