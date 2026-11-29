import AppCore
import Foundation
import HealthKit

/// Writes the player's effort rating to the matching Health workout, so Apple's own
/// Training Load (iOS 18 / watchOS 11) counts it too.
enum HealthWriter {
    private static let store = HKHealthStore()

    /// Never asks for permission unless `mayAskPermission` (the app is in front): a rating that
    /// arrives from the watch in the background waits in `PendingEfforts` instead.
    static func saveEffort(_ effort: Int, sessionStart: Date, sessionEnd: Date, fitnessTest: Bool,
                           mayAskPermission: Bool) async -> PendingEfforts.Outcome {
        guard #available(iOS 18.0, *), HKHealthStore.isHealthDataAvailable() else { return .refused }
        let type = HKQuantityType(.workoutEffortScore)
        switch store.authorizationStatus(for: type) {
        case .sharingAuthorized:
            break
        case .sharingDenied:
            return .refused
        default:
            guard mayAskPermission else { return .retry }
            let requested: Bool = await withCheckedContinuation { continuation in
                store.requestAuthorization(toShare: [type], read: [HKObjectType.workoutType()]) { success, _ in
                    continuation.resume(returning: success)
                }
            }
            guard requested else { return .retry }
            guard store.authorizationStatus(for: type) == .sharingAuthorized else { return .refused }
        }

        let window = HKQuery.predicateForSamples(withStart: sessionStart.addingTimeInterval(-600),
                                                 end: sessionEnd.addingTimeInterval(600))
        let descriptor = HKSampleQueryDescriptor(predicates: [.workout(window)], sortDescriptors: [SortDescriptor(\.startDate)])
        // A fitness test is recorded as a running workout on the watch, a match or training as soccer.
        let activity: HKWorkoutActivityType = fitnessTest ? .running : .soccer
        // The watch's workout can reach the phone's Health later than the session itself.
        guard let workouts = try? await descriptor.result(for: store),
              let workout = workouts.first(where: { $0.workoutActivityType == activity }) else { return .retry }

        let sample = HKQuantitySample(
            type: type,
            quantity: HKQuantity(unit: .appleEffortScore(), doubleValue: Double(effort)),
            start: workout.startDate,
            end: workout.endDate
        )
        let saved: Bool = await withCheckedContinuation { continuation in
            store.relateWorkoutEffortSample(sample, with: workout, activity: nil) { success, _ in
                continuation.resume(returning: success)
            }
        }
        return saved ? .saved : .retry
    }
}
