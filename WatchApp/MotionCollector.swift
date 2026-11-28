import AppCore
import CoreMotion
import Foundation

/// 800 Hz accelerometer on Series 8 / Ultra and newer, only while the workout session runs.
/// Keeps short windows around possible kicks instead of the whole stream.
final class MotionCollector {
    private let manager = CMBatchedSensorManager()
    private var task: Task<Void, Never>?
    var onWindow: ((MotionWindow) -> Void)?

    static var isAvailable: Bool {
        CMBatchedSensorManager.isAccelerometerSupported
    }

    func start(sessionStart: Date) {
        guard Self.isAvailable, task == nil else { return }
        // Sample timestamps count from boot; convert them to session time.
        let boot = Date(timeIntervalSinceNow: -ProcessInfo.processInfo.systemUptime)
        let offset = boot.timeIntervalSince(sessionStart)
        let manager = manager
        task = Task.detached { [weak self] in
            var detector = KickCandidateDetector(sampleRate: Double(manager.accelerometerDataFrequency))
            do {
                for try await batch in manager.accelerometerUpdates() {
                    for sample in batch {
                        let a = sample.acceleration
                        if let window = detector.add(time: sample.timestamp + offset, x: a.x, y: a.y, z: a.z) {
                            self?.onWindow?(window)
                        }
                    }
                    if Task.isCancelled { break }
                }
            } catch {
                // Not authorised or no workout running: the session goes on without kick data.
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        manager.stopAccelerometerUpdates()
    }
}
