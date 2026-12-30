import AppCore
import Foundation
import HealthKit
import Observation
import WatchKit

/// What the phone sent for the gym session, kept so the watch can run it alone. Written on the WatchConnectivity queue, read on the
/// main actor; the store is one value in UserDefaults, so every change goes through the lock.
enum GymWatchInbox {
    static let notification = Notification.Name("FootballBuddyGymWatch")
    private static let lock = NSLock()

    static func load() -> GymWatchStore {
        lock.withLock { GymWatchStore.decode(UserDefaults.standard.data(forKey: GymWatchStore.storageKey)) }
    }

    static func change(_ edit: (inout GymWatchStore) -> Void) {
        lock.withLock {
            var store = GymWatchStore.decode(UserDefaults.standard.data(forKey: GymWatchStore.storageKey))
            edit(&store)
            UserDefaults.standard.set(store.encoded(), forKey: GymWatchStore.storageKey)
        }
    }

    /// From the WatchConnectivity delegate queue; the controller reloads on the notification.
    static func receive(_ message: GymWatchMessage) {
        change { $0.receive(message, now: Date()) }
        NotificationCenter.default.post(name: notification, object: nil)
    }
}

/// "Start on watch" for a gym session, handed from the app delegate (the HealthKit launch carries the weights activity type).
@MainActor
enum GymLaunchInbox {
    static let notification = Notification.Name("FootballBuddyGymLaunch")
    static var pending: Date?

    static func deliver() {
        pending = Date()
        NotificationCenter.default.post(name: notification, object: nil)
    }
}

enum GymWatchScreen: Equatable {
    case closed, waiting, step, rest, done, effort, finished
}

/// Where the player is inside one set.
enum GymSetPhase: Equatable {
    /// Weight and target on screen, the player picks up the bar.
    case ready
    /// The set is going: the reps are counted (where the app may count) or the target is shown.
    case working
    /// After the set: the reps, then how it felt.
    case rating
}

/// The gym session on the watch (docs/research/algorithms/GYM_IMPLEMENTED.md, "On the watch"): the same step-by-step session as on the
/// phone, in a HealthKit strength-training workout. Reps are counted only where `GymWatchRules` allows (beta); every other set takes
/// its reps from the Digital Crown. The session state is the phone's `GymSessionState`; the copy with more history wins (`merged`).
@MainActor
@Observable
final class GymWatchController {
    var screen: GymWatchScreen = .closed
    private(set) var plan: GymWatchPlan?
    private(set) var ahead: GymWatchPlan?
    var phase: GymSetPhase = .ready
    var load: Double?
    /// The crown's reps for a set that is not counted, per side for a one-sided set.
    var reps = 0
    var seconds = 0
    private(set) var rest: Rest?
    var heartRate: Double?
    var effort = 5
    /// The effort from the session's target and the sets' own ratings (`EffortEstimate.gym`).
    private(set) var effortEstimate: Int?
    private(set) var finishedOnPhone = false
    private(set) var minutes = 0
    private(set) var setsLogged = 0
    /// Bumped when the phone's messages change what the start screen offers, so its tile redraws.
    private(set) var inboxVersion = 0
    let counter = RepCountingController()

    struct Rest: Equatable {
        var ends: Date
        var seconds: Int
        var after: Int
    }

    var strings: GymStrings { L10n.gym }
    var isActive: Bool { screen != .closed }
    /// A start from Siri, a control or a prompt must not record over this session; the result screen does not count.
    var blocksStart: Bool { screen != .closed && screen != .finished }
    @ObservationIgnored var isOtherWorkoutOpen: (@MainActor () -> Bool)?

    private static let activeKey = "gymWatchActive"
    static var isRunning: Bool { UserDefaults.standard.bool(forKey: activeKey) }
    /// The launch from the phone waits this long for its session to arrive (app default).
    static let waitSeconds = 10.0 * 60

    @ObservationIgnored private let demo: Bool
    @ObservationIgnored private let health = HealthWorkout()
    @ObservationIgnored private let sync = PhoneSync()
    @ObservationIgnored private let haptics = HapticSequencer()
    @ObservationIgnored private var sessionStart = Date()
    @ObservationIgnored private var targetBuzzed = false
    @ObservationIgnored private var restTask: Task<Void, Never>?
    @ObservationIgnored private var waitTask: Task<Void, Never>?
    @ObservationIgnored private var healthStarted = false

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        demo = arguments.contains("-demo")
        if demo {
            // Only the gym demo screens open this controller; every other demo screen belongs to the other controllers.
            let name = arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }
            if let name, name.hasPrefix("gymwatch") { setUpDemo(screen: name) }
            return
        }
        counter.onCount = { [weak self] count in self?.counted(count) }
        health.onHeartRate = { [weak self] bpm, _ in
            Task { @MainActor in self?.heartRate = bpm }
        }
        NotificationCenter.default.addObserver(forName: GymWatchInbox.notification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.inboxChanged() }
        }
        NotificationCenter.default.addObserver(forName: WatchCatalogueStore.notification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.inboxVersion += 1 }
        }
        NotificationCenter.default.addObserver(forName: GymLaunchInbox.notification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.launchFromPhone() }
        }
        let store = GymWatchInbox.load()
        ahead = store.ahead.flatMap { $0.isFresh(now: Date()) ? $0 : nil }
        resumeIfRunning(store)
        Task { @MainActor [weak self] in self?.launchFromPhone() }
    }

    // MARK: What the start screen offers

    /// The session the phone is running, or today's set sent ahead; the start screen shows one tile for it.
    var offer: GymWatchPlan? {
        _ = inboxVersion
        let store = GymWatchInbox.load()
        if let live = store.live, live.isFresh(now: Date()) { return live }
        return ahead ?? catalogueSet
    }

    /// Today's set from the catalogue, when none was sent ahead: the iPhone was not opened today.
    private var catalogueSet: GymWatchPlan? {
        let now = Date()
        let done = WatchDoneStore.load(now: now).keys.contains(WatchCatalogue.Entry.Kind.gym.rawValue)
        guard !demo, !done else { return nil }
        return WatchCatalogueStore.load()?.gymStart(now: now, calendar: .current)
    }

    /// Why the catalogue's set is not advised today.
    var offerAdvice: WatchCatalogue.Advice? {
        guard !offerIsRunning, ahead == nil, catalogueSet != nil else { return nil }
        return WatchCatalogueStore.load()?.gymAdvice(now: Date(), calendar: .current)
    }

    var offerIsRunning: Bool {
        _ = inboxVersion
        return GymWatchInbox.load().live != nil
    }

    // MARK: Opening

    /// The tile: continue the phone's session, or start today's set on the watch alone.
    func openOffer() {
        let store = GymWatchInbox.load()
        if let live = store.live, live.isFresh(now: Date()) {
            adopt(live)
        } else if let set = ahead ?? catalogueSet {
            start(set)
        }
    }

    /// Today's set, started here: it keeps the id it was sent with, so the phone knows it when the first set arrives.
    private func start(_ plan: GymWatchPlan) {
        var fresh = plan
        fresh.state.started = Date()
        // The demo's session lives only in memory: a stored one would show up in later launches.
        guard !demo else {
            ahead = nil
            adopt(fresh)
            return
        }
        GymWatchInbox.change { $0.start(fresh) }
        ahead = nil
        adopt(fresh)
        sync.sendGym(GymWatchMessage(kind: .live, id: fresh.state.id, plan: fresh))
    }

    /// The session on screen: a session the phone started, or one started here.
    private func adopt(_ live: GymWatchPlan) {
        waitTask?.cancel()
        plan = live
        finishedOnPhone = false
        setsLogged = live.state.setsDone
        sessionStart = live.state.started
        if !demo { UserDefaults.standard.set(true, forKey: Self.activeKey) }
        beginHealth()
        if live.state.allDone {
            screen = .done
        } else {
            screen = .step
            prepareSet()
        }
    }

    /// The app was killed in the middle of a session: back to its step.
    private func resumeIfRunning(_ store: GymWatchStore) {
        guard Self.isRunning, let live = store.live else {
            if Self.isRunning { UserDefaults.standard.removeObject(forKey: Self.activeKey) }
            return
        }
        adopt(live)
    }

    // MARK: Launch from the phone

    /// "Start on watch" on the phone: its session is in the store already or arrives in a moment.
    private func launchFromPhone() {
        guard let requested = GymLaunchInbox.pending else { return }
        GymLaunchInbox.pending = nil
        guard !blocksStart, !(isOtherWorkoutOpen?() ?? false) else { return }
        let store = GymWatchInbox.load()
        if let live = store.live, live.isFresh(now: Date()), Date().timeIntervalSince(requested) < Self.waitSeconds {
            prepareHealth()
            adopt(live)
        } else {
            screen = .waiting
            prepareHealth()
            waitTask?.cancel()
            waitTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(Self.waitSeconds))
                guard !Task.isCancelled, let self, self.screen == .waiting else { return }
                self.close()
            }
        }
    }

    private func prepareHealth() {
        guard !demo else { return }
        Task {
            guard (try? await health.requestAuthorization()) != nil else { return }
            try? health.prepare(GymHealthConfiguration.configuration)
        }
    }

    /// The phone or the other copy changed the session: take what is newer, never log a set twice.
    private func inboxChanged() {
        let store = GymWatchInbox.load()
        inboxVersion += 1
        if let current = plan?.state.id, store.closed.contains(current), screen != .closed, screen != .effort, screen != .finished {
            endedElsewhere(finishedOnPhone: store.finishedOnPhone == current)
            return
        }
        if ahead?.state.id != store.ahead?.state.id { ahead = store.ahead }
        guard let live = store.live else { return }
        switch screen {
        case .waiting:
            adopt(live)
        case .step, .rest, .done:
            guard let mine = plan, mine.state.id == live.state.id, mine.state != live.state else { return }
            plan = live
            setsLogged = live.state.setsDone
            if live.state.allDone, screen != .done {
                screen = .done
                restTask?.cancel()
                counter.cancelWorkout()
            } else if screen == .step, phase == .ready || mine.state.current != live.state.current
                        || mine.state.logs.map(\.sets.count) != live.state.logs.map(\.sets.count) {
                counter.cancelWorkout()
                prepareSet()
            }
        default:
            break
        }
    }

    /// The phone finished or discarded the session this watch has open.
    private func endedElsewhere(finishedOnPhone finished: Bool) {
        restTask?.cancel()
        counter.cancelWorkout()
        UserDefaults.standard.removeObject(forKey: Self.activeKey)
        if finished, let plan {
            minutes = plan.state.minutesSoFar(now: Date())
            setsLogged = plan.state.setsDone
            finishedOnPhone = true
            if !demo { Task { await health.finish(at: plan.state.lastSetTime ?? Date()) } }
            screen = .finished
        } else {
            if !demo { Task { await health.discard() } }
            close()
        }
    }

    func close() {
        guard screen != .effort else { return }
        waitTask?.cancel()
        restTask?.cancel()
        if screen == .waiting, !demo { health.cancelPrepared() }
        screen = .closed
        plan = nil
        rest = nil
        finishedOnPhone = false
        healthStarted = false
    }

    // MARK: HealthKit

    private func beginHealth() {
        guard !demo, !healthStarted else { return }
        healthStarted = true
        let configuration = GymHealthConfiguration.configuration
        Task {
            do {
                try await health.requestAuthorization()
                if await health.recover() { return }
                // Closed while the system asked: a workout started now would run for ever.
                guard plan != nil, screen != .finished else { return }
                try await health.start(at: Date(), activity: configuration.activityType, location: configuration.locationType)
            } catch {
                // Without HealthKit the session still runs; there is no heart rate and no workout in Health.
            }
        }
    }

    // MARK: A set

    var index: Int { plan?.state.current ?? 0 }
    var item: GymExerciseLog? { plan.flatMap { $0.state.logs.indices.contains(index) ? $0.state.logs[index] : nil } }
    var suggestion: GymSuggestion? { plan?.suggestion(index) }
    var steps: GymLoadSteps? { item.flatMap { GymCatalog.info($0.exercise) }.map { GymLoadEngine.steps($0) } }
    var isTimed: Bool { item.map { $0.prescription.reps == nil && ($0.prescription.seconds != nil) } ?? false }
    /// The set is counted: the counter runs, or ran for the set that waits for its number.
    var isCounted: Bool { counter.isCounting || counter.pending != nil }
    var canCount: Bool { item.flatMap(GymWatchRules.countProfile) != nil }
    var bigJump: Bool {
        guard let plan, let load, item?.prescription.usesLoad == true else { return false }
        return GymLoadEngine.isBigJump(load, best: plan.bestLoad(index))
    }

    private func prepareSet() {
        guard let item else { return }
        let suggestion = self.suggestion
        phase = .ready
        targetBuzzed = false
        load = item.prescription.usesLoad ? suggestion?.load : nil
        reps = GymWatchRules.startReps(item, suggestion: suggestion) ?? 0
        seconds = suggestion?.seconds ?? item.prescription.seconds ?? 30
        rest = nil
    }

    func startSet() {
        guard let item, phase == .ready else { return }
        phase = .working
        targetBuzzed = false
        if !demo, let profile = GymWatchRules.countProfile(item) {
            counter.beginGymSet(item, profile: profile)
        }
    }

    /// The set is over: a counted set shows its number for the crown to correct, any other asks for the reps.
    func finishSet() {
        guard phase == .working else { return }
        counter.endSet(completed: true)
        phase = .rating
    }

    private func counted(_ count: Int) {
        guard phase == .working, !targetBuzzed, let target = counter.target, count >= target else { return }
        targetBuzzed = true
        play(.success)
    }

    /// The rating button: the set is logged, the phone gets it, and the rest begins unless it was the last set.
    func rate(_ rating: SetRating) {
        guard var plan = self.plan, phase == .rating, let item else { return }
        let reps: Int?
        if counter.pending != nil {
            let total = max(0, counter.value)
            counter.confirm()
            reps = GymWatchRules.loggedReps(total: total, item.prescription)
        } else {
            reps = item.prescription.reps == nil ? nil : self.reps
        }
        let logged = GymWatchRules.logged(item, suggestion: suggestion, load: load, reps: reps, seconds: isTimed ? seconds : nil,
                                          rating: rating, time: Date())
        let at = index
        plan.state.log(logged, at: at)
        commit(plan)
        if plan.state.allDone {
            screen = .done
            play(.success)
        } else {
            startRest(after: at, seconds: item.prescription.restSeconds)
        }
    }

    func undo() {
        guard var plan = self.plan else { return }
        let at = rest?.after ?? (plan.state.logs.lastIndex { !$0.sets.isEmpty } ?? 0)
        plan.state.removeLastSet(at: at)
        restTask?.cancel()
        commit(plan)
        screen = .step
        prepareSet()
    }

    /// Stores the new state, shows it and sends it to the phone.
    private func commit(_ plan: GymWatchPlan) {
        self.plan = plan
        setsLogged = plan.state.setsDone
        guard !demo else { return }
        GymWatchInbox.change { $0.update(plan.state) }
        sync.sendGym(GymWatchMessage(kind: .live, id: plan.state.id, plan: plan))
    }

    // MARK: Rest

    private func startRest(after: Int, seconds: Int) {
        let ends = Date().addingTimeInterval(TimeInterval(seconds))
        rest = Rest(ends: ends, seconds: seconds, after: after)
        screen = .rest
        restTask?.cancel()
        restTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self, self.screen == .rest, self.rest?.ends == ends else { return }
            self.play(.notification)
        }
    }

    func continueFromRest() {
        restTask?.cancel()
        screen = .step
        prepareSet()
    }

    // MARK: The end

    /// "Finish": asks how hard it was, then saves.
    func askEffort() {
        guard let plan else { return }
        restTask?.cancel()
        counter.cancelWorkout()
        effortEstimate = EffortEstimate.gym(plan.state)
        effort = effortEstimate ?? EffortEstimate.fallback
        screen = .effort
    }

    func saveEffort(_ value: Int?) {
        guard let plan, screen == .effort else { return }
        let end = plan.state.lastSetTime ?? Date()
        minutes = plan.state.minutesSoFar(now: Date())
        setsLogged = plan.state.setsDone
        UserDefaults.standard.removeObject(forKey: Self.activeKey)
        if !demo {
            WatchDoneStore.add(WatchCatalogue.Entry.Kind.gym.rawValue, complete: true)
            Task { await health.finish(at: end) }
            counter.finishGymWorkout(id: plan.state.id, sync: sync)
            sync.sendGym(GymWatchMessage(kind: .finished, id: plan.state.id, plan: plan, minutes: minutes, effort: value,
                                          estimatedEffort: value == nil ? effortEstimate : nil, ended: end))
            GymWatchInbox.change { $0.end(plan.state.id) }
        }
        screen = .finished
    }

    /// Throws the session away on this watch; the phone only hears that the watch left (its own sets stay).
    func discard() {
        guard let plan else { return }
        restTask?.cancel()
        counter.cancelWorkout()
        UserDefaults.standard.removeObject(forKey: Self.activeKey)
        if !demo {
            Task { await health.discard() }
            sync.sendGym(GymWatchMessage(kind: .closed, id: plan.state.id))
            GymWatchInbox.change { $0.end(plan.state.id) }
        }
        close()
    }

    private func play(_ type: WKHapticType) {
        guard !demo else { return }
        haptics.play(type)
    }

    // MARK: Demo screens for the simulator and CI screenshots

    private func setUpDemo(screen name: String?) {
        var planned = GymGenerator.generate(GymSetRequest(part: .shoulders, variant: .strength, mechanics: .mix, place: .gym), disliked: [], recent: [:])
        // A counted exercise first, so the demo shows the live count: the watch counts the overhead press (beta).
        if let at = planned.exercises.firstIndex(where: { $0.exercise == .overheadPress }) {
            planned.exercises.swapAt(0, at)
        } else if let first = planned.exercises.first?.exercise {
            planned = GymGenerator.swap(planned, replacing: first, with: .overheadPress, progress: [:])
        }
        let state = GymSessionState(plan: planned, started: Date().addingTimeInterval(-14 * 60))
        var watch = GymWatchPlan(state, log: GymLog(), sent: Date())
        let item = watch.state.logs[0]
        switch name {
        case "gymwatcheffort":
            watch.state.log(GymSetLog(load: watch.suggestion(0)?.load, reps: item.prescription.reps, rating: .hard, time: Date()), at: 0)
            plan = watch
            effortEstimate = EffortEstimate.gym(watch.state)
            effort = effortEstimate ?? EffortEstimate.fallback
            screen = .effort
        case "gymwatchrest":
            let first = watch.suggestion(0)
            watch.state.log(GymSetLog(load: first?.load, reps: item.prescription.reps, rating: .right, suggested: first?.load,
                                      target: item.prescription.reps, time: Date()), at: 0)
            plan = watch
            setsLogged = watch.state.setsDone
            heartRate = 118
            rest = Rest(ends: Date().addingTimeInterval(52), seconds: max(60, item.prescription.restSeconds), after: 0)
            screen = .rest
        case "gymwatchrate":
            plan = watch
            heartRate = 121
            load = watch.suggestion(0)?.load
            reps = item.prescription.reps ?? 0
            counter.showGymDemoPending(counted: max(0, (GymWatchRules.countTarget(item.prescription) ?? 4) - 1), item)
            phase = .rating
            screen = .step
        case "gymwatchstart":
            ahead = watch
            screen = .closed
        default:
            plan = watch
            heartRate = 112
            load = watch.suggestion(0)?.load
            reps = item.prescription.reps ?? 0
            counter.showGymDemo(count: min(3, GymWatchRules.countTarget(item.prescription) ?? 3), item)
            phase = .working
            screen = .step
        }
    }
}
