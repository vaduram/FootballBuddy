import Foundation
import HealthKit

/// Every Health type the iPhone and the watch use, asked for in one sheet on the iPhone (Martin, 23 Dec 2026). Types of a
/// feature that is off are asked for too, but read only once it is on. Where the system shares the answer with the watch, the
/// watch shows nothing; otherwise it asks once when it is first opened after this (`WatchSettings.healthAsked`).
enum HealthAccess {
    private static let store = HKHealthStore()
    /// Raise the number when a type is added: players who were asked before get the sheet once more, with only the new types.
    static let askedKey = "healthAccessAsked2"

    static var read: Set<HKObjectType> {
        var types: Set<HKObjectType> = [HKObjectType.workoutType(), HKQuantityType(.restingHeartRate), HKCategoryType(.sleepAnalysis),
                                        HKCharacteristicType(.dateOfBirth)]
        types.formUnion(HealthReader.sleepMeasurementTypes.map { HKQuantityType($0.identifier) as HKObjectType })
        types.formUnion(HealthReader.watchNumberTypes.map { HKQuantityType($0.identifier) as HKObjectType })
        types.formUnion(HealthRunReader.readTypes)
        types.formUnion(BodyHealthReader.allReadTypes)
        // The watch's: heart rate is above, steps give the cadence of a guided run.
        types.insert(HKQuantityType(.stepCount))
        return types
    }

    static var share: Set<HKSampleType> {
        // The watch's workouts and their routes, and the effort the iPhone adds to them.
        var types: Set<HKSampleType> = [HKObjectType.workoutType(), HKSeriesType.workoutRoute()]
        if #available(iOS 18.0, *) { types.insert(HKQuantityType(.workoutEffortScore)) }
        return types
    }

    static var asked: Bool { UserDefaults.standard.bool(forKey: askedKey) }

    static func request() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            store.requestAuthorization(toShare: share, read: read) { _, _ in continuation.resume() }
        }
        UserDefaults.standard.set(true, forKey: askedKey)
    }
}
