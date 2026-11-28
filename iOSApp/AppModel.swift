import AppCore
import Foundation
import HealthKit
import Observation
import WatchConnectivity

enum Route: Hashable {
    case summary(UUID)
    case pitch(UUID)
    case sprints(UUID)
    case details(UUID)
    case compare(UUID)
    case records
    case speedZones
    case heartRate
    case pitches
}

enum AppTab: Hashable {
    case sessions, trends, settings
}

/// App state for the iPhone: settings, the session library and navigation.
@MainActor
@Observable
final class AppModel {
    private(set) var settings: AppSettings
    private(set) var summaries: [SessionSummary] = []
    var tab: AppTab = .sessions
    var sessionsPath: [Route] = []
    var trendsPath: [Route] = []
    var settingsPath: [Route] = []
    var errorMessage: String?
    let demo: Bool

    @ObservationIgnored let library: SessionLibrary
    @ObservationIgnored private let receiver = WatchReceiver()
    @ObservationIgnored private var cache: [UUID: (SessionRecord, SessionAnalysis)] = [:]
    @ObservationIgnored private let defaults = UserDefaults.standard
    private static let settingsKey = "settings"

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        demo = arguments.contains("-demo")
        let screen = arguments.firstIndex(of: "-screen").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil }

        if demo {
            library = SessionLibrary(store: InMemorySessionStore())
            var settings = AppSettings()
            settings.onboardingDone = screen != "welcome"
            settings.birthYear = 1992
            settings.position = .midfielder
            settings.foot = .right
            settings.pitches = [DemoData.pitch]
            self.settings = settings
            if screen != "empty" {
                let now = Date()
                for record in DemoData.library(now: now) {
                    try? library.save(record, settings: settings, now: now)
                }
            }
        } else {
            library = SessionLibrary(store: Self.makeStore())
            settings = Self.loadSettings(UserDefaults.standard)
        }
        reload()
        open(screen: screen)

        receiver.onSessionData = { [weak self] data in
            Task { @MainActor in self?.ingest(data) }
        }
        receiver.onPitch = { [weak self] pitch in
            Task { @MainActor in
                self?.update { settings in
                    settings.pitches.removeAll { $0.id == pitch.id }
                    settings.pitches.append(pitch)
                }
            }
        }
        receiver.watchSettings = WatchSettings(settings: settings, maxHeartRate: currentMaxHeartRate)
        receiver.activate()
    }

    private static func makeStore() -> SessionStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        do {
            return try FileSessionStore(directory: base.appendingPathComponent("Sessions", isDirectory: true))
        } catch {
            return InMemorySessionStore()
        }
    }

    private static func loadSettings(_ defaults: UserDefaults) -> AppSettings {
        guard let data = defaults.data(forKey: settingsKey),
              let settings = try? JSONDecoder().decode(AppSettings.self, from: data) else { return AppSettings() }
        return settings
    }

    // MARK: Sessions

    func reload() {
        summaries = (try? library.summaries()) ?? []
    }

    func ingest(_ data: Data) {
        do {
            try library.ingest(data, settings: settings, now: Date())
            reload()
        } catch {
            errorMessage = "A session from the watch could not be read."
        }
    }

    func summary(_ id: UUID) -> SessionSummary? {
        summaries.first { $0.id == id }
    }

    func session(_ id: UUID) -> (record: SessionRecord, analysis: SessionAnalysis)? {
        if let cached = cache[id] { return cached }
        guard let opened = try? library.open(id, settings: settings, now: Date()) else { return nil }
        cache[id] = opened
        return opened
    }

    func updateDetails(_ id: UUID, details: SessionDetails) {
        do {
            try library.updateDetails(id, details: details, settings: settings, now: Date())
            cache[id] = nil
            reload()
        } catch {
            errorMessage = "The details could not be saved."
        }
    }

    func delete(_ id: UUID) {
        try? library.delete(id)
        cache[id] = nil
        sessionsPath.removeAll()
        reload()
    }

    func deleteAll() {
        for summary in summaries {
            try? library.delete(summary.id)
        }
        cache.removeAll()
        reload()
    }

    /// The latest earlier session of the same kind, the default to compare with.
    func comparable(to id: UUID) -> SessionSummary? {
        guard let current = summary(id) else { return nil }
        return summaries.first { $0.id != id && $0.kind == current.kind && $0.startDate < current.startDate }
            ?? summaries.first { $0.id != id }
    }

    var records: [PersonalRecord] {
        Trends.records(summaries)
    }

    func weekly(weeks: Int, value: (SessionSummary) -> Double?) -> [WeekTotal] {
        Trends.weekly(summaries, weeks: weeks, now: Date(), value: value)
    }

    var personalTopSpeedKmh: Double? {
        PlayerProfile(summaries).topSpeedKmh
    }

    var measuredMaxHeartRate: Double? {
        PlayerProfile(summaries).maxHeartRate
    }

    var currentMaxHeartRate: Double {
        settings.maxHeartRate(currentYear: Calendar.current.component(.year, from: Date()), measured: measuredMaxHeartRate)
    }

    /// The full recording as a file to share, e.g. for testers sending their sessions for analysis.
    func exportFile(_ id: UUID) -> URL? {
        guard let record = try? library.store.record(id), let data = try? SessionCodec.encode(record) else { return nil }
        let day = record.startDate.formatted(.iso8601.year().month().day())
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("FootballBuddy-\(day)-\(record.kind.rawValue)-\(record.id.uuidString.prefix(8)).json")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    func csvExport() -> String {
        let formatter = ISO8601DateFormatter()
        var lines = ["date,kind,name,minutes,distance_km,high_speed_km,sprints,top_speed_kmh,avg_hr,effort,load"]
        for s in summaries {
            let fields: [String] = [
                formatter.string(from: s.startDate), s.kind.rawValue, "\"\(s.name.replacingOccurrences(of: "\"", with: "\"\""))\"",
                String(format: "%.0f", s.activeSeconds / 60), String(format: "%.2f", s.meters / 1000),
                String(format: "%.2f", s.highSpeedMeters / 1000), "\(s.sprints)", String(format: "%.1f", s.topSpeed * 3.6),
                s.averageHeartRate.map { String(format: "%.0f", $0) } ?? "", s.effort.map(String.init) ?? "",
                s.load.map { String(format: "%.0f", $0) } ?? "",
            ]
            lines.append(fields.joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: Settings

    func update(_ change: (inout AppSettings) -> Void) {
        var next = settings
        change(&next)
        guard next != settings else { return }
        settings = next
        if !demo, let data = try? JSONEncoder().encode(next) {
            defaults.set(data, forKey: Self.settingsKey)
        }
        try? library.reindex(settings: next, now: Date())
        cache.removeAll()
        reload()
        receiver.watchSettings = WatchSettings(settings: next, maxHeartRate: currentMaxHeartRate)
    }

    var watchStatus: (paired: Bool, installed: Bool) {
        (receiver.isPaired, receiver.isWatchAppInstalled)
    }

    func requestHealthAccess() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let read: Set<HKObjectType> = [
            HKObjectType.workoutType(),
            HKQuantityType(.heartRate),
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.heartRateVariabilitySDNN),
            HKCategoryType(.sleepAnalysis),
        ]
        let store = HKHealthStore()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            store.requestAuthorization(toShare: nil, read: read) { _, _ in continuation.resume() }
        }
    }

    // MARK: Deep links for the simulator and CI screenshots

    private func open(screen: String?) {
        let latest = summaries.first?.id
        switch screen {
        case "trends": tab = .trends
        case "records": tab = .trends; trendsPath = [.records]
        case "settings": tab = .settings
        case "speedzones": tab = .settings; settingsPath = [.speedZones]
        case "heartrate": tab = .settings; settingsPath = [.heartRate]
        case "pitches": tab = .settings; settingsPath = [.pitches]
        case "summary": if let latest { sessionsPath = [.summary(latest)] }
        case "pitch": if let latest { sessionsPath = [.summary(latest), .pitch(latest)] }
        case "sprints": if let latest { sessionsPath = [.summary(latest), .sprints(latest)] }
        case "details": if let latest { sessionsPath = [.summary(latest), .details(latest)] }
        case "compare": if let latest { sessionsPath = [.summary(latest), .compare(latest)] }
        default: break
        }
    }
}

/// Receives finished sessions from the watch.
final class WatchReceiver: NSObject, WCSessionDelegate {
    var onSessionData: ((Data) -> Void)?
    var onPitch: ((PitchCalibration) -> Void)?

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        if let pitch = PitchMarking.pitch(fromUserInfo: userInfo) {
            onPitch?(pitch)
        }
    }

    /// Kept as application context, so the watch gets the latest value whenever it connects.
    var watchSettings: WatchSettings? {
        didSet { pushSettings() }
    }

    private func pushSettings() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              WCSession.default.isPaired, let context = try? watchSettings?.context() else { return }
        try? WCSession.default.updateApplicationContext(context)
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    var isPaired: Bool {
        WCSession.isSupported() && WCSession.default.activationState == .activated && WCSession.default.isPaired
    }

    var isWatchAppInstalled: Bool {
        isPaired && WCSession.default.isWatchAppInstalled
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        pushSettings()
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    /// The file is deleted when this returns, so it is read here.
    func session(_ session: WCSession, didReceive file: WCSessionFile) {
        guard let data = try? Data(contentsOf: file.fileURL) else { return }
        onSessionData?(data)
    }
}
