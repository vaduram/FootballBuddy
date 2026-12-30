import AppCore
import CoreLocation
import Foundation
import HealthKit
import WatchConnectivity
import WatchKit

/// The HealthKit workout: keeps the app running in the background, collects heart rate
/// and saves the workout with its route to Health. Main-actor state: its async methods resume on the main actor, so
/// `session`, `builder` and `routeBuilder` are never written while the controllers read them.
@MainActor
final class HealthWorkout: NSObject, HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    let store = HKHealthStore()
    nonisolated(unsafe) var onHeartRate: ((Double, Date) -> Void)?
    /// The steps counted since the workout began, from the live builder; only for workouts started with `collectsSteps`.
    nonisolated(unsafe) var onSteps: ((Double) -> Void)?
    /// Active energy (kcal) of the workout so far, as the watch estimates it; only read on the player's own runs.
    nonisolated(unsafe) var onEnergy: ((Double) -> Void)?
    /// The session ended or failed without this class asking for it (another workout app took over, a system fault).
    var onSessionLost: (() -> Void)?

    private var session: HKWorkoutSession?
    private var endRequested = false
    private var builder: HKLiveWorkoutBuilder?
    private var routeBuilder: HKWorkoutRouteBuilder?

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    /// The player refused to let the app save workouts. A refused heart rate cannot be told from a missing one (HealthKit).
    var isOff: Bool { store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingDenied }

    /// `energy`: also read the active energy (the player's own runs show it and can end on it).
    func requestAuthorization(energy: Bool = false) async throws {
        let share: Set<HKSampleType> = [HKObjectType.workoutType(), HKSeriesType.workoutRoute()]
        // Heart rate (S14, 4 Dec 2026: the app never reads active energy; the workout still saves its calories, the live data
        // source records them, check on a watch) and, since 22 Dec 2026, steps for the cadence in a guided run's summary.
        // Active energy since 23 Dec 2026, only on the player's own runs.
        var read: Set<HKObjectType> = [HKQuantityType(.heartRate), HKQuantityType(.stepCount)]
        if energy { read.insert(HKQuantityType(.activeEnergyBurned)) }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            store.requestAuthorization(toShare: share, read: read) { _, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            }
        }
    }

    /// After "Start on watch" on the phone, before the player taps Start. "A prepared session will put the system in
    /// session mode, but will not start the session activity" (HealthKit header, `prepare`); then "the app can
    /// continue to run in the background, even after the user lowers their wrist" (docs, HKWorkoutSessionState.prepared).
    func prepare(_ configuration: HKWorkoutConfiguration) throws {
        if let session, session.state != .ended { return }
        let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
        session.delegate = self
        self.session = session
        session.prepare()
    }

    /// Ends a prepared session that never started; nothing reaches Health.
    func cancelPrepared() {
        guard let session, session.state == .prepared || session.state == .notStarted else { return }
        endRequested = true
        session.end()
        self.session = nil
        builder = nil
    }

    func start(at date: Date, activity: HKWorkoutActivityType = .soccer,
               location: HKWorkoutSessionLocationType = .outdoor, collectsSteps: Bool = false) async throws {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activity
        configuration.locationType = location
        let session: HKWorkoutSession
        if let prepared = self.session, prepared.state == .prepared || prepared.state == .notStarted,
           prepared.workoutConfiguration.activityType == activity, prepared.workoutConfiguration.locationType == location {
            session = prepared
        } else {
            cancelPrepared()
            session = try HKWorkoutSession(healthStore: store, configuration: configuration)
        }
        let builder = session.associatedWorkoutBuilder()
        let dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)
        if collectsSteps { dataSource.enableCollection(for: HKQuantityType(.stepCount), predicate: nil) }
        builder.dataSource = dataSource
        session.delegate = self
        builder.delegate = self
        self.session = session
        self.builder = builder
        endRequested = false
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
        // "If you are using a data source … you do need to set it up again" (WWDC18, STORAGE_TRANSFER_BATTERY.md 3.1):
        // without it the recovered builder collects no heart rate for the rest of the match.
        builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: session.workoutConfiguration)
        session.delegate = self
        builder.delegate = self
        self.session = session
        self.builder = builder
        endRequested = false
        routeBuilder = HKWorkoutRouteBuilder(healthStore: store, device: nil)
        return true
    }

    var isRunning: Bool { session?.state == .running }

    func pause() { session?.pause() }
    func resume() { session?.resume() }

    /// Only the fixes the recording keeps go to Health (`RouteFixFilter`); `since` is the session start.
    func addRoute(_ locations: [CLLocation], since start: Date) {
        guard let routeBuilder else { return }
        let usable = locations.filter {
            RouteFixFilter.keeps(horizontalAccuracy: $0.horizontalAccuracy, secondsSinceStart: $0.timestamp.timeIntervalSince(start))
        }
        guard !usable.isEmpty else { return }
        routeBuilder.insertRouteData(usable) { _, _ in }
    }

    func finish(at date: Date) async {
        guard let session, let builder else { return }
        let routeBuilder = self.routeBuilder
        endRequested = true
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
        forget(session)
    }

    /// Ends the session without saving a workout to Health.
    func discard() async {
        guard let session, let builder else { return }
        endRequested = true
        session.end()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            builder.endCollection(withEnd: Date()) { _, _ in
                builder.discardWorkout()
                continuation.resume()
            }
        }
        forget(session)
    }

    /// Saving takes a moment: a workout started meanwhile has its own session, builder and route, which must stay.
    private func forget(_ ended: HKWorkoutSession) {
        guard session === ended else { return }
        session = nil
        builder = nil
        routeBuilder = nil
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState,
                                    from fromState: HKWorkoutSessionState, date: Date) {
        guard toState == .ended else { return }
        let id = ObjectIdentifier(workoutSession)
        Task { @MainActor in self.lose(id) }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        let id = ObjectIdentifier(workoutSession)
        Task { @MainActor in self.lose(id) }
    }

    private func lose(_ lost: ObjectIdentifier) {
        guard let session, ObjectIdentifier(session) == lost, !endRequested else { return }
        endRequested = true
        onSessionLost?()
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let stepType = HKQuantityType(.stepCount)
        if collectedTypes.contains(stepType), let steps = workoutBuilder.statistics(for: stepType)?.sumQuantity() {
            onSteps?(steps.doubleValue(for: .count()))
        }
        let energyType = HKQuantityType(.activeEnergyBurned)
        if collectedTypes.contains(energyType), let energy = workoutBuilder.statistics(for: energyType)?.sumQuantity() {
            onEnergy?(energy.doubleValue(for: .kilocalorie()))
        }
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

    /// Setting the property without the background mode in Info.plist crashes (`allowsBackgroundLocationUpdates` docs).
    private static let runsInBackground =
        (Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String])?.contains("location") == true

    /// `background`: fixes go on with the wrist down; not needed to mark a pitch.
    func start(background: Bool = true) {
        if Self.runsInBackground { manager.allowsBackgroundLocationUpdates = background }
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
        if Self.runsInBackground { manager.allowsBackgroundLocationUpdates = false }
    }

    var access: RecordingNotice.GPS {
        switch manager.authorizationStatus {
        case .denied, .restricted: .off
        case .authorizedAlways, .authorizedWhenInUse: manager.accuracyAuthorization == .reducedAccuracy ? .coarse : .fine
        default: .fine
        }
    }

    var onAccess: ((RecordingNotice.GPS) -> Void)?

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        onAccess?(access)
    }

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

    private var lastBarrier = Date.distantPast

    /// Readable after the first unlock even while the watch is locked again, so recovery and
    /// the transfer daemon can open it mid-match or on the charger.
    func create(_ data: Data) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        lastBarrier = Date()
    }

    func append(_ data: Data) throws {
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        let end = try handle.seekToEnd()
        do {
            try handle.write(contentsOf: data)
        } catch {
            // A chunk cut short (storage full) would hide every chunk appended after it from the replay.
            try? handle.truncate(atOffset: end)
            throw error
        }
        // A write barrier once a minute orders the log on flash; full fsync costs more energy.
        if Date().timeIntervalSince(lastBarrier) >= 60 {
            _ = fcntl(handle.fileDescriptor, F_BARRIERFSYNC)
            lastBarrier = Date()
        }
    }

    /// Forces the journal onto flash now, before the watch may switch off.
    func synchronize() {
        guard let handle = try? FileHandle(forWritingTo: url) else { return }
        defer { try? handle.close() }
        _ = fcntl(handle.fileDescriptor, F_FULLFSYNC)
        lastBarrier = Date()
    }

    func read() -> Data? {
        try? Data(contentsOf: url)
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }

    /// A finished session the outbox could not take has only its journal: it moves aside under the
    /// session's id, so the next session's journal does not replace it.
    func setAside(_ id: UUID) {
        let target = url.deletingLastPathComponent().appendingPathComponent("\(id.uuidString).fbj")
        try? FileManager.default.removeItem(at: target)
        try? FileManager.default.moveItem(at: url, to: target)
    }

    var setAsideFiles: [URL] {
        let directory = url.deletingLastPathComponent()
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "fbj" && $0.lastPathComponent != url.lastPathComponent }
    }
}

/// Battery level while recording. WatchKit posts no battery notifications, so the controller
/// polls; the level reads -1 until monitoring is on.
final class BatteryMonitor {
    func start() { WKInterfaceDevice.current().isBatteryMonitoringEnabled = true }
    func stop() { WKInterfaceDevice.current().isBatteryMonitoringEnabled = false }

    var level: Double { Double(WKInterfaceDevice.current().batteryLevel) }

    var isCharging: Bool {
        let state = WKInterfaceDevice.current().batteryState
        return state == .charging || state == .full
    }
}

/// Sends finished sessions to the iPhone. Transfers are queued by the system and
/// delivered when the phone is near, also after the app is closed.
final class PhoneSync: NSObject, WCSessionDelegate {
    var onTransferFinished: ((Bool) -> Void)?
    /// IDs of sessions the phone has saved.
    var onConfirmed: (@MainActor ([String]) -> Void)?
    var onSettings: (@MainActor (WatchSettings) async -> Void)?
    /// The main-actor work a delivery started; `receivePending` waits for it.
    private let followUps = FollowUps()

    /// For the background task watchOS wakes the app with when the phone sent something: returns once the session is
    /// activated, has handed everything pending to this delegate and the work that started is done (the prompts are
    /// rescheduled), else when the system cancels the task or after `limit`. Apple: complete the task "after you've
    /// activated your session and received all the pending data", checking `hasContentPending`
    /// (WKWatchConnectivityRefreshBackgroundTask). Data still pending then is delivered at the next launch.
    func receivePending(limit: Duration = .seconds(10)) async {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        let deadline = ContinuousClock.now.advanced(by: limit)
        while !Task.isCancelled, ContinuousClock.now < deadline {
            if session.activationState == .activated, !session.hasContentPending, followUps.isIdle {
                resendPending()
                return
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    /// Counted inside the delegate call that delivers the data, on the delegate queue.
    private func followUp(_ work: @escaping @MainActor () async -> Void) {
        let followUps = followUps
        followUps.begin()
        Task { @MainActor in
            await work()
            followUps.end()
        }
    }

    private var outbox: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Outbox", isDirectory: true)
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Only a live message makes iOS run the phone app in the background; it then takes what is queued. Out of reach it fails
    /// and the next chance follows: the phone comes near while this app runs, this app comes to the front, or the phone's own
    /// background refresh.
    private func wakePhone() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        WCSession.default.sendMessage(PhoneWake.message, replyHandler: nil, errorHandler: { _ in })
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        guard session.isReachable, isWaitingForPhone else { return }
        wakePhone()
    }

    private var isWaitingForPhone: Bool {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return false }
        let queued = WCSession.default.outstandingFileTransfers.count + WCSession.default.outstandingUserInfoTransfers.count
        return queued > 0 || (try? FileManager.default.contentsOfDirectory(atPath: outbox.path))?.isEmpty == false
    }

    var hasUnconfirmedSessions: Bool {
        (try? FileManager.default.contentsOfDirectory(atPath: outbox.path))?.isEmpty == false
    }

    var pendingTransfers: Int {
        WCSession.isSupported() ? WCSession.default.outstandingFileTransfers.count : 0
    }

    /// The file stays in the outbox until the phone confirms it saved the session; the
    /// transfer-finished callback alone is not reliable on some watchOS versions.
    func send(_ record: SessionRecord) throws {
        try FileManager.default.createDirectory(at: outbox, withIntermediateDirectories: true)
        let url = outbox.appendingPathComponent("\(record.id.uuidString).fbz")
        let data = try TransferCompression.compress(SessionCodec.encodeForTransfer(record))
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        transfer(url)
    }

    private func transfer(_ url: URL) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        let id = url.deletingPathExtension().lastPathComponent
        WCSession.default.transferFile(url, metadata: ["type": "session", "id": id])
        wakePhone()
        resendLock.withLock {
            var policy = resendPolicy()
            _ = policy.idsToQueue(outbox: [url.lastPathComponent], inFlight: [], now: Date())
            storeResendPolicy(policy)
        }
    }

    /// Queues again the files whose last transfer failed or that were queued longer ago than `OutboxResend.wait`:
    /// a file the system delivered stays in the outbox until the phone confirms it, but is not sent again at every
    /// foreground.
    func resendPending() {
        resendKickFiles()
        // Delivered to the phone's system but not taken by the app yet: it only has to run.
        if isWaitingForPhone { wakePhone() }
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              let files = try? FileManager.default.contentsOfDirectory(at: outbox, includingPropertiesForKeys: nil) else { return }
        let inFlight = Set(WCSession.default.outstandingFileTransfers.map { $0.file.fileURL.lastPathComponent })
        let names = files.map(\.lastPathComponent)
        let due: Set<String> = resendLock.withLock {
            var policy = resendPolicy()
            policy.prune(keeping: names)
            let due = Set(policy.idsToQueue(outbox: names, inFlight: inFlight, now: Date()))
            storeResendPolicy(policy)
            return due
        }
        for file in files where due.contains(file.lastPathComponent) {
            guard WCSession.default.activationState == .activated else { return }
            WCSession.default.transferFile(file, metadata: ["type": "session", "id": file.deletingPathExtension().lastPathComponent])
            wakePhone()
        }
    }

    private let resendLock = NSLock()
    private static let resendKey = "outboxQueuedAt"

    private func resendPolicy() -> OutboxResend {
        let stored = UserDefaults.standard.dictionary(forKey: Self.resendKey) as? [String: Double] ?? [:]
        return OutboxResend(queuedAt: stored.mapValues { Date(timeIntervalSince1970: $0) })
    }

    private func storeResendPolicy(_ policy: OutboxResend) {
        UserDefaults.standard.set(policy.queuedAt.mapValues { $0.timeIntervalSince1970 }, forKey: Self.resendKey)
    }

    private func resendAtNextOpportunity(_ name: String) {
        resendLock.withLock {
            var policy = resendPolicy()
            policy.transferFailed(name)
            storeResendPolicy(policy)
        }
    }

    private func removeConfirmed(_ context: [String: Any]) {
        guard let ids = context[WatchSettings.ackedKey] as? [String] else { return }
        for id in ids {
            try? FileManager.default.removeItem(at: outbox.appendingPathComponent("\(id).fbz"))
            try? FileManager.default.removeItem(at: outbox.appendingPathComponent("\(id).fbs"))
        }
        if let onConfirmed {
            followUp { onConfirmed(ids) }
        }
    }

    /// The phone's readiness snapshot for the watch widgets (Smart Stack, watch face).
    private func storeReadiness(_ context: [String: Any]) {
        guard let data = context[ReadinessSnapshot.storageKey] as? Data else { return }
        ReadinessSnapshotStore.save(data)
    }

    /// Queued like session files, delivered when the phone is near.
    func sendPitch(_ pitch: PitchCalibration) {
        guard WCSession.isSupported(), let info = try? PitchMarking.userInfo(pitch) else { return }
        WCSession.default.transferUserInfo(info)
        wakePhone()
    }

    private static let pendingGuidedResultsKey = "pendingGuidedResults"

    /// A finished guided workout, logged on the phone as an extra; queued like a pitch. The crash
    /// recovery runs at launch, before WatchConnectivity is activated, when a transfer would be dropped:
    /// such a result waits in UserDefaults until the activation.
    func sendGuidedResult(_ result: GuidedResult) throws {
        guard WCSession.isSupported() else { return }
        let info = try result.userInfo()
        guard WCSession.default.activationState == .activated else {
            guard let data = info[GuidedResult.userInfoKey] as? Data else { return }
            let pending = UserDefaults.standard.array(forKey: Self.pendingGuidedResultsKey) as? [Data] ?? []
            UserDefaults.standard.set(pending + [data], forKey: Self.pendingGuidedResultsKey)
            return
        }
        WCSession.default.transferUserInfo(info)
        wakePhone()
    }

    /// On the main queue, like the controllers that add to the list.
    private func sendPendingGuidedResults() {
        guard let pending = UserDefaults.standard.array(forKey: Self.pendingGuidedResultsKey) as? [Data], !pending.isEmpty,
              WCSession.default.activationState == .activated else { return }
        UserDefaults.standard.removeObject(forKey: Self.pendingGuidedResultsKey)
        for data in pending {
            WCSession.default.transferUserInfo([GuidedResult.userInfoKey: data])
            wakePhone()
        }
    }

    // MARK: Rep counting recordings (beta, only with "Help improve rep counting" on the phone)

    private var repOutbox: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("RepOutbox", isDirectory: true)
    }

    /// One file per workout, queued like a session; deleted when the transfer finished.
    func sendRepRecordings(_ batch: RepRecordingBatch) {
        do {
            try FileManager.default.createDirectory(at: repOutbox, withIntermediateDirectories: true)
            let url = repOutbox.appendingPathComponent(batch.fileName)
            try batch.encoded().write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            transferRepFile(url)
        } catch {
            // Tuning data only: losing it costs nothing the player sees.
        }
    }

    // MARK: Kick recordings (beta, only with "Collect kick data" on the phone)

    private var kickOutbox: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("KickOutbox", isDirectory: true)
    }

    /// One file per recording, queued like a session; deleted when the transfer finished, sent again after a failure.
    func sendKickRecording(_ recording: KickRecording) {
        do {
            try FileManager.default.createDirectory(at: kickOutbox, withIntermediateDirectories: true)
            let url = kickOutbox.appendingPathComponent(recording.fileName)
            try recording.encoded().write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            transferKickFile(url)
        } catch {
            // Tuning data only.
        }
    }

    private func transferKickFile(_ url: URL) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        WCSession.default.transferFile(url, metadata: ["type": KickRecording.transferType, "id": url.lastPathComponent])
        wakePhone()
    }

    private func resendKickFiles() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: kickOutbox, includingPropertiesForKeys: nil) else { return }
        let inFlight = Set(WCSession.default.outstandingFileTransfers.map { $0.file.fileURL.lastPathComponent })
        for file in files where !inFlight.contains(file.lastPathComponent) {
            transferKickFile(file)
        }
    }

    // MARK: Guided runs (the phone's Sessions list)

    private var runOutbox: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("RunOutbox", isDirectory: true)
    }

    /// One compressed file per run, queued like a session; deleted when the transfer finished, sent again after a failure.
    func sendGuidedRun(_ recording: GuidedRunRecording) {
        do {
            try FileManager.default.createDirectory(at: runOutbox, withIntermediateDirectories: true)
            let url = runOutbox.appendingPathComponent(recording.fileName)
            try TransferCompression.compress(recording.encoded()).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            transferRunFile(url)
        } catch {
            // The run is logged on the phone from its result; only the look-back is lost.
        }
    }

    private func transferRunFile(_ url: URL) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        WCSession.default.transferFile(url, metadata: ["type": GuidedRunRecording.transferType, "id": url.lastPathComponent])
        wakePhone()
    }

    private func resendRunFiles() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: runOutbox, includingPropertiesForKeys: nil) else { return }
        let inFlight = Set(WCSession.default.outstandingFileTransfers.map { $0.file.fileURL.lastPathComponent })
        for file in files where !inFlight.contains(file.lastPathComponent) {
            transferRunFile(file)
        }
    }

    private func transferRepFile(_ url: URL) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        WCSession.default.transferFile(url, metadata: ["type": RepRecordingBatch.transferType, "id": url.lastPathComponent])
        wakePhone()
    }

    private func resendRepFiles() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: repOutbox, includingPropertiesForKeys: nil) else { return }
        let inFlight = Set(WCSession.default.outstandingFileTransfers.map { $0.file.fileURL.lastPathComponent })
        for file in files where !inFlight.contains(file.lastPathComponent) {
            transferRepFile(file)
        }
    }

    /// The phone's switch, read by the guided workout when a set starts.
    private func storeRepRecordingSwitch(_ settings: WatchSettings) {
        UserDefaults.standard.set(settings.collectRepMotion ?? false, forKey: RepCountingController.recordKey)
    }

    private static let settingsKey = "phoneSettings"

    /// The phone's last settings, kept for the next launch: WatchConnectivity hands them over only after activation,
    /// and a session recovered from its journal before that must count sprints as it did before the app stopped.
    static var storedSettings: WatchSettings? {
        UserDefaults.standard.data(forKey: settingsKey).flatMap { try? JSONDecoder().decode(WatchSettings.self, from: $0) }
    }

    private func receiveSettings(_ context: [String: Any]) {
        guard let settings = WatchSettings(context: context) else { return }
        UserDefaults.standard.set(try? JSONEncoder().encode(settings), forKey: Self.settingsKey)
        storeRepRecordingSwitch(settings)
        if let onSettings {
            followUp { await onSettings(settings) }
        }
    }

    private static let pendingRunsKey = "pendingMyRuns"

    /// The watch's whole "My runs" after a change made here; the phone merges it. Before the activation it waits.
    func sendMyRuns(_ library: MyRunLibrary) {
        guard WCSession.isSupported(), let data = library.encoded() else { return }
        guard WCSession.default.activationState == .activated else {
            UserDefaults.standard.set(true, forKey: Self.pendingRunsKey)
            return
        }
        UserDefaults.standard.removeObject(forKey: Self.pendingRunsKey)
        WCSession.default.transferUserInfo([MyRunLibrary.userInfoKey: data])
        wakePhone()
    }

    private func sendPendingRuns() {
        guard UserDefaults.standard.bool(forKey: Self.pendingRunsKey) else { return }
        sendMyRuns(MyRunStore.load())
    }

    private func receiveMyRuns(_ values: [String: Any]) {
        if let data = values[MyRunLibrary.userInfoKey] as? Data { MyRunStore.receive(data) }
    }

    private static let pendingGymKey = "pendingGymMessages"

    /// A gym message for the phone (a set logged, the end of the session), queued like a guided result; before the activation
    /// it waits in UserDefaults.
    func sendGym(_ message: GymWatchMessage) {
        guard WCSession.isSupported(), let info = try? message.userInfo() else { return }
        guard WCSession.default.activationState == .activated else {
            guard let data = info[GymWatchMessage.userInfoKey] as? Data else { return }
            let pending = UserDefaults.standard.array(forKey: Self.pendingGymKey) as? [Data] ?? []
            UserDefaults.standard.set(pending + [data], forKey: Self.pendingGymKey)
            return
        }
        WCSession.default.transferUserInfo(info)
        wakePhone()
    }

    private func sendPendingGym() {
        guard let pending = UserDefaults.standard.array(forKey: Self.pendingGymKey) as? [Data], !pending.isEmpty,
              WCSession.default.activationState == .activated else { return }
        UserDefaults.standard.removeObject(forKey: Self.pendingGymKey)
        for data in pending {
            WCSession.default.transferUserInfo([GymWatchMessage.userInfoKey: data])
            wakePhone()
        }
    }

    /// A plan from "Start on watch" on the phone; one this app cannot read asks to update it (H17).
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        if let message = GymWatchMessage(userInfo: userInfo) {
            GymWatchInbox.receive(message)
            return
        }
        receiveMyRuns(userInfo)
        switch GuidedPlanDelivery(userInfo: userInfo) {
        case .plan(let plan)?: GuidedPlanStore.receive(plan)
        case .unreadable?: GuidedPlanStore.receiveUnreadable()
        case nil: break
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let context = session.receivedApplicationContext
        receiveMyRuns(context)
        receiveSettings(context)
        removeConfirmed(context)
        storeReadiness(context)
        // The phone shows the kick data card only to a player whose watch can collect.
        try? session.updateApplicationContext([WatchSettings.kickSensorKey: HardwareProbe.current().highRateMotion])
        resendPending()
        resendRepFiles()
        resendRunFiles()
        DispatchQueue.main.async {
            self.sendPendingGuidedResults()
            self.sendPendingGym()
            self.sendPendingRuns()
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receiveMyRuns(applicationContext)
        receiveSettings(applicationContext)
        removeConfirmed(applicationContext)
        storeReadiness(applicationContext)
    }

    /// The only file the iPhone sends: the catalogue of workouts. It is gone when this returns.
    func session(_ session: WCSession, didReceive file: WCSessionFile) {
        guard file.metadata?["type"] as? String == WatchCatalogue.transferType, let data = try? Data(contentsOf: file.fileURL)
        else { return }
        WatchCatalogueStore.receive(data)
    }

    func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: Error?) {
        // A long file may arrive after the phone app went back to sleep.
        if error == nil { wakePhone() }
        if fileTransfer.file.metadata?["type"] as? String == GuidedRunRecording.transferType {
            if error == nil { try? FileManager.default.removeItem(at: fileTransfer.file.fileURL) }
            return
        }
        // Rep and kick recordings need no confirmation from the app: delivered is done.
        if let type = fileTransfer.file.metadata?["type"] as? String, [RepRecordingBatch.transferType, KickRecording.transferType].contains(type) {
            if error == nil { try? FileManager.default.removeItem(at: fileTransfer.file.fileURL) }
            return
        }
        // Delivered to the phone's system, not yet saved by the app: the file waits for the confirmation and is not
        // queued again before `OutboxResend.wait`. A failed transfer is queued again at the next opportunity.
        if error != nil {
            resendAtNextOpportunity(fileTransfer.file.fileURL.lastPathComponent)
            onTransferFinished?(false)
        }
    }
}

/// Started on the WatchConnectivity queue, finished on the main actor.
private final class FollowUps: @unchecked Sendable {
    private let lock = NSLock()
    private var running = 0

    func begin() {
        lock.lock()
        running += 1
        lock.unlock()
    }

    func end() {
        lock.lock()
        running -= 1
        lock.unlock()
    }

    var isIdle: Bool {
        lock.lock()
        defer { lock.unlock() }
        return running == 0
    }
}
