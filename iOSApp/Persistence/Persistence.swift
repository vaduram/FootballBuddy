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
        let sessions: SessionStore
        let state: AppStateStore
        /// Kept alive for as long as the stores are used.
        let container: ModelContainer?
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
        return Stores(sessions: SwiftDataSessionStore(context: context), state: SwiftDataStateStore(context: context),
                      container: container)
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
    /// the player never sees an empty app because of a storage problem.
    static func make(defaults: UserDefaults = .standard) -> Stores {
        do {
            let container = try makeContainer(inMemory: false)
            let context = ModelContext(container)
            context.autosaveEnabled = false
            try LegacyMigration.runIfNeeded(context: context, defaults: defaults, sessionsDirectory: legacySessionsDirectory)
            LegacyMigration.moveListsIfNeeded(context: context, defaults: defaults)
            return Stores(sessions: SwiftDataSessionStore(context: context), state: SwiftDataStateStore(context: context),
                          container: container)
        } catch {
            log.error("SwiftData unavailable, using the old storage: \(String(describing: error), privacy: .public)")
            let sessions: SessionStore = (try? FileSessionStore(directory: legacySessionsDirectory)) ?? InMemorySessionStore()
            return Stores(sessions: sessions, state: UserDefaultsStateStore(defaults: defaults), container: nil)
        }
    }

    static let log = os.Logger(subsystem: "com.martin.footballbuddy", category: "persistence")
}

/// One-time copy of the pre-SwiftData storage. Old files and UserDefaults are left in place
/// (removal is planned for a later release). Upserts by id/day, so a run that was interrupted
/// before it saved can simply run again.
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
}
