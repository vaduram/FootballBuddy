import AppCore
import CoreMotion
import Foundation
import Observation
import WatchKit

/// Counts reps during the strength sets of a guided workout (beta, GYM.md §4.7): device motion at 50 Hz from
/// `CMMotionManager`, which every supported watch has and which a running workout session keeps delivering in the
/// background (WWDC16 "Health and Fitness with Core Motion"). After the set the player confirms or corrects the
/// count with the crown. With "Help improve rep counting" on in the phone's Settings (off by default), the motion
/// of each counted set is kept with the confirmed count and goes to the phone in one file after the workout.
@MainActor
@Observable
final class RepCountingController {
    /// A finished set waiting for the player's number.
    struct Pending: Equatable {
        var exercise: Exercise
        var profile: RepProfile
        var counted: Int
        var target: Int?
        var bothSides: Bool
    }

    static let recordKey = "collectRepMotion"
    static let sampleRate = 50.0

    private(set) var isCounting = false
    private(set) var count = 0
    private(set) var target: Int?
    private(set) var bothSides = false
    /// Counting is off for the current set's exercise: it was corrected by 2 or more too often.
    private(set) var turnedOff = false
    private(set) var pending: Pending?
    /// The crown's value on the confirmation.
    var value = 0

    @ObservationIgnored private let motion = CMMotionManager()
    @ObservationIgnored private let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        queue.qualityOfService = .userInitiated
        return queue
    }()
    @ObservationIgnored private let box = CounterBox()
    @ObservationIgnored private var exercise: Exercise?
    @ObservationIgnored private var profile: RepProfile?
    /// The motion of the set waiting for confirmation, when recording.
    @ObservationIgnored private var pendingMotion: [RepMotionSample] = []
    @ObservationIgnored private var recorded: [RepSetRecording] = []
    @ObservationIgnored private var trust = RepCountTrust.decode(UserDefaults.standard.data(forKey: RepCountTrust.storageKey))

    static var isRecordingOn: Bool { UserDefaults.standard.bool(forKey: recordKey) }

    // MARK: Sets

    /// A work block began: count it when it is a strength set of a counted exercise.
    func beginSet(_ step: GuidedStep, in plan: GuidedPlan) {
        acceptPending()
        stopUpdates()
        turnedOff = false
        guard RepCountingCatalog.counts(step, in: plan), let profile = RepCountingCatalog.profile(for: step.exercise) else { return }
        startCounting(step.exercise, profile: profile, target: RepCountingCatalog.target(step), bothSides: step.side != nil)
    }

    /// A gym set began: counted only when `GymWatchRules` says so (the caller passes its profile).
    func beginGymSet(_ item: GymExerciseLog, profile: RepProfile) {
        acceptPending()
        stopUpdates()
        turnedOff = false
        startCounting(item.exercise, profile: profile, target: GymWatchRules.countTarget(item.prescription),
                      bothSides: item.prescription.perSide)
    }

    private func startCounting(_ exercise: Exercise, profile: RepProfile, target: Int?, bothSides: Bool) {
        guard trust.allows(exercise, profile: profile) else {
            turnedOff = true
            return
        }
        guard motion.isDeviceMotionAvailable else { return }
        self.exercise = exercise
        self.profile = profile
        self.target = target
        self.bothSides = bothSides
        count = 0
        isCounting = true
        box.reset(RepCounter(profile: profile), keepSamples: Self.isRecordingOn)
        motion.deviceMotionUpdateInterval = 1 / Self.sampleRate
        let box = box
        motion.startDeviceMotionUpdates(to: queue) { [weak self] data, _ in
            guard let data else { return }
            let sample = RepMotionSample(
                time: data.timestamp,
                acceleration: MotionVector(data.userAcceleration.x, data.userAcceleration.y, data.userAcceleration.z),
                gravity: MotionVector(data.gravity.x, data.gravity.y, data.gravity.z),
                rotationRate: MotionVector(data.rotationRate.x, data.rotationRate.y, data.rotationRate.z))
            if let changed = box.add(sample) {
                Task { @MainActor in self?.countChanged(changed) }
            }
        }
    }

    /// The workout is paused: the wrist's movement until it goes on is not part of the set.
    func setPaused(_ paused: Bool) {
        box.setPaused(paused)
    }

    /// Called on the main actor with every new count (the gym session buzzes at its target).
    @ObservationIgnored var onCount: (@MainActor (Int) -> Void)?

    private func countChanged(_ value: Int) {
        guard isCounting else { return }
        count = value
        onCount?(value)
    }

    /// The set's block ended: Done asks for the count; a skip or the end of the workout drops it.
    func endSet(completed: Bool) {
        guard isCounting else {
            turnedOff = false
            return
        }
        stopUpdates()
        isCounting = false
        let (final, samples) = box.finish()
        count = final
        guard completed, let exercise, let profile else { return }
        pending = Pending(exercise: exercise, profile: profile, counted: final, target: target, bothSides: bothSides)
        pendingMotion = samples
        value = final
    }

    /// Save on the confirmation.
    func confirm() {
        guard let pending else { return }
        let confirmed = max(0, value)
        trust.record(pending.exercise, profile: pending.profile, counted: pending.counted, confirmed: confirmed)
        UserDefaults.standard.set(trust.encoded(), forKey: RepCountTrust.storageKey)
        keep(pending, confirmed: confirmed)
        self.pending = nil
        pendingMotion = []
    }

    /// The player went on without confirming: the counted number stands, but it is not a correction the trust
    /// rule could learn from, and a recording says so.
    func acceptPending() {
        guard let pending else { return }
        keep(pending, confirmed: nil)
        self.pending = nil
        pendingMotion = []
    }

    private func keep(_ pending: Pending, confirmed: Int?) {
        guard Self.isRecordingOn, !pendingMotion.isEmpty else { return }
        let wrist = WKInterfaceDevice.current().wristLocation == .left ? "left" : "right"
        var recording = RepSetRecording(date: Date(), exercise: pending.exercise.rawValue, profile: pending.profile,
                                        counted: pending.counted, confirmed: confirmed ?? pending.counted, target: pending.target,
                                        bothSides: pending.bothSides, wrist: wrist, motion: pendingMotion)
        recording.playerConfirmed = confirmed != nil
        recorded.append(recording)
    }

    // MARK: Workout

    /// The workout ended and was saved: the recordings of its sets go to the phone in one file.
    func finishWorkout(_ plan: GuidedPlan, sync: PhoneSync) {
        endSet(completed: false)
        acceptPending()
        defer { recorded = [] }
        guard !recorded.isEmpty else { return }
        let batch = RepRecordingBatch(planID: plan.id, workout: plan.workout.rawValue, created: Date(), sets: recorded)
        sync.sendRepRecordings(batch)
    }

    /// A gym session ended: the recordings of its sets go to the phone in one file, as for a guided workout.
    func finishGymWorkout(id: UUID, sync: PhoneSync) {
        endSet(completed: false)
        acceptPending()
        defer { recorded = [] }
        guard !recorded.isEmpty else { return }
        sync.sendRepRecordings(RepRecordingBatch(planID: id, workout: "gym", created: Date(), sets: recorded))
    }

    /// Discarded: nothing is kept.
    func cancelWorkout() {
        stopUpdates()
        isCounting = false
        turnedOff = false
        pending = nil
        pendingMotion = []
        recorded = []
        _ = box.finish()
    }

    private func stopUpdates() {
        if motion.isDeviceMotionActive { motion.stopDeviceMotionUpdates() }
    }

    // MARK: Demo mode for the simulator and CI screenshots

    func showDemo(count: Int, step: GuidedStep) {
        self.count = count
        target = RepCountingCatalog.target(step)
        bothSides = step.side != nil
        isCounting = true
    }

    func showGymDemo(count: Int, _ item: GymExerciseLog) {
        self.count = count
        target = GymWatchRules.countTarget(item.prescription)
        bothSides = item.prescription.perSide
        isCounting = true
    }

    func showGymDemoPending(counted: Int, _ item: GymExerciseLog) {
        guard let profile = GymWatchRules.countProfile(item) else { return }
        pending = Pending(exercise: item.exercise, profile: profile, counted: counted, target: GymWatchRules.countTarget(item.prescription),
                          bothSides: item.prescription.perSide)
        value = counted
    }

    func showDemoConfirmation(counted: Int, value: Int, step: GuidedStep) {
        guard let profile = RepCountingCatalog.profile(for: step.exercise) else { return }
        pending = Pending(exercise: step.exercise, profile: profile, counted: counted, target: RepCountingCatalog.target(step),
                          bothSides: step.side != nil)
        self.value = value
    }
}

/// The counter and the set's samples, touched only on the motion queue and under the lock.
private final class CounterBox: @unchecked Sendable {
    private let lock = NSLock()
    private var counter: RepCounter?
    private var samples: [RepMotionSample] = []
    private var keepSamples = false
    private var firstTime: Double?
    private var paused = false

    func reset(_ counter: RepCounter, keepSamples: Bool) {
        lock.lock()
        defer { lock.unlock() }
        self.counter = counter
        self.keepSamples = keepSamples
        samples = []
        firstTime = nil
        paused = false
    }

    func setPaused(_ paused: Bool) {
        lock.lock()
        defer { lock.unlock() }
        self.paused = paused
    }

    /// The new count when it changed.
    func add(_ sample: RepMotionSample) -> Int? {
        lock.lock()
        defer { lock.unlock() }
        guard !paused, var counter else { return nil }
        let before = counter.count
        counter.add(sample)
        self.counter = counter
        if keepSamples {
            let start = firstTime ?? sample.time
            firstTime = start
            if sample.time - start <= RepRecordingBatch.maxSetSeconds {
                samples.append(sample)
            } else {
                keepSamples = false
                samples = []
            }
        }
        return counter.count == before ? nil : counter.count
    }

    func finish() -> (count: Int, samples: [RepMotionSample]) {
        lock.lock()
        defer { lock.unlock() }
        let result = (counter?.finalCount() ?? 0, samples)
        counter = nil
        samples = []
        return result
    }
}
