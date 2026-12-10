import Foundation
import Testing
@testable import AppCore

/// The cheap guards of review wave 8 (performance, docs/PERFORMANCE.md): each fix keeps its results identical to the
/// code it replaced, kept here as a reference where it matters, and the work that grew with the library stays counted.
struct PerfGuardTests {
    /// Nine short sessions saved with an older analysis: no sustained top speed or heart rate yet, so the
    /// anchors move while a reindex goes through them, as after the analysis version 8 update.
    static func outdatedLibrary() throws -> (SessionLibrary, EncodedSessionStore) {
        let store = EncodedSessionStore()
        let library = SessionLibrary(store: store, calendar: PerfData.calendar)
        let settings = PerfData.settings
        for index in 0..<9 {
            let start = PerfData.now.addingTimeInterval(-Double(9 - index) * 3 * 86_400)
            let record = PerfData.session(kind: index % 3 == 2 ? .match : .training, startDate: start, minutes: 5,
                                          seed: UInt64(700 + index))
            var summary = try library.save(record, settings: settings, now: start.addingTimeInterval(3600))
            summary.sustainedTopSpeed = nil
            summary.sustainedMaxHeartRate = nil
            summary.analysisVersion = 7
            try store.save(record, summary: summary)
        }
        return (library, store)
    }

    /// `SessionLibrary.reindex` before review wave 8: the store read again before every session.
    static func referenceReindex(_ library: SessionLibrary, settings: AppSettings, now: Date) throws {
        for summary in try library.store.summaries() {
            let record = try library.store.record(summary.id)
            let analysis = try SessionAnalysis(record: record, settings: settings,
                                               context: library.context(now: now, settings: settings, excluding: record.id))
            try library.store.save(record, summary: SessionSummary(record: record, analysis: analysis))
        }
    }

    @Test func reindexGivesTheSummariesOfTheStoreReadBeforeEverySession() throws {
        var settings = PerfData.settings
        settings.speedZoneMode = .personal
        let (reference, _) = try Self.outdatedLibrary()
        try Self.referenceReindex(reference, settings: settings, now: PerfData.now)
        let (library, store) = try Self.outdatedLibrary()
        let before = store.summaryReads
        let writesBefore = store.recordWrites
        let reindexed = try library.reindexIfOutdated(settings: settings, now: PerfData.now)
        // One read of every summary for the whole library, not one per session.
        let reads = store.summaryReads - before
        #expect(reindexed)
        #expect(reads == 1)
        // A reindex changes summaries only: no record is encoded and written again.
        #expect(store.recordWrites == writesBefore)
        let expected = try reference.summaries()
        let actual = try library.summaries()
        #expect(actual == expected)
        // The anchors did move during the run, so the order of the reads mattered.
        #expect(Set(actual.compactMap(\.context)).count > 1)
    }

    /// A new session from the watch reads the summaries once: for its stored anchors (none yet) and for the others'.
    @Test func savingANewSessionReadsTheSummariesOnce() throws {
        let (library, store) = try Self.outdatedLibrary()
        let start = PerfData.now.addingTimeInterval(-3600)
        let record = PerfData.session(kind: .training, startDate: start, minutes: 3, seed: 790)
        let before = store.summaryReads
        let saved = try library.save(record, settings: PerfData.settings, now: PerfData.now)
        let reads = store.summaryReads - before
        #expect(reads == 1)
        let others = try store.summaries().filter { $0.id != record.id }
        let expected = try library.context(now: PerfData.now, settings: PerfData.settings, excluding: record.id)
        #expect(others.count == 9)
        #expect(saved.context == expected)
    }

    /// A backup restore saves every new session through `saveAll`: one read of the summaries for the batch, and the
    /// summaries a loop of `save` calls gives.
    @Test func restoreSavesASessionBatchWithOneSummaryRead() throws {
        let settings = PerfData.settings
        var records: [SessionRecord] = []
        for index in 0..<6 {
            let kind: SessionKind = index % 3 == 2 ? .match : .training
            let start = PerfData.now.addingTimeInterval(-Double(6 - index) * 2 * 86_400)
            records.append(PerfData.session(kind: kind, startDate: start, minutes: 4, seed: UInt64(800 + index)))
        }
        let (reference, _) = try Self.outdatedLibrary()
        for record in records { try reference.save(record, settings: settings, now: PerfData.now) }
        let (library, store) = try Self.outdatedLibrary()
        let before = store.summaryReads
        let result = try library.saveAll(records, settings: settings, now: PerfData.now)
        #expect(result.saved == 6)
        #expect(result.failed == 0)
        #expect(store.summaryReads - before == 1)
        // By id: sessions on the same day come back in either order.
        let actual = Dictionary(uniqueKeysWithValues: try library.summaries().map { ($0.id, $0) })
        let expected = Dictionary(uniqueKeysWithValues: try reference.summaries().map { ($0.id, $0) })
        #expect(actual == expected)
        #expect(try library.summaries().count == 15)
    }

    /// Today's rows under the readiness signs read neither the day advice nor the training memory, so the phone
    /// builds their input without both (`AppModel.personalHint`): each would cost a whole advice per row.
    @Test func rowHintsIgnoreAdviceAndMemory() {
        let calendar = PerfData.calendar
        let memory = TrainingMemory.build(sessions: PerfData.lightSummaries, calibration: LoadCalibration(), now: PerfData.now,
                                          calendar: calendar)
        var said = 0
        for back in 0..<28 {
            var input = PersonalInsightInput(
                today: PerfData.now.addingTimeInterval(-Double(back) * 86_400), wellness: PerfData.wellness,
                sleep: PerfData.sleepNights, restingHeartRate: PerfData.restingHeartRate, morningHRV: PerfData.morningHRV,
                sessions: PerfData.lightSummaries, fixtures: PerfData.fixtures, warmUps: PerfData.warmUps, warmUpReminder: true,
                morningHeartRate: PerfData.morningHeartRate)
            let ids = ["wellness", "sleep", "restingHR", "hrv"]
            let plain = ids.map { PersonalInsights.rowHint(component: $0, input, calendar: calendar) }
            input.advice = TrainingAdvice(type: .recovery, reasons: ["A reason"], tip: "A tip")
            input.memory = memory
            #expect(ids.map { PersonalInsights.rowHint(component: $0, input, calendar: calendar) } == plain)
            said += plain.compactMap { $0 }.count
        }
        // The data gives the rows something to say, so the comparison covers real hints.
        #expect(said > 0)
    }

    /// The cheap check in front of `isDate(_:inSameDayAs:)` never changes its answer, also on the days the clocks
    /// change and on the day Samoa skipped.
    @Test func sameDayAgreesWithTheCalendar() throws {
        let cases: [(zone: String, days: [String])] = [
            ("Europe/Prague", ["2026-03-29", "2026-10-25", "2026-11-30"]),
            ("America/New_York", ["2026-03-08", "2026-11-01"]),
            ("Australia/Lord_Howe", ["2026-04-05", "2026-10-04"]),
            ("Pacific/Apia", ["2011-12-29", "2011-12-31"]),
            ("Asia/Kolkata", ["2026-06-15"]),
        ]
        var checked = 0, same = 0
        for (zone, days) in cases {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = try #require(TimeZone(identifier: zone))
            for text in days {
                let parts = text.split(separator: "-").compactMap { Int($0) }
                let day = try #require(calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12)))
                for hours in stride(from: -50.0, through: 50.0, by: 0.5) {
                    let other = day.addingTimeInterval(hours * 3600)
                    let expected = calendar.isDate(other, inSameDayAs: day)
                    #expect(calendar.isSameDay(other, day) == expected, "\(zone) \(text) \(hours) h")
                    checked += 1
                    if expected { same += 1 }
                }
            }
        }
        #expect(checked > 1_000 && same > 0)
    }
}
