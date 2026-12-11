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

    @Test func noRecordsNeedNoRun() throws {
        let library = SessionLibrary(store: InMemorySessionStore(), calendar: PerfData.calendar)
        let none = try library.makeRestore([], settings: Self.settings, now: PerfData.now)
        let nothing = none == nil
        #expect(nothing)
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
