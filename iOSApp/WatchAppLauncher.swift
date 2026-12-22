import AppCore
import Foundation
import HealthKit

/// Wakes the watch app for a guided workout after its plan was queued. HealthKit says only whether the launch
/// worked, not why not (watch asleep, locked, out of reach), and the answer may never come, so the phone gives
/// up after `GuidedLaunch.answerSeconds`.
enum WatchAppLauncher {
    private static let store = HKHealthStore()

    static func open(_ activity: WorkoutActivity) async -> GuidedLaunchOutcome {
        await open(activity.healthConfiguration)
    }

    static func open(_ configuration: HKWorkoutConfiguration) async -> GuidedLaunchOutcome {
        guard HKHealthStore.isHealthDataAvailable() else { return .notReached }
        return await withCheckedContinuation { continuation in
            let answer = FirstAnswer(continuation)
            store.startWatchApp(with: configuration) { success, _ in
                answer.resume(success ? .opened : .notReached)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + GuidedLaunch.answerSeconds) {
                answer.resume(.notReached)
            }
        }
    }
}

/// The HealthKit answer or the timeout, whichever comes first.
private final class FirstAnswer: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<GuidedLaunchOutcome, Never>?

    init(_ continuation: CheckedContinuation<GuidedLaunchOutcome, Never>) {
        self.continuation = continuation
    }

    func resume(_ outcome: GuidedLaunchOutcome) {
        let waiting = lock.withLock { () -> CheckedContinuation<GuidedLaunchOutcome, Never>? in
            defer { continuation = nil }
            return continuation
        }
        waiting?.resume(returning: outcome)
    }
}
