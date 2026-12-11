@testable import AppCore
import Foundation
import Testing

/// Which matches the card, the per-90 numbers and the trends use (decisions O8 and O9, 4 Dec 2026): partly tracked and
/// imported matches stay out; the season totals keep them.
struct MatchExclusionTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 15))!
    }

    /// A match with chosen totals; the analysis of an empty record is replaced field by field.
    func match(_ start: Date, km: Double = 10, minutes: Double = 90, gpsShare: Double? = 1,
               importedFrom: ActivityFileFormat? = nil) -> SessionSummary {
        let record = SessionRecord(kind: .match, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.activeSeconds = minutes * 60
        s.meters = km * 1000
        s.highSpeedMeters = 600
        s.standardHighSpeedMeters = 600
        s.standardSprintMeters = 120
        s.sprints = 5
        s.standardSprints = 5
        s.topSpeed = 8
        s.sustainedTopSpeed = 8
        s.gpsShare = gpsShare
        s.importedFrom = importedFrom
        return s
    }

    /// One 90-minute interval; the watch had GPS from `from` to `to` seconds, 1 Hz at 3 m/s.
    func tracked(from: Int, to: Int) -> SessionRecord {
        var record = SessionRecord(kind: .match, startDate: date(2026, 9, 5))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 5400)]
        record.locations = Fixture.run(speeds: Array(repeating: 3, count: to - from)).map { sample in
            var shifted = sample
            shifted.time += Double(from)
            return shifted
        }
        return record
    }

    func summary(_ record: SessionRecord) -> SessionSummary {
        SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                 context: AnalysisContext(currentYear: 2026)))
    }

    /// The share is the tracked part of the played time; exactly 75 % still counts.
    @Test func theGPSShareIsTheTrackedPartOfThePlayedTime() throws {
        let full = summary(tracked(from: 0, to: 5400))
        let half = summary(tracked(from: 0, to: 2700))
        let late = summary(tracked(from: 1350, to: 5400))
        let none = summary(SessionRecord(kind: .match, startDate: date(2026, 9, 5)))

        let fullShare = try #require(full.gpsShare)
        let halfShare = try #require(half.gpsShare)
        let lateShare = try #require(late.gpsShare)
        let partial: SeasonCalculator.MatchExclusion? = .partialGPS
        #expect(isClose(fullShare, 1))
        #expect(isClose(halfShare, 0.5))
        #expect(isClose(lateShare, 0.75))
        #expect(none.gpsShare == nil)
        #expect(SeasonCalculator.exclusion(late) == nil)
        #expect(SeasonCalculator.exclusion(half) == partial)
    }

    /// Decision O8: a match tracked for half its time would read as about 5 km per 90; it stays out of the per-90
    /// numbers, the card and the trends, and the season says so, while its distance still counts in the totals.
    @Test func aPartlyTrackedMatchStaysOutButCountsInTheTotals() throws {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let all = [match(date(2026, 9, 5)), match(date(2026, 9, 12), km: 5, gpsShare: 0.5),
                   match(date(2026, 9, 19), gpsShare: 0.75)]

        let s = SeasonCalculator.summary(all, season: season, calendar: calendar)
        let per90 = try #require(s.per90)
        let rating = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder,
                                                   now: date(2026, 9, 20), calendar: calendar)
        let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: all))
        let notes = s.notes(.strings(.en))

        #expect(per90.appearances == 2)
        #expect(isClose(per90.kilometres, 10))
        #expect(s.matches == 3)
        #expect(isClose(s.kilometres, 25))
        #expect(s.partialGPSMatches == 1)
        #expect(s.shortAppearances == 0)
        #expect(notes.contains("1 match with GPS for less than 75 % of the time left out: part of the distance is missing."))
        #expect(rating.matches == 2)
        #expect(trend.matches == 2)
    }

    /// Decision O9: a match from another watch's file stays out of the per-90 numbers, the card, the trends and the
    /// comparison's match totals; the season totals and the week's totals keep it.
    @Test func anImportedMatchStaysOutButCountsInTheTotals() throws {
        let season = Season.containing(date(2026, 9, 1), calendar: calendar)
        let all = [match(date(2026, 9, 5)), match(date(2026, 9, 6), km: 11, importedFrom: .gpx)]

        let s = SeasonCalculator.summary(all, season: season, calendar: calendar)
        let per90 = try #require(s.per90)
        let rating = PlayerRatingCalculator.rating(summaries: all, season: season, position: .midfielder,
                                                   now: date(2026, 9, 20), calendar: calendar)
        let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: all))
        let weekCalendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let weekStart = try #require(weekCalendar.dateInterval(of: .weekOfYear, for: date(2026, 9, 5))).start
        let week = SharedWeekStats.from(all, playerID: UUID(), weekStart: weekStart, calendar: weekCalendar)
        let notes = s.notes(.strings(.en))
        let matchMinutes = week.matchTotals?.minutes ?? 0

        #expect(per90.appearances == 1)
        #expect(isClose(per90.kilometres, 10))
        #expect(s.matches == 2)
        #expect(isClose(s.kilometres, 21))
        #expect(s.importedMatches == 1)
        #expect(notes.contains("1 match imported from another watch: in the season totals, but not in the per-90 numbers, the card or the trends, because other devices record differently."))
        #expect(rating.matches == 1)
        #expect(trend.matches == 1)
        #expect(week.matches == 2)
        #expect(isClose(week.distanceMeters, 21_000))
        #expect(isClose(matchMinutes, 90))
    }

    /// Each left-out match is named once: imported first, then partial GPS, then short; one without distance is not
    /// named. A summary from before analysis version 10 has no share and still counts.
    @Test func eachLeftOutMatchIsNamedOnce() {
        let start = date(2026, 9, 5)
        let importedPartlyShort = match(start, minutes: 20, gpsShare: 0.4, importedFrom: .fit)
        let partlyShort = match(start, minutes: 20, gpsShare: 0.4)
        let short = match(start, minutes: 20)
        let blind = match(start, km: 0, importedFrom: .tcx)
        let older = match(start, gpsShare: nil)

        let imported: SeasonCalculator.MatchExclusion? = .imported
        let partial: SeasonCalculator.MatchExclusion? = .partialGPS
        let tooShort: SeasonCalculator.MatchExclusion? = .short
        let noGPS: SeasonCalculator.MatchExclusion? = .noGPS
        let counted = SeasonCalculator.qualifyingMatches([importedPartlyShort, partlyShort, short, blind, older])
        #expect(SeasonCalculator.exclusion(importedPartlyShort) == imported)
        #expect(SeasonCalculator.exclusion(partlyShort) == partial)
        #expect(SeasonCalculator.exclusion(short) == tooShort)
        #expect(SeasonCalculator.exclusion(blind) == noGPS)
        #expect(SeasonCalculator.exclusion(older) == nil)
        #expect(counted.map(\.id) == [older.id])
    }

    /// The GPS share needs a new analysis (version 10); summaries and records saved before the fields existed still
    /// load, and the import marker survives the phone's JSON and the backup's compact form.
    @Test func olderDataStillLoadsAndTheMarkerTravels() throws {
        let record = tracked(from: 0, to: 600)
        var current = summary(record)
        current.importedFrom = .gpx
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(current)) as! [String: Any]
        json["gpsShare"] = nil
        json["importedFrom"] = nil
        let old = try JSONDecoder().decode(SessionSummary.self, from: JSONSerialization.data(withJSONObject: json))

        var imported = record
        imported.importedFrom = .gpx
        let backup = try CompactSessionCodec.decode(CompactSessionCodec.encode(imported))
        let stored = try SessionCodec.decode(SessionCodec.encode(imported))
        var recordJSON = try JSONSerialization.jsonObject(with: SessionCodec.encode(imported)) as! [String: Any]
        recordJSON["importedFrom"] = nil
        let before = try SessionCodec.decode(JSONSerialization.data(withJSONObject: recordJSON))
        let gpx: ActivityFileFormat? = .gpx
        let version = SessionSummary.currentAnalysisVersion

        #expect(version >= 10)
        #expect(old.gpsShare == nil)
        #expect(old.importedFrom == nil)
        #expect(backup.importedFrom == gpx)
        #expect(stored.importedFrom == gpx)
        #expect(before.importedFrom == nil)
    }

    @Test func distanceTrendLeavesOutNoGPSPartialAndImportedMatches() {
        let good = (1...3).map { match(date(2026, 9, 10 - $0), km: 9) }
        let all = [match(date(2026, 9, 12), km: 0), match(date(2026, 9, 11), gpsShare: 0.5),
                   match(date(2026, 9, 10), importedFrom: .gpx)] + good
        let shown = SeasonCalculator.recentDistanceMatches(all)
        #expect(shown.count == 3)
        #expect(shown.allSatisfy { $0.meters == 9000 })
        #expect(shown.first!.startDate < shown.last!.startDate)
    }

    @Test func distanceTrendKeepsTheLatestEight() {
        let all = (1...10).map { match(date(2026, 9, 20 - $0)) }
        let shown = SeasonCalculator.recentDistanceMatches(all)
        #expect(shown.count == 8)
        #expect(shown.last?.startDate == all.first?.startDate)
    }
}

extension MatchExclusionTests {
    /// Decisions O8: GPS for at least 75 % of the time; a 30-minute appearance is the shortest that counts (one step either side).
    @Test func exclusionEdgesAreProbedOnBothSides() {
        let start = date(2026, 9, 5)
        for (share, expected) in [(0.74, SeasonCalculator.MatchExclusion.partialGPS), (0.75, nil), (0.76, nil)] {
            #expect(SeasonCalculator.exclusion(match(start, gpsShare: share)) == expected, "GPS for \(share) of the time")
        }
        for (minutes, expected) in [(29.9, SeasonCalculator.MatchExclusion.short), (30.0, nil), (30.1, nil)] {
            #expect(SeasonCalculator.exclusion(match(start, minutes: minutes)) == expected, "\(minutes) active minutes")
        }
    }
}
