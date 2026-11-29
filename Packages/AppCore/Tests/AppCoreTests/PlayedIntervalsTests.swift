@testable import AppCore
import Foundation
import Testing

/// Per-90 numbers divide what was run in the played intervals by the minutes of those intervals.
struct PlayedIntervalsTests {
    /// Two 10-minute halves at 3 m/s with a 5-minute break between them, during which the watch
    /// kept recording (a half-time split afterwards leaves those samples outside every interval).
    func splitMatch() -> SessionRecord {
        var record = SessionRecord(kind: .match, startDate: Date(timeIntervalSince1970: 1_795_000_000), plannedPeriods: 2)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 600), ActiveInterval(period: 1, start: 900, end: 1500)]
        var meters = 0.0
        for second in 0...1500 {
            record.locations.append(LocationSample(time: Double(second), coordinate: Fixture.north(meters), horizontalAccuracy: 5))
            let inBreak = second >= 600 && second < 900
            meters += inBreak ? 1.5 : 3
            if second % 5 == 0 {
                record.heartRates.append(HeartRateSample(time: Double(second), bpm: second > 600 && second < 900 ? 100 : 150))
            }
        }
        return record
    }

    @Test func breakSamplesAddNoDistanceAndNoMinutes() throws {
        let analysis = SessionAnalysis(record: splitMatch(), settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        #expect(isClose(analysis.report.duration, 1200))
        #expect(isClose(analysis.report.movement.meters, 3600, tolerance: 1))
        #expect(isClose(analysis.report.movement.trackedSeconds, 1200))
        let heartRate = try #require(analysis.report.heartRate)
        #expect(isClose(heartRate.average, 150))
        let periodMeters = analysis.periods.reduce(0) { $0 + $1.movement.meters }
        #expect(isClose(periodMeters, analysis.report.movement.meters, tolerance: 1))
    }

    @Test func recordsWithoutIntervalsStillCountEverySample() {
        var record = splitMatch()
        record.intervals = []
        let report = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026)).report
        #expect(isClose(report.duration, 1500))
        #expect(isClose(report.movement.meters, 1200 * 3 + 300 * 1.5, tolerance: 1))
    }

    @Test func seasonPerNinetyDividesByRecordedMinutes() throws {
        let record = splitMatch()
        var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                               context: AnalysisContext(currentYear: 2026)))
        summary.diary = MatchDiary(minutesPlayed: 10)
        let all = Array(repeating: summary, count: 5)
        let per90 = try #require(SeasonCalculator.per90(all))
        // 3.6 km in 20 played minutes is 16.2 km per 90; the diary's 10 minutes would make it 32.4.
        #expect(isClose(per90.kilometres, 16.2, tolerance: 0.01))
    }

    @Test func weekSharesMatchTotalsApart() {
        let start = Date(timeIntervalSince1970: 1_795_000_000)
        func summary(_ kind: SessionKind, minutes: Double, km: Double) -> SessionSummary {
            let record = SessionRecord(kind: kind, startDate: start)
            var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                             context: AnalysisContext(currentYear: 2026)))
            s.activeSeconds = minutes * 60
            s.meters = km * 1000
            s.sprints = kind == .match ? 12 : 2
            s.standardSprints = s.sprints
            return s
        }
        let week = SharedWeekStats.from([summary(.match, minutes: 90, km: 10), summary(.training, minutes: 60, km: 4)],
                                        playerID: UUID(), weekStart: start.addingTimeInterval(-3600))
        #expect(week.minutes == 150)
        #expect(week.matchTotals?.minutes == 90)
        #expect(week.matchTotals?.distanceMeters == 10_000)
        #expect(week.matchTotals?.sprints == 12)
    }

    @Test func leagueRanksOnMatchesOnly() throws {
        let start = Date(timeIntervalSince1970: 1_795_000_000)
        let trainer = PlayerShareProfile(id: UUID(), handle: "#Trainer", country: "CZ", competition: "X", club: "A", position: .midfielder,
                                         sharing: SharingOptions(appearInCompetition: true, acceptFollowRequests: true),
                                         consentedAt: start)
        var player = trainer
        player.id = UUID()
        player.handle = "#Player"
        let weeks = [
            // Lots of training, no match: not ranked however many minutes.
            SharedWeekStats(playerID: trainer.id, weekStart: start, minutes: 400, distanceMeters: 30_000, highSpeedMeters: 900,
                            sprints: 20, topSpeed: 8, accelerations: 40, sessions: 5, matches: 0,
                            matchTotals: SharedMatchTotals(minutes: 0, distanceMeters: 0, highSpeedMeters: 0, sprints: 0, accelerations: 0)),
            // Two matches (180 min, 20 km) plus a light training that must not dilute the per-90 distance.
            SharedWeekStats(playerID: player.id, weekStart: start, minutes: 240, distanceMeters: 23_000, highSpeedMeters: 1_300,
                            sprints: 22, topSpeed: 8.1, accelerations: 50, sessions: 3, matches: 2,
                            matchTotals: SharedMatchTotals(minutes: 180, distanceMeters: 20_000, highSpeedMeters: 1_200,
                                                           sprints: 20, accelerations: 44)),
        ]
        let table = LeagueComparison.table(profiles: [trainer, player], weeks: weeks, since: start)
        let ranked = try #require(table.standing(player.id))
        #expect(ranked.status == .ranked)
        #expect(ranked.minutes == 180)
        let distance = try #require(ranked.metrics.first { $0.metric == .distance })
        #expect(isClose(distance.value, 10_000))
        let unranked = try #require(table.standing(trainer.id))
        #expect(unranked.status == .notEnoughMinutes(0, LeagueComparison.defaultMinimumMinutes))
    }
}
