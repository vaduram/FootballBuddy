import AppCore
import CoreLocation
import Foundation
import HealthKit
import WatchConnectivity

/// The HealthKit workout: keeps the app running in the background, collects heart rate
/// and saves the workout with its route to Health.
final class HealthWorkout: NSObject, HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    let store = HKHealthStore()
    var onHeartRate: ((Double, Date) -> Void)?

    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var routeBuilder: HKWorkoutRouteBuilder?

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAuthorization() async throws {
        let share: Set<HKSampleType> = [HKObjectType.workoutType(), HKSeriesType.workoutRoute()]
        let read: Set<HKObjectType> = [HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned)]
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            store.requestAuthorization(toShare: share, read: read) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    func start(at date: Date) async throws {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .soccer
        configuration.locationType = .outdoor
        let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
        let builder = session.associatedWorkoutBuilder()
        builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)
        session.delegate = self
        builder.delegate = self
        self.session = session
        self.builder = builder
        routeBuilder = HKWorkoutRouteBuilder(healthStore: store, device: nil)
        session.startActivity(with: date)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            builder.beginCollection(withStart: date) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    /// After a crash or relaunch mid-workout: reattach to the session HealthKit kept running.
    func recover() async -> Bool {
        let session: HKWorkoutSession? = await withCheckedContinuation { continuation in
            store.recoverActiveWorkoutSession { session, _ in
                continuation.resume(returning: session)
            }
        }
        guard let session else { return false }
        let builder = session.associatedWorkoutBuilder()
        session.delegate = self
        builder.delegate = self
        self.session = session
        self.builder = builder
        routeBuilder = HKWorkoutRouteBuilder(healthStore: store, device: nil)
        return true
    }

    func pause() { session?.pause() }
    func resume() { session?.resume() }

    func addRoute(_ locations: [CLLocation]) {
        guard let routeBuilder, !locations.isEmpty else { return }
        routeBuilder.insertRouteData(locations) { _, _ in }
    }

    func finish(at date: Date) async {
        guard let session, let builder else { return }
        session.end()
        let workout: HKWorkout? = await withCheckedContinuation { continuation in
            builder.endCollection(withEnd: date) { _, _ in
                builder.finishWorkout { workout, _ in
                    continuation.resume(returning: workout)
                }
            }
        }
        // Without a saved workout the session still goes to the phone; only the Health copy is missing.
        if let workout, let routeBuilder {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                routeBuilder.finishRoute(with: workout, metadata: nil) { _, _ in
                    continuation.resume()
                }
            }
        }
        self.session = nil
        self.builder = nil
        routeBuilder = nil
    }

    func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState,
                        from fromState: HKWorkoutSessionState, date: Date) {}

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}

    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let heartRateType = HKQuantityType(.heartRate)
        guard collectedTypes.contains(heartRateType),
              let statistics = workoutBuilder.statistics(for: heartRateType),
              let quantity = statistics.mostRecentQuantity() else { return }
        let bpm = quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
        let date = statistics.mostRecentQuantityDateInterval()?.end ?? Date()
        onHeartRate?(bpm, date)
    }
}

/// GPS fixes for distance, speed, sprints and the heatmap.
final class LocationFeed: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var onLocations: (([CLLocation]) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        manager.activityType = .fitness
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func start() { manager.startUpdatingLocation() }
    func stop() { manager.stopUpdatingLocation() }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        onLocations?(locations)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

/// The running session's journal on disk, so a crash mid-match loses seconds, not the match.
final class JournalFile {
    private let url: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Journal", isDirectory: true).appendingPathComponent("current.fbj")
    }()

    func create(_ data: Data) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    func append(_ data: Data) throws {
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: data)
    }

    func read() -> Data? {
        try? Data(contentsOf: url)
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}

/// Sends finished sessions to the iPhone. Transfers are queued by the system and
/// delivered when the phone is near, also after the app is closed.
final class PhoneSync: NSObject, WCSessionDelegate {
    var onTransferFinished: ((Bool) -> Void)?
    var onSettings: ((WatchSettings) -> Void)?

    private var outbox: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Outbox", isDirectory: true)
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    var pendingTransfers: Int {
        WCSession.isSupported() ? WCSession.default.outstandingFileTransfers.count : 0
    }

    func send(_ record: SessionRecord) throws {
        try FileManager.default.createDirectory(at: outbox, withIntermediateDirectories: true)
        let url = outbox.appendingPathComponent("\(record.id.uuidString).fbs")
        try SessionCodec.encodeForTransfer(record).write(to: url, options: .atomic)
        guard WCSession.isSupported() else { return }
        WCSession.default.transferFile(url, metadata: ["type": "session", "id": record.id.uuidString])
    }

    /// Queued like session files, delivered when the phone is near.
    func sendPitch(_ pitch: PitchCalibration) {
        guard WCSession.isSupported(), let info = try? PitchMarking.userInfo(pitch) else { return }
        WCSession.default.transferUserInfo(info)
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if let settings = WatchSettings(context: session.receivedApplicationContext) {
            onSettings?(settings)
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        if let settings = WatchSettings(context: applicationContext) {
            onSettings?(settings)
        }
    }

    func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: Error?) {
        if error == nil {
            try? FileManager.default.removeItem(at: fileTransfer.file.fileURL)
        }
        onTransferFinished?(error == nil)
    }
}
