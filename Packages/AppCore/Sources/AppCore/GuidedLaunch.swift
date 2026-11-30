import Foundation

/// "Start on watch" sends the plan through WatchConnectivity and wakes the watch app with HealthKit's
/// `startWatchApp`. The two travel separately: the plan can land before the launch or a little after it.
public enum GuidedLaunch {
    /// A plan made this long before the launch still belongs to it. The phone makes the plan and asks for the
    /// launch in the same tap, so this only absorbs a slow queue and clock differences (app default).
    public static let planWindow: TimeInterval = 10 * 60
    /// The iPhone stops waiting for the watch's answer after this long (app default). Developers report that
    /// the completion may never come when the watch is out of reach.
    public static let answerSeconds = 15.0

    public enum Action: Equatable, Sendable {
        /// A workout, test or match is open on the watch: a second workout session would end it.
        case ignore
        case open(GuidedPlan)
        /// The plan is on its way: wait on the watch and open it when it lands.
        case wait
    }

    /// The plan a launch at `requested` opens: the newest one sent around then and not started yet.
    public static func plan(for requested: Date, in plans: [GuidedPlan], lastStarted: UUID?) -> GuidedPlan? {
        plans.filter { $0.id != lastStarted && $0.created >= requested.addingTimeInterval(-planWindow) }
            .max { $0.created < $1.created }
    }

    public static func action(requested: Date, plans: [GuidedPlan], lastStarted: UUID?, busy: Bool) -> Action {
        if busy { return .ignore }
        return plan(for: requested, in: plans, lastStarted: lastStarted).map(Action.open) ?? .wait
    }

    /// A plan that lands after the launch opened `shown` and is newer takes its place while nothing has started: the
    /// player sent another workout within `planWindow`, and its launch came before its plan.
    public static func replacement(for shown: GuidedPlan, requested: Date, in plans: [GuidedPlan], lastStarted: UUID?) -> GuidedPlan? {
        guard let newest = plan(for: requested, in: plans, lastStarted: lastStarted), newest.created > shown.created else { return nil }
        return newest
    }
}

/// What "Start on watch" achieved, as the phone tells the player.
public enum GuidedLaunchOutcome: String, Sendable, CaseIterable {
    /// The watch app opened; the plan is there or on its way.
    case opened
    /// No Apple Watch is paired: nothing was sent.
    case notPaired
    /// Football Buddy is not on the watch: nothing was sent.
    case appMissing
    /// The plan is queued, but the watch did not open (asleep, locked, out of reach, or no answer in time).
    case notReached

    /// The plan is queued for the watch and the workout page says so for the rest of the day.
    public var planQueued: Bool { self == .opened || self == .notReached }

    public func message(_ language: AppLanguage = .current) -> String {
        let g = L10n.guided(language)
        switch self {
        case .opened: return g.openedOnWatch
        case .notPaired: return g.watchNotPaired
        case .appMissing: return g.watchAppMissing
        case .notReached: return g.watchNotReached
        }
    }
}
