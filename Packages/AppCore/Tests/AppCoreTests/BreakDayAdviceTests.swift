@testable import AppCore
import Foundation
import Testing

/// L20 (decided 4 Dec 2026): during a planned break the day advice takes its type from the plan's day. Wednesday
/// 2 December 2026, 10:00 UTC (`AdviceWorld`).
struct BreakDayAdviceTests {
    let calendar = AdviceWorld.calendar
    let now = AdviceWorld.now

    func day(_ offset: Int, hour: Int = 0) -> Date { AdviceWorld.day(offset, hour: hour) }

    /// Monday, Wednesday and Friday at 18:00: the team's week the break pauses.
    var teamWeek: WeeklySchedule {
        WeeklySchedule(sessions: [2, 4, 6].map { TeamSession(weekday: $0, startMinutes: 18 * 60) })
    }

    /// A Czech winter break from the questionnaire: last match Sunday 8 November, team back Monday 11 January, four days
    /// (Monday, Wednesday, Friday, Saturday), every place. Weeks of 9 and 16 November rest; 23 November to 7 December a
    /// block (Monday and Wednesday intense, Friday strength, Saturday easy); then the lighter week, keep fit, two bridge weeks.
    var winterBreak: TrainingPlan {
        var setup = BreakPlanSetup()
        setup.lastMatch = day(-24, hour: 15)
        setup.teamStart = day(40, hour: 18)
        setup.firstMatch = day(102, hour: 15)
        setup.daysPerWeek = 4
        setup.weekdays = [2, 4, 6, 7]
        setup.places = Set(BreakPlace.allCases)
        var plan = BreakPlanner.plan(setup, today: day(-23), calendar: calendar)
        // These tests read the plan's own days; no day before today is judged as missed (`BreakMissedTests` covers that).
        plan.created = .distantFuture
        return plan
    }

    func snapshot(_ plan: TrainingPlan, at today: Date) -> PlanSnapshot {
        TrainingPlanner.snapshot(plan, today: today, teamPerWeek: 3, readiness: .green, loadWellAbove: false, log: [],
                                 calendar: calendar, language: .en)
    }

    func kind(_ plan: TrainingPlan, _ offset: Int) -> BreakDayKind? {
        let today = day(offset, hour: 12)
        return snapshot(plan, at: today).breakDay(today: today, calendar: calendar)
    }

    func advice(_ breakDay: BreakDayKind?, readiness: ReadinessLevel = .green, fixtures: [AppCore.Fixture] = [],
                at today: Date? = nil) -> TrainingAdvice {
        var context = DayContext(today: today ?? day(0, hour: 10), fixtures: fixtures, recordedMatches: [], manualNextMatch: nil,
                                 readiness: AdviceWorld.readiness(readiness), lastNightHours: 8,
                                 load: LoadTrend(lastSevenDays: 900, usual: 1000), calendar: calendar, schedule: teamWeek,
                                 teamPaused: true)
        context.breakDay = breakDay
        return DayPlanner.advise(context, calendar: calendar, language: .en)
    }

    @Test func theBreaksDayIsReadFromItsWeek() {
        let plan = winterBreak
        let rest: [BreakDayKind?] = [kind(plan, -23), kind(plan, -17)]
        let expectedRest: [BreakDayKind?] = [.restWeek, .restWeek]
        #expect(rest == expectedRest)
        let blockOne = kind(plan, -9) == .demanding
        #expect(blockOne)
        let week: [BreakDayKind?] = (-2...4).map { kind(plan, $0) }
        let expectedWeek: [BreakDayKind?] = [.demanding, .free, .demanding, .free, .demanding, .other, .free]
        #expect(week == expectedWeek)
        let afterEnd = kind(plan, 45) == nil
        #expect(afterEnd)
    }

    @Test func otherPlansAndDaysOutsideTheBreakHaveNoBreakDay() {
        var later = BreakPlanSetup()
        later.lastMatch = day(4, hour: 15)
        later.teamStart = day(40, hour: 18)
        let waiting = BreakPlanner.plan(later, today: now, calendar: calendar)
        let notYet = kind(waiting, 0) == nil
        let restWeek = kind(waiting, 5) == .restWeek
        #expect(notYet)
        #expect(restWeek)
        let template = TrainingPlan(kind: .seasonBreak, start: day(-2), weeks: 6)
        let templateRest = kind(template, 0) == .restWeek
        let templateKeepFit = kind(template, 12) == nil
        #expect(templateRest)
        #expect(templateKeepFit)
        let preseason = kind(TrainingPlan(kind: .preseason, start: day(-2), weeks: 5), 0) == nil
        #expect(preseason)
    }

    @Test func theDayAdviceTakesItsTypeFromTheBreak() {
        let b = BreakStrings.strings(.en)
        let cases: [(BreakDayKind?, TrainingType, String)] = [
            (.demanding, .main, b.reasonDayDemanding),
            (.other, .moderate, b.reasonDayOther),
            (.free, .light, b.reasonDayFree),
            (.restWeek, .light, b.reasonDayRestWeek),
            (nil, .moderate, L10n.load(.en).reasonFreeDay)
        ]
        for (kind, type, reason) in cases {
            let result = advice(kind)
            #expect(result.type == type)
            #expect(result.reasons.contains(reason))
        }
        let orange = advice(.demanding, readiness: .orange)
        #expect(orange.type == .moderate)
        #expect(orange.reasons.contains(L10n.strings(.en).reasonOneSignOff))
        let friendly = advice(.demanding, fixtures: [AppCore.Fixture(kickoff: day(2, hour: 15), opponent: "FK Dubina", isHome: true)])
        #expect(friendly.type == .moderate)
        #expect(!friendly.reasons.contains(b.reasonDayDemanding))
    }

    @Test func todayAndTheWeekPlanAgreeInTheBreak() throws {
        let plan = winterBreak
        func weekPlanToday(_ today: Date) throws -> PlannedDay {
            let target = snapshot(plan, at: today).target
            let days = ActivitySuggester.week(ActivityPlanContext(today: today, schedule: teamWeek, fixtures: [], recordedMatches: [],
                                                                  manualNextMatch: nil, available: [], readiness: .green,
                                                                  lastNightHours: 8, loadWellAbove: false, log: [], plan: target),
                                              calendar: calendar, language: .en)
            return try #require(days.first)
        }
        let w = day(0, hour: 10)
        let kindWednesday = snapshot(plan, at: w).breakDay(today: w, calendar: calendar)
        #expect(advice(kindWednesday, at: w).type == .main)
        let wednesdayPlan = try weekPlanToday(w)
        #expect(!wednesdayPlan.suggestions.isEmpty)
        let t = day(1, hour: 10)
        let kindThursday = snapshot(plan, at: t).breakDay(today: t, calendar: calendar)
        #expect(advice(kindThursday, at: t).type == .light)
        let thursdayPlan = try weekPlanToday(t)
        let note = thursdayPlan.note ?? ""
        #expect(note == BreakStrings.strings(.en).noteFreeDay)
    }
}
