import Foundation

public enum SessionStoreError: Error, Equatable {
    case notFound(UUID)
}

/// Where the phone keeps sessions: full records plus a summary index for fast lists.
public protocol SessionStore: AnyObject {
    func summaries() throws -> [SessionSummary]
    func record(_ id: UUID) throws -> SessionRecord
    func save(_ record: SessionRecord, summary: SessionSummary) throws
    func delete(_ id: UUID) throws
}

public final class InMemorySessionStore: SessionStore {
    private var records: [UUID: SessionRecord] = [:]
    private var index: [UUID: SessionSummary] = [:]

    public init() {}

    public func summaries() throws -> [SessionSummary] {
        index.values.sorted { $0.startDate > $1.startDate }
    }

    public func record(_ id: UUID) throws -> SessionRecord {
        guard let record = records[id] else { throw SessionStoreError.notFound(id) }
        return record
    }

    public func save(_ record: SessionRecord, summary: SessionSummary) throws {
        records[record.id] = record
        index[record.id] = summary
    }

    public func delete(_ id: UUID) throws {
        records[id] = nil
        index[id] = nil
    }
}

/// One JSON file per session plus `index.json`, inside `directory`.
public final class FileSessionStore: SessionStore {
    public let directory: URL
    private let fileManager = FileManager.default

    public init(directory: URL) throws {
        self.directory = directory
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private var indexURL: URL { directory.appendingPathComponent("index.json") }

    private func recordURL(_ id: UUID) -> URL {
        directory.appendingPathComponent("\(id.uuidString).json")
    }

    public func summaries() throws -> [SessionSummary] {
        guard fileManager.fileExists(atPath: indexURL.path) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode([SessionSummary].self, from: Data(contentsOf: indexURL))
            .sorted { $0.startDate > $1.startDate }
    }

    public func record(_ id: UUID) throws -> SessionRecord {
        let url = recordURL(id)
        guard fileManager.fileExists(atPath: url.path) else { throw SessionStoreError.notFound(id) }
        return try SessionCodec.decode(Data(contentsOf: url))
    }

    public func save(_ record: SessionRecord, summary: SessionSummary) throws {
        try SessionCodec.encode(record).write(to: recordURL(record.id), options: .atomic)
        var all = try summaries().filter { $0.id != record.id }
        all.append(summary)
        try writeIndex(all)
    }

    public func delete(_ id: UUID) throws {
        let url = recordURL(id)
        if fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
        try writeIndex(summaries().filter { $0.id != id })
    }

    private func writeIndex(_ summaries: [SessionSummary]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(summaries).write(to: indexURL, options: .atomic)
    }
}

/// Ties the store to analysis: everything the phone does with sessions goes through here.
public final class SessionLibrary {
    public let store: SessionStore
    private let calendar: Calendar

    public init(store: SessionStore, calendar: Calendar = Calendar(identifier: .gregorian)) {
        self.store = store
        self.calendar = calendar
    }

    public func summaries() throws -> [SessionSummary] {
        try store.summaries()
    }

    /// Resting heart rate for heart-rate-reserve zones; the app sets it once Health data is in.
    public var restingHeartRate: Double?
    /// Top speeds of the phone's video sprint tests; they join the MSS under `VideoSprintMSSRule`.
    public var guidedSprintSpeeds: [GuidedSprintSpeed] = []

    /// `settings` give the age estimate a measured maximum heart rate is checked against. The
    /// personal speed zones use the robust MSS and MAS of `PersonalSpeeds`.
    public func context(now: Date, settings: AppSettings? = nil, excluding id: UUID? = nil) throws -> AnalysisContext {
        let year = calendar.component(.year, from: now)
        let others = try store.summaries().filter { $0.id != id }
        let profile = PlayerProfile(others, now: now, ageEstimate: settings?.estimatedMaxHeartRate(currentYear: year))
        let speeds = PersonalSpeeds(summaries: others, now: now, guidedSprints: guidedSprintSpeeds)
        return AnalysisContext(
            currentYear: year,
            personalTopSpeedKmh: speeds.calibratedMSSKmh,
            measuredMaxHeartRate: profile.maxHeartRate,
            aerobicSpeedKmh: speeds.masKmh,
            restingHeartRate: restingHeartRate
        )
    }

    /// Takes a session as it arrives from the watch. The watch sends again until it sees the
    /// phone's confirmation, so a known session keeps the details the player entered since,
    /// and the halves if the player split it afterwards.
    @discardableResult
    public func ingest(_ data: Data, settings: AppSettings, now: Date) throws -> SessionSummary {
        var record = try SessionCodec.decode(data)
        if let saved = try? store.record(record.id) {
            record.details = saved.details
            record.intervals = saved.intervals
        }
        return try save(record, settings: settings, now: now)
    }

    @discardableResult
    public func save(_ record: SessionRecord, settings: AppSettings, now: Date) throws -> SessionSummary {
        let summary = try SessionSummary(record: record, analysis: analyze(record, settings: settings, now: now))
        try store.save(record, summary: summary)
        return summary
    }

    /// The session's own summary stays out of its context, so its own top speed and heart rate never
    /// move its own zones: the numbers are the same when it arrives, is opened, edited or reindexed.
    public func analyze(_ record: SessionRecord, settings: AppSettings, now: Date) throws -> SessionAnalysis {
        try SessionAnalysis(record: record, settings: settings, context: context(now: now, settings: settings, excluding: record.id))
    }

    public func open(_ id: UUID, settings: AppSettings, now: Date) throws -> (SessionRecord, SessionAnalysis) {
        let record = try store.record(id)
        return (record, try analyze(record, settings: settings, now: now))
    }

    @discardableResult
    public func updateDetails(_ id: UUID, details: SessionDetails, settings: AppSettings, now: Date) throws -> SessionSummary {
        var record = try store.record(id)
        record.details = details
        return try save(record, settings: settings, now: now)
    }

    public func delete(_ id: UUID) throws {
        try store.delete(id)
    }

    /// Recomputes every summary, after the settings that analysis depends on change.
    public func reindex(settings: AppSettings, now: Date) throws {
        for summary in try store.summaries() {
            try save(store.record(summary.id), settings: settings, now: now)
        }
    }

    /// Recomputes the summaries once after an update changed what the analysis stores, so old
    /// and new sessions are counted the same way. Returns whether it did.
    @discardableResult
    public func reindexIfOutdated(settings: AppSettings, now: Date) throws -> Bool {
        guard try store.summaries().contains(where: {
            ($0.analysisVersion ?? 0) < SessionSummary.currentAnalysisVersion || $0.needsHeartRateProfile || $0.pitchLink == nil
        }) else {
            return false
        }
        try reindex(settings: settings, now: now)
        return true
    }
}
