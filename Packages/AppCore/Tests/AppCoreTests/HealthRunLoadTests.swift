@testable import AppCore
import Foundation
import Testing

/// Runs from Apple Health count in the load, once (docs/RUN_LOG.md).
struct HealthRunLoadTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    let noon = Date(timeIntervalSince1970: 1_796_040_000)

    func at(_ hours: Double) -> Date { noon.addingTimeInterval(hours * 3600) }

    func health(_ start: Date? = nil, minutes: Double = 40, bpm: Double? = 162) -> GuidedRunRecord {
        let line = bpm.map { bpm in (0..<Int(minutes * 6)).map { HeartRateSample(time: Double($0) * 10 + 5, bpm: bpm) } } ?? []
        return GuidedRunRecord(id: UUID(), planID: nil, workout: nil, start: start ?? noon, seconds: minutes * 60, heartLine: line,
                               healthSource: "Strava")
    }

    func reconciled(_ log: [ActivityLogEntry], _ runs: GuidedRunLog, football: [RunSpan] = [], orphans: Bool = true) -> [ActivityLogEntry] {
        HealthRunLoad.reconciled(log, runs: runs, football: football, now: at(10), removesOrphans: orphans, calendar: calendar) {
            HealthRunLoad.effort($0, maxHeartRate: 190, scale: EffortScale())
        }
    }

    func done(_ workout: WorkoutID = .easyRun, at date: Date? = nil, minutes: Int? = 40, effort: Int? = 4) -> ActivityLogEntry {
        ActivityLogEntry(day: date ?? at(2), kind: workout.workout.logKind, done: true, workout: workout, minutes: minutes, effort: effort)
    }

    @Test func aHealthRunCountsOnceWithTheHeartRateEstimate() throws {
        let run = health()
        let runs = GuidedRunLog(runs: [run])
        let log = reconciled([], runs)
        let entry = try #require(log.first)
        #expect(log.count == 1)
        #expect(entry.healthRun == run.id)
        #expect(entry.effortEstimated == true)
        #expect(entry.day == run.start.addingTimeInterval(run.seconds))
        let effort = try #require(entry.effort)
        #expect((6...8).contains(effort))
        #expect(WorkoutLoad.sessionLoads(log).map(\.load) == [Double(effort) * 40])
        #expect(reconciled(log, runs) == log)
    }

    @Test func aRunWithoutHeartRateWaitsForTheEffort() throws {
        let runs = GuidedRunLog(runs: [health(bpm: nil)])
        let log = reconciled([], runs)
        let entry = try #require(log.first)
        #expect(entry.awaitsEffort)
        #expect(WorkoutLoad.sessionLoads(log).isEmpty)
        #expect(TodayTraining.awaitingEffort(log: log, on: noon, calendar: calendar) == entry)
        let rated = entry.rated(effort: 5, minutes: 40, in: log)
        #expect(WorkoutLoad.sessionLoads(rated).map(\.load) == [200])
        #expect(reconciled(rated, runs) == rated)
    }

    @Test func aRunThePlayerLoggedIsNotCountedTwice() {
        let runs = GuidedRunLog(runs: [health()])
        #expect(reconciled([done()], runs) == [done()])
        // Logged after the run was counted: the estimate gives way.
        #expect(reconciled(reconciled([], runs) + [done()], runs) == [done()])
        // Another kind of work or another day is something else.
        #expect(reconciled([done(.coreCircuit)], runs).count == 2)
        #expect(reconciled([done(at: at(-24))], runs).count == 2)
    }

    @Test func twoRunsAndOneEntryCountTwice() {
        let runs = GuidedRunLog(runs: [health(at(-4)), health(at(4))])
        let log = reconciled([done()], runs)
        #expect(log.count == 2)
        #expect(log.filter { $0.healthRun != nil }.map(\.healthRun) == [runs.runs[1].id])
        #expect(reconciled(log, runs) == log)
    }

    @Test func aWatchRunWithItsRecordIsAnotherRun() {
        let watch = GuidedRunRecord(id: UUID(), planID: UUID(), workout: .easyRun, start: at(4), seconds: 1800)
        let runs = GuidedRunLog(runs: [health(), watch])
        #expect(reconciled([done(at: at(4.5))], runs).count == 2)
    }

    @Test func aTickedSuggestionTakesTheRunsNumbers() throws {
        let run = health()
        let log = reconciled([done(at: calendar.startOfDay(for: noon), minutes: nil, effort: nil)], GuidedRunLog(runs: [run]))
        #expect(log.count == 1)
        #expect(log[0].workout == .easyRun && log[0].healthRun == run.id && log[0].minutes == 40)
        #expect(!WorkoutLoad.sessionLoads(log).isEmpty)
        #expect(reconciled(log, GuidedRunLog(runs: [run])) == log)
    }

    @Test func footballRecordedAsARunIsTheFootballSession() {
        let runs = GuidedRunLog(runs: [health(minutes: 90)])
        let football = [RunSpan(start: at(0.1), seconds: 5400)]
        #expect(reconciled([], runs, football: football).isEmpty)
        // The session came from the watch after the run was counted.
        #expect(reconciled(reconciled([], runs), runs, football: football).isEmpty)
    }

    @Test func undoDeleteAndRestore() throws {
        let run = health()
        var runs = GuidedRunLog(runs: [run])
        let log = reconciled([], runs)
        runs.uncount(run.id)
        #expect(reconciled([], runs).isEmpty)
        let copy = try JSONDecoder().decode(GuidedRunLog.self, from: JSONEncoder().encode(runs))
        #expect(copy.uncountedRuns == [run.id])
        #expect(GuidedRunLog.merged(phone: GuidedRunLog(runs: [run]), other: copy).uncountedRuns == [run.id])
        runs.remove(run.id)
        #expect(reconciled(log, runs).isEmpty)
        // A restore brings the log before the runs.
        #expect(reconciled(log, GuidedRunLog(), orphans: false) == log)
        let two = [health(at(-4)), health(at(4))].map { ActivityLogEntry(day: $0.start, kind: .easyRun, done: true, minutes: 40, healthRun: $0.id) }
        #expect(BackupMerge.mergeActivityLog(phone: [], other: two, calendar: calendar).count == 2)
    }

    @Test func runsOlderThanTheLogAreLeftOut() {
        #expect(reconciled([], GuidedRunLog(runs: [health(at(-24 * 70))])).isEmpty)
    }

    @Test func todayShowsTheRunOnceAndItClosesTheDay() {
        let run = health()
        let runs = GuidedRunLog(runs: [run])
        let log = reconciled([], runs)
        let items = TodayTraining.done(log: log, runs: runs, gym: GymLog(), on: noon, calendar: calendar)
        #expect(items == [.run(run)])
        #expect(TodayTraining.closing(items, log: log).count == 1)
        func suggestion(_ kind: ActivityKind, _ workout: WorkoutID?) -> ActivitySuggestion {
            ActivitySuggestion(day: noon, kind: kind, minutes: 30, reason: "", timing: nil, workout: workout)
        }
        let planned = [suggestion(.easyRun, .easyRun), suggestion(.easyRun, nil), suggestion(.intervals, .fourByFour)]
        #expect(TodayTraining.planned(planned, done: items, log: log).map(\.kind) == [.intervals])
        #expect(SessionListing.otherActivities(log: log, runs: [run], calendar: calendar).isEmpty)
    }

    @Test func aHardRunCountsAsAHardSession() {
        func entry(_ effort: Int) -> ActivityLogEntry {
            ActivityLogEntry(day: noon, kind: .easyRun, done: true, minutes: 40, effort: effort, healthRun: UUID())
        }
        #expect(WorkoutHistory.isHard(entry(7)) && WorkoutHistory.category(entry(7)) == .hardMetabolic)
        #expect(!WorkoutHistory.isHard(entry(6)) && WorkoutHistory.category(entry(6)) == .easy)
    }
}
