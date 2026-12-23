@testable import AppCore
import Foundation
import Testing

/// A crashed or abandoned watch attempt must not swallow the real run, block starting again, or hide the day from Today.
struct StartAgainTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    let noon = Date(timeIntervalSince1970: 1_796_040_000)

    func at(_ hours: Double) -> Date { noon.addingTimeInterval(hours * 3600) }

    func result(_ workout: WorkoutID = .fourByFour, effort: Int?, done: Int = 4, of total: Int = 4, minutes: Int = 38,
                end: Date? = nil, mobility: MobilitySetKey? = nil) -> GuidedResult {
        GuidedResult(planID: UUID(), workout: workout, end: end ?? noon, minutes: minutes, effort: effort, completedWork: done,
                     totalWork: total, mobility: mobility)
    }

    func manual(_ workout: WorkoutID = .fourByFour, minutes: Int = 40, effort: Int = 6) -> ActivityLogEntry {
        ActivityLogEntry(day: noon, kind: workout.workout.logKind, done: true, workout: workout, minutes: minutes, effort: effort)
    }

    // MARK: The real run replaces the attempt

    @Test func aCompleteResultReplacesACrashedAttempt() {
        let crashed = result(effort: nil, done: 1, of: 4, minutes: 12).logEntry
        let real = result(effort: 7, minutes: 38, end: at(1))
        let log = real.adding(to: [crashed], calendar: calendar)
        #expect(log == [real.logEntry])
        let effort: Int? = 7
        #expect(log[0].effort == effort)
        #expect(log[0].partial == nil)
    }

    @Test func aLaterCrashWithMoreWorkReplacesAnEarlierOne() {
        let first = result(effort: nil, done: 1, of: 4, minutes: 12).logEntry
        let second = result(effort: nil, done: 3, of: 4, minutes: 30, end: at(1))
        #expect(second.adding(to: [first], calendar: calendar) == [second.logEntry])
        let shorter = result(effort: nil, done: 1, of: 4, minutes: 6, end: at(2))
        #expect(shorter.adding(to: [second.logEntry], calendar: calendar) == [second.logEntry])
    }

    @Test func theSameDeliveryTwiceChangesNothing() {
        let crashed = result(effort: nil, done: 1, of: 4, minutes: 12)
        let log = crashed.adding(to: [], calendar: calendar)
        #expect(crashed.adding(to: log, calendar: calendar) == log)
    }

    @Test func aRecoveredCheckpointAfterTheRealRunIsDropped() {
        let real = result(effort: 7, end: at(1))
        let log = real.adding(to: [], calendar: calendar)
        let late = result(effort: nil, done: 1, of: 4, minutes: 12)
        #expect(late.adding(to: log, calendar: calendar) == log)
    }

    @Test func aRatedAttemptKeepsItsEffortWhenTheRealRunHasNone() {
        var crashed = result(effort: nil, done: 1, of: 4, minutes: 12).logEntry
        crashed.effort = 5
        let real = result(effort: nil, minutes: 38, end: at(1))
        let log = real.adding(to: [crashed], calendar: calendar)
        let effort: Int? = 5
        #expect(log.count == 1)
        #expect(log[0].effort == effort)
        #expect(log[0].partial == nil)
        #expect(log[0].minutes == 38)
    }

    // MARK: Estimated efforts and combined sessions

    func estimated(_ estimate: Int, done: Int = 4, minutes: Int = 38, end: Date? = nil) -> GuidedResult {
        var out = result(effort: nil, done: done, minutes: minutes, end: end)
        out.estimatedEffort = estimate
        return out
    }

    @Test func theRatingOfAnAttemptWinsOverTheEstimateOfTheRealRun() {
        let attempt = result(effort: 5, done: 1, minutes: 12).logEntry
        let log = estimated(8, end: at(1)).adding(to: [attempt], calendar: calendar)
        #expect(log.map(\.effort) == [5])
        #expect(log[0].effortEstimated == nil)
        #expect(log[0].minutes == 38)
    }

    @Test func aBrokenOffRunWithAnEstimateIsInTheLoadButNotDone() {
        let attempt = estimated(6, done: 2, minutes: 20).logEntry
        #expect(attempt.isAbortedAttempt)
        #expect(!WorkoutLoad.sessionLoads([attempt]).isEmpty)
        let log = result(effort: 7, end: at(1)).adding(to: [attempt], calendar: calendar)
        #expect(log.map(\.effort) == [7])
        #expect(log[0].effortEstimated == nil)
        // The estimate of the shorter attempt says nothing about a longer unrated one.
        let crashed = result(effort: nil, done: 3, minutes: 30, end: at(1)).adding(to: [attempt], calendar: calendar)
        #expect(crashed.count == 1)
        #expect(crashed[0].awaitsEffort)
    }

    @Test func aWholeRunWithAnEstimateIsDone() {
        let whole = estimated(8).logEntry
        #expect(!whole.isWatchAttempt)
        let log = [whole]
        #expect(result(effort: 7, minutes: 50, end: at(2)).adding(to: log, calendar: calendar) == log)
        #expect(manual().addingDone(to: log, calendar: calendar).map(\.effort) == [6])
    }

    @Test func manualDoneRatesABrokenOffRunWithAnEstimate() {
        let log = manual().addingDone(to: [estimated(8, done: 2, minutes: 20).logEntry], calendar: calendar)
        #expect(log.map(\.effort) == [6])
        #expect(log[0].effortEstimated == nil)
    }

    @Test func aCombinedSessionReplacesTheAttemptAtOneOfItsParts() {
        let attempt = result(effort: nil, done: 1, minutes: 12).logEntry
        let parts = [GuidedResultPart(workout: .fourByFour, minutes: 40, completedWork: 4, totalWork: 4),
                     GuidedResultPart(workout: .easyRun, minutes: 20, completedWork: 1, totalWork: 1)]
        let combined = GuidedResult(planID: UUID(), workout: .fourByFour, end: at(2), minutes: 60, effort: 7, completedWork: 5,
                                    totalWork: 5, parts: parts)
        let log = combined.adding(to: [attempt], calendar: calendar)
        #expect(log == combined.logEntries)
        #expect(log.allSatisfy { $0.fromWatch == true && !$0.isWatchAttempt })
        #expect(combined.adding(to: log, calendar: calendar) == log)
    }

    @Test func todayShowsACombinedRunOnceAndItCoversBothPlannedParts() throws {
        let id = UUID()
        let parts = [GuidedResultPart(workout: .fourByFour, minutes: 40, completedWork: 4, totalWork: 4),
                     GuidedResultPart(workout: .easyRun, minutes: 20, completedWork: 1, totalWork: 1)]
        let combined = GuidedResult(planID: id, workout: .fourByFour, end: at(1), minutes: 60, effort: 7, completedWork: 5,
                                    totalWork: 5, parts: parts)
        let run = GuidedRunRecord(id: UUID(), planID: id, workout: .fourByFour, start: noon, seconds: 3600, workouts: [.fourByFour, .easyRun])
        var runs = GuidedRunLog()
        runs.runs = [run]
        let done = TodayTraining.done(log: combined.logEntries, runs: runs, gym: GymLog(), on: noon, calendar: calendar)
        #expect(done == [.run(run)])
        #expect(run.allWorkouts == [.fourByFour, .easyRun])
    }

    @Test func aCompleteRatedWatchResultStillBlocksAnother() {
        let first = result(effort: 7)
        let log = first.adding(to: [], calendar: calendar)
        let second = result(effort: 8, minutes: 50, end: at(2))
        #expect(second.adding(to: log, calendar: calendar) == log)
    }

    @Test func aManualDoneStillBlocksTheWatchResult() {
        let done = manual()
        let real = result(effort: 7, minutes: 50, end: at(1))
        #expect(real.adding(to: [done], calendar: calendar) == [done])
        let crashed = result(effort: nil, done: 1, of: 4, minutes: 12, end: at(1))
        #expect(crashed.adding(to: [done], calendar: calendar) == [done])
    }

    @Test func anotherDayOrWorkoutIsLoggedBesideIt() {
        let crashed = result(effort: nil, done: 1, of: 4, minutes: 12).logEntry
        let tomorrow = result(effort: 7, end: at(24))
        #expect(tomorrow.adding(to: [crashed], calendar: calendar).count == 2)
        let other = result(.heavyLegs, effort: 7, end: at(1))
        #expect(other.adding(to: [crashed], calendar: calendar).count == 2)
    }

    @Test func aMobilitySetFollowsTheSameRules() {
        let key = MobilitySetKey(.hips, .short)
        let crashed = result(.mobility, effort: nil, done: 1, of: 3, minutes: 4, mobility: key).logEntry
        #expect(crashed.isWatchAttempt)
        let real = result(.mobility, effort: nil, done: 3, of: 3, minutes: 9, end: at(1), mobility: key)
        let log = real.adding(to: [crashed], calendar: calendar)
        #expect(log == [real.logEntry])
        #expect(!log[0].isWatchAttempt)
        #expect(real.adding(to: log, calendar: calendar) == log)
    }

    @Test func manualDoneRatesAnUnratedAttemptAndReplacesARatedPartialOne() {
        let crashed = result(effort: nil, done: 1, of: 4, minutes: 12).logEntry
        let done = manual()
        let rated = done.addingDone(to: [crashed], calendar: calendar)
        let effort: Int? = 6
        #expect(rated.count == 1)
        #expect(rated[0].effort == effort)
        #expect(rated[0].fromWatch == true)
        let ratedPartial = result(effort: 5, done: 1, of: 4, minutes: 12).logEntry
        #expect(done.addingDone(to: [ratedPartial], calendar: calendar) == [done])
    }

    // MARK: Which entries are attempts

    @Test func onlyAPartialOrUnratedWatchEntryIsAnAttempt() {
        #expect(result(effort: nil, done: 1, of: 4).logEntry.isWatchAttempt)
        #expect(result(effort: 7, done: 1, of: 4).logEntry.isWatchAttempt)
        #expect(result(effort: nil).logEntry.isWatchAttempt)
        #expect(!result(effort: 7).logEntry.isWatchAttempt)
        #expect(!manual().isWatchAttempt)
        var dismissed = result(effort: nil).logEntry
        dismissed.done = false
        #expect(!dismissed.isWatchAttempt)
    }

    @Test func oldLogEntriesDecodeWithoutTheField() throws {
        let entry = manual()
        let data = try JSONEncoder().encode(entry)
        var json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        json["fromWatch"] = nil
        let old = try JSONDecoder().decode(ActivityLogEntry.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old == entry)
        let watched = result(effort: nil).logEntry
        #expect(try JSONDecoder().decode(ActivityLogEntry.self, from: JSONEncoder().encode(watched)).fromWatch == true)
    }

    // MARK: Starting again the same day

    func planner(log: [ActivityLogEntry]) -> WorkoutPlanner {
        WorkoutPlanner(today: noon, calendar: calendar, matchDays: [], schedule: WeeklySchedule(sessions: []), readiness: .green,
                       log: log)
    }

    @Test func aCrashedAttemptDoesNotBlockTheWorkoutButADoneEntryDoes() {
        let crashed = result(.mobility, effort: nil, done: 1, of: 3, minutes: 4).logEntry
        let blockedByDone = planner(log: [manual(.mobility, minutes: 15, effort: 2)]).availability(.mobility).block
        #expect(blockedByDone == .alreadyDone)
        let attemptOnly = planner(log: [crashed]).availability(.mobility).block
        #expect(attemptOnly != .alreadyDone)
        let partialRun = result(.easyRun, effort: nil, done: 1, of: 3, minutes: 5).logEntry
        #expect(planner(log: [partialRun]).availability(.easyRun).block != .alreadyDone)
        #expect(planner(log: [result(.easyRun, effort: 4, done: 3, of: 3).logEntry]).availability(.easyRun).block == .alreadyDone)
    }

    @Test func aCrashedHardRunLeavesTheWeeklyCapFreeForTheSameWorkoutOnly() {
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        func block(_ log: [ActivityLogEntry], _ id: WorkoutID) -> WorkoutBlock? {
            WorkoutPlanner(today: noon, calendar: calendar, matchDays: [], schedule: schedule, readiness: .green, log: log)
                .availability(id).block
        }
        let crashed = result(effort: nil, done: 1, of: 4, minutes: 12).logEntry
        #expect(block([], .fourByFour) == nil)
        #expect(block([crashed], .fourByFour) == nil)
        #expect(block([manual()], .fourByFour) != nil)
        // One bout of four was only a try: another hard session stays open too. From half of it on it counts.
        #expect(block([crashed], .fifteenFifteen) == nil)
        #expect(block([result(effort: nil, done: 2, of: 4, minutes: 28).logEntry], .fifteenFifteen) != nil)
    }

    // MARK: The plan and the suggestions

    @Test func anAbortedAttemptIsNotDoneForTheWeekPlanButARatedPartIs() {
        func week(_ log: [ActivityLogEntry]) -> [PlannedDay] {
            ActivitySuggester.week(ActivityPlanContext(today: noon, schedule: WeeklySchedule(sessions: []), fixtures: [],
                                                       recordedMatches: [], manualNextMatch: nil, available: [.easyRun],
                                                       readiness: .green, lastNightHours: 8, loadWellAbove: false, log: log), calendar: calendar)
        }
        let free = week([])[0].suggestions.map(\.kind)
        #expect(free == [.easyRun])
        let crashed = result(.easyRun, effort: nil, done: 1, of: 3, minutes: 5).logEntry
        #expect(week([crashed])[0].suggestions.map(\.kind) == free)
        #expect(week([crashed])[0].logged == [crashed])
        #expect(week([result(.easyRun, effort: 5, done: 2, of: 3, minutes: 22).logEntry])[0].suggestions.isEmpty)
    }

    // MARK: Today's training

    func run(_ workout: WorkoutID = .easyRun, start: Date? = nil) -> GuidedRunRecord {
        GuidedRunRecord(id: UUID(), planID: UUID(), workout: workout, start: start ?? noon, seconds: 1800, effort: 4)
    }

    func suggestion(_ kind: ActivityKind, workout: WorkoutID? = nil) -> ActivitySuggestion {
        ActivitySuggestion(day: noon, kind: kind, minutes: 30, reason: "", timing: nil, workout: workout)
    }

    @Test func aRunShowsOnceNotAlsoAsItsLogEntry() {
        let watched = result(.easyRun, effort: 4, minutes: 30).logEntry
        let items = TodayTraining.done(log: [watched, manual(.heavyLegs)], runs: GuidedRunLog(runs: [run()]), gym: GymLog(), on: noon,
                                       calendar: calendar)
        #expect(items.count == 2)
        #expect(items.contains { if case .run = $0 { true } else { false } })
    }

    @Test func otherDaysAndDismissedSuggestionsAreLeftOut() {
        var dismissed = manual(.heavyLegs)
        dismissed.done = false
        var yesterday = manual(.plyometrics)
        yesterday.day = at(-24)
        let items = TodayTraining.done(log: [dismissed, yesterday], runs: GuidedRunLog(runs: [run(start: at(-24))]), gym: GymLog(),
                                       on: noon, calendar: calendar)
        #expect(items.isEmpty)
    }

    @Test func aFinishedSessionTakesItsPlannedOneOffTheList() {
        let planned = [suggestion(.easyRun, workout: .easyRun), suggestion(.mobility), suggestion(.gymStrength)]
        let none = TodayTraining.planned(planned, done: [], log: [])
        #expect(none.count == 3)
        let afterRun = TodayTraining.done(log: [], runs: GuidedRunLog(runs: [run()]), gym: GymLog(), on: noon, calendar: calendar)
        #expect(TodayTraining.planned(planned, done: afterRun, log: []).map(\.kind) == [.mobility, .gymStrength])
        // A crash: partial and unrated, with or without a recording of the run.
        let crashed = result(.easyRun, effort: nil, done: 1, of: 3, minutes: 5).logEntry
        for runs in [GuidedRunLog(), GuidedRunLog(runs: [run()])] {
            let afterCrash = TodayTraining.done(log: [crashed], runs: runs, gym: GymLog(), on: noon, calendar: calendar)
            #expect(afterCrash == [.entry(crashed)])
            #expect(TodayTraining.planned(planned, done: afterCrash, log: []).count == 3)
            #expect(TodayTraining.closing(afterCrash, log: []).isEmpty)
        }
        // A part the player rated counts as done.
        let rated = result(.easyRun, effort: 5, done: 2, of: 3, minutes: 22).logEntry
        let afterRated = TodayTraining.done(log: [rated], runs: GuidedRunLog(), gym: GymLog(), on: noon, calendar: calendar)
        #expect(TodayTraining.planned(planned, done: afterRated, log: []).map(\.kind) == [.mobility, .gymStrength])
        #expect(TodayTraining.closing(afterRated, log: []).count == 1)
    }

    @Test func theLoadCardOffersTheLatestUnratedWorkoutOfToday() {
        let crashed = result(effort: nil, done: 1, of: 4, minutes: 12).logEntry
        #expect(WorkoutLoad.sessionLoads([crashed]).isEmpty)
        #expect(TodayTraining.awaitingEffort(log: [crashed], on: noon, calendar: calendar) == crashed)
        #expect(TodayTraining.awaitingEffort(log: [crashed], on: at(24), calendar: calendar) == nil)
        #expect(TodayTraining.awaitingEffort(log: [manual()], on: noon, calendar: calendar) == nil)
        let rated = crashed.rated(effort: 6, minutes: 12, in: [crashed])
        #expect(TodayTraining.awaitingEffort(log: rated, on: noon, calendar: calendar) == nil)
        #expect(WorkoutLoad.sessionLoads(rated).count == 1)
    }

    @Test func everySuggestionHasAPlaceToStart() {
        for kind in ActivityKind.allCases {
            let start = suggestion(kind).start
            switch kind {
            case .gymStrength, .gymUpperCore: #expect(start == .gym)
            case .mobility: #expect(start == .mobility)
            default:
                if case .workout = start {} else { Issue.record("no workout for \(kind)") }
            }
        }
        #expect(suggestion(.easyRun, workout: .heavyLegs).start == .workout(.heavyLegs))
    }

    // MARK: Done today closes the day

    @Test func finishedWorkClosesTheDayRatedOrNot() {
        let unrated = result(effort: nil).logEntry
        let items = TodayTraining.done(log: [unrated], runs: GuidedRunLog(), gym: GymLog(), on: noon, calendar: calendar)
        #expect(TodayTraining.closing(items, log: []).count == 1)
        let rated = TodayTraining.done(log: [manual()], runs: GuidedRunLog(), gym: GymLog(), on: noon, calendar: calendar)
        #expect(TodayTraining.closing(rated, log: []).count == 1)
        let runs = TodayTraining.done(log: [], runs: GuidedRunLog(runs: [run()]), gym: GymLog(), on: noon, calendar: calendar)
        #expect(TodayTraining.closing(runs, log: []).count == 1)
        #expect(TodayTraining.closing([], log: []).isEmpty)
    }

    @Test func aHealthRunShowsAsDoneButLeavesThePlanAsItIs() {
        let health = GuidedRunRecord(id: UUID(), planID: nil, workout: nil, start: noon, seconds: 1800, healthSource: "Strava")
        let items = TodayTraining.done(log: [], runs: GuidedRunLog(runs: [health]), gym: GymLog(), on: noon, calendar: calendar)
        #expect(items == [.run(health)])
        #expect(TodayTraining.closing(items, log: []).isEmpty)
        #expect(TodayTraining.planned([suggestion(.easyRun)], done: items, log: []).count == 1)
        // A running entry of the same day stands for it: one row, and the entry closes the day.
        let logged = TodayTraining.done(log: [manual(.easyRun)], runs: GuidedRunLog(runs: [health]), gym: GymLog(), on: noon,
                                        calendar: calendar)
        #expect(logged == [.entry(manual(.easyRun))])
    }

    @Test func aShortMobilitySetOrBreathingDoesNotCloseTheDay() {
        let short = ActivityLogEntry(day: noon, kind: .mobility, done: true, minutes: 8, effort: 2,
                                     mobility: MobilitySetKey(.breathing, .short))
        let items = TodayTraining.done(log: [short], runs: GuidedRunLog(), gym: GymLog(), on: noon, calendar: calendar)
        #expect(items.count == 1)
        #expect(TodayTraining.closing(items, log: []).isEmpty)
    }
}
