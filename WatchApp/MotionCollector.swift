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
        let token = UUID()
        taskToken = token
        task = Task.detached { [weak self] in
            var detector = KickCandidateDetector(sampleRate: Double(manager.accelerometerDataFrequency))
            var failures = 0
            while !Task.isCancelled {
                do {
                    for try await batch in manager.accelerometerUpdates() {
                        failures = 0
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
    }
}
