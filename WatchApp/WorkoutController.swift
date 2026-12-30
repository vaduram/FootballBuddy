import AppCore
import CoreLocation
import Foundation
import Observation
import WatchKit

enum WatchScreen: Equatable {
    case start, setup, refereeNotice, workout, halftime, effort, finished, pitchMarking, strap
}

enum WorkoutPage: Hashable {
    case controls, metrics, zones
}

/// Drives the watch app: owns the recorder and connects it to HealthKit, GPS and the phone.
@MainActor
@Observable
final class WorkoutController {
    var screen: WatchScreen = .start
    var page: WorkoutPage = .metrics
    var kind: SessionKind = .match
    var halfMinutes = 45
    var halves = 2
    var errorMessage: String?
    /// The journal misses writes (storage full); it is written anew as soon as there is room.
    private(set) var journalBroken = false
    /// Another app ended the workout; `askToResume` shows the question once the app is on screen again.
    private(set) var interrupted = false
    var askToResume = false
    private(set) var gps = RecordingNotice.GPS.fine
    private(set) var healthOff = false
    /// The finished session is not on its way to the iPhone; with `notStored` it is not on the watch's disk either.
    private(set) var sendFailed = false
    private(set) var notStored = false
    var finishedRecord: SessionRecord?
    var transferDone = false
    var marking: PitchMarking?
    var markedPitch: PitchCalibration?
    /// Shown with the saved pitch: how far the corners were from the rectangle, and what the watch reported.
    var markedResultLine: String?
    var strapStatus: StrapConnection.Status = .off
    var strapCandidates: [StrapConnection.Candidate] = []
    private(set) var recorder: SessionRecorder?
    /// A long stillness the player is asked about; nothing happens without a tap.
    var breakSuggestion: BreakSuggestion?
    /// The one-time 10 % warning while recording.
    var batteryWarning = false
    /// The session was ended and saved because the battery ran out.
    var savedOnLowBattery = false
    /// Decided before the finished session goes to the phone, whose records would include it afterwards.
    private(set) var finishedPraise: SavedSummary.Praise?
    /// The effort picker's value (CR-10).
    var effort = 5
    /// What the heart rate suggests for the finished session; `nil` without a usable one.
    private(set) var effortEstimate: Int?
    let capabilities: DeviceCapabilities
    /// Sent by the phone; until it arrives, zones use the app default.
    var maxHeartRate = AppSettings.fallbackMaxHeartRate
    /// The phone's settings in use: the half-time and end screens and the live sprint count use its zones. An open
    /// session keeps the ones it started with.
    @ObservationIgnored private var phoneSettings: WatchSettings?
    /// The phone's newest settings, taken up when the open session is done.
    @ObservationIgnored private var latestSettings: WatchSettings?

    @ObservationIgnored private var startDate = Date()
    @ObservationIgnored private var frozenTime: Double?
    @ObservationIgnored private let demo: Bool
    @ObservationIgnored private let health = HealthWorkout()
    @ObservationIgnored private let locations = LocationFeed()
    @ObservationIgnored private let sync = PhoneSync()
    @ObservationIgnored private let journal = JournalFile()
    @ObservationIgnored private var buffer = JournalBuffer()
    @ObservationIgnored private var flushTask: Task<Void, Never>?
    @ObservationIgnored private let strap = StrapConnection()
    @ObservationIgnored private let motion = MotionCollector()
    @ObservationIgnored private let battery = BatteryMonitor()
    @ObservationIgnored private var batteryGuard = BatteryGuard()
    /// The stillness the player answered "Not now" to; a new one is asked about again.
    @ObservationIgnored private var dismissedBreakSince: Double?
    /// When the current break began, in seconds since the recording started: the tap on Half-time, or where the stillness
    /// began when the player confirmed the prompt. `nil` outside a break.
    @ObservationIgnored private var halftimeBegan: Double?
    /// The one vibration of the current break has played (`HalfTimeTips`).
    @ObservationIgnored private var halftimeNudged = false
    /// Kept after a low-battery save until the phone confirms, in case the watch dies first.
    @ObservationIgnored private var journalKeptFor: UUID?
    /// The finished session the outbox could not take (storage full): its journal is the only copy.
    @ObservationIgnored private var unsentJournalFor: UUID?
    @ObservationIgnored private var flushCount = 0
    /// Sent by the phone: record accelerometer windows for kick detection.
    var collectMotion = false
    /// The next two weeks of matches from the phone; the start screen offers the one kicking off now.
    var upcomingMatches: [WatchMatch] = []
    /// Saved pitches near where the player played last, sent by the phone; a session that starts
    /// on one (or within 100 m) goes to the phone with it.
    var pitches: [WatchPitch] = []
    /// While the strap delivers, its 1 Hz heart rate replaces the watch sensor's.
    @ObservationIgnored private var lastStrapSample: Date?
    /// Samples are written to flash in batches; transitions and marks go out at once.
    private static let flushInterval: Duration = .seconds(10)
    /// The controller Siri, Shortcuts and the Action button start and pause (WatchIntents.swift).
    static weak var current: WorkoutController?

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        capabilities = HardwareProbe.current()
        demo = arguments.contains("-demo")
        Self.current = self
        if demo {
            setUpDemo(screen: arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil })
            return
        }
        sync.onTransferFinished = { [weak self] success in
            Task { @MainActor in
                if !success { self?.transferDone = false }
            }
        }
        sync.onConfirmed = { [weak self] ids in
            guard let self else { return }
            if let kept = self.journalKeptFor, ids.contains(kept.uuidString) {
                self.journal.remove()
                self.journalKeptFor = nil
            }
            guard let id = self.finishedRecord?.id.uuidString, ids.contains(id) else { return }
            self.transferDone = true
        }
        // Before the journal is replayed: WatchConnectivity delivers the settings only after activation.
        // The fixtures too: an Action button press that launches the app at kick-off decides match or training
        // before activation has finished.
        if let stored = PhoneSync.storedSettings {
            latestSettings = stored
            upcomingMatches = stored.upcomingMatches ?? []
            pitches = stored.pitches ?? []
            useSettings(stored)
        }
        sync.onSettings = { [weak self] settings in
            guard let self else { return }
            self.latestSettings = settings
            self.upcomingMatches = settings.upcomingMatches ?? []
            self.pitches = settings.pitches ?? []
            // Settings arriving mid-session (the phone saved an earlier session, the player changed a zone setting)
            // must not change the zones and sprint rule the open session counts with.
            if self.recorder == nil {
                self.useSettings(settings)
            }
            let running = self.recorder.map { $0.state != .finished } ?? false
            let sessionStart = self.startDate
            await TrainingPromptScheduler.update(with: settings)
            // New settings mid-session must not bring back the prompts the session withdrew.
            if running {
                await TrainingPromptScheduler.withdrawPrompts(sessionStart: sessionStart)
            }
        }
        sync.activate()
        NotificationCenter.default.addObserver(forName: PromptInbox.notification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.startFromPrompt() }
        }
        health.onHeartRate = { [weak self] bpm, date in
            Task { @MainActor in self?.addHeartRate(bpm, at: date) }
        }
        health.onSessionLost = { [weak self] in self?.healthSessionLost() }
        locations.onAccess = { [weak self] access in
            Task { @MainActor in self?.gps = access }
        }
        locations.onLocations = { [weak self] fixes in
            Task { @MainActor in self?.addLocations(fixes) }
        }
        strap.onStatus = { [weak self] status in
            Task { @MainActor in self?.strapStatus = status }
        }
        strap.onCandidates = { [weak self] candidates in
            Task { @MainActor in self?.strapCandidates = candidates }
        }
        strap.onMeasurement = { [weak self] measurement, date in
            Task { @MainActor in self?.addStrapMeasurement(measurement, at: date) }
        }
        strap.start()
        motion.onWindow = { [weak self] window in
            Task { @MainActor in
                // Only windows the recorder keeps go to the journal: at most `SessionRecorder.maxMotionWindows` (H14).
                guard let self, self.recorder?.add(motionWindow: window) == true else { return }
                self.log([.motionWindow(window)])
            }
        }
        motion.onStrongKicks = { [weak self] in
            Task { @MainActor in self?.addStrongKicks() }
        }
        recoverFromJournal()
        sendSetAsideJournals()
        // After the recovery: a session it restored wins over a prompt tap.
        startFromPrompt()
    }

    /// The phone sent settings, matches or a plan while the app was in the background: watchOS keeps the app
    /// awake until this returns (`backgroundTask(.watchConnectivity)` in FootballBuddyWatchApp).
    func receivePhoneData() async {
        guard !demo else { return }
        await sync.receivePending()
    }

    /// A transfer that failed stays in the outbox and is queued again when the app comes to the front; a delivered,
    /// unconfirmed file is queued again only after `OutboxResend.wait`.
    func resendPendingTransfers() {
        guard !demo else { return }
        sync.resendPending()
    }

    /// Health access ahead of the first workout, once the iPhone has asked for its own. The system shows a sheet only for what
    /// is not decided yet, so nothing appears when it took over the iPhone's answer.
    func askHealthAheadOfStart() {
        guard !demo, HealthWorkout.isAvailable, phoneSettings?.healthAsked == true, screen == .start, recorder == nil,
              openActivity == nil else { return }
        Task { try? await health.requestAuthorization() }
    }

    /// Health ended the workout under the recording (another workout app, a system fault). The recording goes on with the
    /// GPS; the player is told with a tap and on the result screen.
    private func healthSessionLost() {
        guard screen == .workout || screen == .halftime else { return }
        WKInterfaceDevice.current().play(.failure)
        errorMessage = String(localized: "Health stopped the workout during the session. Heart rate from the watch and the route in Health may have gaps.")
        interrupted = true
        askToResume = true
    }

    /// The line on the live screen.
    var notice: RecordingNotice? {
        RecordingNotice.worst(storageFull: journalBroken, interrupted: interrupted, gps: gps, healthOff: healthOff)
    }

    /// The player wants the watch to go on measuring: the ended workout is saved up to here and a new one starts.
    func resumeTracking() {
        guard interrupted, isSessionOpen(startDate) else { return }
        Task {
            await health.finish(at: Date())
            if await startNewWorkout() { interrupted = false }
        }
    }

    private func isSessionOpen(_ start: Date) -> Bool {
        guard startDate == start, let state = recorder?.state else { return false }
        return state != .ready && state != .finished
    }

    /// The stream runs on when the recording holds all its windows: strong kicks are still counted.
    private func startMotionIfWanted() {
        guard collectMotion, capabilities.highRateMotion else { return }
        motion.start(sessionStart: startDate)
    }

    private func addStrongKicks() {
        guard let kicks = motion.takeStrongKicks(), recorder?.add(strongKicks: kicks.map(\.time)) == true else { return }
        log([.strongKicks(kicks.map(\.time))])
        for kick in kicks {
            guard let window = kick.window, recorder?.add(strongKickWindow: window, kickAt: kick.time) == true else { continue }
            log([.strongKickWindow(window, kickTime: kick.time)])
        }
    }

    // MARK: Heart rate strap

    func openStrap() {
        screen = .strap
        if !demo, strap.savedIdentifier == nil {
            strap.search()
        }
    }

    func searchStrap() {
        guard !demo else { return }
        strap.search()
    }

    func connectStrap(_ id: UUID) {
        guard !demo else {
            if let found = strapCandidates.first(where: { $0.id == id }) { strapStatus = .connected(found.name) }
            return
        }
        strap.connect(id)
    }

    func forgetStrap() {
        if demo { strapStatus = .off } else { strap.forget() }
        strapCandidates = []
    }

    var hasSavedStrap: Bool { strap.savedIdentifier != nil }

    /// The fitness test listens to the same strap connection; one Bluetooth central owns the strap.
    @ObservationIgnored var onStrapHeartRate: (@MainActor (Double, Date) -> Void)?

    /// A fitness test starts: connect a strap the player used before, as a match does.
    func prepareStrapForFitnessTest() {
        if case .connected = strapStatus { return }
        strap.connectKnownStrap()
    }

    private func addStrapMeasurement(_ measurement: HeartRateMeasurement, at date: Date) {
        guard measurement.bpm > 0, measurement.sensorContact != false else { return }
        lastStrapSample = date
        onStrapHeartRate?(Double(measurement.bpm), date)
        guard recorder?.isRecording == true else { return }
        let sample = HeartRateSample(time: date.timeIntervalSince(startDate), bpm: Double(measurement.bpm))
        recorder?.add(heartRate: sample)
        buffer.add(heartRate: sample)
    }

    // MARK: Journal

    /// The recorder already holds what is logged, so a journal that missed a write is replaced from it.
    private func log(_ events: [JournalEvent]) {
        guard !demo else { return }
        guard !journalBroken else {
            rewriteJournal()
            return
        }
        for event in events {
            guard let data = try? SessionJournal.encode(event) else { continue }
            do {
                try journal.append(data)
            } catch {
                journalBroken = true
                rewriteJournal()
                return
            }
        }
    }

    private func rewriteJournal() {
        guard let recorder, let data = try? SessionJournal.snapshot(recorder), (try? journal.create(data)) != nil else { return }
        journalBroken = false
    }

    private func startFlushing() {
        flushTask?.cancel()
        flushTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.flushInterval)
                guard let self else { return }
                self.log(self.buffer.drain())
                self.flushCount += 1
                self.checkBattery()
                self.checkHalftimeNudge()
                if self.flushCount % 3 == 0 {
                    self.checkForBreak()
                }
            }
        }
    }

    // MARK: Battery and breaks

    private func checkBattery() {
        guard let state = recorder?.state, state != .ready, state != .finished else { return }
        switch batteryGuard.check(level: battery.level, charging: battery.isCharging) {
        case .none:
            break
        case .warn:
            batteryWarning = true
            WKInterfaceDevice.current().play(.notification)
        case .saveAndEnd:
            savedOnLowBattery = true
            batteryWarning = false
            finish(at: time(at: Date()), askEffort: false, durable: true)
            WKInterfaceDevice.current().play(.failure)
        }
    }

    /// The one vibration of a break the player switched tips on for. `.notification` is the type this app already uses for a notice
    /// (the break prompt, the battery warning); Apple's direction types (`.directionUp`, `.directionDown`) mean a value crossing a
    /// threshold and `.start` and `.stop` mean an activity starting or stopping, none of which this is.
    private func checkHalftimeNudge() {
        guard let recorder, let began = halftimeBegan else { return }
        let input = HalfTimeTips.NudgeInput(
            optionOn: phoneSettings?.halfTimeTips, kind: recorder.record.kind, state: recorder.state,
            secondsSinceHalfTime: time(at: Date()) - began, breakPromptOpen: breakSuggestion != nil, alreadyPlayed: halftimeNudged
        )
        guard HalfTimeTips.shouldNudge(input) else { return }
        halftimeNudged = true
        WKInterfaceDevice.current().play(.notification)
    }

    /// The lines on the half-time screen; none unless the player switched them on and this is a match.
    func halfTimeTipLines(at date: Date) -> [HalfTimeTips.Line] {
        HalfTimeTips.lines(optionOn: phoneSettings?.halfTimeTips, kind: kind, secondsSinceHalfTime: halftimeBegan.map { time(at: date) - $0 } ?? 0)
    }

    private func checkForBreak() {
        guard breakSuggestion == nil, let recorder, recorder.isRecording else { return }
        let now = time(at: Date())
        let input = BreakInput(
            kind: recorder.record.kind, locations: recorder.record.locations, heartRates: recorder.record.heartRates,
            now: now, periodSeconds: recorder.metrics(at: now).periodSeconds, period: recorder.currentPeriod,
            plannedPeriods: recorder.record.plannedPeriods, plannedPeriodMinutes: recorder.record.plannedPeriodMinutes,
            maxHeartRate: maxHeartRate
        )
        guard let suggestion = BreakDetector.suggestion(input) else { return }
        if let dismissed = dismissedBreakSince, abs(dismissed - suggestion.since) < 60 { return }
        breakSuggestion = suggestion
        WKInterfaceDevice.current().play(.notification)
    }

    /// The player confirmed: the half or the session ends where the stillness began.
    func acceptBreak() {
        guard let suggestion = breakSuggestion else { return }
        breakSuggestion = nil
        switch suggestion {
        case .halfTime(let since): halftime(at: since)
        case .end(let since): finish(at: since, askEffort: true)
        }
    }

    func dismissBreak() {
        dismissedBreakSince = breakSuggestion?.since ?? dismissedBreakSince
        breakSuggestion = nil
    }

    /// A journal left behind means the app stopped mid-session: rebuild the recorder and carry on.
    private func recoverFromJournal() {
        guard let data = journal.read() else { return }
        guard let recovered = SessionJournal.replay(SessionJournal.decode(data), sprintRule: liveSprintRule,
                                                    speedChangeRule: liveSpeedChangeRule), recovered.state != .ready else {
            journal.remove()
            return
        }
        // A power cut can leave a torn chunk at the end; what is appended from now on must not land behind it.
        let valid = SessionJournal.validLength(data)
        if valid < data.count {
            journalBroken = (try? journal.create(data.prefix(valid))) == nil
        }
        recorder = recovered
        startDate = recovered.record.startDate
        kind = recovered.record.kind
        halves = recovered.record.plannedPeriods
        halfMinutes = recovered.record.plannedPeriodMinutes ?? halfMinutes
        if recovered.state == .finished {
            complete(recovered.record)
            return
        }
        batteryGuard = BatteryGuard()
        battery.start()
        // GPS and motion run through half-time too (the recorder ignores samples between
        // periods); nothing restarts them when the next half begins.
        if case .betweenPeriods = recovered.state {
            halftimeBegan = recovered.record.intervals.last?.end
            halftimeNudged = false
            screen = .halftime
        } else {
            screen = .workout
        }
        locations.start()
        Task {
            let alive = await health.recover()
            guard let recorder = self.recorder else { return }
            switch InterruptedSession.recovery(of: recorder, now: time(at: Date()), workoutAlive: alive) {
            case .carryOn:
                restoreRoute(of: recorder.record)
                startMotionIfWanted()
                if recorder.isRecording { lockScreenIfWanted() }
            case .end(let end):
                // The watch was off (battery dead): end where the record stops, not hours later.
                finish(at: end, askEffort: false)
            case .newWorkout:
                await startNewWorkout()
            }
        }
        startFlushing()
    }

    /// The recovered workout has a new route builder: the track recorded so far goes into it again, so the route in Health
    /// does not start only at the restart.
    private func restoreRoute(of record: SessionRecord) {
        let fixes = record.locations.map {
            CLLocation(coordinate: CLLocationCoordinate2D(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude),
                       altitude: 0, horizontalAccuracy: $0.horizontalAccuracy ?? RouteFixFilter.maxAccuracyMeters, verticalAccuracy: -1,
                       timestamp: record.startDate.addingTimeInterval($0.time))
        }
        health.addRoute(fixes, since: record.startDate)
    }

    /// H13: the app restarted mid-session but HealthKit's workout did not survive. A new one from now brings back the wrist
    /// heart rate and running with the wrist down; the record keeps everything since the start. Paused or at half-time, the
    /// new workout is paused at once.
    @discardableResult
    private func startNewWorkout() async -> Bool {
        let start = startDate
        do {
            try await health.requestAuthorization()
            guard isSessionOpen(start) else { return false }
            try await health.start(at: Date())
            if recorder?.isRecording == true { lockScreenIfWanted() } else { health.pause() }
            startMotionIfWanted()
            return true
        } catch {
            healthIsOff()
            return false
        }
    }

    private func healthIsOff() {
        healthOff = true
        errorMessage = String(localized: "Heart rate is off: Health access was not granted.")
    }

    // MARK: State for views

    func time(at date: Date) -> Double {
        frozenTime ?? date.timeIntervalSince(startDate)
    }

    func metrics(at date: Date) -> LiveMetrics {
        recorder?.metrics(at: time(at: date)) ?? LiveMetrics()
    }

    var isPaused: Bool {
        if case .paused = recorder?.state { return true }
        return false
    }

    var periodTitle: String {
        guard kind == .match else { return String(localized: "Training") }
        return Self.periodTitle(recorder?.currentPeriod ?? 0, of: halves)
    }

    /// Halves only for a match planned in two parts, as on the phone (`PeriodName`); a match without a break is
    /// just the match.
    static func periodTitle(_ index: Int, of count: Int) -> String {
        switch (count, index) {
        case (2, 0): return String(localized: "1st half")
        case (2, 1): return String(localized: "2nd half")
        case (1, 0): return String(localized: "Match")
        case let (_, p): return String(localized: "Period \(p + 1)")
        }
    }

    /// Between periods the recorder already points at the next one.
    var startNextTitle: String {
        let next = recorder?.currentPeriod ?? 1
        if halves == 2 && next == 1 { return String(localized: "Start 2nd half") }
        return String(localized: "Start period \(next + 1)")
    }

    var hasNextHalf: Bool {
        kind == .match && (recorder?.currentPeriod ?? 0) + 1 < halves
    }

    /// The phone's zones, of the maximum or of the reserve (H16), so the live zone is the one the iPhone will show. An open
    /// session keeps the settings it started with; without the phone's settings, shares of the maximum.
    var heartRateZones: ZoneScale {
        phoneSettings?.heartRateZones ?? .heartRate(maxHeartRate: maxHeartRate)
    }

    /// Heart rate zone times in the current period.
    var currentPeriodZones: HeartRateSummary? {
        guard let recorder else { return nil }
        let intervals = recorder.record.intervals(inPeriod: recorder.currentPeriod)
        let openStart = recorder.isRecording ? recorder.record.intervals.last.map(\.end) ?? 0 : Double.infinity
        let samples = recorder.record.heartRates.filter { sample in
            intervals.contains { $0.contains(sample.time) } || sample.time >= openStart
        }
        return HeartRateAnalyzer.summarize(samples, zones: heartRateZones)
    }

    /// With the phone's zones and sprint duration, so the numbers match the session screen on the iPhone.
    func analysis(of record: SessionRecord) -> SessionAnalysis {
        let year = Calendar.current.gregorian.component(.year, from: Date())
        return (phoneSettings ?? WatchSettings(maxHeartRate: maxHeartRate, halfMinutes: halfMinutes)).analysis(of: record, currentYear: year)
    }

    /// What the live screen shows. An open session keeps the settings it started with.
    var liveLayout: LiveScreenLayout {
        (phoneSettings?.liveScreens ?? LiveScreenLayouts())[LiveScreenKind(kind)]
    }

    private var liveSpeedChangeRule: SpeedChangeRule {
        phoneSettings?.speedChangeRule ?? SpeedChangeRule()
    }

    private var liveSprintRule: SprintRule {
        phoneSettings?.sprintRule ?? SprintRule()
    }

    var effortScale: EffortScale? { phoneSettings?.effortScale }

    /// The phone's zones, sprint rule, half length and motion switch for the next session.
    private func useSettings(_ settings: WatchSettings) {
        maxHeartRate = settings.maxHeartRate
        phoneSettings = settings
        collectMotion = settings.collectMotion ?? false
        // The half length the player is choosing on the setup screen stays.
        if screen != .setup {
            halfMinutes = settings.halfMinutes
        }
    }

    // MARK: Actions

    /// A tapped "Start" on a training-time prompt: begin right away unless something is already open.
    func startFromPrompt() {
        guard let kind = PromptInbox.pending else { return }
        PromptInbox.pending = nil
        guard screen == .start, recorder == nil, openActivity == nil else { return }
        closeFinishedFlows?()
        self.kind = kind
        begin()
    }

    /// Siri, Shortcuts, the Action button or a control: the session a tap on the start screen begins, a match
    /// with the halves from the settings (the phone links it to its fixture by the start time).
    func startFromIntent(_ style: QuickStartStyle) -> QuickStartDecision {
        let open = openActivity
        if open == nil {
            battery.start()
        }
        let decision = QuickStart.decide(style, matches: upcomingMatches, now: Date(), open: open,
                                         batteryLevel: battery.level, charging: battery.isCharging)
        switch decision {
        case .start(let kind):
            if screen == .finished {
                done()
            }
            closeFinishedFlows?()
            self.kind = kind
            begin()
        case .batteryLow:
            battery.stop()
        case .busy:
            break
        }
        return decision
    }

    /// The guided workout or the fitness test on screen, which the root view shows over this controller's
    /// screens (wired by the app). The guided one keeps its prepared workout session only while on screen.
    @ObservationIgnored var openFlow: (@MainActor () -> WatchActivity?)?
    /// H4: closes a guided workout's or a fitness test's result screen before a start (wired by the app).
    @ObservationIgnored var closeFinishedFlows: (@MainActor () -> Void)?

    /// What a start from Siri, a control or a training prompt must not record over: a second workout session
    /// would end the guided workout's or the test's, and the new session would stay hidden behind its screen.
    /// A finished session, guided workout or test waits only for Done (H4); a session's effort question and pitch marking are still open.
    var openActivity: WatchActivity? {
        if let flow = openFlow?() { return flow }
        // Also before the app wires `openFlow`: a running guided workout or test, or a guided result not sent yet.
        if GuidedWorkoutController.isRunning { return .guidedWorkout }
        if FitnessTestController.isRunning { return .fitnessTest }
        return hasOpenSession ? .session : nil
    }

    /// A match or training is recording, or its effort question or pitch marking is still open.
    var hasOpenSession: Bool {
        switch screen {
        case .start, .setup, .refereeNotice, .strap: return false
        // A session that is only in memory waits for the player's answer.
        case .finished: return notStored
        case .workout, .halftime, .effort, .pitchMarking: return true
        }
    }

    /// Action and side button together on Apple Watch Ultra.
    func pauseFromIntent() {
        guard screen == .workout, recorder?.isRecording == true else { return }
        togglePause()
    }

    func resumeFromIntent() {
        guard screen == .workout, isPaused else { return }
        togglePause()
    }

    func choose(_ kind: SessionKind) {
        self.kind = kind
        if kind == .match {
            screen = .setup
        } else {
            begin()
        }
    }

    /// The notice about the referee is shown before the first match recording, once (`WatchPlayPolicy`). It also catches a
    /// match started from Siri, the Action button or a prompt, which skip the setup screen.
    func begin() {
        if WatchPlayPolicy.needsRefereeNotice(kind, alreadySeen: refereeNoticeSeen) {
            screen = .refereeNotice
            return
        }
        let start = Date()
        startDate = start
        frozenTime = nil
        var recorder = SessionRecorder(
            kind: kind,
            startDate: start,
            plannedPeriods: kind == .match ? halves : 1,
            plannedPeriodMinutes: kind == .match ? halfMinutes : nil,
            capabilities: capabilities,
            watchModel: HardwareProbe.model(),
            wrist: collectMotion ? (WKInterfaceDevice.current().wristLocation == .left ? "left" : "right") : nil,
            sprintRule: liveSprintRule,
            speedChangeRule: liveSpeedChangeRule
        )
        recorder.start(at: 0)
        self.recorder = recorder
        page = .metrics
        screen = .workout
        breakSuggestion = nil
        dismissedBreakSince = nil
        batteryWarning = false
        savedOnLowBattery = false
        batteryGuard = BatteryGuard()
        errorMessage = nil
        interrupted = false
        askToResume = false
        journalBroken = false
        sendFailed = false
        notStored = false
        guard !demo else { return }
        gps = locations.access
        healthOff = false
        journalKeptFor = nil
        if let unsent = unsentJournalFor {
            journal.setAside(unsent)
            unsentJournalFor = nil
        }
        battery.start()
        if case .connected = strapStatus {} else {
            strap.connectKnownStrap()
        }
        buffer = JournalBuffer()
        // One write: a journal with a header but no start replays as a session that never began.
        if let header = try? SessionJournal.encode(.header(recorder.record)),
           let started = try? SessionJournal.encode(.transition(.start, 0)) {
            journalBroken = (try? journal.create(header + started)) == nil
        }
        startFlushing()
        locations.requestAuthorization()
        locations.start()
        Task { await TrainingPromptScheduler.withdrawPrompts(sessionStart: start) }
        Task {
            do {
                try await health.requestAuthorization()
                healthOff = health.isOff
                // Ended while the system asked: a workout started now would run for ever.
                guard isSessionOpen(start) else { return }
                try await health.start(at: start)
                if self.recorder?.isRecording == true { lockScreenIfWanted() } else { health.pause() }
                // Batched high-rate motion only flows while the workout session runs.
                startMotionIfWanted()
            } catch {
                healthIsOff()
            }
        }
    }

    func togglePause() {
        let now = time(at: Date())
        if isPaused {
            recorder?.resume(at: now)
            health.resume()
            lockScreenIfWanted()
            startMotionIfWanted()
            log(buffer.drain(then: .resume, at: now))
        } else {
            ScreenLock.cancel()
            recorder?.pause(at: now)
            health.pause()
            log(buffer.drain(then: .pause, at: now))
        }
    }

    func halftime() {
        halftime(at: time(at: Date()))
    }

    private func halftime(at time: Double) {
        breakSuggestion = nil
        halftimeBegan = time
        halftimeNudged = false
        recorder?.endPeriod(at: time)
        log(buffer.drain(then: .endPeriod, at: time))
        health.pause()
        ScreenLock.cancel()
        screen = .halftime
    }

    func startNextHalf() {
        let now = time(at: Date())
        halftimeBegan = nil
        recorder?.startNextPeriod(at: now)
        log(buffer.drain(then: .startNextPeriod, at: now))
        health.resume()
        lockScreenIfWanted()
        startMotionIfWanted()
        page = .metrics
        screen = .workout
    }

    private func lockScreenIfWanted() {
        guard !demo, WatchPlayPolicy.locksScreen(optionOn: phoneSettings?.waterLock) else { return }
        ScreenLock.lock { [health] in health.isRunning }
    }

    private static let refereeNoticeKey = "refereeNoticeSeen"

    /// Also kept in memory: the demo mode stores nothing and would come back to the notice for ever.
    @ObservationIgnored private var refereeNoticeClosed = false

    var refereeNoticeSeen: Bool { refereeNoticeClosed || UserDefaults.standard.bool(forKey: Self.refereeNoticeKey) }

    private func closeRefereeNotice() {
        refereeNoticeClosed = true
        if !demo { UserDefaults.standard.set(true, forKey: Self.refereeNoticeKey) }
    }

    /// "Start the match" on the notice: it is not shown again, and the match starts.
    func acknowledgeRefereeNotice() {
        closeRefereeNotice()
        begin()
    }

    /// Back from the notice without recording, for a player who goes to ask the referee first. The notice was read, so it is
    /// not shown again; it stays in the iPhone settings under "What the app is and is not".
    func leaveRefereeNotice() {
        closeRefereeNotice()
        battery.stop()
        screen = .start
    }

    func mark(_ kind: MarkKind) {
        let now = time(at: Date())
        recorder?.mark(kind, at: now)
        log(buffer.drain(then: SessionMark(time: now, kind: kind)))
    }

    func end() {
        finish(at: time(at: Date()), askEffort: true)
    }

    /// `durable`: the watch may switch off any second, so the journal goes to flash first and
    /// stays until the phone confirms the session.
    private func finish(at time: Double, askEffort: Bool, durable: Bool = false) {
        // The detector's last seconds go in before the record is closed.
        motion.stop()
        addStrongKicks()
        guard var recorder, let record = recorder.finish(at: time) else { return }
        self.recorder = recorder
        breakSuggestion = nil
        log(buffer.drain(then: .finish, at: time))
        if !demo { WatchDoneStore.add(record.kind.rawValue, complete: true) }
        guard !demo else {
            finishedRecord = record
            screen = askEffort ? .effort : .finished
            return
        }
        if durable {
            journal.synchronize()
        }
        battery.stop()
        locations.stop()
        let end = startDate.addingTimeInterval(time)
        Task { await health.finish(at: end) }
        if askEffort {
            finishedRecord = record
            effortEstimate = EffortEstimate.fromHeartRate(
                samples: record.heartRates, intervals: record.intervals, seconds: record.recordedSeconds,
                maxHeartRate: maxHeartRate, scale: phoneSettings?.effortScale ?? EffortScale())
            effort = effortEstimate ?? EffortEstimate.fallback
            screen = .effort
        } else {
            complete(record, keepJournal: durable)
        }
    }

    /// After End: one tap on the effort (or Skip), so the phone does not have to ask.
    /// If the app stops here, the journal already holds the finished session without effort.
    func saveEffort(_ value: Int?) {
        guard screen == .effort, var record = finishedRecord else { return }
        if let value {
            record.details.effort = min(10, max(1, value))
        }
        guard !demo else {
            finishedRecord = record
            screen = .finished
            return
        }
        complete(record)
    }

    /// The app went to the background with the effort question open (wrist down, back to the watch
    /// face): send the session without effort instead of holding it until the app is opened again.
    func appDidEnterBackground() {
        if screen == .effort {
            saveEffort(nil)
        }
        cameFromBackground = true
    }

    @ObservationIgnored private var cameFromBackground = false

    /// "Not now" holds until the player comes back to the app.
    func appDidBecomeActive() {
        if cameFromBackground, interrupted, screen == .workout || screen == .halftime { askToResume = true }
        cameFromBackground = false
    }

    /// Hands the finished session to WatchConnectivity; only then is the journal dropped.
    private func complete(_ finished: SessionRecord, keepJournal: Bool = false) {
        flushTask?.cancel()
        flushTask = nil
        let record = PitchMemory.preselected(finished, among: pitches)
        finishedRecord = record
        // A session the phone has not confirmed may hold a better value than the records it sent.
        let upToDate = !sync.hasUnconfirmedSessions && journal.setAsideFiles.isEmpty
        finishedPraise = upToDate ? praise(for: record, bests: latestSettings?.footballBests) : nil
        screen = .finished
        sendFailed = false
        notStored = false
        do {
            try sync.send(record)
            if keepJournal {
                journalKeptFor = record.id
            } else {
                journal.remove()
            }
            sendSetAsideJournals()
        } catch {
            sendFailed = true
            if journalBroken { rewriteJournal() }
            notStored = journalBroken
            unsentJournalFor = journalBroken ? nil : record.id
            errorMessage = journalBroken ? RecordingNoticeStrings.current.notSaved
                : String(localized: "The session is kept on the watch and will be sent next time.")
        }
    }

    /// The player freed up space.
    func retrySave() {
        guard notStored, let record = finishedRecord else { return }
        errorMessage = nil
        complete(record, keepJournal: savedOnLowBattery)
    }

    private func praise(for record: SessionRecord, bests: FootballBests?) -> SavedSummary.Praise? {
        let movement = analysis(of: record).report.movement
        return SavedSummary.praise(topSpeed: movement.sustainedTopSpeed ?? movement.topSpeed,
                                   longestSprintMeters: movement.sprints.map(\.meters).max() ?? 0, bests: bests)
    }

    /// Sessions whose journal was set aside because the outbox could not take them: tried again at
    /// launch and whenever a send works.
    private func sendSetAsideJournals() {
        for file in journal.setAsideFiles {
            guard let data = try? Data(contentsOf: file) else { continue }
            if let record = SessionJournal.finishedRecord(data) {
                guard (try? sync.send(PitchMemory.preselected(record, among: pitches))) != nil else { return }
            }
            try? FileManager.default.removeItem(at: file)
        }
    }

    /// The saved pitch the finished session was recognized on.
    var finishedPitchName: String? {
        finishedRecord?.details.pitchID.flatMap { id in pitches.first { $0.id == id }?.name }
    }

    func done() {
        recorder = nil
        finishedRecord = nil
        finishedPraise = nil
        transferDone = false
        errorMessage = nil
        savedOnLowBattery = false
        interrupted = false
        sendFailed = false
        notStored = false
        screen = .start
        if let latestSettings {
            useSettings(latestSettings)
        }
    }

    // MARK: Marking a pitch

    func startMarking() {
        marking = PitchMarking()
        markedPitch = nil
        markedResultLine = nil
        screen = .pitchMarking
        guard !demo else { demoWalkToCorner(); return }
        locations.requestAuthorization()
        locations.start(background: false)
    }

    func markCorner() {
        marking?.markCorner()
        if demo { demoWalkToCorner() }
        guard let marking, marking.isComplete else { return }
        let day = Format.dayMonth(Date())
        let name = String(localized: "Pitch \(day)")
        markedPitch = marking.calibration(name: name)
        markedResultLine = markedPitch == nil ? nil : marking.resultLine()
        if !demo {
            locations.stop()
            if let markedPitch {
                sync.sendPitch(markedPitch)
            }
        }
        if markedPitch == nil {
            errorMessage = String(localized: "The corners do not form a pitch. Try again.")
        }
    }

    func closeMarking() {
        if !demo, marking?.isComplete == false {
            locations.stop()
        }
        marking = nil
        markedPitch = nil
        markedResultLine = nil
        errorMessage = nil
        screen = .start
    }

    // MARK: Samples

    private func addHeartRate(_ bpm: Double, at date: Date) {
        guard recorder?.isRecording == true else { return }
        if let last = lastStrapSample, date.timeIntervalSince(last) < 3 { return }
        let sample = HeartRateSample(time: date.timeIntervalSince(startDate), bpm: bpm)
        recorder?.add(heartRate: sample)
        buffer.add(heartRate: sample)
    }

    private func addLocations(_ fixes: [CLLocation]) {
        if marking != nil {
            for fix in fixes {
                marking?.add(LocationSample(
                    time: 0,
                    coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                    horizontalAccuracy: fix.horizontalAccuracy
                ))
            }
            return
        }
        guard recorder?.isRecording == true else { return }
        for fix in fixes where fix.horizontalAccuracy >= 0 {
            let sample = LocationSample(
                time: fix.timestamp.timeIntervalSince(startDate),
                coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                horizontalAccuracy: fix.horizontalAccuracy,
                receiverSpeed: fix.speed, receiverSpeedAccuracy: fix.speedAccuracy,
                receiverCourse: fix.course, receiverCourseAccuracy: fix.courseAccuracy
            )
            recorder?.add(location: sample)
            buffer.add(location: sample)
        }
        health.addRoute(fixes, since: startDate)
    }

    // MARK: Demo mode for the simulator and CI screenshots

    /// No GPS in the demo: the fixes of the next corner flag arrive at once, so marking can be tapped through.
    private func demoWalkToCorner() {
        guard let marking, !marking.isComplete else { return }
        let corner = DemoData.pitch.corners[marking.nextCornerIndex]
        for _ in 0..<marking.current.requiredFixes {
            self.marking?.add(LocationSample(time: 0, coordinate: corner, horizontalAccuracy: 4))
        }
    }

    private func setUpDemo(screen name: String?) {
        let record = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_870_800), effort: 7, seed: 18)
        let cut: Double = ["halftime", "breakprompt", "halftimetips", "halftimenow"].contains(name ?? "") ? 2700 : 1421
        var recorder = SessionRecorder(
            kind: .match, startDate: record.startDate, plannedPeriods: 2, plannedPeriodMinutes: 45, capabilities: capabilities
        )
        recorder.start(at: 0)
        for sample in record.locations where sample.time < cut {
            recorder.add(location: sample)
        }
        for sample in record.heartRates where sample.time < cut {
            recorder.add(heartRate: sample)
        }
        kind = .match
        frozenTime = cut
        pitches = DemoData.pitches.map(WatchPitch.init)
        switch name {
        case "setup":
            screen = .setup
        case "referee":
            screen = .refereeNotice
        case "live", "zones", "controls":
            recorder.add(strongKicks: [212, 640, 1_105])
            self.recorder = recorder
            page = name == "zones" ? .zones : name == "controls" ? .controls : .metrics
            screen = .workout
        case "livenotice":
            self.recorder = recorder
            gps = .off
            screen = .workout
        case "notsaved":
            finishedRecord = record
            sendFailed = true
            notStored = true
            errorMessage = RecordingNoticeStrings.current.notSaved
            screen = .finished
        case "liveoff", "controlsoff":
            recorder.pause(at: cut)
            self.recorder = recorder
            page = name == "controlsoff" ? .controls : .metrics
            screen = .workout
        case "halftime":
            recorder.endPeriod(at: cut)
            self.recorder = recorder
            screen = .halftime
        case "finished", "batterysaved":
            finishedRecord = record
            savedOnLowBattery = name == "batterysaved"
            finishedPraise = praise(for: record, bests: FootballBests(topSpeed: 1))
            screen = .finished
        case "effort":
            finishedRecord = record
            effort = 7
            effortEstimate = 7
            screen = .effort
        case "halftimetips", "halftimenow":
            var settings = WatchSettings(maxHeartRate: maxHeartRate, halfMinutes: halfMinutes)
            settings.halfTimeTips = true
            phoneSettings = settings
            recorder.endPeriod(at: cut)
            self.recorder = recorder
            halftimeBegan = name == "halftimenow" ? cut - 450 : cut - 90
            screen = .halftime
        case "breakprompt":
            self.recorder = recorder
            page = .metrics
            screen = .workout
            breakSuggestion = .halfTime(since: cut - 8 * 60)
        case "strap":
            strapStatus = .searching
            strapCandidates = [
                StrapConnection.Candidate(id: UUID(), name: "Polar H10 A1B2C3"),
                StrapConnection.Candidate(id: UUID(), name: "HRM-Pro"),
            ]
            screen = .strap
        case "pitch":
            var marking = PitchMarking()
            for corner in DemoData.pitch.corners.prefix(2) {
                for _ in 0..<5 {
                    marking.add(LocationSample(time: 0, coordinate: corner, horizontalAccuracy: 4))
                }
                marking.markCorner()
            }
            for _ in 0..<3 {
                marking.add(LocationSample(time: 0, coordinate: DemoData.pitch.corners[2], horizontalAccuracy: 5))
            }
            self.marking = marking
            screen = .pitchMarking
        case "pitchstart":
            marking = PitchMarking()
            screen = .pitchMarking
        case "pitchdone":
            let projection = LocalProjection(origin: DemoData.pitch.corners[0])
            let offsets = [(1.5, -1.0), (-1.0, 1.5), (1.0, 1.0), (-1.5, -1.0)]
            var marking = PitchMarking()
            for (corner, offset) in zip(DemoData.pitch.corners, offsets) {
                let point = projection.meters(corner)
                let marked = projection.coordinate(x: point.x + offset.0, y: point.y + offset.1)
                for _ in 0..<5 {
                    marking.add(LocationSample(time: 0, coordinate: marked, horizontalAccuracy: 4))
                }
                marking.markCorner()
            }
            self.marking = marking
            markedPitch = marking.calibration(name: DemoData.pitch.name)
            markedResultLine = marking.resultLine()
            screen = .pitchMarking
        case "startmatch":
            // As from a phone in English: the tile words it in the watch's language.
            upcomingMatches = [WatchMatch(kickoff: Date().addingTimeInterval(40 * 60), label: "vs FK Dubina",
                                          opponent: "FK Dubina", isHome: true)]
            screen = .start
        default:
            screen = .start
        }
    }
}
