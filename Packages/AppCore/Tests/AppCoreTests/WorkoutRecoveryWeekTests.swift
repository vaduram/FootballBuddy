@testable import AppCore
import Foundation
import Testing

/// A week in which the fatigue index reached the recovery level keeps its week rules after the index falls
/// (WORKOUTS.md 3.2 B, LOAD.md 3.7).
struct WorkoutRecoveryWeekTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.locale = Locale(identifier: "en_US")
        return c
    }()

    /// Monday 2026-12-07 plus `offset` days, at `hour` UTC.
    func at(_ offset: Int, hour: Int = 0) -> Date {
        let monday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 7))!
        return calendar.date(byAdding: .hour, value: 24 * offset + hour, to: monday)!
    }

    /// One hard session on Monday evening: the index is far over 1.2 on Tuesday morning and far under 0.9 on Friday.
    var loads: [SessionLoad] {
        let end = at(0, hour: 19)
        return [SessionLoad(id: UUID(), kind: .training, start: end.addingTimeInterval(-5400), end: end, activeMinutes: 90,
                            load: 1000, source: .rated, effort: nil, heartRate: nil, mechanical: nil, highSpeedShare: nil,
                            intensity: .hard)]
    }

    func memory(on offset: Int) -> TrainingMemory {
        TrainingMemory.build(sessions: [], calibration: LoadCalibration(), now: at(offset, hour: 9), calendar: calendar, extras: loads)
    }

    func planner(on offset: Int, log: [ActivityLogEntry] = []) -> WorkoutPlanner {
        let memory = memory(on: offset)
        var planner = WorkoutPlanner(today: at(offset, hour: 9), calendar: calendar, matchDays: [at(11)],
                                     schedule: WeeklySchedule(sessions: []), readiness: .green,
                                     fatigueLevel: memory.fatigue.level, log: log)
        planner.fatigueWeekPeak = memory.fatigueWeekPeak
        return planner
    }

    func block(_ planner: WorkoutPlanner, _ id: WorkoutID, offset: Int = 0) -> WorkoutBlock? {
        planner.availability(id, offset: offset).block
    }

    @Test func theIndexFallsButTheWeekStaysInRecovery() {
        #expect(memory(on: 1).fatigue.level == .recovery)
        let friday = memory(on: 4)
        #expect(friday.fatigue.level == .none)
        #expect(friday.fatigueWeekPeak == .recovery)
    }

    @Test func fridayKeepsIntervalsAndASecondStrengthSessionBlocked() {
        let strength = ActivityLogEntry(day: at(2), kind: WorkoutCatalog.workout(.heavyLegs).logKind, done: true, workout: .heavyLegs,
                                        effort: 7)
        let friday = planner(on: 4, log: [strength])
        #expect(block(friday, .fourByFour) == .restDay(.recovery))
        #expect(block(friday, .heavyLegs) == .restDay(.recovery))
        #expect(block(friday, .plyometrics) == .restDay(.recovery))
        #expect(block(friday, .repeatedSprints) == .restDay(.recovery))
        // The first strength session of the week stays allowed.
        #expect(block(planner(on: 4), .heavyLegs) == nil)
        // Without the week's peak the same Friday is free: the old behaviour.
        var today = friday
        today.fatigueWeekPeak = .none
        #expect(block(today, .fourByFour) == nil)
    }

    @Test func theNextWeekIsFreeAgain() {
        let sunday = memory(on: 6)
        #expect(sunday.fatigueWeekPeak == .recovery)
        let monday = memory(on: 7)
        #expect(monday.fatigueWeekPeak == .none)
        #expect(block(planner(on: 7), .fourByFour) == nil)
        #expect(block(planner(on: 4), .fourByFour, offset: 3) == nil)
    }

    /// The week plan and the Today card follow the library's rule (#559).
    @Test func theWeekPlanKeepsIntervalsAndASecondStrengthSessionOutOfTheRecoveryWeek() {
        let week = Trends.weekCalendar(timeZone: calendar.timeZone)
        let strength = ActivityLogEntry(day: at(2), kind: .gymStrength, done: true, effort: 7)
        func plan(on offset: Int, peak: FatigueLevel) -> [PlannedDay] {
            var context = ActivityPlanContext(today: at(offset, hour: 9), schedule: WeeklySchedule(sessions: []),
                                              fixtures: [AppCore.Fixture(kickoff: at(11, hour: 15), opponent: "FK Dubina", isHome: true)],
                                              recordedMatches: [], manualNextMatch: nil, available: Set(ActivityKind.allCases),
                                              readiness: .green, lastNightHours: 7.5, loadWellAbove: false, log: [strength])
            context.fatigueWeekPeak = peak
            return ActivitySuggester.week(context, calendar: week, language: .en)
        }
        func kinds(_ days: [PlannedDay], inThisWeek: Bool) -> [ActivityKind] {
            days.filter { (calendar.component(.weekday, from: $0.day) == 2 || $0.day >= at(7)) != inThisWeek }.flatMap { $0.suggestions.map(\.kind) }
        }
        let free = plan(on: 4, peak: .none)
        #expect(kinds(free, inThisWeek: true).contains(.intervals) || kinds(free, inThisWeek: true).contains(.gymStrength))
        let friday = plan(on: 4, peak: .recovery)
        let thisWeek = kinds(friday, inThisWeek: true)
        #expect(!thisWeek.contains(.intervals))
        #expect(!thisWeek.contains(.gymStrength))
        // Next Monday is a new week: the rule is gone.
        let nextWeek = kinds(friday, inThisWeek: false)
        #expect(nextWeek.contains(.intervals) || nextWeek.contains(.gymStrength))
    }

    /// #573: a break plan's held session says the recovery week holds it, not that the week's sessions are done.
    @Test func theBreakPlanSaysWhyTheRecoveryWeekHoldsASession() {
        let week = Trends.weekCalendar(timeZone: calendar.timeZone)
        var target = PlanWeekTarget(strength: 0, conditioning: 2, upperCore: 0, mobility: 0, intervals: true, teamPaused: true)
        target.layout = [
            BreakDay(weekday: 5, sessions: [BreakSession(slot: .intense, workout: .fourByFour, minutes: 45)]),
            BreakDay(weekday: 7, sessions: [BreakSession(slot: .easy, workout: .easyRun, minutes: 40)]),
        ]
        func plan(peak: FatigueLevel) -> [PlannedDay] {
            var c = ActivityPlanContext(today: at(0, hour: 9), schedule: WeeklySchedule(sessions: []), fixtures: [], recordedMatches: [],
                                        manualNextMatch: nil, available: [], readiness: .green, lastNightHours: 8,
                                        loadWellAbove: false, log: [], plan: target)
            c.fatigueWeekPeak = peak
            return ActivitySuggester.week(c, calendar: week, language: .en)
        }
        let b = BreakStrings.strings(.en)
        let free = plan(peak: .none)
        #expect(free[3].suggestions.compactMap(\.workout) == [.fourByFour])
        let held = plan(peak: .recovery)
        #expect(held[3].suggestions.isEmpty)
        #expect(held[3].note == b.noteRecoveryWeek)
        #expect(held[3].note != b.noteWeekDone)
        #expect(held[5].suggestions.compactMap(\.workout) == [.easyRun])
    }
}
