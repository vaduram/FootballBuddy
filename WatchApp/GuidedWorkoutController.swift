import AppCore
import CoreLocation
import Foundation
import HealthKit
import Observation
import WatchKit

enum GuidedScreen: Equatable {
    case closed, list, waiting, overview, running, effort, finished
    /// "Run": the quick goals and My runs, and the picker of one goal.
    case runMenu, runGoal
    /// "All workouts" (`WatchCatalogue`).
    case catalogue
}

/// Where the plan on screen was picked, so Back returns there.
enum GuidedPlanOrigin {
    case list, catalogue, start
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
    static let updateNoteKey = "guidedPlanUpdateNote"
    static let notification = Notification.Name("FootballBuddyGuidedPlan")

    static func load() -> [GuidedPlan] { GuidedPlanInbox.decode(UserDefaults.standard.data(forKey: key)) }

    /// From the WatchConnectivity delegate queue; the controller reloads on the notification. A readable plan ends an
    /// "update the watch app" note.
    static func receive(_ plan: GuidedPlan) {
        if let data = GuidedPlanInbox.encode(GuidedPlanInbox.adding(plan, to: load())) {
            UserDefaults.standard.set(data, forKey: key)
        }
        UserDefaults.standard.removeObject(forKey: updateNoteKey)
        NotificationCenter.default.post(name: notification, object: nil)
    }

    /// H17: a plan this app cannot read (from a newer iPhone app).
    static func receiveUnreadable() {
        if let data = GuidedPlanUpdateNote(received: Date(), build: build).encoded() {
            UserDefaults.standard.set(data, forKey: updateNoteKey)
        }
        NotificationCenter.default.post(name: notification, object: nil)
    }

    static var updateNote: GuidedPlanUpdateNote? { GuidedPlanUpdateNote.decode(UserDefaults.standard.data(forKey: updateNoteKey)) }

    static var build: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "" }
}

/// "My runs" on the watch, merged with what the phone sends (MyRunLibrary).
enum MyRunStore {
    static let key = "myRuns"
    static let notification = Notification.Name("FootballBuddyMyRuns")
    private static let lock = NSLock()

    static func load() -> MyRunLibrary { MyRunLibrary.decode(UserDefaults.standard.data(forKey: key)) ?? MyRunLibrary() }

    static func save(_ library: MyRunLibrary) {
        if let data = library.encoded() { UserDefaults.standard.set(data, forKey: key) }
    }

    /// From the WatchConnectivity delegate queue.
    static func receive(_ data: Data) {
        guard let other = MyRunLibrary.decode(data) else { return }
        lock.withLock { save(MyRunLibrary.merged(load(), other)) }
        NotificationCenter.default.post(name: notification, object: nil)
    }

    /// A change made on the watch.
    static func change(_ change: (inout MyRunLibrary) -> Void) -> MyRunLibrary {
        lock.withLock {
            var library = load()
            change(&library)
            save(library)
            return library
        }
    }
}

/// The quick goals the picker sets.
enum RunGoalKind: String, CaseIterable {
    case open, time, distance, energy, pacer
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
    /// What the iPhone sent to start without it.
    var catalogue: WatchCatalogue?
    /// Why the catalogue's workout on the plan screen is not advised today.
    private(set) var planAdvice: WatchCatalogue.Advice?
    @ObservationIgnored private var planOrigin = GuidedPlanOrigin.list
    /// The plan of a workout already done today: its result is logged beside the first one.
    @ObservationIgnored private var repeatPlanID: UUID?
    /// The list of parts to add to the plan is up (on the plan screen or at the open end).
    var pickingPart = false
    /// The plan as it was opened and the parts added to it on the plan screen, so they can be taken off again.
    @ObservationIgnored private var basePlan: GuidedPlan?
    private(set) var addedParts: [GuidedSegment] = []
    /// Seconds into the workout when each later part of a combined session began.
    @ObservationIgnored private var segmentStarts: [Int: Double] = [:]
    /// Observed by hand: the 200 ms ticker advances it silently and tells the views only when something changed.
    private(set) var run: GuidedRun {
        get {
            access(keyPath: \.run)
            return storedRun
        }
        set {
            withMutation(keyPath: \.run) { storedRun = newValue }
        }
    }
    @ObservationIgnored private var storedRun = GuidedRun(blocks: [])
    /// Active seconds since Start (pauses excluded), for the views; refreshed at most once per second of the block's clock.
    var now: Double = 0
    @ObservationIgnored private var nowGate = WholeSecondGate()
    var isPaused = false
    var heartRate: Double?
    /// The speed the views show; follows `speed` only when the shown text or the pace status would change.
    var speedKmh: Double?
    /// The latest GPS speed, for the pace taps.
    @ObservationIgnored private var speed: Double?
    /// GPS metres of the last run with a distance target.
    var lastRepMeters: Int?
    /// The effort picker's value (CR-10).
    var effort = 5
    /// What the heart rate of this cardio session suggests; `nil` for other work or without a usable heart rate.
    private(set) var effortEstimate: Int?
    var result: GuidedResult?
    var savedOnLowBattery = false
    var batteryWarning = false
    var heartRateSource: FitnessHeartRateSource?
    /// "2,34 km" of a GPS run so far; changes only when the shown text does.
    private(set) var distanceText: String?
    /// A GPS run's plan is done and the workout goes on until End: the free phase.
    private(set) var isFreePhase = false
    /// Active seconds (the clock of `now`) at which the plan ended.
    private(set) var freeStart = 0.0
    /// The run's numbers for the summary after End; built from the recording, so they equal the phone's.
    private(set) var runSummary: GuidedRunRecord?
    /// Metres run after the plan ended, for the summary.
    private(set) var freeMeters: Double?
    var errorMessage: String?
    /// Another app ended the workout; `askToResume` shows the question once the app is on screen again.
    private(set) var interrupted = false
    var askToResume = false
    @ObservationIgnored private var cameFromBackground = false
    private(set) var gps = RecordingNotice.GPS.fine
    private(set) var healthOff = false
    /// The journal misses writes (storage full); it is written anew as soon as there is room.
    private(set) var journalBroken = false
    /// The finished workout could not be handed over; it waits for "Try again" and for the next launch.
    private(set) var unsent = false
    /// The line on the live screen.
    var notice: RecordingNotice? {
        guard !demo else { return nil }
        return RecordingNotice.worst(storageFull: journalBroken, interrupted: interrupted, gps: plan?.usesGPS == true ? gps : .fine,
                                     healthOff: healthOff)
    }

    // MARK: Own runs
    var myRuns = MyRunLibrary()
    var goalKind = RunGoalKind.distance
    var pickerValues = RunPickerValues.decode(UserDefaults.standard.data(forKey: GuidedWorkoutController.pickerKey))
    /// GPS metres of an own run without the pauses, to whole 10 m, and its active energy (kcal; `nil`: none from Health yet).
    private(set) var runMeters = 0.0
    private(set) var energyKcal: Int?
    /// The kilometres finished, and the line that shows one, the half-way or the reached goal for a few seconds.
    private(set) var splits: [RunSplit] = []
    private(set) var runBanner: String?
    @ObservationIgnored private var splitTracker = RunSplitTracker()
    @ObservationIgnored private var halfwayCued = false
    @ObservationIgnored private var bannerUntil = 0.0
    @ObservationIgnored private var exactMeters = 0.0
    @ObservationIgnored private var exactKcal: Double?
    @ObservationIgnored private var pausedMeters = 0.0
    @ObservationIgnored private var pauseStartMeters = 0.0
    /// CI screenshots: the whole run's clock, which the demo's block timeline does not hold.
    @ObservationIgnored private var demoTotalSeconds: Double?
    /// Active seconds since the countdown.
    var totalSeconds: Double { demoTotalSeconds ?? max(0, now - GuidedRun.countdownSeconds) }
    @ObservationIgnored private(set) var heartZones = ZoneScale.heartRate(maxHeartRate: AppSettings.fallbackMaxHeartRate)
    /// The sprints, accelerations and top speed of an own run, and what its live screen shows.
    @ObservationIgnored private(set) var liveMovement = LiveMovement()
    @ObservationIgnored private(set) var runLayout = LiveScreenLayout(kind: .run)
    static let pickerKey = "runPickerValues"
    /// How long a split, half-way or goal line stays (design choice).
    static let bannerSeconds = 8.0

    /// H17: the phone sent a plan this app cannot read.
    var updateNote: GuidedPlanUpdateNote?
    /// Live rep counting in strength sets (beta).
    let reps = RepCountingController()
    /// Pace targets, pace taps and heart-rate rests, set on the plan screen and kept on the watch.
    private(set) var options = GuidedOptions.decode(UserDefaults.standard.data(forKey: GuidedOptions.storageKey))
    /// Asks the match controller, which owns the Bluetooth strap, to connect a known strap.
    @ObservationIgnored var prepareStrap: (@MainActor () -> Void)? {
        // A workout restored at launch runs before the app wires this.
        didSet { if screen == .running, !demo { prepareStrap?() } }
    }
    /// The max heart rate the phone sent, for plans from older phones that do not carry one.
    @ObservationIgnored var watchMaxHeartRate: (@MainActor () -> Double?)?
    /// The resting heart rate and ratio behind the effort estimate, as the phone sent them.
    @ObservationIgnored var watchEffortScale: (@MainActor () -> EffortScale?)?
    /// CI screenshots of the plan screen scroll to the pace and rest options, those of the summary to its last numbers.
    @ObservationIgnored private(set) var demoShowsOptions = false
    /// The CI screenshot of a combined plan scrolls to its second part.
    @ObservationIgnored private(set) var demoShowsSecondPart = false
    /// A match or a fitness test is open: a launch from the phone must not start a second workout session.
    @ObservationIgnored var isOtherWorkoutOpen: (@MainActor () -> Bool)?
    /// H4: "Start on watch" closes a fitness test's result screen (wired by the app).
    @ObservationIgnored var closeOtherFinished: (@MainActor () -> Void)?
    /// The controller the pause and resume intents reach (H12), like `WorkoutController.current`.
    static weak var current: GuidedWorkoutController?

    var isActive: Bool { screen != .closed }
    /// What a start from Siri, a control, a prompt or the phone must not record over (H4): the result screen does not count,
    /// its result is already sent (an unsent one keeps `isRunning` true, which still blocks).
    var blocksStart: Bool { screen != .closed && screen != .finished }
    /// H17: show "Update Football Buddy on this watch" on the waiting screen and in the list.
    var planNeedsUpdate: Bool { updateNote?.applies(now: Date(), build: GuidedPlanStore.build) ?? false }
    var strings: GuidedStrings { L10n.guided }

    private static let activeKey = "guidedWorkoutActive"
    private static let checkpointKey = "guidedCheckpoint"
    private static let lastStartedKey = "guidedLastStarted"
    /// A guided workout's session is open, or its result is not sent yet.
    static var isRunning: Bool { UserDefaults.standard.bool(forKey: activeKey) }
    static let batteryCheckSeconds = 10.0
    /// A plan sent this recently and not started yet is offered on the start screen.
    static let freshPlanHours = 12.0
    /// A session prepared by a launch from the phone ends if Start does not come in this time (app default); the waiting screen closes then too (H11).
    static let preparedMinutes = 10.0
    /// An older heart rate counts as none for a heart-rate rest (D): the watch sensor reports every few seconds.
    static let heartRateFreshSeconds = 15.0
    /// Between the two halves of a pace-tap preview.
    static let previewPauseSeconds = 1.5

    @ObservationIgnored private let demo: Bool
    @ObservationIgnored private let health = HealthWorkout()
    @ObservationIgnored private let locationFeed = LocationFeed()
    /// Not activated: the match controller owns the WatchConnectivity delegate; this one only sends.
    @ObservationIgnored private let sync = PhoneSync()
    @ObservationIgnored private var sessionStart = Date()
    @ObservationIgnored private var pausedTotal = 0.0
    @ObservationIgnored private var pausedAt: Date?
    @ObservationIgnored private var locations: [LocationSample] = []
    /// What a run sends to the phone afterwards (`GuidedRunRecording`): every fix and heart rate of the workout and how its blocks ran.
    @ObservationIgnored private var runLocations: [LocationSample] = []
    @ObservationIgnored private var runHeartRates: [HeartRateSample] = []
    @ObservationIgnored private var runBlocks: [GuidedBlockMark] = []
    @ObservationIgnored private var runID = UUID()
    @ObservationIgnored private let stateFile = JournalFile(folder: "RunJournal", name: "state.json")
    @ObservationIgnored private let samplesFile = JournalFile(folder: "RunJournal", name: "samples.jsonl")
    /// Fixes with the receiver's speed, until they are in the journal; `runLocations` keeps them without it.
    @ObservationIgnored private var unwrittenLocations: [LocationSample] = []
    @ObservationIgnored private var writtenHeartRates = 0
    @ObservationIgnored private var writtenBlocks = 0
    @ObservationIgnored private var distance = RunDistanceTracker()
    @ObservationIgnored private var distanceAtPlanEnd = 0.0
    /// Steps HealthKit counted since the start.
    @ObservationIgnored private var stepTotal: Int?
    /// Steps and kcal of the workouts that ended before the present one of the same recording.
    @ObservationIgnored private var stepBase = 0
    @ObservationIgnored private var kcalBase = 0.0
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    @ObservationIgnored private var nudger = GuidedNudger()
    @ObservationIgnored private var paceNudger = PaceNudger()
    @ObservationIgnored private var paceFallback = PaceFallback()
    @ObservationIgnored private var restMonitor = HeartRateRestMonitor()
    @ObservationIgnored private let haptics = HapticSequencer()
    @ObservationIgnored private var heartRateAt: Date?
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
        Self.current = self
        if demo {
            setUpDemo(screen: arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil })
            return
        }
        plans = GuidedPlanStore.load()
        updateNote = GuidedPlanStore.updateNote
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
        catalogue = WatchCatalogueStore.load()
        NotificationCenter.default.addObserver(forName: WatchCatalogueStore.notification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.catalogue = WatchCatalogueStore.load() }
        }
        myRuns = MyRunStore.load()
        NotificationCenter.default.addObserver(forName: MyRunStore.notification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.myRuns = MyRunStore.load() }
        }
        health.onEnergy = { [weak self] total in
            Task { @MainActor in self?.addEnergy(total) }
        }
        health.onSteps = { [weak self] total in
            Task { @MainActor in
                guard let self else { return }
                self.stepTotal = self.stepBase + Int(total.rounded())
            }
        }
        health.onSessionLost = { [weak self] in
            guard let self, self.screen == .running else { return }
            self.play(.failure)
            self.interrupted = true
            self.askToResume = true
            self.errorMessage = String(localized: "Health stopped the workout during the session. Heart rate from the watch and the route in Health may have gaps.")
        }
        locationFeed.onAccess = { [weak self] access in
            Task { @MainActor in self?.gps = access }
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
        if !demo { updateNote = GuidedPlanStore.updateNote }
        errorMessage = nil
        // The player picks from the list now: a plan landing for a launch no longer opens by itself.
        launchRequested = nil
        screen = .list
    }

    func open(_ plan: GuidedPlan) {
        self.plan = plan
        basePlan = plan
        addedParts = []
        pickingPart = false
        errorMessage = nil
        planAdvice = nil
        planOrigin = .list
        repeatPlanID = nil
        screen = .overview
    }

    func openCatalogue() {
        errorMessage = nil
        result = nil
        launchRequested = nil
        screen = .catalogue
    }

    /// A workout of the catalogue: every time a plan with an id of its own.
    func openCatalogueItem(_ item: WatchCatalogue.Item, from origin: GuidedPlanOrigin) {
        let now = Date()
        guard let catalogue, let plan = catalogue.startPlan(item, now: now, calendar: .current) else { return }
        launchRequested = nil
        result = nil
        open(plan)
        planOrigin = origin
        let advice = catalogue.advice(for: item, now: now, calendar: .current)
        let again = WatchDoneStore.load(now: now).complete.contains(item.doneKey) || advice?.alreadyDone == true
        planAdvice = advice ?? (again ? WatchCatalogue.Advice(reason: WorkoutFormat.block(.alreadyDone), anyway: true) : nil)
        repeatPlanID = again ? plan.id : nil
    }

    /// The "Run" entry of the start screen.
    func openRunMenu() {
        if !demo { myRuns = MyRunStore.load() }
        errorMessage = nil
        result = nil
        launchRequested = nil
        screen = .runMenu
    }

    func pickGoal(_ kind: RunGoalKind) {
        goalKind = kind
        screen = .runGoal
    }

    /// The goal as the picker stands, remembered for next time.
    var pickedGoal: RunGoal {
        let v = pickerValues
        switch goalKind {
        case .open: return .open
        case .time: return .time(seconds: v.minutes * 60)
        case .distance: return .distance(meters: v.meters)
        case .energy: return .energy(kcal: v.kcal)
        case .pacer: return .pacer(meters: v.pacerMeters, seconds: v.pacerMinutes * 60)
        }
    }

    /// Start of a quick goal: no plan screen in between.
    func startQuick() {
        if !demo, let data = pickerValues.encoded() { UserDefaults.standard.set(data, forKey: Self.pickerKey) }
        open(plan(for: MyRun.quick(pickedGoal)))
        start()
    }

    /// One of My runs: its steps first, then Start.
    func openRun(_ run: MyRun) {
        open(plan(for: run))
    }

    private func plan(for run: MyRun) -> GuidedPlan {
        run.plan(maxHeartRate: watchMaxHeartRate?())
    }

    /// Back from the plan screen.
    func back() {
        guard plan?.own == nil else { openRunMenu(); return }
        switch planOrigin {
        case .list: open()
        case .catalogue: openCatalogue()
        case .start: close()
        }
    }

    /// The run just done is in My runs already.
    /// Target time and saving runs belong to Plus; the phone knows whether the player has it.
    var ownRunsOpen: Bool { demo || PhoneSync.storedSettings?.allows(.ownRuns) != false }

    var runIsSaved: Bool { plan?.own.map { myRuns.run($0.id) != nil } ?? false }

    func saveRun() {
        guard let run = plan?.own else { return }
        // In memory only in the demo, which stores nothing.
        guard !demo else {
            _ = myRuns.save(run)
            return
        }
        var saved = false
        let library = MyRunStore.change { saved = $0.save(run); $0.markUsed(run.id) }
        myRuns = library
        if saved { sync.sendMyRuns(library) } else { errorMessage = MyRunStrings.current.full(RunLimits.savedRuns) }
    }

    func runAgain() {
        guard let run = plan?.own else { return }
        let saved = myRuns.run(run.id) ?? run
        result = nil
        savedOnLowBattery = false
        open(plan(for: saved))
    }

    func close() {
        guard screen != .running, screen != .effort else { return }
        screen = .closed
        result = nil
        savedOnLowBattery = false
        launchRequested = nil
        endPreparedSession()
    }

    /// H4: a start from Siri, a control, a prompt or the phone closes the result screen, as a match's finished screen.
    func closeFinished() {
        guard screen == .finished, !unsent else { return }
        close()
    }

    /// H12: Action and side button together on Apple Watch Ultra. `true` while a guided workout runs: the gesture is its own,
    /// also when it is already paused, so it never reaches a match screen underneath.
    @discardableResult
    func pauseFromIntent() -> Bool {
        guard screen == .running else { return false }
        if !isPaused { togglePause() }
        return true
    }

    @discardableResult
    func resumeFromIntent() -> Bool {
        guard screen == .running else { return false }
        if isPaused { togglePause() }
        return true
    }

    // MARK: Adding parts

    /// What can still be added to the plan on screen (WORKOUTS.md §5.8).
    var addableParts: [GuidedSegment] { plan?.addableSegments(now: Date()) ?? [] }

    /// On the plan screen the part joins the plan before Start; at the open end of a run it goes on in the same workout.
    func addPart(_ segment: GuidedSegment) {
        pickingPart = false
        guard let plan else { return }
        if screen == .overview {
            if basePlan == nil { basePlan = plan }
            addedParts.append(segment)
            self.plan = plan.adding(segment)
        } else {
            continueRun(with: segment)
        }
    }

    func removeAddedPart() {
        guard screen == .overview, let basePlan, !addedParts.isEmpty else { return }
        addedParts.removeLast()
        plan = addedParts.reduce(basePlan) { $0.adding($1) }
    }

    private func continueRun(with segment: GuidedSegment) {
        guard screen == .running, isFreePhase, !isPaused, run.isFinished, let plan else { return }
        let first = plan.steps.count
        let longer = plan.appending(segment)
        let more = longer.blocks(fromStep: first, restUntil: options.restUntil(longer, fallbackMaxHeartRate: watchMaxHeartRate?()))
        let date = Date()
        let time = demo ? now : activeTime(at: date)
        self.plan = longer
        let events = storedRun.append(more, at: time)
        guard !events.isEmpty else { return }
        withMutation(keyPath: \.run) {}
        isFreePhase = false
        blockWallStart = demo ? 0 : date.timeIntervalSince(sessionStart)
        nudger.reset()
        paceNudger.reset()
        paceFallback.reset()
        restMonitor.reset()
        noteSegmentStart(at: blockWallStart)
        publishNow(time, force: true)
        cue(events)
        saveCheckpoint(at: date)
    }

    private func noteSegmentStart(at wall: Double) {
        guard let block = run.current, let segment = currentStep?.segment, block.part == .main, segmentStarts[segment] == nil else { return }
        segmentStarts[segment] = wall
    }

    private func resultParts(minutes: Int) -> [GuidedResultPart]? {
        plan.flatMap { GuidedResultPart.split(plan: $0, run: run, starts: segmentStarts, minutes: minutes) }
    }

    // MARK: Options on the plan screen

    /// The player's pace for this workout's steady runs.
    func customPace(for plan: GuidedPlan) -> Double? { options.pace(for: plan.paceWorkout) }

    func setPace(_ kmh: Double?, for plan: GuidedPlan) {
        updateOptions { $0.setPace(kmh, for: plan.paceWorkout) }
    }

    /// Taps or screen only, in turn; turning the taps on plays them at once: "slow down" (far off), then "speed up".
    func cyclePaceHaptics() {
        let all = PaceHapticStyle.allCases
        let next = all[((all.firstIndex(of: options.paceHaptics) ?? 0) + 1) % all.count]
        updateOptions { $0.paceHaptics = next }
        guard !demo, next != .off else { return }
        haptics.play(PaceHaptics.pattern(.slowDown, level: 3, style: next), then: PaceHaptics.pattern(.speedUp, level: 3, style: next),
                     after: Self.previewPauseSeconds)
    }

    func setRestByHeartRate(_ on: Bool) {
        updateOptions { $0.restByHeartRate = on }
    }

    func setRestTarget(_ bpm: Int) {
        updateOptions { $0.restTargetBpm = GuidedOptions.clampedRestTarget(bpm) }
    }

    func restTarget(for plan: GuidedPlan) -> Int {
        options.restTarget(maxHeartRate: plan.maxHeartRate ?? watchMaxHeartRate?())
    }

    private func updateOptions(_ change: (inout GuidedOptions) -> Void) {
        var copy = options
        change(&copy)
        guard copy != options else { return }
        options = copy
        guard !demo else { return }
        // A stepper gives a value per tap or crown detent: they are saved once, when the value has settled.
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.saveOptions()
        }
    }

    /// Writes a change that is still waiting; on Start and when the app leaves the screen.
    private func saveOptions() {
        guard let waiting = pendingSave else { return }
        waiting.cancel()
        pendingSave = nil
        if let data = options.encoded() { UserDefaults.standard.set(data, forKey: GuidedOptions.storageKey) }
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
            closeOtherFinished?()
            launchRequested = request.requested
            result = nil
            open(plan)
            prepareSession(plan.activity.healthConfiguration)
        case .wait:
            closeOtherFinished?()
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
        updateNote = GuidedPlanStore.updateNote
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
            // H11: the plan did not come in time. The waiting screen closes (it blocked Siri, the controls and the prompts);
            // a plan landing later waits in the list, since `close()` forgets the launch.
            if self.screen == .waiting {
                self.close()
            } else {
                self.health.cancelPrepared()
            }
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

    /// The pace of a work block: the plan's own, or the player's for a steady run.
    func paceTarget(for block: GuidedBlock) -> ClosedRange<Double>? {
        guard let plan, plan.steps.indices.contains(block.step) else { return nil }
        // Each part keeps its own workout's pace.
        return plan.paceTarget(block, custom: options.pace(for: plan.workout(of: plan.steps[block.step])))
    }

    /// The heart rate is recent enough to end a rest on.
    var hasFreshHeartRate: Bool {
        if demo { return heartRate != nil }
        guard heartRate != nil, let at = heartRateAt else { return false }
        return Date().timeIntervalSince(at) <= Self.heartRateFreshSeconds
    }

    private func activeTime(at date: Date) -> Double {
        date.timeIntervalSince(sessionStart) - pausedTotal - (pausedAt.map { date.timeIntervalSince($0) } ?? 0)
    }

    /// The whole recorded workout, the player's pauses included: the minutes in effort × minutes (decisions P13 and Q1).
    private func recordedTime(at date: Date) -> Double {
        date.timeIntervalSince(sessionStart)
    }

    func start() {
        guard let plan else { return }
        saveOptions()
        run = GuidedRun(blocks: plan.blocks(restUntil: options.restUntil(plan, fallbackMaxHeartRate: watchMaxHeartRate?())))
        now = 0
        nowGate.reset()
        isPaused = false
        result = nil
        savedOnLowBattery = false
        segmentStarts = [:]
        pickingPart = false
        guard !demo else {
            // No ticker in the demo: the countdown of an own run of one step has no Skip, so it is left at once.
            if plan.own != nil { _ = run.skip(at: now) }
            screen = .running
            return
        }
        sessionStart = Date()
        pausedTotal = 0
        pausedAt = nil
        locations = []
        runLocations = []
        runHeartRates = []
        runBlocks = []
        runID = UUID()
        unwrittenLocations = []
        writtenHeartRates = 0
        writtenBlocks = 0
        journalBroken = (try? samplesFile.create(Data())) == nil
        unsent = false
        effortEstimate = nil
        heartRate = nil
        speedKmh = nil
        speed = nil
        lastRepMeters = nil
        distance = RunDistanceTracker()
        distanceAtPlanEnd = 0
        distanceText = plan.usesGPS ? RunDistanceFormat.text(meters: 0) : nil
        isFreePhase = false
        freeStart = 0
        runSummary = nil
        freeMeters = nil
        stepTotal = nil
        stepBase = 0
        kcalBase = 0
        errorMessage = nil
        interrupted = false
        askToResume = false
        gps = locationFeed.access
        healthOff = false
        runMeters = 0
        energyKcal = nil
        splits = []
        runBanner = nil
        splitTracker = RunSplitTracker()
        halfwayCued = false
        exactMeters = 0
        exactKcal = nil
        pausedMeters = 0
        useSettings(for: plan)
        if let own = plan.own, myRuns.run(own.id) != nil {
            myRuns = MyRunStore.change { $0.markUsed(own.id) }
            sync.sendMyRuns(myRuns)
        }
        nudger = GuidedNudger()
        paceNudger = PaceNudger()
        paceFallback = PaceFallback()
        restMonitor = HeartRateRestMonitor()
        heartRateAt = nil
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
        Task { await startHealth(plan, at: sessionStart) }
        if plan.usesGPS {
            locationFeed.requestAuthorization()
            locationFeed.start()
        }
        startTicker()
    }

    private func useSettings(for plan: GuidedPlan) {
        let settings = PhoneSync.storedSettings
        heartZones = settings?.heartRateZones
            ?? .heartRate(maxHeartRate: plan.maxHeartRate ?? watchMaxHeartRate?() ?? AppSettings.fallbackMaxHeartRate)
        runLayout = (settings?.liveScreens ?? LiveScreenLayouts())[.run]
        liveMovement = LiveMovement(sprintRule: settings?.sprintRule ?? SprintRule(),
                                    speedChangeRule: settings?.speedChangeRule ?? SpeedChangeRule())
    }

    private func startTicker() {
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    @discardableResult
    private func startHealth(_ plan: GuidedPlan, at date: Date) async -> Bool {
        let configuration = plan.activity.healthConfiguration
        let recording = runID
        do {
            try await health.requestAuthorization(energy: plan.own != nil)
            healthOff = health.isOff
            // Ended while the system asked: a workout started now would run for ever.
            guard screen == .running, runID == recording else {
                if screen != .running { health.cancelPrepared() }
                return false
            }
            try await health.start(at: date, activity: configuration.activityType, location: configuration.locationType,
                                   collectsSteps: plan.usesGPS)
            if isPaused { health.pause() } else { lockScreenIfWanted() }
            return true
        } catch {
            // Without HealthKit there is no heart rate, but the timeline still runs.
            healthOff = true
            errorMessage = String(localized: "Heart rate is off: Health access was not granted.")
            return false
        }
    }

    /// The player wants the watch to go on measuring: the ended workout is saved up to here and a new one starts.
    func resumeTracking() {
        guard interrupted, screen == .running, let plan else { return }
        Task {
            await health.finish(at: Date())
            stepBase = stepTotal ?? 0
            kcalBase = exactKcal ?? 0
            if await startHealth(plan, at: Date()) { interrupted = false }
        }
    }

    /// "Not now" holds until the player comes back to the app.
    func appDidBecomeActive() {
        if cameFromBackground, interrupted, screen == .running { askToResume = true }
        cameFromBackground = false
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
        if isFreePhase {
            guideFree(at: time, wall: wall)
            followOwnRun(at: time, quiet: false)
            return
        }
        let before = run.index
        let completedBefore = run.completedWork
        storedRun.measure(meters: exactMeters, kcal: exactKcal)
        let events = storedRun.tick(at: time)
        if !events.isEmpty { withMutation(keyPath: \.run) {} }
        publishNow(time, force: !events.isEmpty)
        if run.index != before || run.isFinished {
            blockChanged(from: before, wall: wall - (time - run.blockStart))
        }
        followReps(events, from: before, completedBefore: completedBefore)
        cue(events)
        if run.isFinished {
            planEnded(at: time)
            followOwnRun(at: time, quiet: true)
            return
        }
        followOwnRun(at: time, quiet: !events.isEmpty)
        guide(at: time, wall: wall)
    }

    /// Kilometre splits and the half-way of a single goal. `quiet`: a block cue is playing and must not be cut off.
    private func followOwnRun(at time: Double, quiet: Bool) {
        guard let plan, plan.own != nil else { return }
        let elapsed = max(0, time - GuidedRun.countdownSeconds)
        if runBanner != nil, time >= bannerUntil { runBanner = nil }
        let found = splitTracker.add(meters: exactMeters, time: elapsed)
        if let last = found.last {
            splits = splitTracker.splits
            show(MyRunFormat.split(last), at: time)
            if !quiet { haptics.play(GuidedHaptics.kilometer) }
        }
        guard !halfwayCued, plan.singleGoalStep != nil, !isFreePhase, let block = run.current,
              let done = RunProgress.fraction(block, elapsed: run.elapsed(at: time), meters: run.blockMeters, kcal: run.blockKcal),
              done >= 0.5 else { return }
        halfwayCued = true
        show(MyRunStrings.current.halfway, at: time)
        if !quiet { haptics.play(GuidedHaptics.halfway) }
    }

    private func show(_ text: String, at time: Double) {
        runBanner = text
        bannerUntil = time + Self.bannerSeconds
        AccessibilityNotification.Announcement(text).post()
    }

    private func addEnergy(_ workout: Double) {
        guard screen == .running, plan?.own != nil else { return }
        let total = kcalBase + workout
        exactKcal = total
        let shown = Int(total.rounded())
        if shown != energyKcal { energyKcal = shown }
    }

    /// The last block ended. A GPS run goes on recording until the player says End (the finish haptic has played); the other
    /// workouts finish.
    private func planEnded(at time: Double) {
        guard plan?.usesGPS == true else {
            finish(lowBattery: false)
            return
        }
        isFreePhase = true
        if let own = plan?.own {
            show(own.quickGoal != nil || plan?.singleGoalStep != nil ? MyRunStrings.current.goalReached : MyRunStrings.current.runDone,
                 at: time)
        }
        freeStart = time
        distanceAtPlanEnd = distance.meters
        speed = nil
        saveCheckpoint(at: Date())
    }

    /// After the plan: the clock, the speed and the distance go on, no taps.
    private func guideFree(at time: Double, wall: Double) {
        publishNow(time, force: false)
        speed = PaceGuide.speedKmh(locations, now: wall, window: PaceGuide.windowSeconds)
        if !ShownSpeed.isSame(speedKmh, speed) { speedKmh = speed }
    }

    /// The views read whole seconds of the block clock; a block change or a cue always goes through.
    private func publishNow(_ time: Double, force: Bool) {
        if force { nowGate.reset() }
        if nowGate.passes(time - run.blockStart) { now = time }
    }

    /// Pace and distance for runs. A work block gets one kind of tap: pace when it has a pace to hold, pace taps are on and
    /// GPS gives a speed, heart rate otherwise (`PaceNudger`, `GuidedNudger`; without a speed for 60 s, H8: `PaceFallback`).
    /// A heart-rate rest ends once the rate is down.
    private func guide(at time: Double, wall: Double) {
        guard let block = run.current, let step = currentStep, !run.isCountingDown(at: time) else { return }
        let elapsed = run.elapsed(at: time)
        let pace = paceTarget(for: block)
        // An own step that ends on distance, energy or a tap has no length: guided as a long continuous run.
        let seconds = block.seconds ?? (plan?.own != nil ? 86_400 : nil)
        let steady = pace != nil && PaceNudger.guides(blockSeconds: seconds)
        if plan?.usesGPS == true {
            // An own run shows the current pace all the time: the steadier number.
            speed = steady || plan?.own != nil ? PaceGuide.steadySpeedKmh(locations, now: wall)
                : PaceGuide.speedKmh(locations, now: wall, window: GuidedGuide.paceWindow(blockSeconds: block.seconds))
            let status: (Double?) -> PaceGuidance = { value in pace.map { GuidedGuide.pace(value, target: $0) } ?? .noSignal }
            if !ShownSpeed.isSame(speedKmh, speed) || status(speedKmh) != status(speed) { speedKmh = speed }
        }
        let paceTaps = steady && options.paceHaptics != .off
            && !paceFallback.usesHeartRate(speedKmh: speed, elapsedInBlock: elapsed)
        switch block.kind {
        case .work where paceTaps:
            if let tap = paceNudger.check(speed, target: pace, elapsedInBlock: elapsed, blockSeconds: seconds, now: time) {
                haptics.play(PaceHaptics.pattern(tap.cue, level: tap.level, style: options.paceHaptics))
            }
        case .work:
            // Same two taps as for a pace: a buzz above the band (slow down), double taps below it (speed up).
            if let tap = nudger.check(heartRate, target: step.heartRate, elapsedInBlock: elapsed, blockSeconds: seconds,
                                      now: time), let cue = tap.cue {
                // Not the pace taps' switch: "screen only" leaves the heart-rate taps (WORKOUTS.md §5.4).
                haptics.play(PaceHaptics.pattern(cue, level: tap.level))
            }
        case .rest:
            // Plain rests only show their band.
            guard let rest = block.heartRateRest else { return }
            let bpm = hasFreshHeartRate ? heartRate : nil
            guard let end = restMonitor.check(bpm, rest: rest, elapsedInBlock: elapsed) else { return }
            // Apple's "Down": a value went below its threshold. A rest that ran out on the clock gets only the countdown.
            if bpm != nil { play(.directionDown) }
            run.endEarly(at: run.blockStart + end, now: time)
            publishNow(time, force: true)
        }
    }

    private func blockChanged(from previous: Int, wall: Double) {
        nudger.reset()
        paceNudger.reset()
        paceFallback.reset()
        restMonitor.reset()
        if plan?.usesGPS == true, previous < run.blocks.count, run.blocks[previous].kind == .work,
           plan?.steps[run.blocks[previous].step].meters != nil,
           let meters = GuidedGuide.meters(locations, from: blockWallStart, to: wall) {
            lastRepMeters = Int(meters.rounded())
        }
        markBlock(previous, until: wall)
        blockWallStart = wall
        noteSegmentStart(at: wall)
        saveCheckpoint(at: Date())
    }

    /// Keeps how a run's block went, for the phone's rep table. The first block starts after the countdown.
    private func markBlock(_ index: Int, until end: Double) {
        guard plan?.usesGPS == true, let plan, index < run.blocks.count else { return }
        let block = run.blocks[index]
        let start = index == 0 ? max(blockWallStart, GuidedRun.countdownSeconds) : blockWallStart
        guard end > start, block.step < plan.steps.count else { return }
        runBlocks.append(GuidedBlockMark(block: block, step: plan.steps[block.step], pace: paceTarget(for: block), start: start, end: end))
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
        haptics.play(GuidedHaptics.pattern(event, calm: plan?.mobility != nil))
    }

    private func play(_ type: WKHapticType) {
        haptics.play(type)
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
        guard screen == .running, !isPaused, !isFreePhase else { return }
        guard !demo else {
            _ = action(&run, now)
            if run.isFinished { finish(lowBattery: false) }
            return
        }
        let date = Date()
        let time = activeTime(at: date)
        let before = run.index
        let completedBefore = run.completedWork
        storedRun.measure(meters: exactMeters, kcal: exactKcal)
        let events = action(&run, time)
        publishNow(time, force: true)
        if run.index != before || run.isFinished {
            blockChanged(from: before, wall: date.timeIntervalSince(sessionStart))
        }
        followReps(events, from: before, completedBefore: completedBefore)
        cue(events)
        if run.isFinished { planEnded(at: time) }
    }

    func togglePause() {
        guard screen == .running else { return }
        if isPaused {
            if let pausedAt { pausedTotal += Date().timeIntervalSince(pausedAt) }
            pausedAt = nil
            isPaused = false
            pausedMeters += max(0, distance.meters - pauseStartMeters)
            paceNudger.resume()
            if !demo { health.resume() }
            lockScreenIfWanted()
        } else {
            pausedAt = Date()
            isPaused = true
            pauseStartMeters = distance.meters
            haptics.cancel()
            ScreenLock.cancel()
            if !demo { health.pause() }
        }
        reps.setPaused(isPaused)
        saveCheckpoint(at: Date())
    }

    private func lockScreenIfWanted() {
        guard !demo, let plan, screen == .running, !isPaused,
              WatchPlayPolicy.locksScreen(plan.activity, blocks: run.blocks, optionOn: PhoneSync.storedSettings?.waterLock) else { return }
        ScreenLock.lock { [health] in health.isRunning }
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

    /// `keepHaptics`: the finish pattern of a plan that ran out plays on.
    private func stopSensors(keepHaptics: Bool = false) {
        ticker?.cancel()
        ticker = nil
        if !keepHaptics { haptics.cancel() }
        if !demo {
            locationFeed.stop()
            battery.stop()
        }
    }

    /// Battery at 5 %: the result goes out at once, without asking for the effort. `end`: when the app was away, where the
    /// recording stops.
    private func finish(lowBattery: Bool, at end: Date = Date()) {
        guard screen == .running, let plan else { return }
        stopSensors(keepHaptics: !lowBattery && run.isFinished && !isFreePhase)
        if let pausedAt {
            pausedTotal += max(0, end.timeIntervalSince(pausedAt))
            self.pausedAt = nil
        }
        // The player's own open step is done when they end the run: it has no other end.
        if plan.own != nil, !demo, let block = run.current, block.kind == .work, block.isManual, block.meters == nil,
           block.kcal == nil {
            _ = storedRun.complete(at: activeTime(at: end))
            withMutation(keyPath: \.run) {}
        }
        isPaused = false
        let recorded = demo ? now : recordedTime(at: end)
        if !demo, !run.isFinished { markBlock(run.index, until: recordedTime(at: end)) }
        heartRateSource = strapSamples + watchSamples == 0 ? nil : strapSamples > watchSamples ? .strap : .watch
        if !demo, plan.usesGPS { buildSummary(plan, end: end) }
        pickingPart = false
        let minutes = GuidedResult.minutes(activeSeconds: max(0, recorded))
        var finished = GuidedResult(planID: plan.id, workout: plan.workout, end: end, minutes: minutes, effort: nil,
                                    completedWork: run.completedWork, totalWork: run.totalWork, mobility: plan.mobility,
                                    parts: resultParts(minutes: minutes))
        finished.again = plan.id == repeatPlanID ? true : nil
        result = finished
        if !demo { noteDone(finished) }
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
            // The picker opens on the estimate from the heart rate, else on the plan's target (Martin, 22.12.; it replaces
            // the fixed start of decision P12).
            effortEstimate = plan.estimatesEffortFromHeartRate ? EffortEstimate.fromHeartRate(
                samples: runHeartRates, seconds: max(0, recorded),
                maxHeartRate: plan.maxHeartRate ?? watchMaxHeartRate?() ?? AppSettings.fallbackMaxHeartRate,
                scale: watchEffortScale?() ?? EffortScale())
                .map { plan.effortEstimate(heartRate: $0, completedWork: finished.completedWork, totalWork: finished.totalWork) } : nil
            effort = effortEstimate ?? plan.targetEffort.upperBound
            // Again with the estimate, in case the question is never answered.
            saveCheckpoint(at: end)
            screen = .effort
        }
    }

    /// Not offered again today, also before the iPhone answers.
    private func noteDone(_ result: GuidedResult) {
        guard result.workout != .ownRun else { return }
        let complete = result.completedWork >= result.totalWork
        if let key = result.mobility {
            WatchDoneStore.add("m.\(key.set.rawValue).\(key.length.rawValue)", complete: complete)
            WatchDoneStore.add(WatchCatalogue.Entry.mobilityKey, complete: complete)
            return
        }
        for workout in result.parts?.map(\.workout) ?? [result.workout] {
            WatchDoneStore.add("w.\(workout.rawValue)", complete: complete)
        }
    }

    /// The run's numbers for the watch's summary, from the same recording and builder as the phone's run detail.
    private func buildSummary(_ plan: GuidedPlan, end: Date) {
        freeMeters = isFreePhase ? max(0, distance.meters - distanceAtPlanEnd) : nil
        let recording = GuidedRunRecording(
            id: runID, planID: plan.id, workout: plan.workout, start: sessionStart,
            seconds: max(0, end.timeIntervalSince(sessionStart)), effort: nil,
            locations: runLocations, heartRates: runHeartRates, blocks: runBlocks, steps: stepTotal,
            workouts: plan.isCombined ? plan.workoutIDs : nil, own: plan.own)
        let zones = ZoneScale.heartRate(maxHeartRate: plan.maxHeartRate ?? watchMaxHeartRate?() ?? AppSettings.fallbackMaxHeartRate)
        Task { @MainActor [weak self] in
            let record = await Task.detached { GuidedRunBuilder.build(recording, heartZones: zones) }.value
            self?.runSummary = record
        }
    }

    /// After the workout: one tap on the effort (or Skip), like after a match. A mobility set keeps its fixed effort.
    func saveEffort(_ value: Int?) {
        guard screen == .effort, var finished = result else { return }
        finished.effort = GuidedResult.effort(value, mobility: finished.mobility)
        // Skipped (or the wrist went down on the question): the estimate is saved, flagged as no rating.
        if finished.effort == nil, let plan { finished.estimatedEffort = effortEstimate ?? plan.targetEffort.upperBound }
        result = finished
        if !demo, let plan { reps.finishWorkout(plan, sync: sync) }
        send(finished)
        screen = .finished
    }

    /// Wrist down on the effort question: send it without effort (a mobility set with its fixed one) instead of
    /// holding it back.
    func appDidEnterBackground() {
        saveOptions()
        if screen == .effort { saveEffort(nil) }
        cameFromBackground = true
    }

    private func send(_ finished: GuidedResult) {
        guard !demo else { return }
        do {
            // The recording first: with the storage full nothing is sent twice.
            try sendRunRecording(finished)
            try sync.sendGuidedResult(finished)
            unsent = false
            clearCheckpoint()
            UserDefaults.standard.set(false, forKey: Self.activeKey)
        } catch {
            unsent = true
            errorMessage = journalBroken ? RecordingNoticeStrings.current.notSaved
                : String(localized: "The session is kept on the watch and will be sent next time.")
        }
    }

    /// The player freed up space.
    func retrySend() {
        guard unsent, let result else { return }
        errorMessage = nil
        if journalBroken { saveCheckpoint(at: result.end) }
        send(result)
    }

    /// Gives up a finished workout the watch could not hand over.
    func discardUnsent() {
        guard unsent else { return }
        unsent = false
        clearCheckpoint()
        UserDefaults.standard.set(false, forKey: Self.activeKey)
        close()
    }

    /// A guided run goes to the phone with its samples, for the Sessions list (docs/RUN_LOG.md); other workouts have no track.
    private func sendRunRecording(_ finished: GuidedResult) throws {
        guard let plan, plan.usesGPS, !runLocations.isEmpty || !runHeartRates.isEmpty else { return }
        try sync.sendGuidedRun(GuidedRunRecording(
            id: runID, planID: plan.id, workout: plan.workout, start: sessionStart,
            seconds: max(0, finished.end.timeIntervalSince(sessionStart)), effort: finished.effort,
            locations: runLocations, heartRates: runHeartRates, blocks: runBlocks, steps: stepTotal,
            workouts: plan.isCombined ? plan.workoutIDs : nil, own: plan.own))
        runLocations = []
        runHeartRates = []
        runBlocks = []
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
        let checkpoint = GuidedCheckpoint(planID: plan.id, workout: plan.workout, activeSeconds: max(0, recordedTime(at: date)),
                                          completedWork: run.completedWork, totalWork: run.totalWork, savedAt: date,
                                          mobility: plan.mobility,
                                          parts: resultParts(minutes: GuidedResult.minutes(activeSeconds: max(0, recordedTime(at: date)))))
        UserDefaults.standard.set(try? JSONEncoder().encode(checkpoint), forKey: Self.checkpointKey)
        saveJournal(plan, at: date)
    }

    /// The samples first: a state never says more than the samples hold.
    private func saveJournal(_ plan: GuidedPlan, at date: Date) {
        var state = GuidedRunState(
            savedAt: date, plan: plan, run: run, runID: runID, sessionStart: sessionStart, pausedTotal: pausedTotal, pausedAt: pausedAt,
            pausedMeters: pausedMeters, pauseStartMeters: pauseStartMeters, freeStart: isFreePhase ? freeStart : nil,
            metersAtPlanEnd: distanceAtPlanEnd, blockWallStart: blockWallStart, segmentStarts: segmentStarts, splits: splitTracker,
            halfwayCued: halfwayCued, isRepeat: plan.id == repeatPlanID, steps: stepTotal, kcal: exactKcal, stepBase: stepBase,
            kcalBase: kcalBase, strapSamples: strapSamples, watchSamples: watchSamples)
        if var result {
            // The effort question may never be answered: then as if it was skipped.
            if result.effort == nil {
                result.effort = GuidedResult.effort(nil, mobility: result.mobility)
                if result.effort == nil { result.estimatedEffort = effortEstimate ?? plan.targetEffort.upperBound }
            }
            state.result = result
        }
        do {
            if journalBroken {
                try samplesFile.create(GuidedRunSamples(locations: runLocations, heartRates: runHeartRates, blocks: runBlocks).line())
            } else {
                let new = GuidedRunSamples(locations: unwrittenLocations, heartRates: Array(runHeartRates.dropFirst(writtenHeartRates)),
                                           blocks: Array(runBlocks.dropFirst(writtenBlocks)))
                if !new.isEmpty { try samplesFile.append(new.line()) }
            }
            unwrittenLocations = []
            writtenHeartRates = runHeartRates.count
            writtenBlocks = runBlocks.count
            try stateFile.create(state.encoded())
            journalBroken = false
        } catch {
            journalBroken = true
        }
    }

    private func clearCheckpoint() {
        UserDefaults.standard.removeObject(forKey: Self.checkpointKey)
        stateFile.remove()
        samplesFile.remove()
    }

    /// The app stopped mid-workout (crash, battery). After a moment the workout goes on; later it ends where the journal
    /// stops and is sent without effort. Guided workouts, tests and matches never overlap, so the HealthKit session is this one's.
    private func recoverInterrupted() {
        guard UserDefaults.standard.bool(forKey: Self.activeKey) else { return }
        if let state = GuidedRunState.decode(stateFile.read()) {
            restore(state)
            return
        }
        // Without a readable journal only the checkpoint is left: what was done, no track.
        UserDefaults.standard.set(false, forKey: Self.activeKey)
        let checkpoint = UserDefaults.standard.data(forKey: Self.checkpointKey)
            .flatMap { try? JSONDecoder().decode(GuidedCheckpoint.self, from: $0) }
        clearCheckpoint()
        Task {
            if await health.recover() { await health.finish(at: checkpoint?.savedAt ?? Date()) }
            if let checkpoint { try? sync.sendGuidedResult(checkpoint.result) }
        }
    }

    private func restore(_ state: GuidedRunState) {
        let samples = samplesFile.read().map(GuidedRunSamples.replay) ?? GuidedRunSamples()
        let recorded = samples.upTo(state.savedAt.timeIntervalSince(state.sessionStart))
        plan = state.plan
        basePlan = state.plan
        addedParts = []
        repeatPlanID = state.isRepeat ? state.plan.id : nil
        run = state.run
        runID = state.runID
        sessionStart = state.sessionStart
        pausedTotal = state.pausedTotal
        pausedAt = state.pausedAt
        isPaused = state.pausedAt != nil
        useSettings(for: state.plan)
        for fix in recorded.locations {
            distance.add(fix)
            liveMovement.add(fix)
        }
        if let last = recorded.locations.last?.time { locations = recorded.locations.filter { $0.time >= last - 300 } }
        runLocations = recorded.locations.map {
            LocationSample(time: $0.time, coordinate: $0.coordinate, horizontalAccuracy: $0.horizontalAccuracy)
        }
        runHeartRates = recorded.heartRates
        runBlocks = recorded.blocks
        writtenHeartRates = runHeartRates.count
        writtenBlocks = runBlocks.count
        // Without what came after the state or was cut short, so what follows is appended to whole lines.
        journalBroken = (try? samplesFile.create(recorded.line())) == nil
        distanceText = state.plan.usesGPS ? RunDistanceFormat.text(meters: distance.meters) : nil
        pausedMeters = state.pausedMeters
        pauseStartMeters = state.pauseStartMeters
        if state.plan.own != nil {
            let walked = isPaused ? pauseStartMeters : distance.meters
            exactMeters = max(0, walked - pausedMeters)
            runMeters = (exactMeters / 10).rounded(.down) * 10
        }
        isFreePhase = state.freeStart != nil
        freeStart = state.freeStart ?? 0
        distanceAtPlanEnd = state.metersAtPlanEnd
        blockWallStart = state.blockWallStart
        segmentStarts = state.segmentStarts
        splitTracker = state.splits
        splits = state.splits.splits
        halfwayCued = state.halfwayCued
        stepBase = state.stepBase
        stepTotal = state.steps
        kcalBase = state.kcalBase
        exactKcal = state.kcal
        energyKcal = state.plan.own == nil ? nil : state.kcal.map { Int($0.rounded()) }
        strapSamples = state.strapSamples
        watchSamples = state.watchSamples
        now = activeTime(at: isPaused ? state.savedAt : Date())

        switch state.recovery(now: Date()) {
        case .send:
            result = state.result
            endHealth(at: state.result?.end ?? state.savedAt)
            if let result { send(result) }
            if unsent { screen = .finished } else { forgetRestored() }
        case .end:
            screen = .running
            endHealth(at: state.savedAt)
            finish(lowBattery: false, at: state.savedAt)
            saveEffort(nil)
            if !unsent { errorMessage = RecordingNoticeStrings.current.stoppedEarly }
        case .carryOn:
            screen = .running
            battery.start()
            play(.notification)
            if state.plan.usesGPS {
                gps = locationFeed.access
                locationFeed.start()
            }
            startTicker()
            Task { await reattachHealth(state) }
        }
    }

    private func forgetRestored() {
        plan = nil
        result = nil
        isFreePhase = false
        isPaused = false
        pausedAt = nil
    }

    private func reattachHealth(_ state: GuidedRunState) async {
        if await health.recover(collectsSteps: state.plan.usesGPS) {
            guard screen == .running, runID == state.runID else {
                // Ended while the system answered.
                await health.finish(at: result?.end ?? Date())
                return
            }
            restoreRoute()
            lockScreenIfWanted()
            return
        }
        stepBase = state.steps ?? 0
        kcalBase = state.kcal ?? 0
        await startHealth(state.plan, at: Date())
    }

    /// Called before the result is sent, which empties the recording.
    private func endHealth(at end: Date) {
        let fixes = runLocations
        let start = sessionStart
        Task {
            guard await health.recover() else { return }
            health.addRoute(fixes.map { $0.fix(since: start) }, since: start)
            await health.finish(at: end)
        }
    }

    /// The recovered workout has a new route builder: the track so far goes into it again.
    private func restoreRoute() {
        health.addRoute(runLocations.map { $0.fix(since: sessionStart) }, since: sessionStart)
    }

    // MARK: Samples

    private func addHeartRate(_ bpm: Double, at date: Date) {
        guard screen == .running else { return }
        if let last = lastStrapSample, date.timeIntervalSince(last) < 3 { return }
        watchSamples += 1
        heartRate = bpm
        heartRateAt = date
        recordHeartRate(bpm, at: date)
    }

    /// From the match controller's strap connection (the one remembered strap).
    func addStrapHeartRate(_ bpm: Double, at date: Date) {
        guard screen == .running, bpm > 0 else { return }
        lastStrapSample = date
        strapSamples += 1
        heartRate = bpm
        heartRateAt = date
        recordHeartRate(bpm, at: date)
    }

    private func recordHeartRate(_ bpm: Double, at date: Date) {
        guard plan.map({ $0.usesGPS || $0.estimatesEffortFromHeartRate }) == true, date >= sessionStart else { return }
        runHeartRates.append(HeartRateSample(time: date.timeIntervalSince(sessionStart), bpm: bpm))
    }

    private func addLocations(_ fixes: [CLLocation]) {
        guard screen == .running, plan?.usesGPS == true else { return }
        // Location Services can hand over a cached fix from before the start.
        for fix in fixes where fix.horizontalAccuracy >= 0 && fix.timestamp >= sessionStart {
            let sample = LocationSample(
                time: fix.timestamp.timeIntervalSince(sessionStart),
                coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                horizontalAccuracy: fix.horizontalAccuracy,
                receiverSpeed: fix.speed, receiverSpeedAccuracy: fix.speedAccuracy,
                receiverCourse: fix.course, receiverCourseAccuracy: fix.courseAccuracy
            )
            locations.append(sample)
            unwrittenLocations.append(sample)
            runLocations.append(LocationSample(time: sample.time, coordinate: sample.coordinate, horizontalAccuracy: sample.horizontalAccuracy))
            distance.add(sample)
            liveMovement.add(sample)
        }
        let text = RunDistanceFormat.text(meters: distance.meters)
        if text != distanceText { distanceText = text }
        if plan?.own != nil, !isPaused {
            exactMeters = max(0, distance.meters - pausedMeters)
            let shown = (exactMeters / 10).rounded(.down) * 10
            if shown != runMeters { runMeters = shown }
        }
        // Speed and the last run's distance need only the last minutes.
        if let last = locations.last?.time, locations.count > 600 {
            locations.removeAll { $0.time < last - 300 }
        }
        health.addRoute(fixes, since: sessionStart)
    }

    // MARK: Demo mode for the simulator and CI screenshots

    private func setUpDemo(screen name: String?) {
        // No days: the other screens' start screen has no Today tile.
        catalogue = WatchCatalogue(days: [])
        if let name, ["watchtoday", "watchrest", "watchall", "watchdone"].contains(name) {
            catalogue = DemoData.watchCatalogue(now: Date(), rest: name == "watchrest" || name == "watchdone")
            if name == "watchdone", catalogue?.days.isEmpty == false { catalogue?.days[0].finished = true }
            if name == "watchall" { screen = .catalogue }
            return
        }
        guard let name, name.hasPrefix("guided") || ["rungoals", "runlive", "runsummary"].contains(name) else { return }
        options = GuidedOptions()
        let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)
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
            run = GuidedRun(blocks: plan.blocks(restUntil: options.restUntil(plan)))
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
        let demoRun = MyRun(warmUp: RunStep(.work, .time(600)),
                            blocks: [RunBlock(repeats: 6, steps: [RunStep(.work, .distance(400), paceKmh: 13.0...14.4),
                                                                  RunStep(.recovery, .time(90))])],
                            coolDown: RunStep(.work, .time(300)))
        switch name {
        case "rungoals":
            myRuns = MyRunLibrary(runs: [demoRun, MyRun.quick(.distance(meters: 5_000))])
            screen = .runMenu
        case "runlive":
            let intervals = demoRun.plan()
            show(intervals, block: 5, into: 41)
            heartRate = 171
            speedKmh = 13.8
            distanceText = RunDistanceFormat.text(meters: 3_240)
            runMeters = 3_240
            for sample in DemoData.session(kind: .training, startDate: Date(), effort: 6, seed: 18).locations.prefix(1_084) {
                liveMovement.add(sample)
            }
            exactMeters = 3_240
            // 150 of the 400 m of this rep are run.
            storedRun.measure(meters: 150, kcal: nil)
            demoTotalSeconds = 1_084
            energyKcal = 212
            splits = [RunSplit(kilometer: 3, seconds: 298)]
            runBanner = MyRunFormat.split(splits[0])
        case "runsummary":
            let quick = MyRun.quick(.distance(meters: 5_000))
            let done = quick.plan()
            plan = done
            result = GuidedResult(planID: done.id, workout: .ownRun, end: Date(), minutes: 27, effort: 6, completedWork: 1, totalWork: 1)
            var record = GuidedRunRecord(id: UUID(), planID: done.id, workout: .ownRun, start: Date(), seconds: 1_650, effort: 6,
                                         meters: 5_240, averageSpeedKmh: 11.4, topSpeedKmh: 14.1, fastestKilometerSeconds: 301,
                                         averageHeartRate: 158, maxHeartRate: 176, averageCadence: 171)
            record.own = quick
            record.splits = [324, 312, 301, 318, 306]
            runSummary = record
            energyKcal = 356
            heartRateSource = .watch
            screen = .finished
        case "guidedplan":
            plan = fourByFour
            screen = .overview
        case "guidedcombo", "guidedaddpart", "guidedpartrest":
            let planner = WorkoutPlanner(today: Date(), calendar: .current, matchDays: [], schedule: WeeklySchedule(sessions: []),
                                         readiness: .green)
            guard let single = planner.guidedPlan([.fourByFour], anchors: anchors) else { return }
            if name == "guidedaddpart" {
                plan = single
                screen = .overview
                pickingPart = true
                return
            }
            guard let sprints = single.addableSegments(now: Date()).first(where: { $0.workout == .maxSpeed }) else { return }
            let combined = single.adding(sprints)
            if name == "guidedpartrest", let walk = combined.blocks.firstIndex(where: { $0.restRole == .part }) {
                show(combined, block: walk, into: 40)
                heartRate = 138
                distanceText = RunDistanceFormat.text(meters: 4_920)
            } else {
                basePlan = single
                addedParts = [sprints]
                plan = combined
                demoShowsSecondPart = true
                screen = .overview
            }
        case "guidedwaiting":
            screen = .waiting
        case "guidedupdate":
            updateNote = GuidedPlanUpdateNote(received: Date(), build: GuidedPlanStore.build)
            screen = .waiting
        case "guidedwork":
            show(fourByFour, block: mainWork(fourByFour, 1), into: 107)
            heartRate = 176
            speedKmh = 13.4
            distanceText = RunDistanceFormat.text(meters: 2_340)
        case "guidedrest":
            let fifteen = make(.fifteenFifteen, level: 0, minutesAgo: 10)
            show(fifteen, block: mainWork(fifteen, 7) + 1, into: 6)
            heartRate = 168
            lastRepMeters = 73
            distanceText = RunDistanceFormat.text(meters: 5_870)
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
        case "guidedrunplan":
            demoShowsOptions = true
            options.setPace(9, for: .easyRun)
            plan = make(.easyRun, level: 1, minutesAgo: 5)
            screen = .overview
        case "guidedsprintplan":
            demoShowsOptions = true
            options.restByHeartRate = true
            plan = make(.maxSpeed, level: 1, minutesAgo: 5)
            screen = .overview
        case "guidedpace":
            options.setPace(9, for: .easyRun)
            let easy = make(.easyRun, level: 1, minutesAgo: 5)
            show(easy, block: mainWork(easy, 0), into: 400)
            heartRate = 141
            speedKmh = 7.9
            distanceText = RunDistanceFormat.text(meters: 1_080)
        case "guidedfree":
            let easy = make(.easyRun, level: 1, minutesAgo: 5)
            show(easy, block: easy.blocks.count - 1, into: 10)
            isFreePhase = true
            freeStart = now - 754
            heartRate = 148
            speedKmh = 9.2
            distanceText = RunDistanceFormat.text(meters: 7_860)
        case "guidedsummary", "guidedsummarymore":
            demoShowsOptions = name == "guidedsummarymore"
            let easy = make(.easyRun, level: 1, minutesAgo: 5)
            plan = easy
            result = GuidedResult(planID: easy.id, workout: .easyRun, end: Date(), minutes: 52, effort: 6,
                                  completedWork: easy.workBlockCount, totalWork: easy.workBlockCount)
            var record = GuidedRunRecord(id: UUID(), planID: easy.id, workout: .easyRun, start: Date(), seconds: 3_130, effort: 6,
                                         meters: 8_320, averageSpeedKmh: 9.6, topSpeedKmh: 12.4, fastestKilometerSeconds: 348,
                                         averageHeartRate: 152, maxHeartRate: 178, averageCadence: 168)
            record.reps = [GuidedRunRep(seconds: 600, targetMet: true), GuidedRunRep(seconds: 600, targetMet: true),
                           GuidedRunRep(seconds: 600, targetMet: false), GuidedRunRep(seconds: 600, targetMet: true)]
            runSummary = record
            freeMeters = 1_220
            heartRateSource = .watch
            screen = .finished
        case "guidedhrrest":
            options.restByHeartRate = true
            let sprints = make(.maxSpeed, level: 1, minutesAgo: 5)
            show(sprints, block: mainWork(sprints, 1) + 1, into: 80)
            heartRate = 131
            lastRepMeters = 31
        case "guidedmobility":
            plan = GuidedPlanner.mobilityPlan(MobilityCatalog.set(.hips, .short), created: Date())
            screen = .overview
        case "guidedhold":
            // The second side of the kneeling hip flexor stretch, 12 s in.
            let hips = GuidedPlanner.mobilityPlan(MobilityCatalog.set(.hips, .short), created: Date())
            show(hips, block: 6, into: 12)
            heartRate = 84
        case "guidedeffort":
            plan = fourByFour
            result = GuidedResult(planID: fourByFour.id, workout: .fourByFour, end: Date(), minutes: 38, effort: nil,
                                  completedWork: fourByFour.workBlockCount, totalWork: fourByFour.workBlockCount)
            effortEstimate = 8
            effort = 8
            screen = .effort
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

/// Plays one system haptic or a sequence of them (pace taps). watchOS has no custom haptic patterns, so a sequence is
/// timed by the app; Apple: a haptic called while another plays cuts it, so a new one first cancels what is queued.
@MainActor
final class HapticSequencer {
    private var task: Task<Void, Never>?

    func play(_ type: WKHapticType) {
        cancel()
        WKInterfaceDevice.current().play(type)
    }

    func play(_ steps: [HapticStep], then more: [HapticStep] = [], after pause: Double = 0) {
        cancel()
        let last = steps.last?.offset ?? 0
        let all = steps + more.map { HapticStep(offset: last + pause + $0.offset, atom: $0.atom) }
        guard !all.isEmpty else { return }
        task = Task { @MainActor in
            let clock = ContinuousClock()
            let start = clock.now
            for step in all {
                try? await clock.sleep(until: start + .milliseconds(Int(step.offset * 1000)), tolerance: nil)
                guard !Task.isCancelled else { return }
                WKInterfaceDevice.current().play(step.atom.hapticType)
            }
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
    }
}

extension HapticAtom {
    var hapticType: WKHapticType {
        switch self {
        case .strong: .start
        case .light: .click
        case .stop: .stop
        case .notification: .notification
        case .directionDown: .directionDown
        case .success: .success
        }
    }
}
