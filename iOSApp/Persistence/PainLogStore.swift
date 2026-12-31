import AppCore
import Foundation
import os
import SwiftData

/// The pain log as one JSON payload, in a store of its own.
@Model
final class PainLogEntity {
    var key: String = ""
    var updatedAt: Date = Date.distantPast
    /// `PainLog` as JSON.
    var payload: Data?

    init(key: String) {
        self.key = key
    }
}

/// Health data the player agreed to keep on this iPhone only (GDPR art. 9, docs/PAIN_LOG.md). It lives
/// outside `PersistenceSchema`, in a container that never syncs, so switching the main store to CloudKit
/// (docs/ICLOUD.md) does not take the log along. Without a store it stays in memory for the session.
final class PainLogStore {
    static let storeName = "FootballBuddyPainLog"
    static let key = "painLog"
    /// Where a payload this version cannot read is kept; the first copy stays.
    static let unreadableKey = key + "-unreadable"

    private let container: ModelContainer?
    private let context: ModelContext?
    private var memory = PainLog()
    let status: SaveStatus

    convenience init(inMemory: Bool, status: SaveStatus = SaveStatus()) {
        let schema = Schema([PainLogEntity.self])
        self.init(schema: schema, configuration: ModelConfiguration(Self.storeName, schema: schema, isStoredInMemoryOnly: inMemory,
                                                                    cloudKitDatabase: .none), status: status)
    }

    /// A store in a file of its own (the UI tests).
    convenience init(file: URL) {
        let schema = Schema([PainLogEntity.self])
        self.init(schema: schema, configuration: ModelConfiguration(Self.storeName, schema: schema, url: file, cloudKitDatabase: .none),
                  status: SaveStatus())
    }

    private init(schema: Schema, configuration: ModelConfiguration, status: SaveStatus) {
        self.status = status
        do {
            let container = try ModelContainer(for: schema, configurations: configuration)
            let context = ModelContext(container)
            context.autosaveEnabled = false
            self.container = container
            self.context = context
        } catch {
            Persistence.log.error("Pain log store unavailable: \(String(describing: error), privacy: .public)")
            container = nil
            context = nil
        }
    }

    private func rows(_ key: String = PainLogStore.key) -> [PainLogEntity] {
        guard let context else { return [] }
        return ((try? context.fetch(FetchDescriptor<PainLogEntity>(predicate: #Predicate { $0.key == key }))) ?? [])
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func load() -> PainLog {
        guard context != nil else { return memory }
        guard let raw = rows().first?.payload else { return PainLog() }
        if let log = PayloadCoding.decode(PainLog.self, from: raw) { return log }
        keepUnreadable(raw)
        return PainLog()
    }

    /// Copied aside before the empty log can be saved over it, as the other stores do.
    private func keepUnreadable(_ raw: Data) {
        guard let context, rows(Self.unreadableKey).isEmpty else { return }
        let row = PainLogEntity(key: Self.unreadableKey)
        row.payload = raw
        row.updatedAt = Date()
        context.insert(row)
        commit()
    }

    /// Deleting the log deletes its unreadable copy too.
    func deleteUnreadableCopy() {
        let copies = rows(Self.unreadableKey)
        guard let context, !copies.isEmpty else { return }
        copies.forEach { context.delete($0) }
        commit()
    }

    var unreadableCopy: Data? { rows(Self.unreadableKey).first?.payload }

    private func commit() {
        guard let context else { return }
        do {
            try status.save(context)
        } catch {
            Persistence.log.error("Pain log save failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// An empty log removes the row, so "delete" leaves nothing behind in the store.
    func save(_ log: PainLog) {
        memory = log
        guard let context else { return }
        let existing = rows()
        if log.isEmpty {
            existing.forEach { context.delete($0) }
        } else {
            // A log that cannot be encoded leaves the stored one as it is.
            guard let payload = try? PayloadCoding.encode(log) else {
                Persistence.log.error("Pain log not encoded")
                return
            }
            let row = existing.first ?? PainLogEntity(key: Self.key)
            if existing.isEmpty { context.insert(row) }
            existing.dropFirst().forEach { context.delete($0) }
            row.payload = payload
            row.updatedAt = Date()
        }
        commit()
    }

    var rowCount: Int { rows().count }
}
