import Foundation

public enum SessionStoreError: Error, Equatable {
    case notFound(UUID)
}

/// A session that was read but could not be written, e.g. with the disk full.
public struct SessionNotSaved: Error {
    public let underlying: Error
}

/// A stored session's bytes and how to decode them. `decode()` runs on any thread: the reindex and the automatic
/// iCloud backup decode off the main actor while the store stays on it (docs/PERFORMANCE.md, T1 and V5).
public struct StoredRecord: Sendable {
    public let id: UUID
    private let load: @Sendable () throws -> SessionRecord

    public init(id: UUID, load: @escaping @Sendable () throws -> SessionRecord) {
        self.id = id
        self.load = load
    }

    /// A record already in memory.
    public init(_ record: SessionRecord) {
        id = record.id
        load = { record }
    }

    public func decode() throws -> SessionRecord {
        try load()
    }
}

/// Where the phone keeps sessions: full records plus a summary index for fast lists.
public protocol SessionStore: AnyObject {
    func summaries() throws -> [SessionSummary]
    /// The id of every stored session, those whose summary no longer decodes included (a backup must not leave them out).
    func storedIDs() throws -> [UUID]
    func record(_ id: UUID) throws -> SessionRecord
    /// The record's bytes, read now and decoded later wherever the caller decides.
    func storedRecord(_ id: UUID) throws -> StoredRecord
    /// When the stored row last changed, or `nil` where the store does not know. A row that cannot be read is
    /// remembered by id and this stamp (`UnreadableRow`).
    func rowStamp(_ id: UUID) throws -> Date?
    func save(_ record: SessionRecord, summary: SessionSummary) throws
    /// A new summary for a stored session whose record stays as it is (a reindex); the record is not written again.
    func saveSummary(_ summary: SessionSummary) throws
    func delete(_ id: UUID) throws
}

extension SessionStore {
    public func storedIDs() throws -> [UUID] {
        try summaries().map(\.id)
    }

    public func storedRecord(_ id: UUID) throws -> StoredRecord {
        StoredRecord(try record(id))
    }

    public func saveSummary(_ summary: SessionSummary) throws {
        try save(record(summary.id), summary: summary)
    }

    public func rowStamp(_ id: UUID) throws -> Date? { nil }
}

extension SessionReindex {
    /// What a run of `.all` requested during a restore owes, to keep before the restore ends: the sessions owed
    /// already, those stored now and the records the restore has not saved yet (`makeReindex` ignores ids not stored
    /// when it starts). A kill before the restore ends then leaves none of them on the old settings.
    public static func owedDuringRestore(pending: Set<UUID>, stored: [UUID], restore: SessionRestore?) -> [UUID] {
        Array(pending.union(stored).union(restore?.remainingIDs ?? []))
    }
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

    public func saveSummary(_ summary: SessionSummary) throws {
        guard records[summary.id] != nil else { throw SessionStoreError.notFound(summary.id) }
        index[summary.id] = summary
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

    public func rowStamp(_ id: UUID) throws -> Date? {
        try fileManager.attributesOfItem(atPath: recordURL(id).path)[.modificationDate] as? Date
    }

    public func record(_ id: UUID) throws -> SessionRecord {
        let url = recordURL(id)
        guard fileManager.fileExists(atPath: url.path) else { throw SessionStoreError.notFound(id) }
        return try SessionCodec.decode(Data(contentsOf: url))
    }

    public func storedRecord(_ id: UUID) throws -> StoredRecord {
        let url = recordURL(id)
        guard fileManager.fileExists(atPath: url.path) else { throw SessionStoreError.notFound(id) }
        let data = try Data(contentsOf: url)
        return StoredRecord(id: id) { try SessionCodec.decode(data) }
    }

    public func save(_ record: SessionRecord, summary: SessionSummary) throws {
        try SessionCodec.encode(record).write(to: recordURL(record.id), options: .atomic)
        var all = try summaries().filter { $0.id != record.id }
        all.append(summary)
        try writeIndex(all)
    }

    public func saveSummary(_ summary: SessionSummary) throws {
        guard fileManager.fileExists(atPath: recordURL(summary.id).path) else { throw SessionStoreError.notFound(summary.id) }
        var all = try summaries().filter { $0.id != summary.id }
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
    /// Counts the saves and deletes made through the library. A reindex step compares it before and after its
    /// analysis: a change means its record or its anchors may be out of date (`SessionReindex.finish`).
    public private(set) var revision = 0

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
        context(now: now, settings: settings, others: try store.summaries().filter { $0.id != id })
    }

    /// The same from summaries the caller already read, without decoding them all again (PERFORMANCE.md V6).
    public func context(now: Date, settings: AppSettings? = nil, summaries: [SessionSummary]) -> AnalysisContext {
        context(now: now, settings: settings, others: summaries)
    }

    private func context(now: Date, settings: AppSettings?, others: [SessionSummary]) -> AnalysisContext {
        Self.context(now: now, settings: settings, others: others, calendar: calendar, guidedSprints: guidedSprintSpeeds,
                     restingHeartRate: restingHeartRate)
    }

    /// The anchors from `others`: the same for the library's own calls and for a reindex step off the main actor.
    static func context(now: Date, settings: AppSettings?, others: [SessionSummary], calendar: Calendar,
                        guidedSprints: [GuidedSprintSpeed], restingHeartRate: Double?) -> AnalysisContext {
        let year = calendar.component(.year, from: now)
        let profile = PlayerProfile(others, now: now, ageEstimate: settings?.estimatedMaxHeartRate(currentYear: year))
        let speeds = PersonalSpeeds(summaries: others, now: now, guidedSprints: guidedSprints)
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
    /// the halves if the player split it afterwards, the edit of the time on the pitch and the kind chosen in Details
    /// (decision Z16).
    @discardableResult
    public func ingest(_ data: Data, settings: AppSettings, now: Date) throws -> SessionSummary {
        var record = try SessionCodec.decode(data)
        if let saved = try? store.record(record.id) {
            record.details = saved.details
            record.intervals = saved.intervals
            record.watchIntervals = saved.watchIntervals
            record.kind = saved.kind
        }
        do {
            return try save(record, settings: settings, now: now)
        } catch {
            throw SessionNotSaved(underlying: error)
        }
    }

    @discardableResult
    public func save(_ record: SessionRecord, settings: AppSettings, now: Date) throws -> SessionSummary {
        defer { revision &+= 1 }
        let summary = try SessionSummary(record: record, analysis: analyze(record, settings: settings, now: now))
        try store.save(record, summary: summary)
        return summary
    }

    /// The session's own summary stays out of its context, so its own top speed and heart rate never
    /// move its own zones. A stored session keeps the anchors it was analysed with (`SessionSummary.context`):
    /// opening it, editing it or the watch sending it again give the numbers its row shows, even after newer
    /// sessions moved the MSS or the maximum heart rate. Only `reindex` moves it to today's anchors.
    /// The resting heart rate is always today's: it only places the reserve zones on the session screen, no
    /// stored number uses it, and Health often delivers it after a session was analysed.
    public func analyze(_ record: SessionRecord, settings: AppSettings, now: Date) throws -> SessionAnalysis {
        try analyze(record, settings: settings, now: now, summaries: try store.summaries())
    }

    private func analyze(_ record: SessionRecord, settings: AppSettings, now: Date,
                         summaries: [SessionSummary]) -> SessionAnalysis {
        Self.analysis(record, summaries: summaries, inputs: inputs(settings: settings, now: now))
    }

    func inputs(settings: AppSettings, now: Date) -> ReindexInputs {
        ReindexInputs(settings: settings, now: now, calendar: calendar, guidedSprints: guidedSprintSpeeds,
                      restingHeartRate: restingHeartRate)
    }

    /// `analyze` from summaries and inputs fixed beforehand: the same for the library's own calls and for a restore
    /// step off the main actor.
    static func analysis(_ record: SessionRecord, summaries: [SessionSummary], inputs: ReindexInputs) -> SessionAnalysis {
        var stored = summaries.first { $0.id == record.id }?.context
        stored?.restingHeartRate = inputs.restingHeartRate
        let context = stored ?? Self.context(now: inputs.now, settings: inputs.settings,
                                             others: summaries.filter { $0.id != record.id }, calendar: inputs.calendar,
                                             guidedSprints: inputs.guidedSprints, restingHeartRate: inputs.restingHeartRate)
        return SessionAnalysis(record: record, settings: inputs.settings, context: context)
    }

    /// Saves records one after another, as `save` would for each, but reads the stored summaries once: the summaries
    /// of the records saved so far join the ones the next record's anchors come from, so every summary is the one a
    /// loop of `save` calls gives (docs/PERFORMANCE.md, backup restore). A record whose save fails is counted in
    /// `failed`; the others are saved. Throws only when the summaries cannot be read.
    public func saveAll(_ records: [SessionRecord], settings: AppSettings, now: Date) throws -> (saved: Int, failed: Int) {
        defer { revision &+= 1 }
        var summaries = try store.summaries()
        var saved = 0
        var failed = 0
        for record in records {
            do {
                let summary = SessionSummary(record: record, analysis: analyze(record, settings: settings, now: now,
                                                                              summaries: summaries))
                try store.save(record, summary: summary)
                summaries.removeAll { $0.id == record.id }
                summaries.append(summary)
                summaries.sort { $0.startDate > $1.startDate }
                saved += 1
            } catch {
                failed += 1
            }
        }
        return (saved, failed)
    }

    public func open(_ id: UUID, settings: AppSettings, now: Date) throws -> (SessionRecord, SessionAnalysis) {
        let record = try store.record(id)
        return (record, try analyze(record, settings: settings, now: now))
    }

    @discardableResult
    public func updateDetails(_ id: UUID, details: SessionDetails, settings: AppSettings, now: Date) throws -> SessionSummary {
        var record = try store.record(id)
        let previousEffort = record.details.effort
        record.details = details
        record.details.stampEffort(previous: previousEffort, now: now)
        return try save(record, settings: settings, now: now)
    }

    /// Saves a session the player added by hand (`ManualSession`).
    @discardableResult
    public func addManual(kind: SessionKind, start: Date, minutes: Int, effort: Int, settings: AppSettings, now: Date,
                          language: AppLanguage = .current) throws -> SessionSummary {
        try save(ManualSession.record(kind: kind, start: start, minutes: minutes, effort: effort, now: now, language: language),
                 settings: settings, now: now)
    }

    /// Moves a session between match and training (decision Z16, 4 Dec 2026) and saves it with `details` in one
    /// write, so its summary and everything read from the summaries (season, per-90 numbers, card, trends, badges,
    /// the comparison) count it as `kind`. A default name ("Match", "Training" in any app language) becomes the new
    /// kind's title in `language`; a name the player or a fixture gave stays. Match-only details stay for a switch back.
    @discardableResult
    public func changeKind(_ id: UUID, to kind: SessionKind, details: SessionDetails, settings: AppSettings, now: Date,
                           language: AppLanguage = .current) throws -> SessionSummary {
        var record = try store.record(id)
        let previousEffort = record.details.effort
        record.details = details
        record.details.stampEffort(previous: previousEffort, now: now)
        if record.kind != kind {
            record.kind = kind
            if FixtureAutofill.isDefaultName(record.details.name) {
                record.details.name = kind.title(in: language)
            }
        }
        return try save(record, settings: settings, now: now)
    }

    public func delete(_ id: UUID) throws {
        defer { revision &+= 1 }
        try store.delete(id)
    }

    /// Recomputes every summary with today's anchors, after the settings that analysis depends on change.
    public func reindex(settings: AppSettings, now: Date) throws {
        try makeReindex(.all, settings: settings, now: now)?.runHere()
    }

    /// Recomputes the outdated summaries (`SessionSummary.isOutdated`) after an update changed what the analysis
    /// stores, so old and new sessions are counted the same way. Returns whether any was.
    @discardableResult
    public func reindexIfOutdated(settings: AppSettings, now: Date) throws -> Bool {
        guard let run = try makeReindex(.outdated, settings: settings, now: now) else { return false }
        try run.runHere()
        return true
    }

    /// A reindex to run in steps (`SessionReindex`), or `nil` when no summary needs one. `carryOver`: sessions a
    /// stopped run still owed, recomputed whatever their version; ids no longer stored are ignored. Reads the
    /// summaries once, and the stored ids for the rows whose summary cannot be read. `ignoring`: rows a run found
    /// unreadable (`SessionReindex.skippedRows`); they stay out until their row changes.
    public func makeReindex(_ scope: ReindexScope, settings: AppSettings, now: Date,
                            carryOver: Set<UUID> = [], ignoring: Set<UnreadableRow> = []) throws -> SessionReindex? {
        let summaries = try store.summaries()
        let readable = Set(summaries.map(\.id))
        // A row whose summary no longer decodes is rebuilt from its record, whatever the scope.
        let unreadable = try store.storedIDs().filter { !readable.contains($0) }
        var ids = summaries.filter { scope == .all || $0.isOutdated || $0.ownBandsDiffer(from: settings.referenceValues)
            || carryOver.contains($0.id) }.map(\.id) + unreadable
        if !ignoring.isEmpty {
            let ignoredIDs = Set(ignoring.map(\.id))
            ids.removeAll { ignoredIDs.contains($0) && ignoring.contains(UnreadableRow(id: $0, stamp: try? store.rowStamp($0))) }
        }
        guard !ids.isEmpty else { return nil }
        return SessionReindex(library: self, pending: ids, current: summaries, inputs: inputs(settings: settings, now: now))
    }

    /// A restored record and its summary, written like `save` does.
    func saveRestored(_ record: SessionRecord, summary: SessionSummary) throws {
        defer { revision &+= 1 }
        try store.save(record, summary: summary)
    }

    /// A restore to run in steps (`SessionRestore`), or `nil` when there is nothing to save. Reads the summaries once.
    /// `carrying`: a restore still running; what it has not saved goes first, a record of `records` with the same id
    /// is the one it already holds, and its counts go on in the new run.
    public func makeRestore(_ records: [SessionRecord], settings: AppSettings, now: Date,
                            carrying previous: SessionRestore? = nil) throws -> SessionRestore? {
        var all = previous?.remaining ?? []
        var seen = Set(all.map(\.id))
        for record in records where seen.insert(record.id).inserted { all.append(record) }
        guard !all.isEmpty || previous != nil else { return nil }
        return SessionRestore(library: self, records: all, current: try store.summaries(),
                              inputs: inputs(settings: settings, now: now),
                              savedBefore: previous?.saved ?? 0, failedBefore: previous?.failed ?? 0)
    }

    /// The restore a kill interrupted, from its file: the records already stored are skipped and count as saved. The
    /// run can be empty (everything was stored); it then only ends and gives the message.
    /// A restore the player started while the file was read takes the file's records through `SessionRestore.adopt`.
    public func resumeRestore(_ file: PendingRestoreFile, settings: AppSettings, now: Date) throws -> SessionRestore {
        let stored = Set(try store.storedIDs())
        let rest = file.records.filter { !stored.contains($0.id) }
        return SessionRestore(library: self, records: rest, current: try store.summaries(),
                              inputs: inputs(settings: settings, now: now),
                              savedBefore: max(0, file.total - rest.count))
    }

    /// A reindex's summary; the record did not change, so only the summary is written.
    func saveReindexed(_ summary: SessionSummary) throws {
        defer { revision &+= 1 }
        try store.saveSummary(summary)
    }
}
