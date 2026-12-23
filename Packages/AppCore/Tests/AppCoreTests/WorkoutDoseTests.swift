@testable import AppCore
import Foundation
import Testing

/// Trying a workout for a moment must not close it until Monday, and the advice never stops the player from starting.
struct WorkoutDoseTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// Wednesday 23 Dec 2026, 12:00 UTC.
    let noon = Date(timeIntervalSince1970: 1_798_027_200)

    func result(_ workout: WorkoutID = .fourByFour, effort: Int?, done: Int = 4, of total: Int = 4, minutes: Int = 45,
                hours: Double = 0) -> GuidedResult {
        GuidedResult(planID: UUID(), workout: workout, end: noon.addingTimeInterval(hours * 3600), minutes: minutes, effort: effort,
                     completedWork: done, totalWork: total)
    }

    func planner(_ log: [ActivityLogEntry], pain: [BodyRegion: Int] = [:]) -> WorkoutPlanner {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        return WorkoutPlanner(today: noon, calendar: calendar, matchDays: [], schedule: schedule, readiness: .green, pain: pain, log: log)
    }

    @Test func aWholeSessionWaitsUntilMondayAndATryDoesNot() throws {
        let whole = result(effort: 8, hours: -24).logEntry
        let blocked = planner([whole])
        #expect(blocked.availability(.fourByFour).block == .weeklyLimit(1))
        let next = try #require(blocked.nextDay(.fourByFour))
        #expect(calendar.component(.weekday, from: next) == 2)
        for effort in [nil, 3, 9] as [Int?] {
            let tried = result(effort: effort, done: 0, minutes: 3, hours: -24).logEntry
            #expect(tried.isShortTry)
            #expect(planner([tried]).availability(.fourByFour).isAllowed)
            #expect(planner([tried]).availability(.fifteenFifteen).isAllowed)
        }
    }

    @Test func anOldEntryWithoutTheShareIsReadFromItsMinutes() {
        var old = result(effort: 5, done: 1, minutes: 9).logEntry
        old.workShare = nil
        #expect(old.isShortTry)
        old.minutes = 30
        #expect(!old.isShortTry)
        // Every step ticked off in three minutes is a look at it, not a session.
        #expect(result(effort: 5, minutes: 3).logEntry.isShortTry)
        #expect(ActivityLogEntry(day: noon, kind: .intervals, done: true).usesUpLimits)
    }

    @Test func aHardStretchCountsHoweverLittleOfThePlanItWas() {
        #expect(result(effort: 8, done: 1, minutes: 24).logEntry.usesUpLimits)
        #expect(!result(effort: 6, done: 1, minutes: 24).logEntry.usesUpLimits)
    }

    @Test func intervalsThatStayedEasyDoNotCountButSprintsAndStrengthDo() {
        #expect(!result(effort: 4).logEntry.usesUpLimits)
        #expect(result(effort: 5).logEntry.usesUpLimits)
        #expect(result(effort: nil).logEntry.usesUpLimits)
        #expect(result(.maxSpeed, effort: 3, minutes: 36).logEntry.usesUpLimits)
        #expect(result(.heavyLegs, effort: 4, minutes: 45).logEntry.usesUpLimits)
    }

    @Test func aTryStillCountsInTheLoadAndNotInTheProgression() {
        let tried = result(effort: 5, done: 1, minutes: 9).logEntry
        #expect(WorkoutLoad.sessionLoads([tried]).first?.load == 45)
        #expect(planner([tried]).progress(WorkoutID.fourByFour.workout).exposures == 0)
        #expect(tried.isAbortedAttempt)
    }

    /// The shortest plan the app itself makes of every workout, done whole, is never taken for a try.
    @Test func noWholePlanIsATry() {
        for workout in WorkoutCatalog.all {
            let minutes = WorkoutDuration.minutes(workout, progress: .fresh, permit: nil, anchors: WorkoutAnchors(maxHeartRate: 190)).lowerBound
            #expect(!result(workout.id, effort: 5, done: 1, of: 1, minutes: minutes).logEntry.isShortTry, "\(workout.id) \(minutes) min")
        }
    }

    @Test func onlyPainAndIllnessStopTheStart() {
        #expect(WorkoutBlock.weeklyLimit(1).allowsAnyway)
        #expect(WorkoutBlock.alreadyDone.allowsAnyway)
        #expect(WorkoutBlock.matchTomorrow.allowsAnyway)
        #expect(!WorkoutBlock.ill.allowsAnyway)
        #expect(!WorkoutBlock.sore(.knee).allowsAnyway)
        #expect(!WorkoutBlock.painStop.allowsAnyway)
        #expect(!WorkoutBlock.painLogStop.allowsAnyway)
    }

    @Test func aSecondSessionStartedOnPurposeIsLoggedBesideTheFirst() {
        let first = result(effort: 8, hours: -3)
        let log = first.adding(to: [], calendar: calendar)
        #expect(planner(log).isDoneToday(.fourByFour))
        let second = result(effort: 7, hours: 1)
        #expect(second.adding(to: log, calendar: calendar) == log)
        let both = second.adding(to: log, calendar: calendar, again: true)
        #expect(both.count == 2)
        #expect(second.adding(to: both, calendar: calendar, again: true) == both)
        #expect(WorkoutLoad.sessionLoads(both).count == 2)
    }

    @Test func theShareAndTheRepeatedPlansSurviveSaving() throws {
        let entry = result(effort: 5, done: 1, minutes: 9).logEntry
        #expect(entry.workShare == 0.25)
        #expect(try JSONDecoder().decode(ActivityLogEntry.self, from: JSONEncoder().encode(entry)) == entry)
        var settings = AppSettings()
        settings.repeatPlans = [UUID()]
        #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings)).repeatPlans == settings.repeatPlans)
    }
}
