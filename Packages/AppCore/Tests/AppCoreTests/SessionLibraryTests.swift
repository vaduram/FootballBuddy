import AppCore
import Foundation
import Testing

struct SessionLibraryTests {
    let now = Date(timeIntervalSince1970: 1_795_900_000)

    var settings: AppSettings {
        var s = AppSettings()
        s.birthYear = 1992
        s.pitches = [DemoData.pitch]
        return s
    }

    func demoMatch(seed: UInt64 = 18, effort: Int = 7) -> SessionRecord {
        DemoData.session(kind: .match, startDate: now.addingTimeInterval(-3600 * 3), effort: effort, seed: seed)
    }

    func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("fb-tests-\(UUID().uuidString)")
    }

    @Test func codecRoundTrip() throws {
        let record = demoMatch()

        let decoded = try SessionCodec.decode(SessionCodec.encode(record))

        #expect(decoded == record)
    }

    @Test func codecRejectsNewerSchema() throws {
        var record = demoMatch()
        record.schemaVersion = SessionRecord.currentSchemaVersion + 1
        let data = try SessionCodec.encode(record)

        #expect(throws: SessionCodecError.unsupportedSchema(SessionRecord.currentSchemaVersion + 1)) {
            try SessionCodec.decode(data)
        }
    }

    @Test func demoMatchAnalysis() throws {
        let record = demoMatch()
        let analysis = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))

        #expect(record.periodCount == 2)
        #expect(analysis.periods.map(\.activeSeconds) == [2700, 2700])
        #expect(analysis.report.duration == 5400)
        #expect(analysis.report.movement.meters > 6000 && analysis.report.movement.meters < 14000)
        #expect(analysis.sprints.count > 5)
        #expect(analysis.sprints.allSatisfy { $0.period == 0 ? $0.minute <= 45 : $0.minute >= 46 })
        // The whole recorded session: the break between the halves counts (decisions P13, Q1).
        #expect(record.recordedSeconds > record.activeSeconds)
        #expect(isClose(analysis.load ?? 0, 7 * record.recordedSeconds / 60))
        #expect(analysis.heatmap != nil)
        #expect(isClose(analysis.maxHeartRateUsed, 208 - 0.7 * 34))
    }

    @Test func secondHalfIsMirroredOnTheHeatmap() throws {
        let analysis = SessionAnalysis(record: demoMatch(), settings: settings, context: AnalysisContext(currentYear: 2026))
        let heatmap = try #require(analysis.heatmap)

        // The demo player's zone is (60, 44) m in the first half and (45, 24) m in the second,
        // which mirrors back onto (60, 44): most time lands in the attacking half, north of the
        // centre line, which is the left touchline's side when attacking east (the low rows).
        var right = 0.0, left = 0.0, top = 0.0, bottom = 0.0
        for row in 0..<heatmap.rows {
            for column in 0..<heatmap.columns {
                let value = heatmap.value(column: column, row: row)
                if column > heatmap.columns / 2 { right += value } else if column < heatmap.columns / 2 { left += value }
                if row > heatmap.rows / 2 { top += value } else if row < heatmap.rows / 2 { bottom += value }
            }
        }
        #expect(right > 1.5 * left)
        #expect(bottom > 1.5 * top)
    }

    @Test func fileStoreRoundTrip() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let library = SessionLibrary(store: try FileSessionStore(directory: directory))
        let record = demoMatch()

        let summary = try library.ingest(SessionCodec.encode(record), settings: settings, now: now)
        let reopened = SessionLibrary(store: try FileSessionStore(directory: directory))

        #expect(try reopened.summaries() == [summary])
        #expect(try reopened.store.record(record.id) == record)
    }

    @Test func detailsUpdateTheSummary() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        let record = demoMatch()
        try library.save(record, settings: settings, now: now)

        var details = record.details
        details.name = "Cup match"
        details.effort = 9
        let summary = try library.updateDetails(record.id, details: details, settings: settings, now: now)

        #expect(summary.name == "Cup match")
        #expect(summary.effort == 9)
        #expect(isClose(summary.load ?? 0, 9 * record.recordedSeconds / 60))
    }

    /// The watch sends again until it sees the phone's confirmation, so the same session can
    /// arrive after the player has already named it and rated the effort.
    @Test func resentSessionKeepsTheDetailsEnteredOnThePhone() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        var fromWatch = demoMatch()
        fromWatch.details.effort = nil
        let transfer = try SessionCodec.encodeForTransfer(fromWatch)
        try library.ingest(transfer, settings: settings, now: now)
        var details = fromWatch.details
        details.name = "Cup match"
        details.effort = 9
        try library.updateDetails(fromWatch.id, details: details, settings: settings, now: now)

        let summary = try library.ingest(transfer, settings: settings, now: now)

        let stored = try library.store.record(fromWatch.id)
        let effort = summary.effort
        let expectedEffort: Int? = 9
        let count = try library.summaries().count
        var expected = details
        expected.effortRatedAt = now
        #expect(stored.details == expected)
        #expect(summary.name == "Cup match")
        #expect(effort == expectedEffort)
        #expect(count == 1)
    }

    @Test func resentSessionKeepsTheHalvesSplitOnThePhone() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        var fromWatch = demoMatch()
        fromWatch.intervals = [ActiveInterval(period: 0, start: 0, end: fromWatch.intervals.last?.end ?? 0)]
        let transfer = try SessionCodec.encodeForTransfer(fromWatch)
        try library.ingest(transfer, settings: settings, now: now)
        let split = HalfTimeFinder.apply(HalfTimeSplit(breakStart: 2700, breakEnd: 3600, minute: 46), to: fromWatch)
        try library.save(split, settings: settings, now: now)

        try library.ingest(transfer, settings: settings, now: now)

        let stored = try library.store.record(fromWatch.id)
        #expect(stored.intervals == split.intervals)
        #expect(stored.periodCount == 2)
    }

    /// End tapped right after Start, or no GPS and no heart rate: the phone must still store it. The
    /// iPhone store keeps the summary as JSON, which refuses NaN; a session it cannot store is never
    /// confirmed, and the watch would send it again on every launch.
    @Test func sessionsWithoutDataStillStore() throws {
        var zeroLength = SessionRecord(kind: .match, startDate: now, plannedPeriods: 2, plannedPeriodMinutes: 45)
        zeroLength.intervals = [ActiveInterval(period: 0, start: 0, end: 0)]
        var noSamples = SessionRecord(kind: .training, startDate: now)
        noSamples.intervals = [ActiveInterval(period: 0, start: 0, end: 3600)]
        var oneOfEach = SessionRecord(kind: .match, startDate: now, plannedPeriods: 2, plannedPeriodMinutes: 45)
        oneOfEach.intervals = [ActiveInterval(period: 0, start: 0, end: 10)]
        oneOfEach.locations = [LocationSample(time: 1, coordinate: Fixture.north(0), horizontalAccuracy: 5)]
        oneOfEach.heartRates = [HeartRateSample(time: 1, bpm: 120)]

        let records = [SessionRecord(kind: .training, startDate: now), zeroLength, noSamples, oneOfEach]
        for record in records {
            let library = SessionLibrary(store: InMemorySessionStore())
            let summary = try library.ingest(SessionCodec.encodeForTransfer(record), settings: settings, now: now)
            let json = try JSONEncoder().encode(summary)
            #expect(!json.isEmpty)
            #expect(summary.id == record.id)
            #expect(try library.summaries().map(\.id) == [record.id])
            #expect(try JSONDecoder().decode(SessionSummary.self, from: json).id == record.id)
        }
    }

    @Test func deleteAndMissingRecord() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let library = SessionLibrary(store: try FileSessionStore(directory: directory))
        let record = demoMatch()
        try library.save(record, settings: settings, now: now)

        try library.delete(record.id)

        #expect(try library.summaries().isEmpty)
        #expect(throws: SessionStoreError.notFound(record.id)) {
            try library.store.record(record.id)
        }
    }

    @Test func personalZonesUseTheSecondBestTopSpeedOfTheYear() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        for record in DemoData.library(now: now) {
            try library.save(record, settings: settings, now: now)
        }
        let tops = try library.summaries().compactMap(\.sustainedTopSpeed).map { $0 * 3.6 }.sorted()
        let secondBest = tops[tops.count - 2]

        let context = try library.context(now: now)

        #expect(tops.count >= PersonalSpeeds.mssMinimumSessions)
        #expect((context.personalTopSpeedKmh ?? 0) <= secondBest + 1e-9)
        #expect((context.personalTopSpeedKmh ?? 0) > 0)
        #expect(context.currentYear >= 2026)
    }

    /// Decision Z16: a session started as the wrong kind is saved again as the other kind; its summary, the season and a
    /// default name follow.
    @Test func changingTheKindSavesTheSessionAsTheOtherKind() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        let training = DemoData.session(kind: .training, startDate: now.addingTimeInterval(-3600 * 3), effort: 6, seed: 13)
        try library.save(training, settings: settings, now: now)

        let summary = try library.changeKind(training.id, to: .match, details: training.details, settings: settings, now: now,
                                             language: .en)

        let stored = try library.store.record(training.id)
        let all = try library.summaries()
        let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let season = SeasonCalculator.summary(all, season: Season.containing(training.startDate, calendar: calendar),
                                              calendar: calendar)
        #expect(summary.kind == .match)
        #expect(stored.kind == .match)
        #expect(summary.name == "Match")
        #expect(stored.details.name == "Match")
        #expect(all.count == 1)
        #expect(season.matches == 1)
        #expect(season.trainings == 0)
    }

    /// A name the player gave stays, and so do the match's details for a switch back; a default name in another app
    /// language becomes the new kind's name.
    @Test func aChosenNameAndTheMatchDetailsStayWhenTheKindChanges() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        var match = demoMatch()
        match.details.opponent = "FK Dubina"
        try library.save(match, settings: settings, now: now)
        var czech = DemoData.session(kind: .match, startDate: now.addingTimeInterval(-86_400 * 3), effort: 7, seed: 14)
        czech.details.name = "Zápas"
        try library.save(czech, settings: settings, now: now)

        let named = try library.changeKind(match.id, to: .training, details: match.details, settings: settings, now: now,
                                           language: .en)
        let renamed = try library.changeKind(czech.id, to: .training, details: czech.details, settings: settings, now: now,
                                             language: .cs)

        let opponent = try library.store.record(match.id).details.opponent
        let expectedOpponent: String? = "FK Dubina"
        #expect(named.kind == .training)
        #expect(named.name == "Friendly match")
        #expect(opponent == expectedOpponent)
        #expect(renamed.name == "Trénink")
    }

    /// The watch sends a session again until it sees the confirmation: a resend must not undo the kind chosen on the
    /// phone (decision Z16).
    @Test func resentSessionKeepsTheKindChosenOnThePhone() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        let fromWatch = DemoData.session(kind: .training, startDate: now.addingTimeInterval(-3600 * 3), effort: 6, seed: 13)
        let transfer = try SessionCodec.encodeForTransfer(fromWatch)
        try library.ingest(transfer, settings: settings, now: now)
        let details = try library.store.record(fromWatch.id).details
        try library.changeKind(fromWatch.id, to: .match, details: details, settings: settings, now: now, language: .en)

        let summary = try library.ingest(transfer, settings: settings, now: now)

        let again = try library.store.record(fromWatch.id)
        let count = try library.summaries().count
        #expect(summary.kind == .match)
        #expect(again.kind == .match)
        #expect(again.details.name == "Match")
        #expect(count == 1)
    }
}

struct TrendsTests {
    let calendar: Calendar = {
        var c = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        c.locale = Locale(identifier: "en_US_POSIX")
        return c
    }()

    func summary(daysAgo: Double, kind: SessionKind, meters: Double, effort: Int?, from now: Date) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: now.addingTimeInterval(-daysAgo * 86_400))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 3600)]
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026)))
        s.meters = meters
        return s
    }

    @Test func weeklyTotalsSplitByKind() {
        // Wednesday 2026-11-25 12:00 UTC
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        let summaries = [
            summary(daysAgo: 0, kind: .training, meters: 5000, effort: 5, from: now),
            summary(daysAgo: 1, kind: .match, meters: 9000, effort: 8, from: now),
            summary(daysAgo: 7, kind: .training, meters: 4000, effort: 6, from: now),
            summary(daysAgo: 30, kind: .match, meters: 10000, effort: 7, from: now),
        ]

        let weeks = Trends.weekly(summaries, weeks: 3, now: now, calendar: calendar) { $0.meters / 1000 }

        #expect(weeks.count == 3)
        #expect(weeks.map(\.training) == [0, 4, 5])
        #expect(weeks.map(\.match) == [0, 0, 9])
        #expect(calendar.component(.weekday, from: weeks[2].start) == 2)
    }

    @Test func recordsPickTheBest() {
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        let summaries = [
            summary(daysAgo: 0, kind: .training, meters: 5000, effort: 5, from: now),
            summary(daysAgo: 1, kind: .match, meters: 9000, effort: 8, from: now),
        ]

        let records = Trends.records(summaries, calendar: calendar)
        let distance = records.first { $0.id == "distance" }?.value ?? 0
        let load = records.first { $0.id == "weeklyLoad" }
        let loadValue = load?.value ?? 0
        let expectedLoad = Double(5 * 60 + 8 * 60)

        #expect(isClose(distance, 9))
        #expect(isClose(loadValue, expectedLoad))
        #expect(load?.detail == "2 sessions")
    }

    @Test func comparisonRows() {
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        let a = summary(daysAgo: 0, kind: .match, meters: 9840, effort: 7, from: now)
        let b = summary(daysAgo: 7, kind: .match, meters: 10210, effort: 8, from: now)

        let rows = Trends.compare(a, b)

        #expect(isClose(rows.first { $0.title == "Distance" }!.delta, -0.37, tolerance: 1e-9))
        #expect(rows.first { $0.title == "Effort" }!.delta == -1)
    }
}

struct SessionNotSavedTests {
    private final class FullStore: SessionStore {
        struct DiskFull: Error {}
        private let inner = InMemorySessionStore()

        func summaries() throws -> [SessionSummary] { try inner.summaries() }
        func record(_ id: UUID) throws -> SessionRecord { try inner.record(id) }
        func save(_ record: SessionRecord, summary: SessionSummary) throws { throw DiskFull() }
        func delete(_ id: UUID) throws { try inner.delete(id) }
    }

    @Test func aWriteFailureIsToldApartFromAnUnreadableTransfer() throws {
        let now = Date(timeIntervalSince1970: 1_795_870_800)
        let library = SessionLibrary(store: FullStore())
        let data = try SessionCodec.encodeForTransfer(SessionRecord(kind: .training, startDate: now))

        #expect(throws: SessionNotSaved.self) { try library.ingest(data, settings: AppSettings(), now: now) }

        var notSaved = false
        do {
            try library.ingest(Data("junk".utf8), settings: AppSettings(), now: now)
        } catch {
            notSaved = error is SessionNotSaved
        }
        #expect(!notSaved)
    }
}
