import Foundation

extension SessionSummary {
    /// Made by an older analysis, or saved before a field the analysis now fills (the heart-rate profile, the pitch
    /// link): a reindex recomputes it after an update.
    public var isOutdated: Bool {
        (analysisVersion ?? 0) < Self.currentAnalysisVersion || needsHeartRateProfile || pitchLink == nil
    }

    /// The women's own bands are stored only with women's values: a summary saved with that choice before they existed
    /// lacks them, and one a stopped recompute left behind after a switch to men's values still has them.
    func ownBandsDiffer(from values: ReferenceValues) -> Bool {
        (womenStandardHighSpeedMeters != nil) != (values == .women)
    }
}

/// Which summaries a reindex recomputes.
public enum ReindexScope: Sendable {
    /// The outdated ones (`SessionSummary.isOutdated`), after an app update.
    case outdated
    /// Every summary: a setting the analysis reads changed, a new pitch included (docs/PERFORMANCE.md, T2).
    case all
}

/// A stored row a reindex could not read, as it stood then: once its row changes (`SessionStore.rowStamp`) it is
/// tried again. The app keeps these on the device, so a row that never decodes does not start a run at every launch.
public struct UnreadableRow: Hashable, Codable, Sendable {
    public let id: UUID
    public let stamp: Date?

    public init(id: UUID, stamp: Date?) {
        self.id = id
        self.stamp = stamp
    }
}

/// The rows runs could not read, tied to the app build that failed to read them: a new build may read them, so the
/// list is dropped when the build differs. The app keeps this on the device.
public struct UnreadableRows: Hashable, Codable, Sendable {
    public var build: String
    public var rows: Set<UnreadableRow>

    public init(build: String, rows: Set<UnreadableRow> = []) {
        self.build = build
        self.rows = rows
    }

    /// The rows to leave out for `build`: none when another build wrote the list.
    public func rows(for build: String) -> Set<UnreadableRow> {
        self.build == build ? rows : []
    }

    /// The list for `build` with `new` added; a row in `new` replaces the older entry for its id.
    public func remembering(_ new: [UnreadableRow], build: String) -> UnreadableRows {
        let ids = Set(new.map(\.id))
        return UnreadableRows(build: build, rows: Set(rows(for: build).filter { !ids.contains($0.id) }).union(new))
    }
}

/// What a reindex's analysis reads besides the record and the other summaries, fixed when the run is made.
struct ReindexInputs: Sendable {
    let settings: AppSettings
    let now: Date
    let calendar: Calendar
    let guidedSprints: [GuidedSprintSpeed]
    let restingHeartRate: Double?
}

/// One session of a reindex, ready to analyse off the caller's actor: its stored bytes, the other summaries as they
/// stood when it was read and the run's inputs. `run()` reads and writes nothing.
public struct ReindexWork: Sendable {
    public let id: UUID
    let stored: StoredRecord
    let others: [SessionSummary]
    let inputs: ReindexInputs
    /// `SessionLibrary.revision` when the bytes and `others` were read.
    let revision: Int

    public func run() throws -> SessionSummary {
        let record = try stored.decode()
        let context = SessionLibrary.context(now: inputs.now, settings: inputs.settings, others: others,
                                             calendar: inputs.calendar, guidedSprints: inputs.guidedSprints,
                                             restingHeartRate: inputs.restingHeartRate)
        return SessionSummary(record: record,
                              analysis: SessionAnalysis(record: record, settings: inputs.settings, context: context))
    }
}

/// A reindex one session at a time (docs/PERFORMANCE.md, T1): `next()` reads a session where the store lives,
/// `ReindexWork.run()` analyses it anywhere, `finish` saves its summary. It can stop between two sessions: a later run
/// continues with the summaries still outdated and, for a run of `.all`, with `pending`, which the caller keeps.
///
/// Order and anchors are those of the run in one go it replaced: newest first, each session's anchors from the other
/// summaries as they stand when its turn comes, those already recomputed included. The store is read once, and again
/// only after the library saved or deleted a session meanwhile (PERFORMANCE.md: reading before every session was
/// quadratic in the library).
public final class SessionReindex {
    public let library: SessionLibrary
    /// Sessions still to recompute, newest first.
    public private(set) var pending: [UUID]
    /// How many sessions the run started with.
    public let total: Int
    /// Sessions whose record could not be read or analysed; they keep their summary.
    public private(set) var skipped: [UUID] = []
    /// `skipped`, each as its row stands now.
    public private(set) var skippedRows: [UnreadableRow] = []
    private let inputs: ReindexInputs
    /// Every stored summary, those recomputed so far as saved.
    private var current: [SessionSummary]
    /// The `library.revision` that `current` reflects.
    private var knownRevision: Int

    init(library: SessionLibrary, pending: [UUID], current: [SessionSummary], inputs: ReindexInputs) {
        self.library = library
        self.pending = pending
        self.current = current
        self.inputs = inputs
        total = pending.count
        knownRevision = library.revision
    }

    /// The next session to recompute, or `nil` when none is left. After a save or delete through the library it reads
    /// the summaries again first, so the anchors include a new session and a deleted one drops out.
    public func next() throws -> ReindexWork? {
        if library.revision != knownRevision {
            current = try library.store.summaries()
            knownRevision = library.revision
            let stored = Set(try library.store.storedIDs())
            pending.removeAll { !stored.contains($0) }
        }
        while let id = pending.first {
            do {
                let stored = try library.store.storedRecord(id)
                return ReindexWork(id: id, stored: stored, others: current.filter { $0.id != id }, inputs: inputs,
                                   revision: knownRevision)
            } catch {
                pending.removeFirst()
                skip(id)
            }
        }
        return nil
    }

    /// Saves the summary `work` produced and returns `true`, unless the library saved or deleted a session since
    /// `work` was read: then nothing is saved, `false`, and `next()` gives the same session again, read anew.
    /// `summary == nil`: the record could not be analysed; the session keeps its summary.
    @discardableResult
    public func finish(_ work: ReindexWork, with summary: SessionSummary?) throws -> Bool {
        guard library.revision == work.revision, pending.first == work.id else { return false }
        if let summary, summary.id == work.id {
            try library.saveReindexed(summary)
            knownRevision = library.revision
            if let index = current.firstIndex(where: { $0.id == work.id }) {
                current[index] = summary
            } else {
                current.append(summary)
                current.sort { $0.startDate > $1.startDate }
            }
        } else {
            skip(work.id)
        }
        pending.removeFirst()
        return true
    }

    private func skip(_ id: UUID) {
        skipped.append(id)
        skippedRows.append(UnreadableRow(id: id, stamp: try? library.store.rowStamp(id)))
    }

    /// Every step on the calling thread: the synchronous `reindex` calls and the tests.
    public func runHere() throws {
        while let work = try next() {
            try finish(work, with: try? work.run())
        }
    }
}
