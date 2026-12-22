import AppCore
import CoreLocation
import Foundation
import HealthKit

/// Reads the running workouts other apps saved to Apple Health, with their route and heart rate (docs/RUN_LOG.md). The numbers are
/// made in AppCore (`GuidedRunBuilder`); this only fetches. Nothing is written to Health and nothing leaves the phone.
enum HealthRunReader {
    private static let store = HKHealthStore()

    static var readTypes: Set<HKObjectType> {
        [HKObjectType.workoutType(), HKSeriesType.workoutRoute(), HKQuantityType(.heartRate), HKQuantityType(.distanceWalkingRunning)]
    }

    /// Whether the player has been asked for Health access before (the types the app has always read), so asking again only adds the
    /// new ones. A player who skipped it is not asked from the background refresh.
    static func askedBefore() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else { return false }
        let base: Set<HKObjectType> = [HKObjectType.workoutType(), HKQuantityType(.restingHeartRate), HKCategoryType(.sleepAnalysis),
                                       HKCharacteristicType(.dateOfBirth)]
        return (try? await store.statusForAuthorizationRequest(toShare: [], read: base)) == .unnecessary
    }

    /// Running workouts that ended after `since`, with the distance Health holds for each. Health does not say whether reading was
    /// refused, so a refusal looks like no workouts.
    static func workouts(since: Date) async -> [(info: HealthWorkoutInfo, meters: Double?)] {
        guard HKHealthStore.isHealthDataAvailable() else { return [] }
        let window = HKQuery.predicateForSamples(withStart: since, end: nil)
        let running = HKQuery.predicateForWorkouts(with: .running)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(NSCompoundPredicate(andPredicateWithSubpredicates: [window, running]))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        guard let workouts = try? await descriptor.result(for: store) else { return [] }
        let distance = HKQuantityType(.distanceWalkingRunning)
        return workouts.map { workout in
            let source = HealthReader.source(of: workout)
            let meters = workout.statistics(for: distance)?.sumQuantity()?.doubleValue(for: .meter())
            return (HealthWorkoutInfo(id: workout.uuid, start: workout.startDate, end: workout.endDate, sourceBundleID: source.id,
                                      sourceName: source.name), meters)
        }
    }

    /// The route and the heart rate of one workout, in seconds since its start. The heart rate is taken from every source in the
    /// workout's interval (the watch that recorded it, a strap), the way the app's own sessions read it.
    static func input(for info: HealthWorkoutInfo, meters: Double?) async -> HealthRunInput {
        async let fixes = route(of: info)
        async let beats = heartRates(of: info)
        return await HealthRunInput(id: info.id, start: info.start, seconds: info.seconds, meters: meters, sourceName: info.sourceName,
                                    locations: fixes, heartRates: beats)
    }

    private static func workout(_ info: HealthWorkoutInfo) async -> HKWorkout? {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(HKQuery.predicateForObject(with: info.id))], sortDescriptors: [], limit: 1)
        return try? await descriptor.result(for: store).first
    }

    private static func route(of info: HealthWorkoutInfo) async -> [LocationSample] {
        guard let workout = await workout(info) else { return [] }
        let routes: [HKWorkoutRoute] = await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKSeriesType.workoutRoute(), predicate: HKQuery.predicateForObjects(from: workout),
                                      limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKWorkoutRoute]) ?? [])
            }
            store.execute(query)
        }
        var fixes: [CLLocation] = []
        for route in routes { fixes += await locations(of: route) }
        return fixes.sorted { $0.timestamp < $1.timestamp }.map { fix in
            LocationSample(
                time: fix.timestamp.timeIntervalSince(info.start),
                coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                horizontalAccuracy: fix.horizontalAccuracy,
                receiverSpeed: fix.speed, receiverSpeedAccuracy: fix.speedAccuracy,
                receiverCourse: fix.course, receiverCourseAccuracy: fix.courseAccuracy)
        }
    }

    private final class Collected: @unchecked Sendable {
        var fixes: [CLLocation] = []
    }

    private static func locations(of route: HKWorkoutRoute) async -> [CLLocation] {
        await withCheckedContinuation { continuation in
            let collected = Collected()
            let query = HKWorkoutRouteQuery(route: route) { _, batch, done, error in
                if let batch { collected.fixes += batch }
                if done || error != nil { continuation.resume(returning: collected.fixes) }
            }
            store.execute(query)
        }
    }

    private static func heartRates(of info: HealthWorkoutInfo) async -> [HeartRateSample] {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.heartRate),
                                         predicate: HKQuery.predicateForSamples(withStart: info.start, end: info.end))],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        guard let samples = try? await descriptor.result(for: store) else { return [] }
        let unit = HKUnit.count().unitDivided(by: .minute())
        return samples.map { HeartRateSample(time: $0.startDate.timeIntervalSince(info.start), bpm: $0.quantity.doubleValue(for: unit)) }
    }
}
