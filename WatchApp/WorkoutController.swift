import AppCore
import CoreLocation
import Foundation
import Observation

enum WatchScreen: Equatable {
    case start, setup, workout, halftime, finished, pitchMarking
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
    var finishedRecord: SessionRecord?
    var transferDone = false
    var marking: PitchMarking?
    var markedPitch: PitchCalibration?
    private(set) var recorder: SessionRecorder?
    let capabilities: DeviceCapabilities
    /// Sent by the phone; until it arrives, zones use the app default.
    var maxHeartRate = AppSettings.fallbackMaxHeartRate

    @ObservationIgnored private var startDate = Date()
    @ObservationIgnored private var frozenTime: Double?
    @ObservationIgnored private let demo: Bool
    @ObservationIgnored private let health = HealthWorkout()
    @ObservationIgnored private let locations = LocationFeed()
    @ObservationIgnored private let sync = PhoneSync()

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        capabilities = HardwareProbe.current()
        demo = arguments.contains("-demo")
        if demo {
            setUpDemo(screen: arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil })
            return
        }
        sync.onTransferFinished = { [weak self] success in
            Task { @MainActor in self?.transferDone = success }
        }
        sync.onSettings = { [weak self] settings in
            Task { @MainActor in
                self?.maxHeartRate = settings.maxHeartRate
                self?.halfMinutes = settings.halfMinutes
            }
        }
        sync.activate()
        health.onHeartRate = { [weak self] bpm, date in
            Task { @MainActor in self?.addHeartRate(bpm, at: date) }
        }
        locations.onLocations = { [weak self] fixes in
            Task { @MainActor in self?.addLocations(fixes) }
        }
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
        guard kind == .match else { return "Training" }
        switch recorder?.currentPeriod ?? 0 {
        case 0: return "1st half"
        case 1: return "2nd half"
        case let p: return "Period \(p + 1)"
        }
    }

    var hasNextHalf: Bool {
        kind == .match && (recorder?.currentPeriod ?? 0) + 1 < halves
    }

    var heartRateZones: ZoneScale {
        .heartRate(maxHeartRate: maxHeartRate)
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

    func analysis(of record: SessionRecord) -> SessionAnalysis {
        var settings = AppSettings()
        settings.maxHeartRateSource = .custom(maxHeartRate)
        let year = Calendar.current.component(.year, from: Date())
        return SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: year))
    }

    // MARK: Actions

    func choose(_ kind: SessionKind) {
        self.kind = kind
        if kind == .match {
            screen = .setup
        } else {
            begin()
        }
    }

    func begin() {
        let start = Date()
        startDate = start
        frozenTime = nil
        var recorder = SessionRecorder(
            kind: kind,
            startDate: start,
            plannedPeriods: kind == .match ? halves : 1,
            plannedPeriodMinutes: kind == .match ? halfMinutes : nil,
            capabilities: capabilities
        )
        recorder.start(at: 0)
        self.recorder = recorder
        page = .metrics
        screen = .workout
        guard !demo else { return }
        locations.requestAuthorization()
        locations.start()
        Task {
            do {
                try await health.requestAuthorization()
                try await health.start(at: start)
            } catch {
                errorMessage = "Heart rate is off: Health access was not granted."
            }
        }
    }

    func togglePause() {
        let now = time(at: Date())
        if isPaused {
            recorder?.resume(at: now)
            health.resume()
        } else {
            recorder?.pause(at: now)
            health.pause()
        }
    }

    func halftime() {
        recorder?.endPeriod(at: time(at: Date()))
        health.pause()
        screen = .halftime
    }

    func startNextHalf() {
        recorder?.startNextPeriod(at: time(at: Date()))
        health.resume()
        page = .metrics
        screen = .workout
    }

    func mark(_ kind: MarkKind) {
        recorder?.mark(kind, at: time(at: Date()))
    }

    func end() {
        guard var recorder, let record = recorder.finish(at: time(at: Date())) else { return }
        self.recorder = recorder
        finishedRecord = record
        screen = .finished
        guard !demo else { return }
        locations.stop()
        Task { await health.finish(at: Date()) }
        do {
            try sync.send(record)
        } catch {
            errorMessage = "The session could not be saved for the phone."
        }
    }

    func done() {
        recorder = nil
        finishedRecord = nil
        transferDone = false
        errorMessage = nil
        screen = .start
    }

    // MARK: Marking a pitch

    func startMarking() {
        marking = PitchMarking()
        markedPitch = nil
        screen = .pitchMarking
        guard !demo else { return }
        locations.requestAuthorization()
        locations.start()
    }

    func markCorner() {
        marking?.markCorner()
        guard let marking, marking.isComplete else { return }
        let name = "Pitch " + Date().formatted(.dateTime.day().month(.abbreviated))
        markedPitch = marking.calibration(name: name)
        if !demo {
            locations.stop()
            if let markedPitch {
                sync.sendPitch(markedPitch)
            }
        }
        if markedPitch == nil {
            errorMessage = "The corners do not form a pitch. Try again."
        }
    }

    func closeMarking() {
        if !demo, marking?.isComplete == false {
            locations.stop()
        }
        marking = nil
        markedPitch = nil
        errorMessage = nil
        screen = .start
    }

    // MARK: Samples

    private func addHeartRate(_ bpm: Double, at date: Date) {
        recorder?.add(heartRate: HeartRateSample(time: date.timeIntervalSince(startDate), bpm: bpm))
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
            recorder?.add(location: LocationSample(
                time: fix.timestamp.timeIntervalSince(startDate),
                coordinate: GeoCoordinate(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude),
                horizontalAccuracy: fix.horizontalAccuracy
            ))
        }
        health.addRoute(fixes)
    }

    // MARK: Demo mode for the simulator and CI screenshots

    private func setUpDemo(screen name: String?) {
        let record = DemoData.session(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_870_800), effort: 7, seed: 18)
        let cut: Double = name == "halftime" ? 2700 : 1421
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
        switch name {
        case "setup":
            screen = .setup
        case "live", "zones", "controls":
            self.recorder = recorder
            page = name == "zones" ? .zones : name == "controls" ? .controls : .metrics
            screen = .workout
        case "halftime":
            recorder.endPeriod(at: cut)
            self.recorder = recorder
            screen = .halftime
        case "finished":
            finishedRecord = record
            screen = .finished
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
        default:
            screen = .start
        }
    }
}
