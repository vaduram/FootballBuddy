import AppCore
import Foundation
import os
import SwiftData

/// Opens the iPhone's storage: SwiftData, migrated once from the old files and UserDefaults.
enum Persistence {
    /// iCloud sync switch. Stays `.none` until the app has the iCloud (CloudKit) capability,
    /// which needs the paid Apple Developer Program; then `.automatic`. Steps: docs/ICLOUD.md.
    static let cloudKitDatabase: ModelConfiguration.CloudKitDatabase = .none
    static let storeName = "FootballBuddy"

    struct Stores {
        enum Kind { case swiftData, fallback, legacy }

        let sessions: SessionStore
        let state: AppStateStore
        /// Kept alive for as long as the stores are used.
        let container: ModelContainer?
        var kind: Kind = .swiftData
        /// Whether the last save of `sessions` and `state` reached the disk.
        var saveStatus = SaveStatus()
        /// `false` when a session saved now would be gone later (memory only, or the old storage that is no longer
        /// merged): the watch must keep its copy.
        var keepsSessions = true
    }

    static var legacySessionsDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Sessions", isDirectory: true)
    }

    static func makeContainer(inMemory: Bool) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            storeName, schema: PersistenceSchema.schema, isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: inMemory ? .none : cloudKitDatabase
        )
        return try ModelContainer(for: PersistenceSchema.schema, configurations: configuration)
    }

    static func stores(container: ModelContainer) -> Stores {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return swiftDataStores(context: context, container: container)
    }

    private static func swiftDataStores(context: ModelContext, container: ModelContainer) -> Stores {
        let status = SaveStatus()
        return Stores(sessions: SwiftDataSessionStore(context: context, status: status),
                      state: SwiftDataStateStore(context: context, status: status), container: container, saveStatus: status)
    }

    /// Demo mode: an empty in-memory store every launch.
    static func makeDemo() -> Stores {
        if let container = try? makeContainer(inMemory: true) {
            return stores(container: container)
        }
        return Stores(sessions: InMemorySessionStore(), state: UserDefaultsStateStore(defaults: UserDefaults(suiteName: "demo") ?? .standard),
                      container: nil)
    }

    /// Falls back to the old files and UserDefaults when SwiftData cannot open or migrate, so
    /// the player never sees an empty app because of a storage problem. After the migration the old
    /// storage is a copy frozen at that moment, and what a launch wrote there would never reach SwiftData:
    /// such a launch writes to `FallbackStorage`, which the next launch that opens SwiftData merges in.
    static func make(defaults: UserDefaults = .standard) -> Stores {
        do {
            let container = try makeContainer(inMemory: false)
            let context = ModelContext(container)
            context.autosaveEnabled = false
            try LegacyMigration.runIfNeeded(context: context, defaults: defaults, sessionsDirectory: legacySessionsDirectory)
            LegacyMigration.moveListsIfNeeded(context: context, defaults: defaults)
            do {
                try FallbackStorage.mergeIfNeeded(context: context, defaults: defaults)
            } catch {
                // The fallback storage stays and the next launch tries again; SwiftData works meanwhile.
                log.error("Fallback storage not merged: \(String(describing: error), privacy: .public)")
            }
            return swiftDataStores(context: context, container: container)
        } catch {
            if defaults.bool(forKey: LegacyMigration.doneKey), let stores = FallbackStorage.open(defaults: defaults) {
                log.error("SwiftData unavailable, using the fallback storage: \(String(describing: error), privacy: .public)")
                return stores
            }
            log.error("SwiftData unavailable, using the old storage: \(String(describing: error), privacy: .public)")
            let files = try? FileSessionStore(directory: legacySessionsDirectory)
            // Before the migration the old files are read by it later; after it, nothing reads them again.
            return Stores(sessions: files ?? InMemorySessionStore(), state: UserDefaultsStateStore(defaults: defaults),
                          container: nil, kind: .legacy,
                          keepsSessions: files != nil && !defaults.bool(forKey: LegacyMigration.doneKey))
        }
    }

    /// The SwiftData store a fallback run could not open: it would bring the deleted data back at the next launch that can.
    static func removeSwiftDataStore(in directory: URL) {
        let manager = FileManager.default
        for suffix in [".store", ".store-wal", ".store-shm", ".store-journal", ".store.support"] {
            try? manager.removeItem(at: directory.appendingPathComponent(storeName + suffix))
        }
        try? manager.removeItem(at: directory.appendingPathComponent(".\(storeName)_SUPPORT", isDirectory: true))
    }

    static let log = os.Logger(subsystem: "app.footballbuddy.player", category: "persistence")

    /// Delete all data clears the store the app runs on; the copies it does not read would keep the deleted sessions
    /// and check-ins on the phone (the pre-SwiftData storage) or bring them back at the next launch (a fallback
    /// storage that could not be merged yet).
    static func removeInactiveCopies(running: Stores.Kind, defaults: UserDefaults = .standard,
                                     legacyDirectory: URL = Persistence.legacySessionsDirectory,
                                     fallbackDirectory: URL = FallbackStorage.sessionsDirectory,
                                     fallbackSuite: String = FallbackStorage.suiteName,
                                     swiftDataDirectory: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]) {
        if running != .swiftData {
            removeSwiftDataStore(in: swiftDataDirectory)
        }
        if running != .legacy {
            LegacyMigration.removeOldStorage(defaults: defaults, sessionsDirectory: legacyDirectory)
        }
        if running != .fallback {
            FallbackStorage.remove(defaults: defaults, directory: fallbackDirectory, suite: fallbackSuite)
        }
    }
}

/// One-time copy of the pre-SwiftData storage. Old files and UserDefaults are left in place
/// (removal is planned for a later release) until Delete all data removes them. Upserts by id/day,
/// so a run that was interrupted before it saved can simply run again.
enum LegacyMigration {
    static let doneKey = "persistence.swiftData.migrated.v1"

    struct Report: Equatable {
        var sessions = 0
        var skippedSessions = 0
    }

    @discardableResult
    static func runIfNeeded(context: ModelContext, defaults: UserDefaults, sessionsDirectory: URL) throws -> Report? {
        guard !defaults.bool(forKey: doneKey) else { return nil }
        let report = try run(context: context, defaults: defaults, sessionsDirectory: sessionsDirectory)
        defaults.set(true, forKey: doneKey)
        return report
    }

    static func run(context: ModelContext, defaults: UserDefaults, sessionsDirectory: URL) throws -> Report {
        var report = Report()
        let sessions = SwiftDataSessionStore(context: context, savesImmediately: false)
        let state = SwiftDataStateStore(context: context, savesImmediately: false)
        let legacy = UserDefaultsStateStore(defaults: defaults)
        do {
            if FileManager.default.fileExists(atPath: sessionsDirectory.path) {
                let files = try FileSessionStore(directory: sessionsDirectory)
                for summary in try files.summaries() {
                    // One unreadable file must not keep every other session out of the new store.
                    guard let record = try? files.record(summary.id) else {
                        report.skippedSessions += 1
                        continue
                    }
                    try sessions.save(record, summary: summary)
                    report.sessions += 1
                }
            }
            if let settings = legacy.loadSettings() { state.saveSettings(settings) }
            state.saveWellness(legacy.loadWellness())
            state.saveMorningHRV(legacy.loadMorningHRV())
            state.saveMorningHeartRate(legacy.loadMorningHeartRate())
            state.saveFixtures(legacy.loadFixtures())
            state.saveWarmUps(legacy.loadWarmUps())
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        Persistence.log.info("Migrated \(report.sessions) sessions, skipped \(report.skippedSessions)")
        return report
    }

    static let listsDoneKey = "persistence.swiftData.migrated.lists.v2"

    /// The week plan's activity log and dismissed half-time suggestions were kept in UserDefaults
    /// (outside SwiftData and backups) until 2026-11; merged into the store once, the store's entries win.
    static func moveListsIfNeeded(context: ModelContext, defaults: UserDefaults) {
        guard !defaults.bool(forKey: listsDoneKey) else { return }
        let state = SwiftDataStateStore(context: context)
        let legacy = UserDefaultsStateStore(defaults: defaults)
        let log = BackupMerge.mergeActivityLog(phone: state.loadActivityLog(), other: legacy.loadActivityLog())
        if !log.isEmpty { state.saveActivityLog(log) }
        let splits = Set(state.loadDismissedHalfTimeSplits()).union(legacy.loadDismissedHalfTimeSplits())
        if !splits.isEmpty { state.saveDismissedHalfTimeSplits(splits.sorted()) }
        defaults.set(true, forKey: listsDoneKey)
    }

    /// The old files and keys, once their copy is in SwiftData; before the migration they are the only copy.
    static func removeOldStorage(defaults: UserDefaults, sessionsDirectory: URL) {
        guard defaults.bool(forKey: doneKey) else { return }
        try? FileManager.default.removeItem(at: sessionsDirectory)
        for key in UserDefaultsStateStore.keys {
            defaults.removeObject(forKey: key)
        }
    }
}

/// Where a launch writes when SwiftData cannot be opened after the migration (a failed schema migration, a full
/// disk, a store that is still locked). A watch session is acknowledged once saved, and the watch then deletes it,
/// so everything written here must reach SwiftData: the next launch that opens it adds what it lacks, the way a
/// backup restore does (its entries win), then empties this storage.
enum FallbackStorage {
    static let pendingKey = "persistence.fallback.pending"
    static let suiteName = "app.footballbuddy.player.fallback"

    static var sessionsDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SessionsFallback", isDirectory: true)
    }

    /// `nil` when the storage cannot be made; the caller then uses the old storage as before.
    static func open(defaults: UserDefaults, directory: URL = FallbackStorage.sessionsDirectory,
                     suite: String = FallbackStorage.suiteName) -> Persistence.Stores? {
        guard let fallback = UserDefaults(suiteName: suite), let sessions = try? FileSessionStore(directory: directory) else {
            return nil
        }
        defaults.set(true, forKey: pendingKey)
        return Persistence.Stores(sessions: sessions, state: UserDefaultsStateStore(defaults: fallback), container: nil,
                                  kind: .fallback)
    }

    static func mergeIfNeeded(context: ModelContext, defaults: UserDefaults, directory: URL = FallbackStorage.sessionsDirectory,
                              suite: String = FallbackStorage.suiteName) throws {
        guard defaults.bool(forKey: pendingKey) else { return }
        let sessions = SwiftDataSessionStore(context: context, savesImmediately: false)
        let state = SwiftDataStateStore(context: context, savesImmediately: false)
        var records: [SessionRecord] = []
        var summaries: [UUID: SessionSummary] = [:]
        var skipped = false
        if FileManager.default.fileExists(atPath: directory.path) {
            let files = try FileSessionStore(directory: directory)
            for summary in try files.summaries() {
                guard let record = try? files.record(summary.id) else {
                    skipped = true
                    continue
                }
                records.append(record)
                summaries[record.id] = summary
            }
        }
        let written = UserDefaults(suiteName: suite).map { UserDefaultsStateStore(defaults: $0) }
        var contents = BackupContents(
            createdAt: Date(), appVersion: "", sessions: records, settings: written?.loadSettings(),
            wellness: written?.loadWellness() ?? [], morningHRV: written?.loadMorningHRV() ?? [],
            fixtures: written?.loadFixtures() ?? [], warmUps: written?.loadWarmUps() ?? [],
            activityLog: written?.loadActivityLog() ?? [], dismissedHalfTimeSplits: written?.loadDismissedHalfTimeSplits() ?? [],
            morningHeartRate: written?.loadMorningHeartRate() ?? []
        )
        contents.videoTests = written?.loadVideoTests() ?? VideoTestLog()
        contents.gymLog = written?.loadGymLog() ?? GymLog()
        contents.guidedRuns = written?.loadGuidedRuns() ?? GuidedRunLog()
        let current = state.loadSettings()
        let existing = try Set(sessions.summaries().map(\.id))
        let result = BackupMerge.merge(
            contents, existingSessionIDs: existing, settings: current ?? AppSettings(),
            wellness: state.loadWellness(), morningHRV: state.loadMorningHRV(), fixtures: state.loadFixtures(),
            warmUps: state.loadWarmUps(), activityLog: state.loadActivityLog(),
            dismissedHalfTimeSplits: state.loadDismissedHalfTimeSplits(), morningHeartRate: state.loadMorningHeartRate(),
            settingsChoice: current == nil ? .replace : .keepCurrent
        )
        do {
            for record in result.newSessions {
                guard var summary = summaries[record.id] else { continue }
                // Analysed in that launch without the history; the app recomputes it on start (`reindexIfOutdated`).
                summary.analysisVersion = nil
                try sessions.save(record, summary: summary)
            }
            if current != nil || contents.settings != nil { state.saveSettings(result.settings) }
            state.saveWellness(result.wellness)
            state.saveMorningHRV(result.morningHRV)
            state.saveMorningHeartRate(result.morningHeartRate)
            state.saveFixtures(result.fixtures)
            state.saveWarmUps(result.warmUps)
            state.saveActivityLog(result.activityLog)
            state.saveDismissedHalfTimeSplits(result.dismissedHalfTimeSplits)
            state.saveVideoTests(VideoTestLog.merged(phone: state.loadVideoTests(), other: contents.videoTests))
            state.saveGymLog(GymLog.merged(phone: state.loadGymLog(), other: contents.gymLog))
            state.saveGuidedRuns(GuidedRunLog.merged(phone: state.loadGuidedRuns(), other: contents.guidedRuns))
            if state.loadGymSession() == nil, let session = written?.loadGymSession() { state.saveGymSession(session) }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        if skipped {
            // What could not be read stays for a later version; the rest goes, so that no later merge brings back
            // what the player deleted since.
            let files = try FileSessionStore(directory: directory)
            for record in records { try files.delete(record.id) }
            UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
            Persistence.log.error("Fallback storage kept: a session could not be read")
        } else {
            remove(defaults: defaults, directory: directory, suite: suite)
        }
        Persistence.log.info("Merged \(result.newSessions.count) sessions written while SwiftData was unavailable")
    }

    static func remove(defaults: UserDefaults, directory: URL = FallbackStorage.sessionsDirectory,
                       suite: String = FallbackStorage.suiteName) {
        try? FileManager.default.removeItem(at: directory)
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
        defaults.set(false, forKey: pendingKey)
    }
}
