import Foundation
import Testing
@testable import AppCore

/// T1 and T2 (docs/PERFORMANCE.md): the reindex goes one session at a time, stops between two and continues to the
/// summaries of a run in one go; a save or delete during a step makes the step run again.
struct ReindexTests {
    static var settings: AppSettings {
        var settings = PerfData.settings
        settings.speedZoneMode = .personal
        return settings
    }

    /// Six short trainings saved by an older analysis (no sustained values yet), like `PerfGuardTests.outdatedLibrary`
    /// without its 90-minute matches.
    static func lightOutdatedLibrary() throws -> (SessionLibrary, EncodedSessionStore) {
        let store = EncodedSessionStore()
        let library = SessionLibrary(store: store, calendar: PerfData.calendar)
        for index in 0..<6 {
            let start = PerfData.now.addingTimeInterval(-Double(6 - index) * 2 * 86_400)
            let record = PerfData.session(kind: .training, startDate: start, minutes: 4, seed: UInt64(900 + index))
            var summary = try library.save(record, settings: settings, now: start.addingTimeInterval(3600))
            summary.sustainedTopSpeed = nil
            summary.sustainedMaxHeartRate = nil
            summary.analysisVersion = 7
            try store.save(record, summary: summary)
        }
        return (library, store)
    }

    /// The light library with every summary current (standard zones).
    static func currentLibrary() throws -> (SessionLibrary, EncodedSessionStore) {
        let (library, store) = try lightOutdatedLibrary()
        try library.reindexIfOutdated(settings: PerfData.settings, now: PerfData.now)
        return (library, store)
    }

    /// One step as the phone runs it: read here, analyse on another thread, save here. `false`: nothing was left.
    @discardableResult
    static func step(_ job: SessionReindex) async throws -> Bool {
        guard let work = try job.next() else { return false }
        let summary = try await Task.detached { try work.run() }.value
        try job.finish(work, with: summary)
        return true
    }

    static func finishAll(_ job: SessionReindex) async throws {
        var steps = 0
        while try await step(job) {
            steps += 1
            if steps > 100 {
                Issue.record("The run did not end")
                return
            }
        }
    }

    /// Version 15 took the decelerations out of the mechanical load: a summary of version 14 is recomputed once.
    @Test func aSummaryOfVersion14IsRecomputedUnderVersion15() throws {
        #expect(SessionSummary.currentAnalysisVersion == 15)
        let store = InMemorySessionStore()
        let library = SessionLibrary(store: store, calendar: PerfData.calendar)
        let start = PerfData.now.addingTimeInterval(-86_400)
        let record = PerfData.session(kind: .training, startDate: start, minutes: 4, seed: 940)
        var summary = try library.save(record, settings: Self.settings, now: start.addingTimeInterval(3600))
        summary.analysisVersion = 14
        try store.save(record, summary: summary)
        #expect(try library.summaries().allSatisfy(\.isOutdated))

        #expect(try library.reindexIfOutdated(settings: Self.settings, now: PerfData.now))
        #expect(try library.summaries().allSatisfy { $0.analysisVersion == 15 && !$0.isOutdated })
        #expect(try !library.reindexIfOutdated(settings: Self.settings, now: PerfData.now))
    }

    @Test func aStoppedReindexContinuesToTheSummariesOfOneRun() async throws {
        let (reference, _) = try PerfGuardTests.outdatedLibrary()
        try PerfGuardTests.referenceReindex(reference, settings: Self.settings, now: PerfData.now)
        let expected = try reference.summaries()

        let (library, store) = try PerfGuardTests.outdatedLibrary()
        let made = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let first = try #require(made)
        let order = first.pending
        #expect(order.count == 9)

        for _ in 0..<4 {
            try await Self.step(first)
        }

        let writesBefore = store.summaryWrites
        let madeAgain = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let resumed = try #require(madeAgain)
        #expect(resumed.pending == Array(order.dropFirst(4)))
        #expect(resumed.total == 5)

        try await Self.finishAll(resumed)
        #expect(store.summaryWrites - writesBefore == 5)
        let actual = try library.summaries()
        #expect(actual == expected)
        #expect(actual.allSatisfy { !$0.isOutdated })
        #expect(Set(actual.compactMap(\.context)).count > 1)
    }

    @Test func aStoppedFullReindexContinuesFromTheSessionsItOwed() async throws {
        let (reference, _) = try Self.currentLibrary()
        try reference.reindex(settings: Self.settings, now: PerfData.now)
        let expected = try reference.summaries()

        let (library, store) = try Self.currentLibrary()
        let made = try library.makeReindex(.all, settings: Self.settings, now: PerfData.now)
        let first = try #require(made)
        #expect(first.pending.count == 6)
        for _ in 0..<2 {
            try await Self.step(first)
        }
        var owed = Set(first.pending)
        owed.insert(UUID())
        let writesBefore = store.summaryWrites

        let none = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let nothingOutdated = none == nil
        #expect(nothingOutdated)

        let madeAgain = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now, carryOver: owed)
        let resumed = try #require(madeAgain)
        #expect(resumed.pending == first.pending)
        #expect(resumed.pending.count == 4)
        try await Self.finishAll(resumed)
        #expect(store.summaryWrites - writesBefore == 4)
        let actual = try library.summaries()
        #expect(actual == expected)
    }

    @Test func aSessionSavedDuringAStepGivesTheSummariesOfSavingItBetweenSteps() async throws {
        let arrival = PerfData.session(kind: .training, startDate: PerfData.now.addingTimeInterval(-3600), minutes: 4,
                                       seed: 950)

        let (reference, _) = try Self.lightOutdatedLibrary()
        let madeReference = try reference.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let referenceRun = try #require(madeReference)
        for _ in 0..<2 {
            try await Self.step(referenceRun)
        }
        let savedBetween = try reference.save(arrival, settings: Self.settings, now: PerfData.now)
        try await Self.finishAll(referenceRun)
        let expected = try reference.summaries()

        let (library, _) = try Self.lightOutdatedLibrary()
        let madeRacing = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let racing = try #require(madeRacing)
        for _ in 0..<2 {
            try await Self.step(racing)
        }
        let next = try racing.next()
        let work = try #require(next)
        let saved = try library.save(arrival, settings: Self.settings, now: PerfData.now)
        let summary = try await Task.detached { try work.run() }.value
        let done = try racing.finish(work, with: summary)
        #expect(!done)
        let nextAgain = try racing.next()
        let again = try #require(nextAgain)
        #expect(again.id == work.id)
        try racing.finish(again, with: try again.run())
        try await Self.finishAll(racing)

        let actual = try library.summaries()
        #expect(saved == savedBetween)
        #expect(actual == expected)
        #expect(actual.count == 7)
        let stored = try #require(actual.first { $0.id == arrival.id })
        #expect(stored == saved)
        #expect(actual.allSatisfy { !$0.isOutdated })
    }

    @Test func aSessionDeletedDuringItsStepDropsOut() throws {
        let (library, store) = try Self.lightOutdatedLibrary()
        let made = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let job = try #require(made)
        let next = try job.next()
        let work = try #require(next)
        try library.delete(work.id)
        let done = try job.finish(work, with: try work.run())
        #expect(!done)
        let nextAgain = try job.next()
        let other = try #require(nextAgain)
        #expect(other.id != work.id)
        #expect(job.pending.count == 5)
        try job.runHere()
        let actual = try store.summaries()
        #expect(actual.count == 5)
        #expect(!actual.contains { $0.id == work.id })
        #expect(actual.allSatisfy { !$0.isOutdated })
        #expect(job.skipped.isEmpty)
    }

    @Test func aSessionThatCannotBeReadKeepsItsSummary() throws {
        let (library, store) = try Self.lightOutdatedLibrary()
        let broken = try library.summaries()[2]
        store.breakRecord(broken.id)
        let made = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let job = try #require(made)
        try job.runHere()
        #expect(job.skipped == [broken.id])
        let actual = try library.summaries()
        let kept = try #require(actual.first { $0.id == broken.id })
        #expect(kept == broken)
        #expect(actual.filter { $0.id != broken.id }.allSatisfy { !$0.isOutdated })

        let again = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let retry = try #require(again)
        #expect(retry.pending == [broken.id])
    }

    /// #439: a row whose summary cannot be read is rebuilt from its record, whatever the scope.
    @Test(arguments: [ReindexScope.outdated, ReindexScope.all])
    func aRowWithAnUnreadableSummaryIsRebuiltFromItsRecord(scope: ReindexScope) async throws {
        let (library, store) = try Self.currentLibrary()
        let lost = try library.summaries()[2]
        store.hideSummary(lost.id)
        #expect(try library.summaries().count == 5)

        let made = try library.makeReindex(scope, settings: Self.settings, now: PerfData.now)
        let job = try #require(made)
        #expect(job.pending.contains(lost.id))
        #expect(job.pending.last == lost.id)
        try await Self.finishAll(job)

        let actual = try library.summaries()
        #expect(actual.count == 6)
        let rebuilt = try #require(actual.first { $0.id == lost.id })
        #expect(!rebuilt.isOutdated)
        #expect(rebuilt.id == lost.id)
        #expect(job.skipped.isEmpty)
        let again = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let nothingLeft = again == nil
        #expect(nothingLeft)
    }

    @Test func aRowWithAnUnreadableSummaryStaysInARunAfterARevisionChange() async throws {
        let (library, store) = try Self.currentLibrary()
        let lost = try library.summaries()[1]
        store.hideSummary(lost.id)
        let made = try library.makeReindex(.all, settings: Self.settings, now: PerfData.now)
        let job = try #require(made)
        try await Self.step(job)
        let arrival = PerfData.session(kind: .training, startDate: PerfData.now.addingTimeInterval(-3600), minutes: 4,
                                       seed: 951)
        try library.save(arrival, settings: Self.settings, now: PerfData.now)
        try await Self.finishAll(job)

        let actual = try library.summaries()
        #expect(actual.count == 7)
        #expect(actual.contains { $0.id == lost.id })
        #expect(job.skipped.isEmpty)
    }

    @Test func anUnreadableSummaryOfAnUnreadableRecordStaysSkipped() throws {
        let (library, store) = try Self.currentLibrary()
        let lost = try library.summaries()[0]
        store.hideSummary(lost.id)
        store.breakRecord(lost.id)
        let made = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let job = try #require(made)
        try job.runHere()
        #expect(job.skipped == [lost.id])
        #expect(try library.summaries().count == 5)
    }

    @Test func anUnreadableRowIsNotTriedAgainUntilItChanges() throws {
        let (library, store) = try Self.currentLibrary()
        let lost = try library.summaries()[0]
        store.hideSummary(lost.id)
        store.breakRecord(lost.id)
        store.touch(lost.id)
        let first = try #require(try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now))
        try first.runHere()
        #expect(first.skippedRows == [UnreadableRow(id: lost.id, stamp: Date(timeIntervalSince1970: 1))])

        let remembered = Set(first.skippedRows)
        let again = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now, ignoring: remembered)
        let allAgain = try library.makeReindex(.all, settings: Self.settings, now: PerfData.now, ignoring: remembered)
        let nothing = again == nil
        #expect(nothing)
        #expect(try #require(allAgain).pending.contains(lost.id) == false)

        store.touch(lost.id)
        let changed = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now, ignoring: remembered)
        #expect(try #require(changed).pending == [lost.id])
    }

    @Test func aCurrentLibraryNeedsNoRun() throws {
        let (library, _) = try Self.currentLibrary()
        let outdated = try library.makeReindex(.outdated, settings: Self.settings, now: PerfData.now)
        let nothingOutdated = outdated == nil
        #expect(nothingOutdated)

        let empty = SessionLibrary(store: InMemorySessionStore(), calendar: PerfData.calendar)
        let all = try empty.makeReindex(.all, settings: Self.settings, now: PerfData.now)
        let nothingToDo = all == nil
        #expect(nothingToDo)
    }

    @Test func fileStoreReadsBytesAndSavesSummariesOnly() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ReindexTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = try FileSessionStore(directory: dir)
        let library = SessionLibrary(store: store, calendar: PerfData.calendar)
        let record = PerfData.session(kind: .training, startDate: PerfData.now, minutes: 4, seed: 960)
        var changed = try library.save(record, settings: PerfData.settings, now: PerfData.now)

        let decoded = try store.storedRecord(record.id).decode()
        #expect(decoded == record)

        let recordURL = dir.appendingPathComponent("\(record.id.uuidString).json")
        let before = try Data(contentsOf: recordURL)
        changed.name = "Recomputed"
        try store.saveSummary(changed)
        let after = try Data(contentsOf: recordURL)
        #expect(before == after)
        let stored = try store.summaries()
        #expect(stored == [changed])

        let missing = UUID()
        var stray = changed
        stray.id = missing
        #expect(throws: SessionStoreError.notFound(missing)) { try store.saveSummary(stray) }
    }

    /// #570: the remembered unreadable rows belong to the build that failed to read them.
    @Test func unreadableRowsAreTriedAgainByANewBuild() {
        let row = UnreadableRow(id: UUID(), stamp: nil)
        let list = UnreadableRows(build: "1.0 (5)").remembering([row], build: "1.0 (5)")
        #expect(list.rows(for: "1.0 (5)") == [row])
        #expect(list.rows(for: "1.0 (6)").isEmpty)

        let other = UnreadableRow(id: UUID(), stamp: nil)
        let newer = list.remembering([other], build: "1.0 (6)")
        #expect(newer.build == "1.0 (6)")
        #expect(newer.rows == [other])
    }
}
