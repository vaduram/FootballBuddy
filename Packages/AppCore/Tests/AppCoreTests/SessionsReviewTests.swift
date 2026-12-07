@testable import AppCore
import Foundation
import Testing

/// What the player sees about a finished session: the list, the session screen, the watch's summary,
/// records, trends and the season agree on the same numbers.
struct SessionsReviewTests {
    typealias Scenario = SessionMatchScenarioTests
    static let start = Scenario.start

    /// A session saved earlier keeps the anchors it was analysed with: two faster sessions after it move
    /// the MSS from 27.4 to 31.0 km/h, yet opening it or entering its effort gives the numbers its row shows.
    @Test(arguments: [SpeedZoneMode.fixed, .personal])
    func anOlderSessionKeepsItsNumbersWhenNewerOnesMoveTheAnchors(mode: SpeedZoneMode) throws {
        var settings = AppSettings()
        settings.speedZoneMode = mode
        let now = Self.start.addingTimeInterval(30 * 86_400)
        // Efforts at 22.5 km/h are sprints under 80 % of 27.4 km/h but not of 31.0 km/h; speed-ups to
        // 4.7 m/s are accelerations under 60 % of 27.4 km/h but not of 31.0 km/h.
        for efforts in [6.25, 4.7] {
            let library = SessionLibrary(store: InMemorySessionStore())
            for (i, top) in [7.3, 7.4, 7.5, 7.6, 8.0].enumerated() {
                try library.save(Scenario.training(day: i, top: top, seed: UInt64(i + 1)), settings: settings, now: now)
            }
            let older = Scenario.training(day: 10, top: 7.7, efforts: efforts, seed: 99)
            let saved = try library.save(older, settings: settings, now: now)
            for (i, top) in [8.6, 8.7].enumerated() {
                try library.save(Scenario.training(day: 11 + i, top: top, seed: UInt64(i + 50)), settings: settings, now: now)
            }

            let opened = try library.open(older.id, settings: settings, now: now).1
            #expect(opened.report.movement.sprints.count == saved.sprints)
            #expect(opened.report.movement.accelerations.count == saved.accelerations)
            #expect(opened.thresholds == saved.speedThresholds)
            let edited = try library.updateDetails(older.id, details: SessionDetails(name: "Training", effort: 6),
                                                   settings: settings, now: now)
            #expect(edited.sprints == saved.sprints)
            #expect(edited.accelerations == saved.accelerations)
            let listed = try #require(try library.summaries().first { $0.id == older.id })
            #expect(listed.sprints == saved.sprints)

            // A reindex (a settings change) moves every session to today's anchors, list and screen together.
            try library.reindex(settings: settings, now: now)
            let reindexed = try #require(try library.summaries().first { $0.id == older.id })
            let reopened = try library.open(older.id, settings: settings, now: now).1
            #expect(reopened.report.movement.sprints.count == reindexed.sprints)
            #expect(reopened.report.movement.accelerations.count == reindexed.accelerations)
        }
    }

    /// Resting heart rate places only the reserve zones on the session screen; one that Health delivers after
    /// the session was saved still applies, and nothing the row shows moves.
    @Test func reserveZonesUseTodaysRestingHeartRate() throws {
        var settings = AppSettings()
        settings.heartRateZoneMode = .reserve
        let now = Self.start.addingTimeInterval(86_400)
        let library = SessionLibrary(store: InMemorySessionStore())
        let (record, _, _) = Scenario.match(seed: 5)
        let saved = try library.save(record, settings: settings, now: now)
        library.restingHeartRate = 55
        let opened = try library.open(record.id, settings: settings, now: now).1
        #expect(opened.heartRateZones == .heartRateReserve(maxHeartRate: opened.maxHeartRateUsed, restingHeartRate: 55))
        #expect(opened.secondsAbove85 == saved.secondsAbove85)
        #expect(opened.report.heartRate?.average == saved.averageHeartRate)
    }

    /// Bursts of about 3 s at 27 km/h between walking.
    static func shortBursts(day: Int, seed: UInt64) -> SessionRecord {
        var mover = SessionSim.Mover(seed: seed)
        mover.move(seconds: 40, speed: 1.5)
        for _ in 0..<3 {
            mover.move(seconds: 4.5, speed: 7.6, acceleration: 4)
            mover.move(seconds: 40, speed: 1.5, acceleration: 4)
        }
        var record = SessionRecord(kind: .training, startDate: start.addingTimeInterval(Double(day) * 86_400))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: mover.path.duration)]
        record.locations = SessionSim.Watch().record(mover.path, seed: seed)
        return record
    }

    /// The watch's half-time and end screens count sprints with the phone's zones and sprint duration,
    /// so they show what the session screen will show.
    @Test(arguments: [(SpeedZoneMode.personal, 2.0), (.fixed, 4.0)])
    func theWatchCountsTheSprintsThePhoneWillShow(mode: SpeedZoneMode, minDuration: Double) throws {
        var settings = AppSettings()
        settings.speedZoneMode = mode
        settings.sprintMinDuration = minDuration
        let now = Self.start.addingTimeInterval(30 * 86_400)
        let library = SessionLibrary(store: InMemorySessionStore())
        for (i, top) in [7.3, 7.4, 7.5, 7.6, 8.0].enumerated() {
            try library.save(Scenario.training(day: i, top: top, seed: UInt64(i + 1)), settings: settings, now: now)
        }
        let record = mode == .personal ? Scenario.training(day: 10, top: 7.7, efforts: 6.25, seed: 99)
            : Self.shortBursts(day: 10, seed: 77)
        let watch = WatchSettings(settings: settings, maxHeartRate: 190, now: now,
                                  analysis: try library.context(now: now, settings: settings))
        let onWatch = watch.analysis(of: record, currentYear: 2026)
        let onPhone = try library.save(record, settings: settings, now: now)
        #expect(onWatch.report.movement.sprints.count == onPhone.sprints)
        #expect(isClose(onWatch.report.movement.meters, onPhone.meters))
        #expect(isClose(onWatch.report.movement.sustainedTopSpeed, onPhone.robustTopSpeed))
        // The live count while recording uses the same rule.
        #expect(watch.sprintRule == SprintRule(thresholdKmh: onWatch.thresholds.sprintKmh, minDuration: minDuration))
        #expect(onWatch.thresholds == onPhone.speedThresholds)
        // Without these values (an older phone) the watch keeps the standard zones and 2 s.
        let older = WatchSettings(maxHeartRate: 190, halfMinutes: 45)
        let standard = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        #expect(older.analysis(of: record, currentYear: 2026).report.movement.sprints.count == standard.report.movement.sprints.count)
        #expect(older.sprintRule == SprintRule())
        #expect(standard.report.movement.sprints.count != onPhone.sprints)
    }

    /// H16: the half-time and end screens count the reserve zones' minutes the session screen will show.
    @Test func theWatchCountsTheHeartRateZonesThePhoneWillShow() {
        let (record, _, _) = Scenario.match(seed: 4)
        var settings = AppSettings()
        settings.heartRateZoneMode = .reserve
        settings.maxHeartRateSource = .custom(190)
        let context = AnalysisContext(currentYear: 2026, restingHeartRate: 55)
        let onPhone = SessionAnalysis(record: record, settings: settings, context: context)
        let onWatch = WatchSettings(settings: settings, maxHeartRate: 190, analysis: context).analysis(of: record, currentYear: 2026)
        #expect(onPhone.heartRateZones != .heartRate(maxHeartRate: 190))
        #expect(onWatch.heartRateZones == onPhone.heartRateZones)
        #expect(onWatch.report.heartRate?.zones.map(\.seconds) == onPhone.report.heartRate?.zones.map(\.seconds))
    }

    /// A match recorded without GPS (location off, GPS lost) has minutes but no distance: it must not
    /// dilute the season's per-90 numbers, nor count as a short appearance.
    @Test func aMatchWithoutGPSLeavesThePerNinetyNumbersAlone() throws {
        let (full, _, _) = Scenario.match(seed: 4)
        let context = AnalysisContext(currentYear: 2026)
        let tracked = SessionSummary(record: full, analysis: SessionAnalysis(record: full, settings: AppSettings(), context: context))
        var blindRecord = full
        blindRecord.id = UUID()
        blindRecord.startDate = full.startDate.addingTimeInterval(7 * 86_400)
        blindRecord.locations = []
        let blind = SessionSummary(record: blindRecord, analysis: SessionAnalysis(record: blindRecord, settings: AppSettings(),
                                                                                   context: context))
        #expect(blind.meters == 0)
        #expect(blind.activeSeconds == 5400)

        let season = SeasonCalculator.summary([tracked, blind], season: Season.containing(full.startDate))
        #expect(season.matches == 2)
        #expect(season.shortAppearances == 0)
        let per90 = try #require(season.per90)
        #expect(per90.appearances == 1)
        #expect(isClose(per90.kilometres, tracked.meters / 1000, tolerance: 1e-9))
        #expect(SeasonCalculator.qualifyingMatches([tracked, blind]).map(\.id) == [tracked.id])
        let trend = try #require(RunningTrendCalculator.trend(.highSpeed, summaries: [tracked, blind]))
        #expect(trend.matches == 1)
    }

    /// "Season" on Trends starts at the week of the season's first day (1 July), not 40 weeks back.
    @Test func theSeasonRangeStartsWithTheSeason() throws {
        var calendar = Trends.weekCalendar()
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        func day(_ y: Int, _ m: Int, _ d: Int) -> Date {
            calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
        }
        func training(_ date: Date) -> SessionSummary {
            var summary = SessionSummary(record: SessionRecord(kind: .training, startDate: date),
                                         analysis: SessionAnalysis(record: SessionRecord(kind: .training, startDate: date),
                                                                   settings: AppSettings(), context: AnalysisContext(currentYear: 2026)))
            summary.meters = 5000
            return summary
        }
        let now = day(2026, 12, 2)
        let weeks = Trends.seasonWeeks(now: now, calendar: calendar)
        // Monday 29 June 2026 holds 1 July; Monday 30 November holds 2 December: 23 weeks.
        #expect(weeks == 23)
        let totals = Trends.weekly([training(day(2026, 7, 1)), training(day(2026, 5, 20)), training(day(2026, 12, 1))],
                                   weeks: weeks, now: now, calendar: calendar) { $0.meters / 1000 }
        let first = try #require(totals.first)
        #expect(first.start == day(2026, 6, 29).addingTimeInterval(-12 * 3600))
        #expect(isClose(totals.reduce(0) { $0 + $1.total }, 10))
        // On the season's first day the range is that one week.
        #expect(Trends.seasonWeeks(now: day(2026, 7, 1), calendar: calendar) == 1)
    }

    /// On a phone whose week starts on Sunday (US), the weekly charts still bin the app's Monday–Sunday weeks:
    /// each bar starts on the Monday its total starts, and a Sunday-evening session sits inside its own bar.
    @Test func weeklyChartsUseTheAppWeeksOnASundayFirstPhone() throws {
        var phone = Calendar(identifier: .gregorian)
        phone.locale = Locale(identifier: "en_US")
        phone.timeZone = TimeZone(identifier: "America/New_York")!
        phone.firstWeekday = 1
        phone.minimumDaysInFirstWeek = 1
        let appWeeks = Trends.weekCalendar(timeZone: phone.timeZone)
        func day(_ m: Int, _ d: Int, _ hour: Int) -> Date {
            appWeeks.date(from: DateComponents(year: 2026, month: m, day: d, hour: hour))!
        }
        func session(_ date: Date, _ kind: SessionKind, km: Double) -> SessionSummary {
            let record = SessionRecord(kind: kind, startDate: date)
            var summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                                   context: AnalysisContext(currentYear: 2026)))
            summary.meters = km * 1000
            return summary
        }
        let sunday = day(11, 29, 19)
        let totals = Trends.weekly([session(sunday, .training, km: 6), session(day(11, 30, 10), .match, km: 9)],
                                   weeks: 2, now: day(12, 2, 12), calendar: appWeeks) { $0.meters / 1000 }
        #expect(totals.map(\.training) == [6, 0])
        #expect(totals.map(\.match) == [0, 9])

        let chart = Trends.chartCalendar(device: phone)
        for week in totals {
            let bar = try #require(chart.dateInterval(of: .weekOfYear, for: week.start))
            #expect(bar.start == week.start)
        }
        let sundayBar = try #require(chart.dateInterval(of: .weekOfYear, for: totals[0].start))
        #expect(sundayBar.contains(sunday))
        // The phone's own week would have drawn that bar from Sunday 22 to Saturday 28 November.
        let phoneBar = try #require(phone.dateInterval(of: .weekOfYear, for: totals[0].start))
        #expect(!phoneBar.contains(sunday))
        // Labels stay in the phone's language.
        let chartLocale = chart.locale, phoneLocale = phone.locale
        #expect(chartLocale == phoneLocale)
    }
}
