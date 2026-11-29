import AppCore
import CoreLocation
import Foundation
import HealthKit
import Observation
import WatchKit

enum FitnessTestScreen: Equatable {
    case closed, choose, intro, running, enterStage, finished
}

/// Guides a fitness test on the watch: its own HealthKit running workout and GPS, separate from
/// the match recorder. The session goes to the phone as a training with `fitnessTest` set.
@MainActor
@Observable
final class FitnessTestController {
    var screen: FitnessTestScreen = .closed
    var kind: FitnessTestKind = .submax
    /// Seconds since the first stage started; negative during the countdown.
    var elapsed: Double = -FitnessTestController.countdownSeconds
    var heartRate: Double?
    var speedKmh: Double?
    var guidance: PaceGuidance = .noSignal
    var enteredStage = 0
    var outcome: FitnessTestOutcome?
    var errorMessage: String?

    let plan = SubmaxProtocol.standard
    var isActive: Bool { screen != .closed }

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
    @ObservationIgnored private var locations: [LocationSample] = []
    @ObservationIgnored private var heartRates: [HeartRateSample] = []
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var lastHaptic = -100.0
    @ObservationIgnored private var lastPhase: SubmaxPhase?
    @ObservationIgnored private var lastTick: Double?
    /// Saves the likely stage if nobody confirms it, so a forgotten IFT does not keep its workout running.
    @ObservationIgnored private var stageTimeout: Task<Void, Never>?
    static let enterStageTimeout: Duration = .seconds(300)
    @ObservationIgnored private let battery = BatteryMonitor()
    @ObservationIgnored private var batteryGuard = BatteryGuard()
    @ObservationIgnored private var lastBatteryCheck = -100.0
    static let batteryCheckSeconds = 10.0

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        demo = arguments.contains("-demo")
        if demo {
            setUpDemo(screen: arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil })
            return
        }
        health.onHeartRate = { [weak self] bpm, date in
            Task { @MainActor in self?.addHeartRate(bpm, at: date) }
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
    }

    // MARK: Running

    var strings: FitnessStrings { L10n.fitness }

    func start() {
        guard !demo else { screen = .running; return }
        locations = []
        heartRates = []
        heartRate = nil
        speedKmh = nil
        guidance = .noSignal
        lastPhase = nil
        lastTick = nil
        lastHaptic = -100
        sessionStart = Date()
        elapsed = -Self.countdownSeconds
        batteryGuard = BatteryGuard()
        lastBatteryCheck = -100
        battery.start()
        screen = .running
        UserDefaults.standard.set(true, forKey: Self.activeKey)
        Task {
            do {
                try await health.requestAuthorization()
                try await health.start(at: sessionStart, activity: .running)
            } catch {
                // Without HealthKit there is no heart rate, but the pace guidance still works.
                errorMessage = error.localizedDescription
            }
        }
        if kind == .submax {
            locationFeed.requestAuthorization()
            locationFeed.start()
        }
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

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
            speedKmh = PaceGuide.speedKmh(locations, now: sessionTime)
            let target = plan.speedsKmh[index]
            let now = PaceGuide.guidance(speedKmh: speedKmh, targetKmh: target)
            let changed = now != guidance
            guidance = now
            guard inStage >= PaceGuide.settleSeconds else { return }
            if now == .tooSlow || now == .tooFast, changed || elapsed - lastHaptic >= Self.hapticRepeat {
                play(now == .tooSlow ? .directionUp : .directionDown)
                lastHaptic = elapsed
            }
        case .rest(_, let remaining):
            guidance = .noSignal
            if remaining <= 3, let last = lastTick, ceil(remaining) < ceil(plan.phaseRemaining(at: last)) {
                play(.click)
            }
        case .recovery:
            guidance = .noSignal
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

    /// Submax: keeps the finished stages. IFT: asks for the last completed stage.
    func stop() {
        switch kind {
        case .submax:
            let done = (0..<plan.speedsKmh.count).filter { plan.stageEnd($0) <= elapsed }.count
            finish(completedStages: done)
        case .ift3015:
            ticker?.cancel()
            enteredStage = Self.likelyCompletedStage(at: elapsed)
            screen = .enterStage
            stageTimeout?.cancel()
            stageTimeout = Task { [weak self] in
                try? await Task.sleep(for: Self.enterStageTimeout)
                guard !Task.isCancelled, let self, self.screen == .enterStage else { return }
                self.saveEnteredStage()
            }
        }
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
        locationFeed.stop()
        UserDefaults.standard.set(false, forKey: Self.activeKey)
        let end = Date()
        let duration = max(1, end.timeIntervalSince(sessionStart))
        var record = SessionRecord(
            kind: .training,
            startDate: sessionStart,
            intervals: [ActiveInterval(period: 0, start: 0, end: duration)],
            locations: locations,
            heartRates: heartRates,
            details: SessionDetails(name: kind == .submax ? strings.submaxName : strings.iftName)
        )
        record.fitnessTest = FitnessTestRecord(kind: kind, start: testStart, completedStages: completedStages)
        outcome = FitnessTestScorer.outcome(record)
        screen = .finished
        play(.success)
        Task {
            await health.finish(at: end)
            do {
                try sync.send(record)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: Samples

    private func addHeartRate(_ bpm: Double, at date: Date) {
        guard screen == .running else { return }
        heartRate = bpm
        heartRates.append(HeartRateSample(time: date.timeIntervalSince(sessionStart), bpm: bpm))
    }

    private func addLocations(_ fixes: [CLLocation]) {
        guard screen == .running else { return }
        // Location Services can hand over a cached fix from before the start.
        for fix in fixes where fix.horizontalAccuracy >= 0 && fix.timestamp >= sessionStart {
            locations.append(LocationSample(
                time: fix.timestamp.timeIntervalSince(sessionStart),
                coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                horizontalAccuracy: fix.horizontalAccuracy
            ))
        }
        health.addRoute(fixes)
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
                complete: true
            )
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
