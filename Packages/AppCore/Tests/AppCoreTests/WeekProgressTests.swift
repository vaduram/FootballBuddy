@testable import AppCore
import Foundation
import Testing

struct WeekProgressTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()
    /// Wednesday noon.
    private var now: Date { day(2).addingTimeInterval(12 * 3600) }

    private func day(_ offset: Int) -> Date {
        let monday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7))!
        return calendar.date(byAdding: .day, value: offset, to: monday)!
    }

    private func planned(_ offset: Int, match: Bool = false, team: Bool = false, extras: [ActivityKind] = []) -> PlannedDay {
        PlannedDay(day: day(offset), isMatchDay: match, matchLabel: nil, matchDayCode: nil,
                   teamSessions: team ? [TeamSession(weekday: 5, startMinutes: 18 * 60)] : [],
                   suggestions: extras.map { ActivitySuggestion(day: day(offset), kind: $0, minutes: 30, reason: "") },
                   logged: [], note: nil)
    }

    private func done(_ offset: Int, _ kind: ActivityKind) -> ActivityLogEntry {
        ActivityLogEntry(day: day(offset).addingTimeInterval(12 * 3600), kind: kind, done: true, minutes: 45, effort: 6)
    }

    private var plan: [PlannedDay] {
        [planned(2), planned(3, team: true), planned(4, extras: [.gymStrength]), planned(6, match: true),
         planned(8, extras: [.gymStrength])]
    }

    @Test func pastDaysShowWhatWasDoneAndTheRestWhatIsPlanned() {
        let week = WeekProgress(plan: plan, target: nil, sessions: [], runs: [], log: [done(0, .gymStrength)], now: now,
                                calendar: calendar)
        let expected = [WeekDayMark(day: day(0), kind: .extra(.gymStrength)), WeekDayMark(day: day(1), kind: .nothing),
                        WeekDayMark(day: day(2), kind: .ahead), WeekDayMark(day: day(3), kind: .training, isPlanned: true),
                        WeekDayMark(day: day(4), kind: .extra(.gymStrength), isPlanned: true),
                        WeekDayMark(day: day(5), kind: .ahead), WeekDayMark(day: day(6), kind: .match, isPlanned: true)]
        #expect(week.days == expected)
    }

    /// Next week's suggestion is not this week's goal.
    @Test func goalsCountDoneAndWhatIsStillSuggestedThisWeek() {
        let week = WeekProgress(plan: plan, target: nil, sessions: [], runs: [], log: [done(0, .gymStrength), done(-1, .mobility)],
                                now: now, calendar: calendar)
        let expected = [WeekGoal(slot: .strength, done: 1, planned: 2)]
        #expect(week.goals == expected)
    }

    @Test func aRunningPlanSetsTheCountsAndMoreThanAskedStillShows() {
        let target = PlanWeekTarget(strength: 2, conditioning: 1, upperCore: 0, mobility: 0, intervals: false)
        let week = WeekProgress(plan: [], target: target, sessions: [], runs: [], log: [done(0, .mobility)], now: now,
                                calendar: calendar)
        let expected = [WeekGoal(slot: .strength, done: 0, planned: 2), WeekGoal(slot: .conditioning, done: 0, planned: 1),
                        WeekGoal(slot: .mobility, done: 1, planned: 1)]
        #expect(week.goals == expected)
    }

    @Test func theWidgetDoesNotClaimADayThatPassedWithoutTheApp() {
        let progress = WeekProgress(plan: plan, target: nil, sessions: [], runs: [], log: [], now: now, calendar: calendar)
        let data = PlayerWidgetData(week: plan, summaries: [], progress: progress, language: .en)
        let friday = data.week(now: day(4), calendar: calendar)
        let thursday = WeekDayMark(day: day(3), kind: .ahead)
        let gym = WeekDayMark(day: day(4), kind: .extra(.gymStrength), isPlanned: true)
        #expect(friday.days[3] == thursday)
        #expect(friday.days[4] == gym)
        #expect(friday.goals == progress.goals)
        let next = data.week(now: day(7), calendar: calendar)
        let tuesday = WeekDayMark(day: day(8), kind: .extra(.gymStrength), isPlanned: true)
        #expect(next.days.count == 7)
        #expect(next.days[1] == tuesday)
        #expect(next.goals.isEmpty)
    }

    @Test func oldWidgetDataStillReads() throws {
        let old = Data(#"{"days":[],"last":null}"#.utf8)
        let data = try #require(PlayerWidgetData.decode(old))
        let missing = data.progress == nil
        #expect(missing)
        let sample = PlayerWidgetData.sample(now: now, calendar: calendar, language: .en)
        #expect(PlayerWidgetData.decode(try sample.encoded()) == sample)
    }

    @Test func theRingFillsTowardTheMatch() {
        #expect(ReadinessSnapshot.countdownShare(days: 0) == 1)
        #expect(ReadinessSnapshot.countdownShare(days: 3) == 4.0 / 7)
        #expect(ReadinessSnapshot.countdownShare(days: 12) == 0.04)
    }

    @Test func theUsualBarHoldsTheRangeAndTheDistance() throws {
        let last = PlayerWidgetData.Last(id: UUID(), kind: .match, date: now, seconds: 5400, meters: 12_000, usualLow: 8000,
                                         usualHigh: 10_000)
        let bar = try #require(last.usualBar)
        #expect(bar.low > 0 && bar.low < bar.high && bar.high < bar.value && bar.value < 1)
    }
}
