import Foundation
import SwiftData

// CloudKit-compatible models: every attribute has a default or is optional, no unique
// constraints, no relationships. Uniqueness (one row per session id, day or fixture id) is
// kept by the stores, which also collapse duplicates a sync may deliver. The AppCore values
// travel as encoded payloads, so a new field in AppCore needs no schema migration.

@Model
final class SessionEntity {
    var uuid: UUID = UUID()
    var startDate: Date = Date.distantPast
    var kindRaw: String = ""
    var updatedAt: Date = Date.distantPast
    /// `SessionSummary` as JSON, for lists and trends without opening the record.
    var summaryData: Data?
    /// The full `SessionRecord`: lossless JSON codec wrapped in LZFSE (`TransferCompression`).
    @Attribute(.externalStorage) var recordData: Data?

    init(uuid: UUID) {
        self.uuid = uuid
    }
}

@Model
final class WellnessEntity {
    var day: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast
    /// `WellnessEntry` as JSON.
    var payload: Data?

    init(day: Date) {
        self.day = day
    }
}

@Model
final class DailyValueEntity {
    /// Which series the value belongs to, e.g. `morningHRV`.
    var series: String = ""
    var day: Date = Date.distantPast
    var value: Double = 0
    var updatedAt: Date = Date.distantPast

    init(series: String, day: Date) {
        self.series = series
        self.day = day
    }
}

@Model
final class FixtureEntity {
    var fixtureID: String = ""
    var kickoff: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast
    /// `Fixture` as JSON.
    var payload: Data?

    init(fixtureID: String) {
        self.fixtureID = fixtureID
    }
}

@Model
final class WarmUpEntity {
    var date: Date = Date.distantPast

    init(date: Date) {
        self.date = date
    }
}

@Model
final class SettingsEntity {
    var key: String = ""
    var updatedAt: Date = Date.distantPast
    /// `AppSettings` as JSON.
    var payload: Data?

    init(key: String) {
        self.key = key
    }
}

enum PersistenceSchema {
    static let models: [any PersistentModel.Type] = [
        SessionEntity.self, WellnessEntity.self, DailyValueEntity.self,
        FixtureEntity.self, WarmUpEntity.self, SettingsEntity.self,
    ]
    static var schema: Schema { Schema(models) }
}
