import AppCore
import CoreLocation
import CoreMotion
import Foundation
import HealthKit
import Observation
import WatchKit

enum FitnessTestScreen: Equatable {
    case closed, choose, intro, course, running, enterStage, finished
}

/// The optional GPS check of the IFT cones: stand at one, walk to the other.
enum CourseCheckStep: Equatable {
    case first, far
    case result(IFTCourse.Check?)
}

/// Guides a fitness test on the watch: its own HealthKit running workout and GPS, separate from
/// the match recorder. The session goes to the phone as a training with `fitnessTest` set.
@MainActor
@Observable
final class FitnessTestController {
    var screen: FitnessTestScreen = .closed
    var kind: FitnessTestKind = .submax
    /// Seconds since the first stage started; negative during the countdown. The ticker and the logic use this exact value;
    /// the views read `displayedElapsed`, which follows it once per whole second.
    @ObservationIgnored var elapsed: Double = -FitnessTestController.countdownSeconds {
        didSet { if elapsedGate.passes(elapsed) { displayedElapsed = elapsed } }
    }
    var displayedElapsed: Double = -FitnessTestController.countdownSeconds
    @ObservationIgnored private var elapsedGate = WholeSecondGate()
    var heartRate: Double?
    /// The speed the views show (one decimal); written only when that text changes.
    var speedKmh: Double?
    var guidance: PaceGuidance = .noSignal
    var enteredStage = 0
    /// The IFT ended because the player stopped running; the stage waits for one tap.
    var autoEnded = false
    /// Z14: "Still running" is offered until the stage the automatic end happened in is over.
    var canStillRun = false
    var outcome: FitnessTestOutcome?
    var errorMessage: String?
    private(set) var interrupted = false
    private(set) var gps = RecordingNotice.GPS.fine
    private(set) var healthOff = false
    /// The line on the live screen.
    var notice: RecordingNotice? {
        demo ? nil : RecordingNotice.worst(storageFull: false, interrupted: interrupted, gps: gps, healthOff: healthOff)
    }
    /// The finished test the watch could not store (storage full): only in memory.
    private(set) var unsaved: SessionRecord?
    var courseStep: CourseCheckStep = .first
    /// Where the finished test's heart rate came from.
    var heartRateSource: FitnessHeartRateSource?
    /// Asks the match controller, which owns the Bluetooth strap, to connect a known strap.
    @ObservationIgnored var prepareStrap: (@MainActor () -> Void)?

    let plan = SubmaxProtocol.standard
    var isActive: Bool { screen != .closed }
    /// H4: the result screen does not keep a new recording out (the session is already in the outbox); a start closes it.
    var blocksStart: Bool { screen != .closed && (screen != .finished || unsaved != nil) }

    static let countdownSeconds = 5.0
    /// Off pace: tap again this often until the player corrects.
    static let hapticRepeat = 8.0
    private static let activeKey = "fitnessTestActive"
    /// A test's workout session is open (also while its result is being entered).
    static var isRunning: Bool { UserDefaults.standard.bool(forKey: activeKey) }

    @ObservationIgnored private let demo: Bool
    @ObservationIgnored private let health = HealthWorkout()
    @ObservationIgnored private let locationFeed = LocationFeed()
    /// Not activated: the match controller owns the WatchConnectivity delegate and confirmations;
    /// this one only drops the file into the shared outbox.
    @ObservationIgnored private let sync = PhoneSync()
    @ObservationIgnored private var sessionStart = Date()
    /// When the IFT stopped (Stop or the automatic end): the workout ends then, not when the stage was confirmed.
    @ObservationIgnored private var stoppedAt: Date?
    @ObservationIgnored private var locations: [LocationSample] = []
    @ObservationIgnored private var heartRates: [HeartRateSample] = []
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var lastHaptic = -100.0
    @ObservationIgnored private var lastPhase: SubmaxPhase?
    @ObservationIgnored private var lastTick: Double?
    /// Saves the likely stage if nobody confirms it, so a forgotten IFT does not keep its workout running.
    @ObservationIgnored private var stageTimeout: Task<Void, Never>?
    static let enterStageTimeout: Duration = .seconds(300)
    /// Test-clock seconds of the automatic end, and the task that withdraws "Still running" at the end of that stage.
    @ObservationIgnored private var autoEndedAt: Double?
    @ObservationIgnored private var resumeTimeout: Task<Void, Never>?
    @ObservationIgnored private let battery = BatteryMonitor()
    @ObservationIgnored private var batteryGuard = BatteryGuard()
    @ObservationIgnored private var lastBatteryCheck = -100.0
    static let batteryCheckSeconds = 10.0
    @ObservationIgnored private let pedometer = CMPedometer()
    @ObservationIgnored private var lastCadence: (stepsPerSecond: Double, at: Date)?
    @ObservationIgnored private var motionSamples: [IFTAutoEnd.Sample] = []
    @ObservationIgnored private var lastMotionSample = -100.0
    /// A cadence older than this is not used for the stop check.
    static let cadenceFreshSeconds = 5.0
    /// While the strap delivers, its 1 Hz heart rate replaces the watch sensor's.
    @ObservationIgnored private var lastStrapSample: Date?
    @ObservationIgnored private var heartRateSensors: [FitnessHeartRateSource] = []
    @ObservationIgnored private var courseStart = Date()
    @ObservationIgnored private var courseFixes: [LocationSample] = []
    @ObservationIgnored private var firstCone: [LocationSample] = []
    /// Fixes from the last seconds before a tap describe where the player stood.
    static let coneSeconds = 5.0

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        demo = arguments.contains("-demo")
        if demo {
            setUpDemo(screen: arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil })
            return
        }
        health.onHeartRate = { [weak self] bpm, date in
            Task { @MainActor in self?.addHeartRate(bpm, at: date) }
        }
        health.onSessionLost = { [weak self] in
            guard let self, self.screen == .running else { return }
            self.play(.failure)
            self.interrupted = true
            self.errorMessage = String(localized: "Health stopped the workout during the session. Heart rate from the watch and the route in Health may have gaps.")
        }
        locationFeed.onAccess = { [weak self] access in
            Task { @MainActor in self?.gps = access }
        }
        locationFeed.onLocations = { [weak self] fixes in
            Task { @MainActor in self?.addLocations(fixes) }
        }
        endOrphanedWorkout()
    }

    /// A test cut off by a crash cannot be resumed reliably; end its HealthKit session so it
    /// does not keep running. Tests and matches never overlap, so this session is the test's.
    private func endOrphanedWorkout() {
        guard UserDefaults.standard.bool(forKey: Self.activeKey) else { return }
        UserDefaults.standard.set(false, forKey: Self.activeKey)
        Task {
            if await health.recover() { await health.finish(at: Date()) }
        }
    }

    // MARK: Navigation

    func open() {
        errorMessage = nil
        screen = .choose
    }

    func choose(_ kind: FitnessTestKind) {
        self.kind = kind
        screen = .intro
    }

    func close() {
        guard screen != .running else { return }
        screen = .closed
        outcome = nil
        unsaved = nil
    }

    /// H4: a start from Siri, a control, a prompt or the phone closes the result screen.
    func closeFinished() {
        guard screen == .finished, unsaved == nil else { return }
        close()
    }

    // MARK: Course check (30-15 IFT)

    func openCourseCheck() {
        courseStep = .first
        courseFixes = []
        firstCone = []
        courseStart = Date()
        screen = .course
        guard !demo else { return }
        locationFeed.requestAuthorization()
        locationFeed.start(background: false)
    }

    /// The player stands at a cone and taps; the fixes of the seconds before describe the spot.
    func markCone() {
        let now = Date().timeIntervalSince(courseStart)
        let recent = courseFixes.filter { $0.time >= now - Self.coneSeconds }
        switch courseStep {
        case .first:
            firstCone = recent
            courseStep = .far
        case .far:
            courseStep = .result(IFTCourse.check(first: firstCone, second: recent))
            locationFeed.stop()
        case .result:
            break
        }
        play(.click)
    }

    func closeCourseCheck() {
        if !demo { locationFeed.stop() }
        screen = .intro
    }

    // MARK: Running

    var strings: FitnessStrings { L10n.fitness }

    func start() {
        guard !demo else { screen = .running; return }
        locations = []
        heartRates = []
        heartRateSensors = []
        heartRate = nil
        speedKmh = nil
        guidance = .noSignal
        lastPhase = nil
        lastTick = nil
        lastHaptic = -100
        sessionStart = Date()
        elapsedGate.reset()
        elapsed = -Self.countdownSeconds
        batteryGuard = BatteryGuard()
        lastBatteryCheck = -100
        battery.start()
        autoEnded = false
        canStillRun = false
        autoEndedAt = nil
        stoppedAt = nil
        heartRateSource = nil
        motionSamples = []
        lastMotionSample = -100
        lastCadence = nil
        lastStrapSample = nil
        errorMessage = nil
        interrupted = false
        healthOff = false
        gps = locationFeed.access
        unsaved = nil
        prepareStrap?()
        screen = .running
        UserDefaults.standard.set(true, forKey: Self.activeKey)
        let start = sessionStart
        Task {
            do {
                try await health.requestAuthorization()
                healthOff = health.isOff
                // Ended while the system asked: a workout started now would run for ever.
                guard screen == .running, sessionStart == start else { return }
                try await health.start(at: start, activity: .running)
                // The 30-15 ends when the player presses Stop, out of breath; the easy test ends by itself.
                if kind == .submax, screen == .running, WatchPlayPolicy.locksScreen(optionOn: PhoneSync.storedSettings?.waterLock) {
                    ScreenLock.lock { [health] in health.isRunning }
                }
            } catch {
                // Without HealthKit there is no heart rate, but the pace guidance still works.
                healthOff = true
                errorMessage = String(localized: "Heart rate is off: Health access was not granted.")
            }
        }
        // Submax: pace guidance. IFT: GPS speed backs up the wrist cadence for the stop check.
        locationFeed.requestAuthorization()
        locationFeed.start()
        if kind == .ift3015 { startCadence(from: sessionStart) }
        startTicker()
    }

    private func startCadence(from date: Date) {
        guard CMPedometer.isCadenceAvailable() else { return }
        pedometer.startUpdates(from: date) { [weak self] data, _ in
            guard let cadence = data?.currentCadence?.doubleValue else { return }
            Task { @MainActor in self?.lastCadence = (cadence, Date()) }
        }
    }

    private func startTicker() {
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.tick()
                try? await Task.sleep(for: .seconds(self.secondsToNextTick()))
            }
        }
    }

    /// The tick interval, shortened so that the next 30-15 IFT beep is played on its own moment, not at the next tick.
    private func secondsToNextTick() -> Double {
        guard kind == .ift3015, let toCue = IFT3015.secondsToNextCue(after: elapsed) else { return Self.tickSeconds }
        return min(Self.tickSeconds, max(0.005, toCue))
    }

    static let tickSeconds = 0.2

    /// Session seconds at which the first stage starts.
    private var testStart: Double { Self.countdownSeconds }

    private func tick() {
        let sessionTime = Date().timeIntervalSince(sessionStart)
        elapsed = sessionTime - testStart
        defer { lastTick = elapsed }
        switch kind {
        case .submax: tickSubmax(sessionTime: sessionTime)
        case .ift3015: tickIFT()
        }
        if screen == .running, sessionTime - lastBatteryCheck >= Self.batteryCheckSeconds {
            lastBatteryCheck = sessionTime
            checkBattery()
        }
    }

    /// Same thresholds as a match: warn at 10 %, save what was run at 5 %.
    private func checkBattery() {
        switch batteryGuard.check(level: battery.level, charging: battery.isCharging) {
        case .none:
            break
        case .warn:
            play(.notification)
        case .saveAndEnd:
            switch kind {
            case .submax: stop()
            case .ift3015: finish(completedStages: Self.likelyCompletedStage(at: elapsed))
            }
        }
    }

    private func tickSubmax(sessionTime: Double) {
        if elapsed < 0 {
            countdownClicks()
            return
        }
        let phase = plan.phase(at: elapsed)
        if !samePhaseKind(phase, lastPhase) {
            switch phase {
            case .stage: play(.start)
            case .rest, .recovery: play(.stop)
            case .done: break
            }
        }
        lastPhase = phase
        switch phase {
        case .stage(let index, let inStage, _):
            let speed = PaceGuide.speedKmh(locations, now: sessionTime)
            if !ShownSpeed.isSame(speedKmh, speed) { speedKmh = speed }
            let target = plan.speedsKmh[index]
            let now = PaceGuide.guidance(speedKmh: speed, targetKmh: target)
            let changed = now != guidance
            if changed { guidance = now }
            guard inStage >= PaceGuide.settleSeconds else { return }
            if now == .tooSlow || now == .tooFast, changed || elapsed - lastHaptic >= Self.hapticRepeat {
                play(now == .tooSlow ? .directionUp : .directionDown)
                lastHaptic = elapsed
            }
        case .rest(_, let remaining):
            if guidance != .noSignal { guidance = .noSignal }
            if remaining <= 3, let last = lastTick, ceil(remaining) < ceil(plan.phaseRemaining(at: last)) {
                play(.click)
            }
        case .recovery:
            if guidance != .noSignal { guidance = .noSignal }
        case .done:
            finish(completedStages: plan.speedsKmh.count)
        }
    }

    private func tickIFT() {
        if elapsed < 0 { countdownClicks() }
        guard let last = lastTick else { return }
        for cue in IFT3015.cues(from: last, to: elapsed) {
            switch cue {
            case .getReady: play(.notification)
            case .start: play(.start)
            case .line: play(.click)
            case .stop: play(.stop)
            }
        }
        if case .run(let stage, _, _) = IFT3015.phase(at: elapsed), stage > IFT3015.maxStage {
            stop()
            return
        }
        recordMotion()
    }

    /// One reading a second for the stop check: wrist cadence when fresh, GPS speed as the fallback.
    private func recordMotion() {
        guard elapsed > 0, elapsed - lastMotionSample >= 1 else { return }
        lastMotionSample = elapsed
        let cadence = lastCadence.flatMap { Date().timeIntervalSince($0.at) <= Self.cadenceFreshSeconds ? $0.stepsPerSecond : nil }
        let speed = PaceGuide.speedKmh(locations, now: elapsed + testStart, window: 4)
        motionSamples.append(IFTAutoEnd.Sample(time: elapsed, cadence: cadence, speedKmh: speed))
        if let moment = IFTAutoEnd.stopMoment(motionSamples, now: elapsed) {
            askForStage(IFTAutoEnd.lastCompletedStage(stoppedAt: moment), auto: true)
        }
    }

    private func countdownClicks() {
        guard let last = lastTick, elapsed < 0, ceil(-elapsed) < ceil(-last) else { return }
        play(.click)
    }

    private func samePhaseKind(_ a: SubmaxPhase, _ b: SubmaxPhase?) -> Bool {
        guard let b else { return false }
        return switch (a, b) {
        case (.stage(let i, _, _), .stage(let j, _, _)): i == j
        case (.rest(let i, _), .rest(let j, _)): i == j
        case (.recovery, .recovery), (.done, .done): true
        default: false
        }
    }

    private func play(_ type: WKHapticType) {
        WKInterfaceDevice.current().play(type)
    }

    /// The countdown has nothing to save, so Stop there needs no question.
    var stopNeedsConfirmation: Bool { elapsed >= 0 }

    /// Ends the test without saving: nothing goes to Health or the phone.
    func discard() {
        guard screen == .running else { return }
        ticker?.cancel()
        ticker = nil
        stageTimeout?.cancel()
        stageTimeout = nil
        resumeTimeout?.cancel()
        resumeTimeout = nil
        canStillRun = false
        pedometer.stopUpdates()
        UserDefaults.standard.set(false, forKey: Self.activeKey)
        outcome = nil
        screen = .closed
        guard !demo else { return }
        locationFeed.stop()
        battery.stop()
        Task { await health.discard() }
    }

    /// Submax: keeps the finished stages. IFT: asks for the last completed stage.
    func stop() {
        switch kind {
        case .submax:
            let done = (0..<plan.speedsKmh.count).filter { plan.stageEnd($0) <= elapsed }.count
            finish(completedStages: done)
        case .ift3015:
            askForStage(Self.likelyCompletedStage(at: elapsed), auto: false)
        }
    }

    /// The IFT's last stage waits for the player: one tap after an automatic end, the wheel after Stop.
    private func askForStage(_ stage: Int, auto: Bool) {
        ticker?.cancel()
        pedometer.stopUpdates()
        stoppedAt = Date()
        if !demo { locationFeed.stop() }
        enteredStage = stage
        autoEnded = auto
        screen = .enterStage
        if auto { play(.stop) }
        resumeTimeout?.cancel()
        autoEndedAt = auto ? elapsed : nil
        canStillRun = auto
        if auto {
            let seconds = IFTAutoEnd.resumeDeadline(endedAt: elapsed) - elapsed
            resumeTimeout = Task { [weak self] in
                try? await Task.sleep(for: .seconds(max(0, seconds)))
                guard !Task.isCancelled else { return }
                self?.canStillRun = false
            }
        }
        stageTimeout?.cancel()
        stageTimeout = Task { [weak self] in
            try? await Task.sleep(for: Self.enterStageTimeout)
            guard !Task.isCancelled, let self, self.screen == .enterStage else { return }
            self.saveEnteredStage()
        }
    }

    /// Z14: the watch thought the player stopped, but they are still running. The test goes on from now: the beeps the player
    /// missed are not replayed, the stop check starts afresh, the 5-min auto-save is cancelled.
    func stillRunning() {
        // The demo has no clock or ticker: the test is shown again inside the stage it ended in.
        if demo, screen == .enterStage, autoEnded {
            autoEnded = false
            canStillRun = false
            elapsed = IFT3015.stageStart(enteredStage) + 5
            screen = .running
            return
        }
        let now = Date().timeIntervalSince(sessionStart) - testStart
        guard screen == .enterStage, autoEnded, let endedAt = autoEndedAt,
              IFTAutoEnd.canResume(endedAt: endedAt, now: now) else { return }
        stageTimeout?.cancel()
        stageTimeout = nil
        resumeTimeout?.cancel()
        resumeTimeout = nil
        autoEnded = false
        canStillRun = false
        autoEndedAt = nil
        motionSamples = []
        lastMotionSample = -100
        lastCadence = nil
        elapsedGate.reset()
        elapsed = now
        lastTick = now
        screen = .running
        stoppedAt = nil
        locationFeed.start()
        startCadence(from: Date())
        startTicker()
    }

    /// Stopped while running stage n: n − 1 is the last completed; in the walk after it, n.
    static func likelyCompletedStage(at elapsed: Double) -> Int {
        guard elapsed > 0 else { return 0 }
        switch IFT3015.phase(at: elapsed) {
        case .run(let stage, _, _): return min(stage - 1, IFT3015.maxStage)
        case .recover(let next, _): return min(next - 1, IFT3015.maxStage)
        }
    }

    func saveEnteredStage() {
        finish(completedStages: enteredStage)
    }

    private func finish(completedStages: Int) {
        ticker?.cancel()
        ticker = nil
        stageTimeout?.cancel()
        stageTimeout = nil
        resumeTimeout?.cancel()
        resumeTimeout = nil
        canStillRun = false
        locationFeed.stop()
        pedometer.stopUpdates()
        battery.stop()
        UserDefaults.standard.set(false, forKey: Self.activeKey)
        let scored = FitnessHeartRateSourceRule.scoredWindows(FitnessTestRecord(kind: kind, start: testStart,
                                                                                 completedStages: completedStages))
        heartRateSource = FitnessHeartRateSourceRule.source(zip(heartRates, heartRateSensors).map { (time: $0.time, sensor: $1) },
                                                            windows: scored)
        let end = stoppedAt ?? Date()
        let duration = max(1, end.timeIntervalSince(sessionStart))
        var record = SessionRecord(
            kind: .training,
            startDate: sessionStart,
            intervals: [ActiveInterval(period: 0, start: 0, end: duration)],
            locations: locations,
            heartRates: heartRates,
            details: SessionDetails(name: kind == .submax ? strings.submaxName : strings.iftName)
        )
        record.watchModel = HardwareProbe.model()
        record.fitnessTest = FitnessTestRecord(kind: kind, start: testStart, completedStages: completedStages,
                                               heartRateSource: heartRateSource)
        outcome = FitnessTestScorer.outcome(record)
        screen = .finished
        play(.success)
        guard !demo else { return }
        // Into the outbox before HealthKit saves: the test has no journal, and once its workout session
        // ends the app can be suspended or closed before that save returns.
        store(record)
        Task { await health.finish(at: end) }
    }

    private func store(_ record: SessionRecord) {
        do {
            try sync.send(record)
            unsaved = nil
        } catch {
            unsaved = record
            errorMessage = RecordingNoticeStrings.current.notSaved
        }
    }

    /// The player freed up space.
    func retrySave() {
        guard let unsaved else { return }
        errorMessage = nil
        store(unsaved)
    }

    // MARK: Samples

    private func addHeartRate(_ bpm: Double, at date: Date) {
        guard screen == .running else { return }
        if let last = lastStrapSample, date.timeIntervalSince(last) < 3 { return }
        heartRate = bpm
        heartRates.append(HeartRateSample(time: date.timeIntervalSince(sessionStart), bpm: bpm))
        heartRateSensors.append(.watch)
    }

    /// From the match controller's strap connection (the one remembered strap).
    func addStrapHeartRate(_ bpm: Double, at date: Date) {
        guard screen == .running, bpm > 0 else { return }
        lastStrapSample = date
        heartRate = bpm
        heartRates.append(HeartRateSample(time: date.timeIntervalSince(sessionStart), bpm: bpm))
        heartRateSensors.append(.strap)
    }

    private func addLocations(_ fixes: [CLLocation]) {
        if screen == .course {
            for fix in fixes where fix.horizontalAccuracy >= 0 && fix.timestamp >= courseStart {
                courseFixes.append(LocationSample(
                    time: fix.timestamp.timeIntervalSince(courseStart),
                    coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                    horizontalAccuracy: fix.horizontalAccuracy,
                    receiverSpeed: fix.speed, receiverSpeedAccuracy: fix.speedAccuracy,
                    receiverCourse: fix.course, receiverCourseAccuracy: fix.courseAccuracy
                ))
            }
            return
        }
        guard screen == .running else { return }
        // Location Services can hand over a cached fix from before the start.
        for fix in fixes where fix.horizontalAccuracy >= 0 && fix.timestamp >= sessionStart {
            locations.append(LocationSample(
                time: fix.timestamp.timeIntervalSince(sessionStart),
                coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                horizontalAccuracy: fix.horizontalAccuracy,
                receiverSpeed: fix.speed, receiverSpeedAccuracy: fix.speedAccuracy,
                receiverCourse: fix.course, receiverCourseAccuracy: fix.courseAccuracy
            ))
        }
        health.addRoute(fixes, since: sessionStart)
    }

    // MARK: Demo mode for the simulator and CI screenshots

    private func setUpDemo(screen name: String?) {
        switch name {
        case "fitnesstest":
            screen = .choose
        case "fitnessintro":
            kind = .submax
            screen = .intro
        case "fitnessrun":
            kind = .submax
            elapsed = plan.stageStart(1) + 140
            heartRate = 151
            speedKmh = 10.3
            guidance = .tooSlow
            screen = .running
        case "fitnessift":
            kind = .ift3015
            elapsed = IFT3015.stageStart(12) + 17
            heartRate = 178
            screen = .running
        case "fitnesscourse":
            kind = .ift3015
            screen = .intro
        case "fitnessgps":
            kind = .ift3015
            courseStep = .result(IFTCourse.Check(meters: 41.2, uncertaintyMeters: 6.8, verdict: .plausible))
            screen = .course
        case "fitnessend":
            kind = .ift3015
            enteredStage = 14
            autoEnded = true
            canStillRun = true
            screen = .enterStage
        case "fitnessdone":
            kind = .submax
            outcome = FitnessTestOutcome(
                kind: .submax,
                stages: [
                    SubmaxStageResult(targetKmh: 10, heartRate: 142, speedKmh: 10.1),
                    SubmaxStageResult(targetKmh: 11, heartRate: 152, speedKmh: 11.0),
                    SubmaxStageResult(targetKmh: 12, heartRate: 163, speedKmh: 11.9),
                ],
                recoveryDrop: 31,
                complete: true,
                heartRateSource: .strap
            )
            heartRateSource = .strap
            screen = .finished
        default:
            break
        }
    }
}

extension SubmaxProtocol {
    /// Seconds left in whatever phase `elapsed` is in.
    func phaseRemaining(at elapsed: Double) -> Double {
        switch phase(at: elapsed) {
        case .stage(_, _, let remaining), .rest(_, let remaining), .recovery(let remaining): remaining
        case .done: 0
        }
    }
}
