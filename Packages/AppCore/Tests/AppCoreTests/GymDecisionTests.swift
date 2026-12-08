@testable import AppCore
import Foundation
import Testing

/// G2 and G15 (decided 4 Dec 2026): leg isometrics are light legs from MD-2, and the weekly upper-body cap counts days.
extension GymTests {
    /// Tuesday and Thursday at 18:00: T = 2, one upper-body session a week.
    var tuesdayThursday: WeeklySchedule {
        WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
    }

    @Test func legIsometricsAreLightLegsFromTwoDaysBeforeAMatch() {
        let iso = plan(.legs, .isometric)
        let c = GymRules.classify(iso)
        #expect(c.kind == .isometricLegs)
        #expect(c.workoutClass == .lowLeg)
        #expect(c.category == .bodyArea)
        #expect(c.template == .calfStrength)
        #expect(c.window == MatchWindow(before: 2, after: 2))
        #expect(c.teamDay == .yes)
        #expect(c.weeklyMax == 3)
        #expect(c.logKind == .gymUpperCore)
        let holds = GymSetPlan(request: iso.request, exercises: iso.exercises.filter { $0.exercise != .copenhagenHold })
        #expect(GymRules.evaluate(holds, planner: planner(matches: [2])).availability.isAllowed)
        #expect(GymRules.evaluate(holds, planner: planner(matches: [-2])).availability.isAllowed)
        let tomorrow = GymRules.evaluate(holds, planner: planner(matches: [1])).availability.block == .matchTomorrow
        #expect(tomorrow)
        let full = GymRules.evaluate(iso, planner: planner(matches: [2]))
        // The Copenhagen hold keeps its own build-up window (G11), and the screen names it.
        let copenhagenWaits = full.availability.block == .beforeMatch(needed: 3)
        let named = full.limitedBy == .copenhagenHold
        #expect(copenhagenWaits)
        #expect(named)
        // All other leg work stays MD-3.
        let heavy = GymRules.evaluate(plan(.legs), planner: planner(matches: [2])).availability.block == .beforeMatch(needed: 3)
        let power = GymRules.evaluate(plan(.legs, .power), planner: planner(matches: [2])).availability.block == .beforeMatch(needed: 3)
        #expect(heavy)
        #expect(power)
    }

    @Test func upperBodySessionsCountByDay() {
        let chest = plan(.chest), back = plan(.back), shoulders = plan(.shoulders)
        let morning = GymRules.logEntry(doneSession(chest, date: day(0, hour: 7)), plan: chest)
        let tuesday = planner(matches: [6], schedule: tuesdayThursday, log: [morning])
        let cap = WorkoutRules.weeklyCap(WorkoutCatalog.workout(.upperBody), teamSessions: 2, goal: nil, phase: .standard,
                                         lowLoadTwoWeeks: false, history: WorkoutHistory())
        #expect(cap == 1)
        let noDayBefore = tuesday.history(0).upperBodyDaysBefore == 0
        #expect(noDayBefore)
        // Before G15 the chest set used the week's one session.
        #expect(GymRules.evaluate(back, planner: tuesday).availability.isAllowed)
        let evening = GymRules.logEntry(doneSession(back, date: day(0, hour: 19)), plan: back)
        let week = planner(matches: [6], schedule: tuesdayThursday, log: [morning, evening])
        let thursday = GymRules.evaluate(shoulders, planner: week, offset: 2).availability.block == .weeklyLimit(1)
        let library = week.availability(.upperBody, offset: 2).block == .weeklyLimit(1)
        #expect(thursday)
        #expect(library)
        let once = WeeklySchedule(sessions: [TeamSession(weekday: 5, startMinutes: 18 * 60)])
        #expect(GymRules.evaluate(shoulders, planner: planner(matches: [6], schedule: once, log: [morning, evening]), offset: 2)
            .availability.isAllowed)
        let thursdaySet = GymRules.logEntry(doneSession(shoulders, date: day(2, hour: 7)), plan: shoulders)
        let friday = GymRules.evaluate(chest, planner: planner(matches: [6], schedule: once, log: [morning, evening, thursdaySet]),
                                       offset: 3).availability.block == .weeklyLimit(2)
        #expect(friday)
        let c = WorkoutDayContext(day: day(0), daysToMatch: 6, daysSinceMatch: nil, teamSessionsPerWeek: 2)
        let entries = WorkoutRules.evaluate(WorkoutCatalog.workout(.upperBody), on: c, history: WorkoutHistory(week: [morning, evening]))
            .block == .weeklyLimit(2)
        #expect(entries)
    }
}
