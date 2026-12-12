import Foundation

/// One record of a restore, ready to analyse off the caller's actor: the record, the stored summaries as they stood
/// when it was read and the run's inputs. `run()` reads and writes nothing.
public struct RestoreWork: Sendable {
    public let record: SessionRecord
    let summaries: [SessionSummary]
    let inputs: ReindexInputs
    /// `SessionLibrary.revision` when `summaries` were read.
    let revision: Int

    public func run() -> SessionSummary {
        SessionSummary(record: record, analysis: SessionLibrary.analysis(record, summaries: summaries, inputs: inputs))
    }
}

/// A backup restore's new sessions one record at a time (docs/PERFORMANCE.md, backup restore): `next()` hands out a
/// record where the store lives, `RestoreWork.run()` analyses it anywhere, `finish` saves it. It can stop between two
/// records; what was not saved is not restored, and a second restore adds it.
///
/// Order and anchors are those of `SessionLibrary.saveAll`: in the order given, each record's anchors from the stored
/// summaries plus those of the records saved before it. The summaries are read once, and again only after the library
/// saved or deleted a session meanwhile.
public final class SessionRestore {
    public let library: SessionLibrary
    public let total: Int
    /// Records saved so far, those of the run this one carries on included.
    public private(set) var saved: Int
    /// Records whose save failed; the others are saved.
    public private(set) var failed: Int
    private let records: [SessionRecord]
    private var position = 0
    private let inputs: ReindexInputs
    /// Every stored summary, those of the records saved so far included.
    private var current: [SessionSummary]
    /// The `library.revision` that `current` reflects.
    private var knownRevision: Int

    init(library: SessionLibrary, records: [SessionRecord], current: [SessionSummary], inputs: ReindexInputs,
         savedBefore: Int = 0, failedBefore: Int = 0) {
        self.library = library
        self.records = records
        self.current = current
        self.inputs = inputs
        saved = savedBefore
        failed = failedBefore
        total = savedBefore + failedBefore + records.count
        knownRevision = library.revision
    }

    public var isDone: Bool { position >= records.count }

    /// The records not saved yet, in order.
    public var remaining: [SessionRecord] { Array(records[position...]) }

    /// The ids of the records not saved yet.
    public var remainingIDs: [UUID] { records[position...].map(\.id) }

    /// The next record to save, or `nil` when none is left. After a save or delete through the library it reads the
    /// summaries again first.
    public func next() throws -> RestoreWork? {
        guard position < records.count else { return nil }
        if library.revision != knownRevision {
            current = try library.store.summaries()
            knownRevision = library.revision
        }
        return RestoreWork(record: records[position], summaries: current, inputs: inputs, revision: knownRevision)
    }

    /// Saves `work`'s record with `summary` and returns `true`, unless the library saved or deleted a session since
    /// `work` was read: then nothing is saved, `false`, and `next()` gives the same record again, read anew. A save
    /// that throws counts the record as failed and goes on.
    @discardableResult
    public func finish(_ work: RestoreWork, with summary: SessionSummary) -> Bool {
        guard library.revision == work.revision, position < records.count, records[position].id == work.record.id else {
            return false
        }
        do {
            try library.saveRestored(work.record, summary: summary)
            current.removeAll { $0.id == summary.id }
            current.append(summary)
            current.sort { $0.startDate > $1.startDate }
            saved += 1
        } catch {
            failed += 1
        }
        knownRevision = library.revision
        position += 1
        return true
    }

    /// Every step on the calling thread: the tests.
    public func runHere() throws {
        while let work = try next() {
            finish(work, with: work.run())
        }
    }
}
