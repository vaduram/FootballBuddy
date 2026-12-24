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

    private let container: ModelContainer?
    private let context: ModelContext?
    private var memory = PainLog()

    convenience init(inMemory: Bool) {
        let schema = Schema([PainLogEntity.self])
        self.init(schema: schema, configuration: ModelConfiguration(Self.storeName, schema: schema, isStoredInMemoryOnly: inMemory,
                                                                    cloudKitDatabase: .none))
    }

    /// A store in a file of its own (the UI tests).
    convenience init(file: URL) {
        let schema = Schema([PainLogEntity.self])
        self.init(schema: schema, configuration: ModelConfiguration(Self.storeName, schema: schema, url: file, cloudKitDatabase: .none))
    }

    private init(schema: Schema, configuration: ModelConfiguration) {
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

    private func rows() -> [PainLogEntity] {
        guard let context else { return [] }
        let key = Self.key
        return ((try? context.fetch(FetchDescriptor<PainLogEntity>(predicate: #Predicate { $0.key == key }))) ?? [])
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func load() -> PainLog {
        guard context != nil else { return memory }
        return rows().first.flatMap { PayloadCoding.decode(PainLog.self, from: $0.payload) } ?? PainLog()
    }

    /// An empty log removes the row, so "delete" leaves nothing behind in the store.
    func save(_ log: PainLog) {
        memory = log
        guard let context else { return }
        let existing = rows()
        if log.isEmpty {
            existing.forEach { context.delete($0) }
        } else {
            let row = existing.first ?? PainLogEntity(key: Self.key)
            if existing.isEmpty { context.insert(row) }
            existing.dropFirst().forEach { context.delete($0) }
            row.payload = try? PayloadCoding.encode(log)
            row.updatedAt = Date()
        }
        do {
            try context.save()
        } catch {
            Persistence.log.error("Pain log save failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    var rowCount: Int { rows().count }
}
