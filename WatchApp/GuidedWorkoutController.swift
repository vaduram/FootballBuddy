import AppCore
import CoreLocation
import Foundation
import HealthKit
import Observation
import WatchKit

enum GuidedScreen: Equatable {
    case closed, list, waiting, overview, running, effort, finished
}

/// "Start on watch" on the phone, handed from the app delegate to the controller. The system can call the
/// delegate before the controller exists, so the controller also looks here when it starts.
@MainActor
enum GuidedLaunchInbox {
    static let notification = Notification.Name("FootballBuddyGuidedLaunch")
    static var pending: (configuration: HKWorkoutConfiguration, requested: Date)?

    static func deliver(_ configuration: HKWorkoutConfiguration) {
        pending = (configuration, Date())
        NotificationCenter.default.post(name: notification, object: nil)
    }
}

/// The plans the phone sent, kept so the watch can start them without the phone.
enum GuidedPlanStore {
    static let key = "guidedPlans"
    static let notification = Notification.Name("FootballBuddyGuidedPlan")

    static func load() -> [GuidedPlan] { GuidedPlanInbox.decode(UserDefaults.standard.data(forKey: key)) }

    /// From the WatchConnectivity delegate queue; the controller reloads on the notification.
    static func receive(_ plan: GuidedPlan) {
        if let data = GuidedPlanInbox.encode(GuidedPlanInbox.adding(plan, to: load())) {
            UserDefaults.standard.set(data, forKey: key)
        }
        NotificationCenter.default.post(name: notification, object: nil)
    }
}

/// Guides a library workout on the watch: its own HealthKit workout of the right activity type, GPS
/// for runs only, the strap's heart rate when connected, haptics at every change. The result goes
/// to the phone as a logged extra, like "Done" in the library.
@MainActor
@Observable
final class GuidedWorkoutController {
    var screen: GuidedScreen = .closed
    var plans: [GuidedPlan] = []
    var plan: GuidedPlan?
    private(set) var run = GuidedRun(blocks: [])
    /// Active seconds since Start (pauses excluded), refreshed by the ticker for the views.
    var now: Double = 0
    var isPaused = false
    var heartRate: Double?
    var speedKmh: Double?
    /// GPS metres of the last run with a distance target.
    var lastRepMeters: Int?
    /// The effort picker's value (CR-10).
    var effort = 5
    var result: GuidedResult?
    var savedOnLowBattery = false
    var batteryWarning = false
    var heartRateSource: FitnessHeartRateSource?
    var errorMessage: String?
    /// Live rep counting in strength sets (beta).
    let reps = RepCountingController()
    /// Asks the match controller, which owns the Bluetooth strap, to connect a known strap.
    @ObservationIgnored var prepareStrap: (@MainActor () -> Void)?
    /// A match or a fitness test is open: a launch from the phone must not start a second workout session.
    @ObservationIgnored var isOtherWorkoutOpen: (@MainActor () -> Bool)?

    var isActive: Bool { screen != .closed }
    var strings: GuidedStrings { L10n.guided }

    private static let activeKey = "guidedWorkoutActive"
    private static let checkpointKey = "guidedCheckpoint"
    private static let lastStartedKey = "guidedLastStarted"
    /// A guided workout's session is open, or its result is not sent yet.
    static var isRunning: Bool { UserDefaults.standard.bool(forKey: activeKey) }
    static let batteryCheckSeconds = 10.0
    /// A plan sent this recently and not started yet is offered on the start screen.
    static let freshPlanHours = 12.0
    /// A session prepared by a launch from the phone ends if Start does not come in this time (app default).
    static let preparedMinutes = 10.0

    @ObservationIgnored private let demo: Bool
    @ObservationIgnored private let health = HealthWorkout()
    @ObservationIgnored private let locationFeed = LocationFeed()
    /// Not activated: the match controller owns the WatchConnectivity delegate; this one only sends.
    @ObservationIgnored private let sync = PhoneSync()
    @ObservationIgnored private var sessionStart = Date()
    @ObservationIgnored private var pausedTotal = 0.0
    @ObservationIgnored private var pausedAt: Date?
    @ObservationIgnored private var locations: [LocationSample] = []
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var nudger = GuidedNudger()
    @ObservationIgnored private let battery = BatteryMonitor()
    @ObservationIgnored private var batteryGuard = BatteryGuard()
    @ObservationIgnored private var lastBatteryCheck = -100.0
    /// Session seconds (wall clock) when the current block began, for the GPS distance of a run.
    @ObservationIgnored private var blockWallStart = 0.0
    /// While the strap delivers, its 1 Hz heart rate replaces the watch sensor's.
    @ObservationIgnored private var lastStrapSample: Date?
    @ObservationIgnored private var strapSamples = 0
    @ObservationIgnored private var watchSamples = 0
    @ObservationIgnored private var lastStartedID = UserDefaults.standard.string(forKey: GuidedWorkoutController.lastStartedKey)
    /// When the phone launched the app for a plan that had not arrived yet.
    @ObservationIgnored private var launchRequested: Date?
    @ObservationIgnored private var preparedTimeout: Task<Void, Never>?

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        demo = arguments.contains("-demo")
        if demo {
            setUpDemo(screen: arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil })
            return
        }
        plans = GuidedPlanStore.load()
        NotificationCenter.default.addObserver(forName: GuidedPlanStore.notification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.plansChanged() }
        }
        NotificationCenter.default.addObserver(forName: GuidedLaunchInbox.notification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.launchFromPhone() }
        }
        Task { @MainActor [weak self] in self?.launchFromPhone() }
        health.onHeartRate = { [weak self] bpm, date in
            Task { @MainActor in self?.addHeartRate(bpm, at: date) }
        }
        locationFeed.onLocations = { [weak self] fixes in
            Task { @MainActor in self?.addLocations(fixes) }
        }
        recoverInterrupted()
    }

    /// The newest plan from the phone, sent in the last hours and not started yet.
    var freshPlan: GuidedPlan? {
        guard let newest = plans.first, newest.id.uuidString != lastStartedID,
              Date().timeIntervalSince(newest.created) < Self.freshPlanHours * 3600 else { return nil }
        return newest
    }

    // MARK: Navigation

    func open() {
        if !demo { plans = GuidedPlanStore.load() }
        errorMessage = nil
        // The player picks from the list now: a plan landing for a launch no longer opens by itself.
        launchRequested = nil
        screen = .list
    }

    func open(_ plan: GuidedPlan) {
        self.plan = plan
        errorMessage = nil
        screen = .overview
    }

    func close() {
        guard screen != .running, screen != .effort else { return }
        screen = .closed
        result = nil
        savedOnLowBattery = false
        launchRequested = nil
        endPreparedSession()
    }

    // MARK: Launch from the phone

    /// "Start on watch": the plan the phone sent with it, or a wait for it. A prepared workout session brings
    /// the app to the front without a tap; Start then runs that session.
    private func launchFromPhone() {
        guard let request = GuidedLaunchInbox.pending else { return }
        GuidedLaunchInbox.pending = nil
        plans = GuidedPlanStore.load()
        let busy = screen == .running || screen == .effort || Self.isRunning || FitnessTestController.isRunning
            || (isOtherWorkoutOpen?() ?? false)
        switch GuidedLaunch.action(requested: request.requested, plans: plans, lastStarted: lastStartedPlan, busy: busy) {
        case .ignore:
            return
        case .open(let plan):
            launchRequested = request.requested
            result = nil
            open(plan)
            prepareSession(plan.activity.healthConfiguration)
        case .wait:
            launchRequested = request.requested
            result = nil
            errorMessage = nil
            screen = .waiting
            prepareSession(request.configuration)
        }
    }

    /// A plan for the launch that lands late opens by itself: on the waiting screen, or over an older unstarted plan
    /// the launch opened while its own was still on the way.
    private func plansChanged() {
        plans = GuidedPlanStore.load()
        guard let requested = launchRequested else { return }
        var next: GuidedPlan?
        if screen == .waiting {
            next = GuidedLaunch.plan(for: requested, in: plans, lastStarted: lastStartedPlan)
        } else if screen == .overview, let shown = plan {
            next = GuidedLaunch.replacement(for: shown, requested: requested, in: plans, lastStarted: lastStartedPlan)
        }
        if let next { open(next) }
    }

    private var lastStartedPlan: UUID? { lastStartedID.flatMap { UUID(uuidString: $0) } }

    private func prepareSession(_ configuration: HKWorkoutConfiguration) {
        guard !demo else { return }
        // Without a prepared session the app may stay in the background; the plan still waits in the list.
        Task {
            guard (try? await health.requestAuthorization()) != nil else { return }
            try? health.prepare(configuration)
        }
        preparedTimeout?.cancel()
        preparedTimeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.preparedMinutes * 60))
            guard !Task.isCancelled, let self, self.screen != .running, self.screen != .effort else { return }
            self.health.cancelPrepared()
        }
    }

    private func endPreparedSession() {
        preparedTimeout?.cancel()
        preparedTimeout = nil
        if !demo { health.cancelPrepared() }
    }

    // MARK: Running

    var blocks: [GuidedBlock] { run.blocks }
    var currentStep: GuidedStep? { run.current.flatMap { block in plan?.steps[block.step] } }

    private func activeTime(at date: Date) -> Double {
        date.timeIntervalSince(sessionStart) - pausedTotal - (pausedAt.map { date.timeIntervalSince($0) } ?? 0)
    }

    func start() {
        guard let plan else { return }
        run = GuidedRun(blocks: plan.blocks)
        now = 0
        isPaused = false
        result = nil
        savedOnLowBattery = false
        guard !demo else { screen = .running; return }
        sessionStart = Date()
        pausedTotal = 0
        pausedAt = nil
        locations = []
        heartRate = nil
        speedKmh = nil
        lastRepMeters = nil
        nudger = GuidedNudger()
        blockWallStart = 0
        batteryGuard = BatteryGuard()
        lastBatteryCheck = -100
        battery.start()
        heartRateSource = nil
        lastStrapSample = nil
        strapSamples = 0
        watchSamples = 0
        lastStartedID = plan.id.uuidString
        UserDefaults.standard.set(plan.id.uuidString, forKey: Self.lastStartedKey)
        UserDefaults.standard.set(true, forKey: Self.activeKey)
        prepareStrap?()
        screen = .running
        launchRequested = nil
        preparedTimeout?.cancel()
        preparedTimeout = nil
        saveCheckpoint(at: sessionStart)
        let configuration = plan.activity.healthConfiguration
        Task {
            do {
                try await health.requestAuthorization()
                try await health.start(at: sessionStart, activity: configuration.activityType, location: configuration.locationType)
            } catch {
                // Without HealthKit there is no heart rate, but the timeline still runs.
                errorMessage = String(localized: "Heart rate is off: Health access was not granted.")
            }
        }
        if plan.usesGPS {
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

    private func tick() {
        guard screen == .running else { return }
        let date = Date()
        let wall = date.timeIntervalSince(sessionStart)
        if wall - lastBatteryCheck >= Self.batteryCheckSeconds {
            lastBatteryCheck = wall
            saveCheckpoint(at: date)
            if checkBattery() { return }
        }
        guard !isPaused else { return }
        let time = activeTime(at: date)
        now = time
        let before = run.index
        let completedBefore = run.completedWork
        let events = run.tick(at: time)
        if run.index != before || run.isFinished {
            blockChanged(from: before, wall: wall - (time - run.blockStart))
        }
        followReps(events, from: before, completedBefore: completedBefore)
        cue(events)
        if run.isFinished {
            finish(lowBattery: false)
            return
        }
        guide(at: time, wall: wall)
    }

    /// Heart rate against the band (a tap after it had time to rise), pace and distance for runs.
    private func guide(at time: Double, wall: Double) {
        guard let block = run.current, let step = currentStep, !run.isCountingDown(at: time) else { return }
        // Rests only show their band; the wrist is tapped in work blocks (GuidedNudger has the rule).
        if block.kind == .work,
           let nudge = nudger.check(heartRate, target: step.heartRate, elapsedInBlock: run.elapsed(at: time),
                                    blockSeconds: block.seconds, now: time) {
            let haptic: WKHapticType = nudge == .below ? .directionUp : .directionDown
            play(haptic)
        }
        if plan?.usesGPS == true {
            let window = GuidedGuide.paceWindow(blockSeconds: block.seconds)
            speedKmh = PaceGuide.speedKmh(locations, now: wall, window: window)
        }
    }

    private func blockChanged(from previous: Int, wall: Double) {
        nudger.reset()
        if plan?.usesGPS == true, previous < run.blocks.count, run.blocks[previous].kind == .work,
           plan?.steps[run.blocks[previous].step].meters != nil,
           let meters = GuidedGuide.meters(locations, from: blockWallStart, to: wall) {
            lastRepMeters = Int(meters.rounded())
        }
        blockWallStart = wall
        saveCheckpoint(at: Date())
    }

    /// A counted strength set starts the counter; leaving it with Done asks for the count, a skip drops it.
    private func followReps(_ events: [GuidedEvent], from previous: Int, completedBefore: Int) {
        if run.index != previous || run.isFinished {
            reps.endSet(completed: run.completedWork > completedBefore)
        }
        guard events.contains(.started(.work)), let plan, let block = run.current, block.kind == .work else { return }
        reps.beginSet(plan.steps[block.step], in: plan)
    }

    private func cue(_ events: [GuidedEvent]) {
        // Several blocks can pass in one tick after a suspension: only the last cue is felt.
        guard let event = events.last else { return }
        switch event {
        case .countdown: play(.click)
        case .started(.work): play(.start)
        case .started(.rest): play(.stop)
        case .finished: play(.success)
        }
    }

    private func play(_ type: WKHapticType) {
        WKInterfaceDevice.current().play(type)
    }

    /// Done on a set, a sprint or the grouped warm-up runs.
    func complete() {
        perform { $0.complete(at: $1) }
    }

    /// Skips the countdown, a rest or a block of work.
    func skip() {
        perform { $0.skip(at: $1) }
    }

    private func perform(_ action: (inout GuidedRun, Double) -> [GuidedEvent]) {
        guard screen == .running, !isPaused else { return }
        guard !demo else {
            _ = action(&run, now)
            if run.isFinished { screen = .effort }
            return
        }
        let date = Date()
        let time = activeTime(at: date)
        now = time
        let before = run.index
        let completedBefore = run.completedWork
        let events = action(&run, time)
        if run.index != before || run.isFinished {
            blockChanged(from: before, wall: date.timeIntervalSince(sessionStart))
        }
        followReps(events, from: before, completedBefore: completedBefore)
        cue(events)
        if run.isFinished { finish(lowBattery: false) }
    }

    func togglePause() {
        guard screen == .running else { return }
        if isPaused {
            if let pausedAt { pausedTotal += Date().timeIntervalSince(pausedAt) }
            pausedAt = nil
            isPaused = false
            if !demo { health.resume() }
        } else {
            pausedAt = Date()
            isPaused = true
            if !demo { health.pause() }
        }
    }

    /// End early: keep what was done, or throw it away (nothing goes to Health or the phone).
    func end(save: Bool) {
        guard screen == .running else { return }
        if save {
            finish(lowBattery: false)
            return
        }
        stopSensors()
        reps.cancelWorkout()
        UserDefaults.standard.set(false, forKey: Self.activeKey)
        clearCheckpoint()
        if !demo { Task { await health.discard() } }
        plan = nil
        screen = .closed
    }

    private func stopSensors() {
        ticker?.cancel()
        ticker = nil
        if !demo {
            locationFeed.stop()
            battery.stop()
        }
    }

    /// Battery at 5 %: the result goes out at once, without asking for the effort.
    private func finish(lowBattery: Bool) {
        guard screen == .running, let plan else { return }
        stopSensors()
        if let pausedAt {
            pausedTotal += Date().timeIntervalSince(pausedAt)
            self.pausedAt = nil
        }
        isPaused = false
        let end = Date()
        let active = demo ? now : activeTime(at: end)
        heartRateSource = strapSamples + watchSamples == 0 ? nil : strapSamples > watchSamples ? .strap : .watch
        let finished = GuidedResult(planID: plan.id, workout: plan.workout, end: end,
                                    minutes: GuidedResult.minutes(activeSeconds: max(0, active)), effort: nil,
                                    completedWork: run.completedWork, totalWork: run.totalWork)
        result = finished
        if !demo {
            saveCheckpoint(at: end)
            Task { await health.finish(at: end) }
        }
        if lowBattery {
            savedOnLowBattery = true
            if !demo { reps.finishWorkout(plan, sync: sync) }
            send(finished)
            screen = .finished
            play(.failure)
        } else {
            effort = plan.targetEffort.upperBound
            screen = .effort
        }
    }

    /// After the workout: one tap on the effort (or Skip), like after a match.
    func saveEffort(_ value: Int?) {
        guard screen == .effort, var finished = result else { return }
        finished.effort = value.map { min(10, max(1, $0)) }
        result = finished
        if !demo, let plan { reps.finishWorkout(plan, sync: sync) }
        send(finished)
        screen = .finished
    }

    /// Wrist down on the effort question: send it without effort instead of holding it back.
    func appDidEnterBackground() {
        if screen == .effort { saveEffort(nil) }
    }

    private func send(_ finished: GuidedResult) {
        guard !demo else { return }
        do {
            try sync.sendGuidedResult(finished)
            clearCheckpoint()
            UserDefaults.standard.set(false, forKey: Self.activeKey)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Battery and interruptions

    /// Same thresholds as a match: warn at 10 %, save what was done at 5 %. True when it ended the workout.
    private func checkBattery() -> Bool {
        switch batteryGuard.check(level: battery.level, charging: battery.isCharging) {
        case .none:
            return false
        case .warn:
            batteryWarning = true
            play(.notification)
            return false
        case .saveAndEnd:
            finish(lowBattery: true)
            return true
        }
    }

    private func saveCheckpoint(at date: Date) {
        guard !demo, let plan else { return }
        let checkpoint = GuidedCheckpoint(planID: plan.id, workout: plan.workout, activeSeconds: max(0, activeTime(at: date)),
                                          completedWork: run.completedWork, totalWork: run.totalWork, savedAt: date)
        UserDefaults.standard.set(try? JSONEncoder().encode(checkpoint), forKey: Self.checkpointKey)
    }

    private func clearCheckpoint() {
        UserDefaults.standard.removeObject(forKey: Self.checkpointKey)
    }

    /// The app stopped mid-workout (crash, battery): end its HealthKit session where the last
    /// checkpoint was and send what was done, without effort. Guided workouts, tests and matches
    /// never overlap, so the session is this one's.
    private func recoverInterrupted() {
        guard UserDefaults.standard.bool(forKey: Self.activeKey) else { return }
        UserDefaults.standard.set(false, forKey: Self.activeKey)
        let checkpoint = UserDefaults.standard.data(forKey: Self.checkpointKey)
            .flatMap { try? JSONDecoder().decode(GuidedCheckpoint.self, from: $0) }
        clearCheckpoint()
        Task {
            if await health.recover() { await health.finish(at: checkpoint?.savedAt ?? Date()) }
            if let checkpoint { try? sync.sendGuidedResult(checkpoint.result) }
        }
    }

    // MARK: Samples

    private func addHeartRate(_ bpm: Double, at date: Date) {
        guard screen == .running else { return }
        if let last = lastStrapSample, date.timeIntervalSince(last) < 3 { return }
        watchSamples += 1
        heartRate = bpm
    }

    /// From the match controller's strap connection (the one remembered strap).
    func addStrapHeartRate(_ bpm: Double, at date: Date) {
        guard screen == .running, bpm > 0 else { return }
        lastStrapSample = date
        strapSamples += 1
        heartRate = bpm
    }

    private func addLocations(_ fixes: [CLLocation]) {
        guard screen == .running, plan?.usesGPS == true else { return }
        // Location Services can hand over a cached fix from before the start.
        for fix in fixes where fix.horizontalAccuracy >= 0 && fix.timestamp >= sessionStart {
            locations.append(LocationSample(
                time: fix.timestamp.timeIntervalSince(sessionStart),
                coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                horizontalAccuracy: fix.horizontalAccuracy
            ))
        }
        // Speed and the last run's distance need only the last minutes.
        if let last = locations.last?.time, locations.count > 600 {
            locations.removeAll { $0.time < last - 300 }
        }
        health.addRoute(fixes)
    }

    // MARK: Demo mode for the simulator and CI screenshots

    private func setUpDemo(screen name: String?) {
        guard let name, name.hasPrefix("guided") else { return }
        let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateMeasured: true, viftKmh: 19)
        func make(_ id: WorkoutID, level: Int, minutesAgo: Double) -> GuidedPlan {
            let progress = WorkoutProgress(level: level, levels: id.workout.levels.count, exposures: 3, lastDone: nil,
                                           step: .repeatLevel, phase: .standard, deloadWeek: false)
            return GuidedPlanner.plan(id.workout, progress: progress, permit: nil, anchors: anchors,
                                      created: Date().addingTimeInterval(-minutesAgo * 60))
        }
        let fourByFour = make(.fourByFour, level: 1, minutesAgo: 25)
        plans = [fourByFour, make(.heavyLegs, level: 1, minutesAgo: 60 * 26), make(.fifteenFifteen, level: 2, minutesAgo: 60 * 50)]
        /// Moves the demo run to block `index`, `into` seconds into it.
        func show(_ plan: GuidedPlan, block index: Int, into: Double) {
            self.plan = plan
            run = GuidedRun(blocks: plan.blocks)
            var time = GuidedRun.countdownSeconds
            _ = run.tick(at: time)
            while run.index < index && !run.isFinished {
                time += 1
                _ = run.complete(at: time)
            }
            now = run.blockStart + into
            screen = .running
        }
        func mainWork(_ plan: GuidedPlan, _ n: Int) -> Int {
            plan.blocks.indices.filter { plan.blocks[$0].part == .main && plan.blocks[$0].kind == .work }[n]
        }
        switch name {
        case "guidedplan":
            plan = fourByFour
            screen = .overview
        case "guidedwaiting":
            screen = .waiting
        case "guidedwork":
            show(fourByFour, block: mainWork(fourByFour, 1), into: 107)
            heartRate = 176
            speedKmh = 13.4
        case "guidedrest":
            let fifteen = make(.fifteenFifteen, level: 0, minutesAgo: 10)
            show(fifteen, block: mainWork(fifteen, 7) + 1, into: 6)
            heartRate = 168
            lastRepMeters = 73
        case "guidedstrength":
            let legs = plans[1]
            show(legs, block: mainWork(legs, 1), into: 20)
            heartRate = 118
        case "guidedreps", "guidedrepconfirm":
            let singleLeg = make(.singleLeg, level: 0, minutesAgo: 5)
            plans = [singleLeg] + plans
            let block = mainWork(singleLeg, 1)
            if name == "guidedreps" {
                show(singleLeg, block: block, into: 24)
                reps.showDemo(count: 9, step: singleLeg.steps[singleLeg.blocks[block].step])
            } else {
                show(singleLeg, block: block + 1, into: 12)
                reps.showDemoConfirmation(counted: 15, value: 16, step: singleLeg.steps[singleLeg.blocks[block].step])
            }
            heartRate = 121
        case "guideddone":
            plan = fourByFour
            result = GuidedResult(planID: fourByFour.id, workout: .fourByFour, end: Date(), minutes: 38, effort: 8,
                                  completedWork: fourByFour.workBlockCount, totalWork: fourByFour.workBlockCount)
            heartRateSource = .strap
            screen = .finished
        default:
            break
        }
    }
}
