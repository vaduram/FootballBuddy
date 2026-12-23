import AppCore
import CoreMotion
import Foundation

/// 800 Hz accelerometer on Series 8 / Ultra and newer, only while the workout session runs.
/// Keeps short windows around possible kicks instead of the whole stream.
final class MotionCollector {
    private let manager = CMBatchedSensorManager()
    private var task: Task<Void, Never>?
    private var taskToken: UUID?
    var onWindow: ((MotionWindow) -> Void)?
    /// `takeStrongKicks()` has something new.
    var onStrongKicks: (() -> Void)?
    private var strongKicks: StrongKickStream?

    static var isAvailable: Bool {
        CMBatchedSensorManager.isAccelerometerSupported
    }

    /// After a failed stream it retries a few times with a growing pause, then the session goes
    /// on without kick data. Either way the collector can be started again afterwards.
    static let maxRetries = 3

    func start(sessionStart: Date) {
        guard Self.isAvailable, task == nil else { return }
        // Sample timestamps count from boot; convert them to session time.
        let boot = Date(timeIntervalSinceNow: -ProcessInfo.processInfo.systemUptime)
        let offset = boot.timeIntervalSince(sessionStart)
        let manager = manager
        // Kept over a failed stream, so the kicks it still holds are not lost.
        if strongKicks?.sessionStart != sessionStart || strongKicks?.isFinished == true {
            strongKicks = StrongKickStream(sessionStart: sessionStart, sampleRate: Double(manager.accelerometerDataFrequency))
        }
        let strongKicks = strongKicks
        let token = UUID()
        taskToken = token
        task = Task.detached { [weak self] in
            var detector = KickCandidateDetector(sampleRate: Double(manager.accelerometerDataFrequency))
            var failures = 0
            while !Task.isCancelled {
                do {
                    for try await batch in manager.accelerometerUpdates() {
                        failures = 0
                        if strongKicks?.add(batch, offset: offset) == true { self?.onStrongKicks?() }
                        for sample in batch {
                            let a = sample.acceleration
                            if let window = detector.add(time: sample.timestamp + offset, x: a.x, y: a.y, z: a.z) {
                                self?.onWindow?(window)
                            }
                        }
                        if Task.isCancelled { break }
                    }
                    break
                } catch {
                    // Not authorised, or the workout is not running yet.
                    failures += 1
                    guard failures <= MotionCollector.maxRetries else { break }
                    try? await Task.sleep(nanoseconds: UInt64(failures) * 5_000_000_000)
                }
            }
            await MainActor.run { self?.ended(token) }
        }
    }

    private func ended(_ token: UUID) {
        guard taskToken == token else { return }
        task = nil
        taskToken = nil
    }

    func stop() {
        task?.cancel()
        task = nil
        taskToken = nil
        manager.stopAccelerometerUpdates()
        strongKicks?.finish()
    }

    /// The kicks found since the last call, empty the first time the sensor delivers; `nil` when there is nothing new.
    func takeStrongKicks() -> [StrongKickTracker.Kick]? {
        strongKicks?.take()
    }
}

/// The detector of strong kicks on the collector's stream. Behind a lock, so that `stop()` gets the last kicks at once.
private final class StrongKickStream: @unchecked Sendable {
    let sessionStart: Date
    private let lock = NSLock()
    private var tracker: StrongKickTracker
    private var found: [StrongKickTracker.Kick]?
    private var heard = false
    private var open = true

    var isFinished: Bool { lock.withLock { !open } }

    init(sessionStart: Date, sampleRate: Double) {
        self.sessionStart = sessionStart
        tracker = StrongKickTracker(sampleRate: sampleRate)
    }

    /// `true` when there is something to take.
    func add(_ batch: [CMAccelerometerData], offset: Double) -> Bool {
        lock.withLock {
            guard open, !batch.isEmpty else { return false }
            var new = !heard
            if !heard { found = [] }
            heard = true
            for sample in batch {
                let a = sample.acceleration
                let kicks = tracker.add(time: sample.timestamp + offset, x: a.x, y: a.y, z: a.z)
                if !kicks.isEmpty {
                    found = (found ?? []) + kicks
                    new = true
                }
            }
            return new
        }
    }

    func finish() {
        lock.withLock {
            guard open else { return }
            open = false
            let kicks = tracker.finish()
            if !kicks.isEmpty { found = (found ?? []) + kicks }
        }
    }

    func take() -> [StrongKickTracker.Kick]? {
        lock.withLock {
            defer { found = nil }
            return found
        }
    }
}
