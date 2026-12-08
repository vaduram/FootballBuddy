@testable import AppCore
import Foundation
import Testing

/// G16 (decided 4 Dec 2026): the library follows the running plan's week. A comeback week without intervals blocks interval
/// and sprint sessions, a break's rest week every hard one ("Your plan this week …"); keeping up only adds a sentence.
/// Week of Monday 30 November 2026, UTC.
struct PlanWeekLibraryTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    /// Tuesday and Thursday at 18:00.
    var tueThu: WeeklySchedule {
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
    }

    /// Back after a break: ease-in, rebuild, back to normal.
    var comeback: TrainingPlan { TrainingPlan(kind: .comeback, start: monday, weeks: 3) }
    /// A six-week break from a plan suggestion: two rest weeks, then keep fit.
    var restBreak: TrainingPlan { TrainingPlan(kind: .seasonBreak, start: monday, weeks: 6) }

    func snapshot(_ plan: TrainingPlan, at today: Date? = nil, ambition: LevelAmbition = .improve, teamPerWeek: Int = 2) -> PlanSnapshot {
        TrainingPlanner.snapshot(plan, today: today ?? day(2, hour: 10), teamPerWeek: teamPerWeek, readiness: .green,
                                 loadWellAbove: false, log: [], calendar: calendar, language: .en, ambition: ambition)
    }

    /// Wednesday 2 December, 10:00, green, no match in the next two weeks.
    func planner(_ schedule: WeeklySchedule, plan: TrainingPlan? = nil) -> WorkoutPlanner {
        var planner = WorkoutPlanner(today: day(2, hour: 10), calendar: calendar, matchDays: [], schedule: schedule,
                                     readiness: .green, lastNightHours: 8)
        if let plan { planner.planWeeks = snapshot(plan).libraryWeeks(calendar: calendar) }
        return planner
    }

    func blocked(_ planner: WorkoutPlanner, _ id: WorkoutID, by limit: PlanLibraryLimit) -> Bool {
        planner.availability(id).block == .planWeek(limit)
    }

    @Test func thePlansComebackAndRestWeeksAreFound() {
        let comebackWeeks: [PlanLibraryWeek] = [PlanLibraryWeek(start: day(0), end: day(7), limit: .comeback),
                                                PlanLibraryWeek(start: day(7), end: day(14), limit: .comeback)]
        #expect(snapshot(comeback).libraryWeeks(calendar: calendar) == comebackWeeks)
        let restWeeks: [PlanLibraryWeek] = [PlanLibraryWeek(start: day(0), end: day(7), limit: .restWeek),
                                            PlanLibraryWeek(start: day(7), end: day(14), limit: .restWeek)]
        #expect(snapshot(restBreak).libraryWeeks(calendar: calendar) == restWeeks)
        #expect(snapshot(TrainingPlan(kind: .preseason, start: monday, weeks: 5)).libraryWeeks(calendar: calendar).isEmpty)
        #expect(snapshot(TrainingPlan(kind: .inSeason, start: monday, weeks: nil)).libraryWeeks(calendar: calendar).isEmpty)
        #expect(snapshot(comeback, at: day(30, hour: 10)).libraryWeeks(calendar: calendar).isEmpty)
        let week = PlanLibraryWeek(start: day(0), end: day(7), limit: .comeback)
        #expect(week.contains(day(6, hour: 23)) && !week.contains(day(7)))
    }

    @Test func aComebackWeekBlocksIntervalsAndSprints() {
        let p = planner(tueThu, plan: comeback)
        for id in [WorkoutID.fourByFour, .fifteenFifteen, .maxSpeed, .acceleration, .bikeFourByFour, .swimIntervals] {
            #expect(blocked(p, id, by: .comeback), "\(id.code)")
        }
        for id in [WorkoutID.heavyLegs, .easyRun, .upperBody, .mobility, .topUp] {
            let open = p.availability(id).isAllowed || p.availability(id).block == .notShortAppearance
            #expect(open, "\(id.code)")
        }
        let next = p.nextDay(.fourByFour) == day(14)
        #expect(next)
        let nextWeekFree = p.context(12).planLimit == nil
        #expect(nextWeekFree)
        #expect(WorkoutFormat.block(.planWeek(.comeback), language: .en)
            == "Your plan this week has no intervals or sprints: you are coming back step by step.")
    }

    @Test func aBreaksRestWeekBlocksEveryHardSession() {
        let p = planner(.paused, plan: restBreak)
        for id in [WorkoutID.fourByFour, .heavyLegs, .minimalLegs, .plyometrics, .maxSpeed, .acceleration, .bikeSprints,
                   .swimIntervals, .nordic] {
            #expect(blocked(p, id, by: .restWeek), "\(id.code)")
        }
        for id in [WorkoutID.easyRun, .easySpin, .upperBody, .coreCircuit, .mobility, .copenhagen, .ankleBalance, .calfStrength] {
            #expect(p.availability(id).isAllowed, "\(id.code)")
        }
        let next = p.nextDay(.heavyLegs) == day(14)
        #expect(next)
        let summary = WorkoutFormat.summary(p, language: .en) == "Only easy sessions today. Your plan this week is a rest week: nothing hard."
        #expect(summary)
        let legs = GymRules.evaluate(GymGenerator.generate(GymSetRequest(part: .legs)), planner: p).availability.block == .planWeek(.restWeek)
        #expect(legs)
        let iso = GymGenerator.generate(GymSetRequest(part: .legs, variant: .isometric))
        let holds = GymSetPlan(request: iso.request, exercises: iso.exercises.filter { $0.exercise != .copenhagenHold })
        #expect(GymRules.evaluate(holds, planner: p).availability.isAllowed)
    }

    @Test func keepingUpOnlyAddsASentence() throws {
        #expect(PlanLibraryLimit.keepUpWithoutIntervals(nil, ambition: .keepUp, teamPerWeek: 2))
        #expect(!PlanLibraryLimit.keepUpWithoutIntervals(nil, ambition: .keepUp, teamPerWeek: 1))
        #expect(!PlanLibraryLimit.keepUpWithoutIntervals(nil, ambition: .improve, teamPerWeek: 2))
        #expect(!PlanLibraryLimit.keepUpWithoutIntervals(nil, ambition: .stepUp, teamPerWeek: 2))
        let inSeason = TrainingPlan(kind: .inSeason, start: monday, weeks: nil)
        #expect(PlanLibraryLimit.keepUpWithoutIntervals(snapshot(inSeason, ambition: .keepUp, teamPerWeek: 2), ambition: .keepUp,
                                                        teamPerWeek: 2))
        #expect(!PlanLibraryLimit.keepUpWithoutIntervals(snapshot(inSeason, ambition: .keepUp, teamPerWeek: 1), ambition: .keepUp,
                                                         teamPerWeek: 1))
        #expect(!PlanLibraryLimit.keepUpWithoutIntervals(snapshot(comeback, ambition: .keepUp), ambition: .keepUp, teamPerWeek: 2))
        #expect(PlanLibraryLimit.keepUpWithoutIntervals(snapshot(comeback, at: day(30, hour: 10), ambition: .keepUp), ambition: .keepUp,
                                                        teamPerWeek: 2))
        var p = planner(tueThu)
        p.keepUpWithoutIntervals = true
        let intervals = try #require(p.availability(.fourByFour).permit)
        #expect(intervals.notes.contains(.keepUpWeek))
        let sprints = try #require(p.availability(.maxSpeed).permit)
        #expect(sprints.notes.contains(.keepUpWeek))
        let strength = try #require(p.availability(.heavyLegs).permit)
        #expect(!strength.notes.contains(.keepUpWeek))
        let today = p.context(0).planLimit == .keepUp
        let tomorrow = p.context(1).planLimit == nil
        #expect(today)
        #expect(tomorrow)
        let page = WorkoutFormat.detail(WorkoutID.fourByFour.workout, permit: intervals, progress: p.progress(WorkoutID.fourByFour.workout),
                                        anchors: WorkoutAnchors(maxHeartRate: 190), language: .en)
        #expect(page.today.contains("Your plan this week has no intervals or sprints because you chose to keep up with your competition. You can still do this one."))
        var q = planner(tueThu, plan: comeback)
        q.keepUpWithoutIntervals = true
        #expect(blocked(q, .fourByFour, by: .comeback))
    }
}
