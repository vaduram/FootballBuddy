import AppCore
import Foundation
import SwiftData
import Testing

@Suite(.serialized)
struct StorageFailureTests {
    private let now = Date(timeIntervalSince1970: 1_795_870_800)

    private struct DiskFull: Error {}

    private final class Disk {
        var isFull = false

        func status() -> SaveStatus {
            SaveStatus { [self] context in
                if isFull { throw DiskFull() }
                try context.save()
            }
        }
    }

    private func context() throws -> ModelContext {
        let context = ModelContext(try Persistence.makeContainer(inMemory: true))
        context.autosaveEnabled = false
        return context
    }

    @Test func aFailedSaveShowsUntilALaterOneSucceeds() throws {
        let disk = Disk()
        let status = disk.status()
        let state = SwiftDataStateStore(context: try context(), status: status)
        var changes = 0
        status.onChange = { changes += 1 }

        disk.isFull = true
        state.saveDismissedHalfTimeSplits(["a"])
        #expect(state.lastSaveFailed)

        disk.isFull = false
        state.saveDismissedHalfTimeSplits(["a", "b"])
        #expect(!state.lastSaveFailed)
        #expect(changes == 2)
        #expect(state.loadDismissedHalfTimeSplits() == ["a", "b"])
    }

    @Test func aSessionThatCannotBeWrittenIsReportedAsNotSaved() throws {
        let disk = Disk()
        let status = disk.status()
        let library = SessionLibrary(store: SwiftDataSessionStore(context: try context(), status: status))
        let data = try SessionCodec.encodeForTransfer(DemoData.session(kind: .training, startDate: now, effort: 5, seed: 1))

        disk.isFull = true
        #expect(throws: SessionNotSaved.self) { try library.ingest(data, settings: AppSettings(), now: now) }
        #expect(status.failed)
    }

    @Test func checkInAndFixtureRowsThisVersionCannotReadSurviveASave() throws {
        let context = try context()
        let wellness = WellnessEntity(day: now)
        wellness.payload = Data("{\"newer\":true}".utf8)
        let fixture = FixtureEntity(fixtureID: "newer")
        fixture.payload = Data("{\"newer\":true}".utf8)
        context.insert(wellness)
        context.insert(fixture)
        try context.save()
        let state = SwiftDataStateStore(context: context)
        let entry = WellnessEntry(day: now, fatigue: 3, sleepQuality: 3, soreness: 3, stress: 3, mood: 3)

        state.saveWellness([entry])
        state.saveFixtures([])

        #expect(state.loadWellness() == [entry])
        #expect(try context.fetch(FetchDescriptor<WellnessEntity>()).count == 2)
        #expect(try context.fetch(FetchDescriptor<FixtureEntity>()).count == 1)

        state.saveWellness([])
        state.deleteUnreadableCopies()
        #expect(try context.fetch(FetchDescriptor<WellnessEntity>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<FixtureEntity>()).isEmpty)
    }

    @Test func aValueThatCannotBeEncodedKeepsTheStoredOne() throws {
        let state = SwiftDataStateStore(context: try context())
        var settings = AppSettings()
        settings.club = "TJ Sokol Lipová"
        state.saveSettings(settings)

        var broken = settings
        var pitch = DemoData.pitch
        pitch.corners[0].latitude = .nan
        broken.pitches = [pitch]
        state.saveSettings(broken)

        #expect(state.loadSettings() == settings)
    }

    @Test func anUnreadablePainLogIsKeptAsideUntilTheLogIsDeleted() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("Pain-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appendingPathComponent("PainLog.store")
        let raw = Data("{\"entries\":[{}]}".utf8)
        do {
            let schema = Schema([PainLogEntity.self])
            let container = try ModelContainer(for: schema, configurations: ModelConfiguration(
                PainLogStore.storeName, schema: schema, url: file, cloudKitDatabase: .none))
            let context = ModelContext(container)
            let row = PainLogEntity(key: PainLogStore.key)
            row.payload = raw
            context.insert(row)
            try context.save()
        }
        let store = PainLogStore(file: file)

        #expect(store.load().isEmpty)
        store.save(PainLog())
        #expect(store.unreadableCopy == raw)

        store.deleteUnreadableCopy()
        #expect(store.unreadableCopy == nil)
    }

    @Test func theFallbackStorageStaysWhileASessionCannotBeRead() throws {
        let name = "StorageFailureTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        let suite = name + "-fallback"
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        let context = try context()
        let fallback = try #require(FallbackStorage.open(defaults: defaults, directory: directory, suite: suite))
        let library = SessionLibrary(store: fallback.sessions)
        let good = DemoData.session(kind: .training, startDate: now, effort: 5, seed: 2)
        let damaged = DemoData.session(kind: .training, startDate: now.addingTimeInterval(-86_400), effort: 5, seed: 3)
        try library.save(good, settings: AppSettings(), now: now)
        try library.save(damaged, settings: AppSettings(), now: now)
        let damagedFile = directory.appendingPathComponent("\(damaged.id.uuidString).json")
        try Data("x".utf8).write(to: damagedFile)

        try FallbackStorage.mergeIfNeeded(context: context, defaults: defaults, directory: directory, suite: suite)

        let merged = try SwiftDataSessionStore(context: context).summaries().map(\.id)
        #expect(merged == [good.id])
        #expect(defaults.bool(forKey: FallbackStorage.pendingKey))
        #expect(FileManager.default.fileExists(atPath: damagedFile.path))
        #expect(try FileSessionStore(directory: directory).summaries().map(\.id) == [damaged.id])
    }
}
