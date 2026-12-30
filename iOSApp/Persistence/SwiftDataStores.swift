import AppCore
import Foundation
import SwiftData

/// Everything the iPhone keeps besides sessions. Lists are saved whole, as AppModel holds them.
protocol AppStateStore: AnyObject {
    /// The last write did not reach the disk; `false` again once a later one does.
    var lastSaveFailed: Bool { get }
    func loadSettings() -> AppSettings?
    func saveSettings(_ settings: AppSettings)
    func loadWellness() -> [WellnessEntry]
    func saveWellness(_ entries: [WellnessEntry])
    func loadMorningHRV() -> [DailyValue]
    func saveMorningHRV(_ values: [DailyValue])
    func loadMorningHeartRate() -> [DailyValue]
    func saveMorningHeartRate(_ values: [DailyValue])
    func loadFixtures() -> [Fixture]
    func saveFixtures(_ fixtures: [Fixture])
    func loadWarmUps() -> [Date]
    func saveWarmUps(_ dates: [Date])
    func loadActivityLog() -> [ActivityLogEntry]
    func saveActivityLog(_ entries: [ActivityLogEntry])
    func loadDismissedHalfTimeSplits() -> [String]
    func saveDismissedHalfTimeSplits(_ ids: [String])
    func loadVideoTests() -> VideoTestLog
    func saveVideoTests(_ log: VideoTestLog)
    func loadGymLog() -> GymLog
    func saveGymLog(_ log: GymLog)
    func loadGuidedRuns() -> GuidedRunLog
    func saveGuidedRuns(_ log: GuidedRunLog)
    /// The gym session in progress; `nil` clears it. Not part of backups.
    func loadGymSession() -> GymSessionState?
    func saveGymSession(_ session: GymSessionState?)
    /// The `<key>-unreadable` copies of values this version could not read; "Delete all" removes them with the values.
    func deleteUnreadableCopies()
}

extension AppStateStore {
    /// The UserDefaults store keeps no copies.
    func deleteUnreadableCopies() {}
    /// UserDefaults reports no failed writes.
    var lastSaveFailed: Bool { false }
}

enum PayloadCoding {
    static func encode<T: Encodable>(_ value: T) throws -> Data { try JSONEncoder().encode(value) }
    static func decode<T: Decodable>(_ type: T.Type, from data: Data?) -> T? {
        data.flatMap { try? JSONDecoder().decode(type, from: $0) }
    }
}

/// The newest row per key; a sync can deliver two rows for the same session, day or fixture.
private func newestPerKey<E, K: Hashable>(_ rows: [E], key: (E) -> K, updated: (E) -> Date) -> (keep: [K: E], extra: [E]) {
    var keep: [K: E] = [:]
    var extra: [E] = []
    for row in rows {
        let k = key(row)
        if let current = keep[k] {
            if updated(row) > updated(current) {
                extra.append(current)
                keep[k] = row
            } else {
                extra.append(row)
            }
        } else {
            keep[k] = row
        }
    }
    return (keep, extra)
}

/// SessionStore over SwiftData, so AppCore's SessionLibrary (analysis, ingest rules) is unchanged.
final class SwiftDataSessionStore: SessionStore {
    private let context: ModelContext
    /// `false` inside the migration, which saves once at the end.
    private let savesImmediately: Bool
    private let status: SaveStatus

    init(context: ModelContext, savesImmediately: Bool = true, status: SaveStatus = SaveStatus()) {
        self.context = context
        self.savesImmediately = savesImmediately
        self.status = status
    }

    private func rows(_ id: UUID) throws -> [SessionEntity] {
        try context.fetch(FetchDescriptor<SessionEntity>(predicate: #Predicate { $0.uuid == id }))
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func summaries() throws -> [SessionSummary] {
        let all = try context.fetch(FetchDescriptor<SessionEntity>())
        return newestPerKey(all, key: \.uuid, updated: \.updatedAt).keep.values
            .compactMap { PayloadCoding.decode(SessionSummary.self, from: $0.summaryData) }
            .sorted { $0.startDate > $1.startDate }
    }

    func storedIDs() throws -> [UUID] {
        let all = try context.fetch(FetchDescriptor<SessionEntity>())
        let ids = newestPerKey(all, key: \.uuid, updated: \.updatedAt).keep
        let unreadable = ids.values.filter { PayloadCoding.decode(SessionSummary.self, from: $0.summaryData) == nil }.count
        if unreadable > 0 { Persistence.log.error("\(unreadable) stored sessions have a summary this version cannot read") }
        return Array(ids.keys)
    }

    func record(_ id: UUID) throws -> SessionRecord {
        try storedRecord(id).decode()
    }

    /// The newest row's bytes; decompressing and decoding them can run off the main actor.
    func storedRecord(_ id: UUID) throws -> StoredRecord {
        guard let data = try rows(id).first?.recordData else { throw SessionStoreError.notFound(id) }
        return StoredRecord(id: id) { try SessionCodec.decode(TransferCompression.decompress(data)) }
    }

    func rowStamp(_ id: UUID) throws -> Date? {
        try rows(id).first?.updatedAt
    }

    func save(_ record: SessionRecord, summary: SessionSummary) throws {
        let existing = try rows(record.id)
        let row = existing.first ?? SessionEntity(uuid: record.id)
        if existing.isEmpty { context.insert(row) }
        existing.dropFirst().forEach { context.delete($0) }
        row.startDate = record.startDate
        row.kindRaw = record.kind.rawValue
        row.summaryData = try PayloadCoding.encode(summary)
        row.recordData = try TransferCompression.compress(SessionCodec.encode(record))
        row.updatedAt = Date()
        if savesImmediately { try status.save(context) }
    }

    /// A reindex's summary on the newest row; the record bytes stay as they are. `updatedAt` moves, so the row stays
    /// the newest one when a sync delivers copies.
    func saveSummary(_ summary: SessionSummary) throws {
        guard let row = try rows(summary.id).first else { throw SessionStoreError.notFound(summary.id) }
        row.summaryData = try PayloadCoding.encode(summary)
        row.updatedAt = Date()
        if savesImmediately { try status.save(context) }
    }

    func delete(_ id: UUID) throws {
        try rows(id).forEach { context.delete($0) }
        if savesImmediately { try status.save(context) }
    }
}

final class SwiftDataStateStore: AppStateStore {
    static let settingsKey = "app"
    static let unreadableSuffix = "-unreadable"
    static let morningHRVSeries = "morningHRV"
    static let morningHeartRateSeries = "morningHeartRate"
    static let activityLogKey = "activityLog"
    static let dismissedSplitsKey = "dismissedHalfTimeSplits"
    static let videoTestsKey = "videoTests"
    static let gymLogKey = "gymLog"
    static let guidedRunsKey = "guidedRuns"
    static let gymSessionKey = "gymSession"

    private let context: ModelContext
    private let savesImmediately: Bool
    private let status: SaveStatus

    init(context: ModelContext, savesImmediately: Bool = true, status: SaveStatus = SaveStatus()) {
        self.context = context
        self.savesImmediately = savesImmediately
        self.status = status
    }

    var lastSaveFailed: Bool { status.failed }

    private func commit() {
        guard savesImmediately else { return }
        do {
            try status.save(context)
        } catch {
            Persistence.log.error("State save failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func fetch<E: PersistentModel>(_ descriptor: FetchDescriptor<E>) -> [E] {
        (try? context.fetch(descriptor)) ?? []
    }

    // MARK: Keyed payloads

    /// Small whole-list values (the activity log, dismissed suggestions) as one SettingsEntity row
    /// per key; no schema change, and like settings they follow the store into iCloud and backups.
    private func rawPayload(key: String) -> Data? {
        let rows = fetch(FetchDescriptor<SettingsEntity>(predicate: #Predicate { $0.key == key }))
        return rows.max { $0.updatedAt < $1.updatedAt }?.payload
    }

    private func loadPayload<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let raw = rawPayload(key: key) else { return nil }
        let decoder = JSONDecoder()
        let dropped = DroppedCounter()
        decoder.userInfo[.droppedCounter] = dropped
        let value = try? decoder.decode(type, from: raw)
        if value == nil { keepUnreadable(raw, key: key) }
        if dropped.count > 0 {
            Persistence.log.error("\(key, privacy: .public): \(dropped.count) entries left out, this version cannot read them")
            keepUnreadable(raw, key: key)
        }
        return value
    }

    /// A stored value this version cannot read is copied under `<key>-unreadable` before the empty default can be
    /// saved over it, so a newer version (or a fix) can still read it. The first copy stays.
    private func keepUnreadable(_ raw: Data, key: String) {
        let copyKey = key + Self.unreadableSuffix
        guard rawPayload(key: copyKey) == nil else { return }
        let row = SettingsEntity(key: copyKey)
        row.payload = raw
        row.updatedAt = Date()
        context.insert(row)
        commit()
    }

    /// Every `<key>-unreadable` row: each key that "Delete all" clears (the activity log, the gym log, the camera
    /// tests, the settings with the body data) can have one, and it holds the same data in its raw form.
    /// Also the check-in and fixture rows this version cannot read, which no save touches.
    func deleteUnreadableCopies() {
        let copies = fetch(FetchDescriptor<SettingsEntity>()).filter { $0.key.hasSuffix(Self.unreadableSuffix) }
        let wellness = fetch(FetchDescriptor<WellnessEntity>())
            .filter { PayloadCoding.decode(WellnessEntry.self, from: $0.payload) == nil }
        let fixtures = fetch(FetchDescriptor<FixtureEntity>())
            .filter { PayloadCoding.decode(Fixture.self, from: $0.payload) == nil }
        guard !copies.isEmpty || !wellness.isEmpty || !fixtures.isEmpty else { return }
        copies.forEach { context.delete($0) }
        wellness.forEach { context.delete($0) }
        fixtures.forEach { context.delete($0) }
        commit()
    }

    /// `nil` when the value cannot be encoded: the stored payload then stays as it is.
    private func encoded<T: Encodable>(_ value: T, key: String) -> Data? {
        do {
            return try PayloadCoding.encode(value)
        } catch {
            Persistence.log.error("\(key, privacy: .public) not encoded: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    private func savePayload<T: Encodable>(_ value: T, key: String) {
        guard let payload = encoded(value, key: key) else { return }
        let rows = fetch(FetchDescriptor<SettingsEntity>(predicate: #Predicate { $0.key == key }))
            .sorted { $0.updatedAt > $1.updatedAt }
        let row = rows.first ?? SettingsEntity(key: key)
        if rows.isEmpty { context.insert(row) }
        rows.dropFirst().forEach { context.delete($0) }
        row.payload = payload
        row.updatedAt = Date()
        commit()
    }

    /// Entry by entry: one this version cannot read is left out, the others stay.
    func loadActivityLog() -> [ActivityLogEntry] {
        guard let raw = rawPayload(key: Self.activityLogKey) else { return [] }
        guard let read = LenientPayload.decodeList(ActivityLogEntry.self, from: raw) else {
            keepUnreadable(raw, key: Self.activityLogKey)
            return []
        }
        if read.dropped > 0 {
            Persistence.log.error("activityLog: \(read.dropped) entries left out, this version cannot read them")
            keepUnreadable(raw, key: Self.activityLogKey)
        }
        return read.values
    }
    func saveActivityLog(_ entries: [ActivityLogEntry]) { savePayload(entries, key: Self.activityLogKey) }
    func loadDismissedHalfTimeSplits() -> [String] { loadPayload([String].self, key: Self.dismissedSplitsKey) ?? [] }
    func saveDismissedHalfTimeSplits(_ ids: [String]) { savePayload(ids, key: Self.dismissedSplitsKey) }
    func loadVideoTests() -> VideoTestLog { loadPayload(VideoTestLog.self, key: Self.videoTestsKey) ?? VideoTestLog() }
    func saveVideoTests(_ log: VideoTestLog) { savePayload(log, key: Self.videoTestsKey) }
    func loadGymLog() -> GymLog { loadPayload(GymLog.self, key: Self.gymLogKey) ?? GymLog() }
    func saveGymLog(_ log: GymLog) { savePayload(log, key: Self.gymLogKey) }
    func loadGuidedRuns() -> GuidedRunLog { loadPayload(GuidedRunLog.self, key: Self.guidedRunsKey) ?? GuidedRunLog() }
    func saveGuidedRuns(_ log: GuidedRunLog) { savePayload(log, key: Self.guidedRunsKey) }
    func loadGymSession() -> GymSessionState? { loadPayload(GymSessionState.self, key: Self.gymSessionKey) }

    func saveGymSession(_ session: GymSessionState?) {
        if let session {
            savePayload(session, key: Self.gymSessionKey)
        } else {
            let key = Self.gymSessionKey
            fetch(FetchDescriptor<SettingsEntity>(predicate: #Predicate { $0.key == key })).forEach { context.delete($0) }
            commit()
        }
    }

    // MARK: Settings

    func loadSettings() -> AppSettings? {
        loadPayload(AppSettings.self, key: Self.settingsKey)
    }

    func saveSettings(_ settings: AppSettings) {
        savePayload(settings, key: Self.settingsKey)
    }

    // MARK: Check-ins

    /// The rows this version can decode. One it cannot (a newer version wrote it, through a sync) is never changed or
    /// deleted by a save.
    private func wellnessRows() -> [WellnessEntity] {
        fetch(FetchDescriptor<WellnessEntity>()).filter { PayloadCoding.decode(WellnessEntry.self, from: $0.payload) != nil }
    }

    private func fixtureRows() -> [FixtureEntity] {
        fetch(FetchDescriptor<FixtureEntity>()).filter { PayloadCoding.decode(Fixture.self, from: $0.payload) != nil }
    }

    func loadWellness() -> [WellnessEntry] {
        newestPerKey(wellnessRows(), key: \.day, updated: \.updatedAt).keep.values
            .compactMap { PayloadCoding.decode(WellnessEntry.self, from: $0.payload) }
            .sorted { $0.day < $1.day }
    }

    func saveWellness(_ entries: [WellnessEntry]) {
        let (keep, extra) = newestPerKey(wellnessRows(), key: \.day, updated: \.updatedAt)
        extra.forEach { context.delete($0) }
        let wanted = Dictionary(entries.map { ($0.day, $0) }, uniquingKeysWith: { _, last in last })
        for (day, row) in keep where wanted[day] == nil { context.delete(row) }
        for (day, entry) in wanted {
            guard let payload = try? PayloadCoding.encode(entry) else { continue }
            if let row = keep[day] {
                guard row.payload != payload else { continue }
                row.payload = payload
                row.updatedAt = Date()
            } else {
                let row = WellnessEntity(day: day)
                row.payload = payload
                row.updatedAt = Date()
                context.insert(row)
            }
        }
        commit()
    }

    // MARK: Morning HRV

    private func dailyRows(_ series: String) -> [DailyValueEntity] {
        fetch(FetchDescriptor<DailyValueEntity>(predicate: #Predicate { $0.series == series }))
    }

    func loadMorningHRV() -> [DailyValue] { loadDaily(Self.morningHRVSeries) }
    func saveMorningHRV(_ values: [DailyValue]) { saveDaily(values, series: Self.morningHRVSeries) }
    func loadMorningHeartRate() -> [DailyValue] { loadDaily(Self.morningHeartRateSeries) }
    func saveMorningHeartRate(_ values: [DailyValue]) { saveDaily(values, series: Self.morningHeartRateSeries) }

    private func loadDaily(_ series: String) -> [DailyValue] {
        newestPerKey(dailyRows(series), key: \.day, updated: \.updatedAt).keep.values
            .map { DailyValue(day: $0.day, value: $0.value) }
            .sorted { $0.day < $1.day }
    }

    private func saveDaily(_ values: [DailyValue], series: String) {
        let (keep, extra) = newestPerKey(dailyRows(series), key: \.day, updated: \.updatedAt)
        extra.forEach { context.delete($0) }
        let wanted = Dictionary(values.map { ($0.day, $0.value) }, uniquingKeysWith: { _, last in last })
        for (day, row) in keep where wanted[day] == nil { context.delete(row) }
        for (day, value) in wanted {
            if let row = keep[day] {
                guard row.value != value else { continue }
                row.value = value
                row.updatedAt = Date()
            } else {
                let row = DailyValueEntity(series: series, day: day)
                row.value = value
                row.updatedAt = Date()
                context.insert(row)
            }
        }
        commit()
    }

    // MARK: Fixtures

    func loadFixtures() -> [Fixture] {
        newestPerKey(fixtureRows(), key: \.fixtureID, updated: \.updatedAt).keep.values
            .compactMap { PayloadCoding.decode(Fixture.self, from: $0.payload) }
            .sorted { $0.kickoff < $1.kickoff }
    }

    func saveFixtures(_ fixtures: [Fixture]) {
        let (keep, extra) = newestPerKey(fixtureRows(), key: \.fixtureID, updated: \.updatedAt)
        extra.forEach { context.delete($0) }
        let wanted = Dictionary(fixtures.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        for (id, row) in keep where wanted[id] == nil { context.delete(row) }
        for (id, fixture) in wanted {
            guard let payload = try? PayloadCoding.encode(fixture) else { continue }
            if let row = keep[id] {
                guard row.payload != payload else { continue }
                row.payload = payload
                row.kickoff = fixture.kickoff
                row.updatedAt = Date()
            } else {
                let row = FixtureEntity(fixtureID: id)
                row.payload = payload
                row.kickoff = fixture.kickoff
                row.updatedAt = Date()
                context.insert(row)
            }
        }
        commit()
    }

    // MARK: Warm-ups

    func loadWarmUps() -> [Date] {
        Array(Set(fetch(FetchDescriptor<WarmUpEntity>()).map(\.date))).sorted()
    }

    func saveWarmUps(_ dates: [Date]) {
        let wanted = Set(dates)
        var seen = Set<Date>()
        for row in fetch(FetchDescriptor<WarmUpEntity>()) {
            if !wanted.contains(row.date) || !seen.insert(row.date).inserted {
                context.delete(row)
            }
        }
        for date in wanted.subtracting(seen) {
            context.insert(WarmUpEntity(date: date))
        }
        commit()
    }
}

/// The pre-SwiftData storage: read by the migration and used as the fallback when the
/// SwiftData store cannot be opened.
final class UserDefaultsStateStore: AppStateStore {
    static let settingsKey = "settings"
    static let wellnessKey = "wellness"
    static let hrvKey = "morningHRV"
    static let heartRateKey = "morningHeartRate"
    static let fixturesKey = "fixtures"
    static let warmUpsKey = "warmUps"
    static let activityLogKey = "activityLog"
    static let dismissedSplitsKey = "dismissedHalfTimeSplits"
    static let videoTestsKey = "videoTests"
    static let gymLogKey = "gymLog"
    static let guidedRunsKey = "guidedRuns"
    static let gymSessionKey = "gymSession"
    static let keys = [settingsKey, wellnessKey, hrvKey, heartRateKey, fixturesKey, warmUpsKey, activityLogKey,
                       dismissedSplitsKey, videoTestsKey, gymLogKey, guidedRunsKey, gymSessionKey]

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    private func load<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        PayloadCoding.decode(type, from: defaults.data(forKey: key))
    }

    private func store<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? PayloadCoding.encode(value) { defaults.set(data, forKey: key) }
    }

    func loadSettings() -> AppSettings? { load(AppSettings.self, Self.settingsKey) }
    func saveSettings(_ settings: AppSettings) { store(settings, Self.settingsKey) }
    func loadWellness() -> [WellnessEntry] { load([WellnessEntry].self, Self.wellnessKey) ?? [] }
    func saveWellness(_ entries: [WellnessEntry]) { store(entries, Self.wellnessKey) }
    func loadMorningHRV() -> [DailyValue] { load([DailyValue].self, Self.hrvKey) ?? [] }
    func saveMorningHRV(_ values: [DailyValue]) { store(values, Self.hrvKey) }
    func loadMorningHeartRate() -> [DailyValue] { load([DailyValue].self, Self.heartRateKey) ?? [] }
    func saveMorningHeartRate(_ values: [DailyValue]) { store(values, Self.heartRateKey) }
    func loadFixtures() -> [Fixture] { load([Fixture].self, Self.fixturesKey) ?? [] }
    func saveFixtures(_ fixtures: [Fixture]) { store(fixtures, Self.fixturesKey) }
    func loadWarmUps() -> [Date] { (defaults.array(forKey: Self.warmUpsKey) as? [Date]) ?? [] }
    func saveWarmUps(_ dates: [Date]) { defaults.set(dates, forKey: Self.warmUpsKey) }
    func loadActivityLog() -> [ActivityLogEntry] { load([ActivityLogEntry].self, Self.activityLogKey) ?? [] }
    func saveActivityLog(_ entries: [ActivityLogEntry]) { store(entries, Self.activityLogKey) }
    func loadDismissedHalfTimeSplits() -> [String] { defaults.stringArray(forKey: Self.dismissedSplitsKey) ?? [] }
    func saveDismissedHalfTimeSplits(_ ids: [String]) { defaults.set(ids, forKey: Self.dismissedSplitsKey) }
    func loadVideoTests() -> VideoTestLog { load(VideoTestLog.self, Self.videoTestsKey) ?? VideoTestLog() }
    func saveVideoTests(_ log: VideoTestLog) { store(log, Self.videoTestsKey) }
    func loadGymLog() -> GymLog { load(GymLog.self, Self.gymLogKey) ?? GymLog() }
    func saveGymLog(_ log: GymLog) { store(log, Self.gymLogKey) }
    func loadGuidedRuns() -> GuidedRunLog { load(GuidedRunLog.self, Self.guidedRunsKey) ?? GuidedRunLog() }
    func saveGuidedRuns(_ log: GuidedRunLog) { store(log, Self.guidedRunsKey) }
    func loadGymSession() -> GymSessionState? { load(GymSessionState.self, Self.gymSessionKey) }

    func saveGymSession(_ session: GymSessionState?) {
        if let session { store(session, Self.gymSessionKey) } else { defaults.removeObject(forKey: Self.gymSessionKey) }
    }
}
