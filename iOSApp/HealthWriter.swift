import Foundation
import HealthKit

/// Writes the player's effort rating to the matching Health workout, so Apple's own
/// Training Load (iOS 18 / watchOS 11) counts it too.
enum HealthWriter {
    private static let store = HKHealthStore()

    @discardableResult
    static func saveEffort(_ effort: Int, sessionStart: Date, sessionEnd: Date) async -> Bool {
        guard #available(iOS 18.0, *), HKHealthStore.isHealthDataAvailable() else { return false }
        let type = HKQuantityType(.workoutEffortScore)
        let authorized: Bool = await withCheckedContinuation { continuation in
            store.requestAuthorization(toShare: [type], read: [HKObjectType.workoutType()]) { success, _ in
                continuation.resume(returning: success)
            }
        }
        guard authorized else { return false }

        let window = HKQuery.predicateForSamples(withStart: sessionStart.addingTimeInterval(-600),
                                                 end: sessionEnd.addingTimeInterval(600))
        let descriptor = HKSampleQueryDescriptor(predicates: [.workout(window)], sortDescriptors: [SortDescriptor(\.startDate)])
        guard let workouts = try? await descriptor.result(for: store),
              let workout = workouts.first(where: { $0.workoutActivityType == .soccer }) else { return false }

        let sample = HKQuantitySample(
            type: type,
            quantity: HKQuantity(unit: .appleEffortScore(), doubleValue: Double(effort)),
            start: workout.startDate,
            end: workout.endDate
        )
        return await withCheckedContinuation { continuation in
            store.relateWorkoutEffortSample(sample, with: workout, activity: nil) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}
