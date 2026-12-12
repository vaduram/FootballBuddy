import Foundation
import Testing
@testable import AppCore

/// #433 (docs/PERFORMANCE.md, backup restore): the stepwise restore gives the summaries of `saveAll`, stops between
/// two records and redoes a step the library's own save made stale.
struct RestoreTests {
    static var settings: AppSettings { PerfData.settings }

    static func records(_ count: Int = 6) -> [SessionRecord] {
        (0..<count).map { index in
            let start = PerfData.now.addingTimeInterval(-Double(count - index) * 2 * 86_400)
            return PerfData.session(kind: index % 3 == 2 ? .match : .training, startDate: start, minutes: 4,
                                    seed: UInt64(800 + index))
        }
    }

    static func step(_ job: SessionRestore) async throws -> Bool {
        guard let work = try job.next() else { return false }
        let summary = await Task.detached { work.run() }.value
        job.finish(work, with: summary)
        return true
    }

    @Test func steppingGivesTheSummariesOfSaveAll() async throws {
        let records = Self.records()
        let (reference, _) = try PerfGuardTests.outdatedLibrary()
        _ = try reference.saveAll(records, settings: Self.settings, now: PerfData.now)

        let (library, store) = try PerfGuardTests.outdatedLibrary()
        let made = try library.makeRestore(records, settings: Self.settings, now: PerfData.now)
        let job = try #require(made)
        let before = store.summaryReads
        while try await Self.step(job) {}
        #expect(store.summaryReads == before)
        #expect(job.saved == 6)
        #expect(job.failed == 0)
        #expect(job.isDone)

        let actual = Dictionary(uniqueKeysWithValues: try library.summaries().map { ($0.id, $0) })
        let expected = Dictionary(uniqueKeysWithValues: try reference.summaries().map { ($0.id, $0) })
        #expect(actual == expected)
        #expect(actual.count == 15)
        #expect(Set(actual.values.compactMap(\.context)).count > 1)
    }

    @Test func aStoppedRestoreAddsTheRestWhenRunAgain() async throws {
        let records = Self.records()
        let (reference, _) = try PerfGuardTests.outdatedLibrary()
        _ = try reference.saveAll(records, settings: Self.settings, now: PerfData.now)

        let (library, _) = try PerfGuardTests.outdatedLibrary()
        let first = try #require(try library.makeRestore(records, settings: Self.settings, now: PerfData.now))
        for _ in 0..<2 { _ = try await Self.step(first) }
        #expect(first.saved == 2)
        #expect(!first.isDone)
        #expect(try library.summaries().count == 11)

        // What a second restore does: the merge keeps the records the phone does not have yet.
        let have = Set(try library.summaries().map(\.id))
        let rest = records.filter { !have.contains($0.id) }
        #expect(rest.count == 4)
        let second = try #require(try library.makeRestore(rest, settings: Self.settings, now: PerfData.now))
        try second.runHere()
        #expect(second.saved == 4)

        let actual = Dictionary(uniqueKeysWithValues: try library.summaries().map { ($0.id, $0) })
        let expected = Dictionary(uniqueKeysWithValues: try reference.summaries().map { ($0.id, $0) })
        #expect(actual == expected)
    }

    @Test func aSaveDuringAStepMakesTheStepRunAgain() async throws {
        let arrival = PerfData.session(kind: .training, startDate: PerfData.now.addingTimeInterval(-3600), minutes: 4,
                                       seed: 960)
        let records = Self.records(3)

        let (reference, _) = try PerfGuardTests.outdatedLibrary()
        _ = try reference.saveAll([records[0]], settings: Self.settings, now: PerfData.now)
        try reference.save(arrival, settings: Self.settings, now: PerfData.now)
        _ = try reference.saveAll(Array(records.dropFirst()), settings: Self.settings, now: PerfData.now)

        let (library, _) = try PerfGuardTests.outdatedLibrary()
        let job = try #require(try library.makeRestore(records, settings: Self.settings, now: PerfData.now))
        _ = try await Self.step(job)
        let work = try #require(try job.next())
        try library.save(arrival, settings: Self.settings, now: PerfData.now)
        let done = job.finish(work, with: work.run())
        #expect(!done)
        #expect(job.saved == 1)
        while try await Self.step(job) {}
        #expect(job.saved == 3)

        let actual = Dictionary(uniqueKeysWithValues: try library.summaries().map { ($0.id, $0) })
        let expected = Dictionary(uniqueKeysWithValues: try reference.summaries().map { ($0.id, $0) })
        #expect(actual == expected)
    }

    @Test func aRecordWhoseSaveThrowsCountsAsFailed() throws {
        let store = FailingSaveStore()
        let library = SessionLibrary(store: store, calendar: PerfData.calendar)
        let records = Self.records(3)
        store.failing = records[1].id
        let job = try #require(try library.makeRestore(records, settings: Self.settings, now: PerfData.now))
        try job.runHere()
        #expect(job.saved == 2)
        #expect(job.failed == 1)
        #expect(Set(try library.summaries().map(\.id)) == [records[0].id, records[2].id])
    }

    // #558: the restore's records on the device, and the resume after a kill.

    @Test func aKilledRestoreResumesFromItsFileWithTheSummariesOfAnUninterruptedRun() async throws {
        // Records as a backup holds them: it stores sessions in the compact form too, so the file loses nothing more.
        let records = try Self.records().map { try CompactSessionCodec.decode(CompactSessionCodec.encode($0)) }
        let (reference, _) = try PerfGuardTests.outdatedLibrary()
        _ = try reference.saveAll(records, settings: Self.settings, now: PerfData.now)

        let (library, store) = try PerfGuardTests.outdatedLibrary()
        let first = try #require(try library.makeRestore(records, settings: Self.settings, now: PerfData.now))
        let file = PendingRestoreFile(total: first.total, alreadyOnPhone: 2, skippedSessions: 1, skippedEntries: 0,
                                      records: first.remaining)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("RestoreFile-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let disk = PendingRestoreStore(url: dir.appendingPathComponent("pending.fbr"))
        try disk.save(file)
        for _ in 0..<2 { _ = try await Self.step(first) }
        #expect(first.saved == 2)
        let writesBeforeKill = store.recordWrites

        // The process is gone: only the file and the store are left.
        let loaded = try #require(disk.load())
        #expect(loaded.records.count == 6)
        #expect(loaded.alreadyOnPhone == 2 && loaded.skippedSessions == 1)
        let resumed = try library.resumeRestore(loaded, settings: Self.settings, now: PerfData.now)
        #expect(resumed.saved == 2)
        #expect(resumed.total == 6)
        while try await Self.step(resumed) {}
        #expect(resumed.saved == 6)
        #expect(resumed.failed == 0)
        #expect(store.recordWrites == writesBeforeKill + 4)

        let actual = Dictionary(uniqueKeysWithValues: try library.summaries().map { ($0.id, $0) })
        let expected = Dictionary(uniqueKeysWithValues: try reference.summaries().map { ($0.id, $0) })
        #expect(actual == expected)

        disk.remove()
        #expect(!disk.exists)
    }

    @Test func aResumeWithEverythingStoredOnlyEnds() throws {
        let records = Self.records(3)
        let (library, store) = try PerfGuardTests.outdatedLibrary()
        try #require(try library.makeRestore(records, settings: Self.settings, now: PerfData.now)).runHere()
        let writes = store.recordWrites
        let file = PendingRestoreFile(total: 3, alreadyOnPhone: 0, skippedSessions: 0, skippedEntries: 0, records: records)
        let resumed = try library.resumeRestore(file, settings: Self.settings, now: PerfData.now)
        #expect(resumed.isDone)
        #expect(resumed.saved == 3)
        #expect(try resumed.next() == nil)
        #expect(store.recordWrites == writes)
    }

    @Test func anUnreadableFileIsRemovedAndNothingResumes() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("RestoreFile-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let disk = PendingRestoreStore(url: dir.appendingPathComponent("pending.fbr"))
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("garbage".utf8).write(to: disk.url)
        let loaded = disk.load()
        #expect(loaded == nil)
        #expect(!disk.exists)
    }

    // #560: a second restore keeps what the first had not saved.

    @Test func aSecondRestoreKeepsTheRestOfTheFirst() async throws {
        let all = Self.records(6)
        let (reference, _) = try PerfGuardTests.outdatedLibrary()
        _ = try reference.saveAll(all, settings: Self.settings, now: PerfData.now)

        let (library, _) = try PerfGuardTests.outdatedLibrary()
        let first = try #require(try library.makeRestore(Array(all[0..<4]), settings: Self.settings, now: PerfData.now))
        for _ in 0..<2 { _ = try await Self.step(first) }
        // The second backup holds one record of the first's rest and the two new ones.
        let second = try #require(try library.makeRestore(Array(all[3...]), settings: Self.settings, now: PerfData.now,
                                                          carrying: first))
        #expect(second.remaining.map(\.id) == [all[2].id, all[3].id, all[4].id, all[5].id])
        #expect(second.saved == 2)
        #expect(second.total == 6)
        try second.runHere()
        #expect(second.saved == 6)

        let actual = Dictionary(uniqueKeysWithValues: try library.summaries().map { ($0.id, $0) })
        let expected = Dictionary(uniqueKeysWithValues: try reference.summaries().map { ($0.id, $0) })
        #expect(actual.count == expected.count)
        #expect(Set(actual.keys) == Set(expected.keys))
    }

    /// #577, #581: a restore started while the file of a killed one was read takes the file's records in place.
    @Test func aFileReadDuringARestoreIsAdoptedByTheRunningRestore() async throws {
        let all = Self.records(6)
        let (library, _) = try PerfGuardTests.outdatedLibrary()
        let running = try #require(try library.makeRestore(Array(all[0..<3]), settings: Self.settings, now: PerfData.now))
        _ = try await Self.step(running)
        // The file holds the killed run's records: one the running restore saved, one it holds, three it does not know.
        let added = try running.adopt([all[0], all[2], all[3], all[4], all[5]])
        #expect(added == 3)
        #expect(running.remaining.map(\.id) == [all[1].id, all[2].id, all[3].id, all[4].id, all[5].id])
        #expect(running.saved == 1)
        #expect(running.total == 6)
        try running.runHere()
        #expect(running.saved == 6)
        #expect(Set(try library.summaries().map(\.id)).isSuperset(of: all.map(\.id)))
    }

    @Test func adoptingWhileAStepIsInFlightKeepsTheStep() async throws {
        let all = Self.records(4)
        let (library, _) = try PerfGuardTests.outdatedLibrary()
        let running = try #require(try library.makeRestore(Array(all[0..<2]), settings: Self.settings, now: PerfData.now))
        let work = try #require(try running.next())
        try running.adopt(Array(all[1...]))
        let summary = await Task.detached { work.run() }.value
        #expect(running.finish(work, with: summary))
        #expect(running.saved == 1)
        #expect(running.total == 4)
        try running.runHere()
        #expect(running.saved == 4)
        #expect(Set(try library.summaries().map(\.id)).isSuperset(of: all.map(\.id)))
    }

    @Test func adoptingLeavesOutStoredAndKnownRecords() throws {
        let all = Self.records(3)
        let (library, _) = try PerfGuardTests.outdatedLibrary()
        let running = try #require(try library.makeRestore(Array(all[0..<2]), settings: Self.settings, now: PerfData.now))
        try running.runHere()
        #expect(try running.adopt(all) == 1)
        #expect(try running.adopt(all) == 0)
        #expect(running.total == 3)
        #expect(running.remaining.map(\.id) == [all[2].id])
    }

    @Test func noRecordsNeedNoRun() throws {
        let library = SessionLibrary(store: InMemorySessionStore(), calendar: PerfData.calendar)
        let none = try library.makeRestore([], settings: Self.settings, now: PerfData.now)
        let nothing = none == nil
        #expect(nothing)
    }

    /// #569: a run of `.all` asked for mid-restore owes the records still to be saved, so a kill leaves none behind.
    @Test func aRunOfAllDuringARestoreOwesTheRecordsNotSavedYet() async throws {
        let records = Self.records()
        let (library, _) = try PerfGuardTests.outdatedLibrary()
        let job = try #require(try library.makeRestore(records, settings: Self.settings, now: PerfData.now))
        for _ in 0..<2 { _ = try await Self.step(job) }

        let stored = try library.store.storedIDs()
        let owed = SessionReindex.owedDuringRestore(pending: [], stored: stored, restore: job)
        #expect(Set(owed) == Set(stored).union(records.map(\.id)))
        #expect(job.remainingIDs == records.suffix(4).map(\.id))

        while try await Self.step(job) {}
        let run = try #require(try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now,
                                                       carryOver: Set(owed)))
        #expect(Set(run.pending) == Set(try library.summaries().map(\.id)))
    }

    @Test func fileStoreStampsARowWithItsFilesModificationDate() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("RowStamp-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = try FileSessionStore(directory: dir)
        let library = SessionLibrary(store: store, calendar: PerfData.calendar)
        let record = Self.records(1)[0]
        _ = try library.save(record, settings: Self.settings, now: PerfData.now)
        let later = Date(timeIntervalSince1970: 1_700_000_000)
        try FileManager.default.setAttributes([.modificationDate: later],
                                              ofItemAtPath: dir.appendingPathComponent("\(record.id.uuidString).json").path)
        #expect(try store.rowStamp(record.id) == later)
    }
}

private final class FailingSaveStore: SessionStore {
    struct Failure: Error {}
    private let inner = InMemorySessionStore()
    var failing: UUID?

    func summaries() throws -> [SessionSummary] { try inner.summaries() }
    func record(_ id: UUID) throws -> SessionRecord { try inner.record(id) }
    func save(_ record: SessionRecord, summary: SessionSummary) throws {
        if record.id == failing { throw Failure() }
        try inner.save(record, summary: summary)
    }
    func delete(_ id: UUID) throws { try inner.delete(id) }
}
