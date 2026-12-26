@testable import AppCore
import Foundation
import Testing

struct WeekGoalTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()

    private func day(_ offset: Int) -> Date {
        let monday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7))!
        return calendar.date(byAdding: .day, value: offset, to: monday)!
    }

    /// Today, Training, the week plan and the plan screen read `weekProgress` and `weekGoal`; the widget reads what the
    /// app stored from the former.
    @Test func everyScreenCountsAgainstTheSameEasedGoalBeforeAnImportantMatch() throws {
        var settings = AppSettings()
        settings.nextMatchDate = day(5)
        settings.importantMatchDays = [day(5)]
        let now = day(2).addingTimeInterval(12 * 3600)
        let phone = PhoneDay(now: now, calendar: calendar, settings: settings, summaries: [], fixtures: [], sleepNights: [],
                             activityLog: [], painLog: PainLog())
        let plan = TrainingPlanner.snapshot(TrainingPlan(kind: .inSeason, start: day(0), weeks: nil), today: now, teamPerWeek: 2,
                                            readiness: .unknown, loadWellAbove: false, log: [], calendar: calendar)
        let adjustment = TrainingAdjustment.decide(readiness: .unknown, trend: nil, loadWellAbove: false, underLoaded: false)
        let goal = try #require(phone.weekGoal(plan: plan, adjustment: adjustment))
        let eased = MatchTaper.ease(plan.target)
        #expect(goal == eased)

        let progress = phone.weekProgress(week: [], plan: plan, adjustment: adjustment, runs: [])
        let counts = progress.goals.map(\.planned)
        let expected = ActivitySlot.allCases.map { goal.count($0) }.filter { $0 > 0 }
        #expect(counts == expected)
        let untapered = ActivitySlot.allCases.reduce(0) { $0 + plan.target.count($1) }
        #expect(progress.total.planned < untapered)

        let stored = PlayerWidgetData(week: [], summaries: [], progress: progress, language: .en)
        let widget = try #require(PlayerWidgetData.decode(try stored.encoded())).week(now: now, calendar: calendar)
        #expect(widget.goals == progress.goals)
    }
}
