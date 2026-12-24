import AppCore
import CoreMotion
import Foundation
import Observation
import WatchKit

/// "Record kicks" (beta, only with "Collect kick data" on): three minutes of one kind of kick, the motion of the wrist without
/// gaps, for building kick detection. The workout session is only there because the 800 Hz sensor needs one; it is discarded, so
/// nothing reaches Health or the load.
@MainActor
@Observable
final class KickRecorderController {
    enum Screen: Equatable { case closed, pick, countdown, recording, count, saved, failed }

    private(set) var screen: Screen = .closed
    private(set) var drill: KickDrill = .shortPass
    private(set) var countdown = KickRecording.countdownSeconds
    private(set) var ends = Date()
    var kicks = 0
    /// The detector's count of the last recording; `nil` without 800 Hz acceleration.
    private(set) var found: Int?
    /// The player's own count as saved.
    private(set) var counted: Int?

    var isActive: Bool { screen != .closed }
    /// A start from Siri, a control or a prompt must not record over this one.
    var blocksStart: Bool { [.countdown, .recording, .count].contains(screen) }
    @ObservationIgnored var isOtherWorkoutOpen: (@MainActor () -> Bool)?

    @ObservationIgnored private let demo: Bool
    @ObservationIgnored private let health = HealthWorkout()
    @ObservationIgnored private let sync = PhoneSync()
    @ObservationIgnored private var recorder: KickMotionRecorder?
    @ObservationIgnored private var run: Task<Void, Never>?
    @ObservationIgnored private var start = Date()
    @ObservationIgnored private var duration = 0.0
    @ObservationIgnored private var strongKicks: [Double]?
    @ObservationIgnored private var finishing = false

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        demo = arguments.contains("-demo")
        guard demo, let name = arguments.firstIndex(of: "-screen").flatMap({ $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }) else { return }
        switch name {
        case "kickwatch": screen = .pick
        case "kickwatchlive":
            drill = .longPass
            ends = Date().addingTimeInterval(134)
            screen = .recording
        case "kickwatchcount":
            drill = .shot
            kicks = 32
            screen = .count
        default: break
        }
    }

    func open() {
        guard isOtherWorkoutOpen?() != true else { return }
        screen = .pick
    }

    func close() {
        guard !blocksStart else { return }
        screen = .closed
    }

    func record(_ drill: KickDrill) {
        // No sensor in the demo: straight to the recording screen, without a countdown or samples.
        if demo, screen == .pick {
            self.drill = drill
            ends = Date().addingTimeInterval(KickRecording.seconds)
            screen = .recording
            return
        }
        guard !demo, screen == .pick, isOtherWorkoutOpen?() != true else { return }
        self.drill = drill
        countdown = KickRecording.countdownSeconds
        screen = .countdown
        run = Task { [weak self] in await self?.runRecording() }
    }

    private func runRecording() async {
        try? await health.requestAuthorization()
        // Without a session the older sensor still records while the screen is on.
        try? await health.start(at: Date())
        while countdown > 0, !Task.isCancelled {
            WKInterfaceDevice.current().play(.click)
            try? await Task.sleep(for: .seconds(1))
            countdown -= 1
        }
        guard !Task.isCancelled, screen == .countdown else { return }
        start = Date()
        ends = start.addingTimeInterval(KickRecording.seconds)
        let recorder = KickMotionRecorder(start: ProcessInfo.processInfo.systemUptime)
        self.recorder = recorder
        recorder.begin()
        screen = .recording
        WKInterfaceDevice.current().play(.start)
        try? await Task.sleep(for: .seconds(KickRecording.seconds))
        guard !Task.isCancelled else { return }
        await finish()
    }

    /// The player's Stop.
    func stop() {
        if demo, screen == .recording {
            kicks = 0
            screen = .count
        }
        guard screen == .recording, !demo else { return }
        run?.cancel()
        Task { await finish() }
    }

    private func finish() async {
        guard screen == .recording, !finishing else { return }
        finishing = true
        defer { finishing = false }
        duration = min(KickRecording.seconds, Date().timeIntervalSince(start))
        recorder?.end()
        let acceleration = recorder?.take().acceleration ?? []
        strongKicks = acceleration.isEmpty ? nil : await Task.detached(priority: .userInitiated) {
            StrongKickDetector.kicks(in: acceleration)
        }.value
        found = strongKicks?.count
        kicks = 0
        screen = recorder?.isEmpty == false ? .count : .failed
        WKInterfaceDevice.current().play(.stop)
        await health.discard()
    }

    func save() {
        if demo, screen == .count {
            counted = drill == .noKicks ? 0 : (kicks > 0 ? kicks : nil)
            screen = .saved
        }
        guard screen == .count, !demo, let recorder else { return }
        let samples = recorder.take()
        self.recorder = nil
        let wrist = WKInterfaceDevice.current().wristLocation == .left ? "left" : "right"
        let (drill, start, duration) = (drill, start, duration)
        let counted: Int? = drill == .noKicks ? 0 : (kicks > 0 ? kicks : nil)
        let sync = sync
        let strongKicks = strongKicks
        self.counted = counted
        screen = .saved
        // Three minutes are 180 000 samples: encoded off the main thread.
        Task.detached(priority: .userInitiated) {
            sync.sendKickRecording(KickRecording(drill: drill, start: start, duration: duration, kicks: counted, wrist: wrist,
                                                 watchModel: HardwareProbe.model(), acceleration: samples.acceleration, motion: samples.motion,
                                                 strongKicks: strongKicks))
        }
    }

    func discard() {
        guard screen == .count else { return }
        recorder = nil
        screen = .pick
    }

    func again() { screen = .pick }
}

/// Both sensor streams of one recording, times counted from its start. 800 Hz acceleration and 200 Hz device motion from
/// `CMBatchedSensorManager`; an older watch gives 100 Hz device motion only.
private final class KickMotionRecorder: @unchecked Sendable {
    typealias Samples = (acceleration: [(time: Double, x: Double, y: Double, z: Double)], motion: [RepMotionSample])

    private let batched = CMBatchedSensorManager()
    private let single = CMMotionManager()
    private let queue = OperationQueue()
    private let start: Double
    private let lock = NSLock()
    private var acceleration: [(time: Double, x: Double, y: Double, z: Double)] = []
    private var motion: [RepMotionSample] = []
    private var open = true
    private var tasks: [Task<Void, Never>] = []

    init(start: Double) {
        self.start = start
        queue.maxConcurrentOperationCount = 1
    }

    func begin() {
        if CMBatchedSensorManager.isAccelerometerSupported {
            acceleration.reserveCapacity(Int(KickRecording.seconds) * 800)
            tasks.append(Task.detached { [self] in
                await retrying {
                    for try await batch in self.batched.accelerometerUpdates() {
                        self.add(batch.map { ($0.timestamp - self.start, $0.acceleration.x, $0.acceleration.y, $0.acceleration.z) })
                    }
                }
            })
        }
        if CMBatchedSensorManager.isDeviceMotionSupported {
            tasks.append(Task.detached { [self] in
                await retrying {
                    for try await batch in self.batched.deviceMotionUpdates() { self.add(batch.map(self.sample)) }
                }
            })
        } else if single.isDeviceMotionAvailable {
            single.deviceMotionUpdateInterval = 0.01
            single.startDeviceMotionUpdates(to: queue) { [weak self] data, _ in
                guard let self, let data else { return }
                self.add([self.sample(data)])
            }
        }
    }

    /// The stream fails while the workout session is still starting.
    private func retrying(_ stream: () async throws -> Void) async {
        for _ in 0..<5 {
            do {
                try await stream()
                return
            } catch {
                if Task.isCancelled { return }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func sample(_ data: CMDeviceMotion) -> RepMotionSample {
        RepMotionSample(time: data.timestamp - start,
                        acceleration: MotionVector(data.userAcceleration.x, data.userAcceleration.y, data.userAcceleration.z),
                        gravity: MotionVector(data.gravity.x, data.gravity.y, data.gravity.z),
                        rotationRate: MotionVector(data.rotationRate.x, data.rotationRate.y, data.rotationRate.z))
    }

    /// A batch holds the second before it came, so the first one reaches back before the start.
    private func add(_ batch: [(time: Double, x: Double, y: Double, z: Double)]) {
        lock.withLock { if open { acceleration += batch.filter { $0.time >= 0 } } }
    }

    private func add(_ batch: [RepMotionSample]) {
        lock.withLock { if open { motion += batch.filter { $0.time >= 0 } } }
    }

    func end() {
        lock.withLock { open = false }
        tasks.forEach { $0.cancel() }
        tasks = []
        batched.stopAccelerometerUpdates()
        batched.stopDeviceMotionUpdates()
        single.stopDeviceMotionUpdates()
    }

    var isEmpty: Bool { lock.withLock { acceleration.isEmpty && motion.isEmpty } }

    func take() -> Samples {
        lock.lock()
        defer { lock.unlock() }
        return (acceleration: acceleration, motion: motion)
    }
}
