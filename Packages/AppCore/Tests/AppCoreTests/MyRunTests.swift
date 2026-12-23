import Foundation
import Testing
@testable import AppCore

struct MyRunTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    private var intervals: MyRun {
        MyRun(created: day, warmUp: RunStep(.work, .time(600)),
              blocks: [RunBlock(repeats: 6, steps: [RunStep(.work, .distance(400), paceKmh: 12...13), RunStep(.recovery, .time(90))])],
              coolDown: RunStep(.work, .open))
    }

    // MARK: Model

    @Test func limitsClampEveryNumber() {
        #expect(RunStep(.work, .time(1)).end == .time(10))
        #expect(RunStep(.work, .distance(900_000)).end == .distance(100_000))
        #expect(RunStep(.work, .energy(1)).end == .energy(10))
        #expect(RunStep(.work, .open, paceKmh: 1...99).paceKmh == 4...30)
        #expect(RunStep(.work, .open, heartRate: 20...300).heartRate == 60...230)
        // One target only; a pacer only for a distance.
        #expect(RunStep(.work, .open, paceKmh: 10...11, heartRate: 140...150).heartRate == nil)
        #expect(RunStep(.work, .time(60), pacerSeconds: 100).pacerSeconds == nil)
        let huge = MyRun(blocks: (0..<20).map { _ in RunBlock(repeats: 999, steps: (0..<20).map { _ in RunStep(.work, .time(30)) }) })
        #expect(huge.expanded.count <= RunLimits.expandedSteps)
        #expect(huge.blocks.allSatisfy { $0.steps.count <= RunLimits.stepsPerBlock })
        #expect(MyRun(name: "   ", blocks: []).name == nil)
        #expect(MyRun(name: String(repeating: "a", count: 99), blocks: []).name?.count == RunLimits.nameLength)
    }

    @Test func codableRoundTripAndTolerance() throws {
        let run = intervals
        let back = try JSONDecoder().decode(MyRun.self, from: JSONEncoder().encode(run))
        #expect(back == run)
        // Only the id and the blocks are needed; unknown keys are ignored.
        let id = UUID()
        let minimal = #"{"id":"\#(id.uuidString)","zz":1,"b":[{"s":[{"e":{"k":"time","v":60},"k":"sprint"}]}]}"#
        let old = try JSONDecoder().decode(MyRun.self, from: Data(minimal.utf8))
        #expect(old.id == id && old.blocks[0].repeats == 1 && old.blocks[0].steps[0].kind == .work)
        // An end this version does not know drops the run, not the library.
        let unknown = #"{"runs":[{"id":"\#(UUID().uuidString)","b":[{"s":[{"e":{"k":"steps","v":5}}]}]},\#(minimal)],"deleted":[]}"#
        let library = try JSONDecoder().decode(MyRunLibrary.self, from: Data(unknown.utf8))
        #expect(library.runs.map(\.id) == [id])
    }

    @Test func quickGoalsRoundTripAndNames() {
        let goals: [RunGoal] = [.open, .time(seconds: 1800), .distance(meters: 5000), .energy(kcal: 300), .pacer(meters: 5000, seconds: 1500)]
        for goal in goals { #expect(MyRun.quick(goal).quickGoal == goal) }
        #expect(MyRunFormat.name(MyRun.quick(.distance(meters: 5000)), language: .en) == "5 km")
        #expect(MyRunFormat.name(MyRun.quick(.distance(meters: 2500)), language: .cs) == "2,5 km")
        #expect(MyRunFormat.name(MyRun.quick(.pacer(meters: 5000, seconds: 1500)), language: .en) == "5 km · 25:00")
        #expect(MyRunFormat.name(intervals, language: .en) == "6 × 400 m")
        #expect(MyRunFormat.name(MyRun(name: "Úterní okruh", blocks: intervals.blocks), language: .cs) == "Úterní okruh")
        for language in AppLanguage.allCases {
            #expect(!MyRunFormat.name(MyRun.quick(.open), language: language).isEmpty)
            #expect(!MyRunFormat.estimate(intervals, language: language).isEmpty)
        }
    }

    @Test func estimateTotals() {
        let total = RunEstimate.total(MyRun.quick(.distance(meters: 5000)))
        #expect(total.meters == 5000 && total.seconds == 1800 && total.isRough && !total.isOpen)
        let open = RunEstimate.total(intervals)
        #expect(open.isOpen && open.meters == nil)
    }

    // MARK: Library

    @Test func saveRenameDuplicateDeleteAndCap() {
        var library = MyRunLibrary()
        let run = intervals
        let saved = library.save(run, now: day)
        #expect(saved)
        library.rename(run.id, to: "Track", now: day + 1)
        #expect(library.run(run.id)?.name == "Track")
        let copy = library.duplicate(run.id, name: "Track (copy)", now: day + 2)
        #expect(library.runs.count == 2 && copy?.blocks == run.blocks)
        library.delete(run.id, now: day + 3)
        #expect(library.runs.map(\.id) == [copy!.id] && library.deleted.map(\.id) == [run.id])
        for i in 0..<60 { library.save(MyRun.quick(.time(seconds: 60 + i)), now: day + 10) }
        #expect(library.runs.count == RunLimits.savedRuns)
        let overflow = library.save(MyRun.quick(.open), now: day + 11)
        #expect(!overflow)
        library.deleteAll(now: day + 20)
        #expect(library.runs.isEmpty)
    }

    @Test func mergeKeepsBothSidesAndHonoursDeletions() {
        var phone = MyRunLibrary()
        let shared = MyRun.quick(.distance(meters: 5000), created: day)
        phone.save(shared, now: day)
        var watch = phone
        // Each side changes something.
        let onWatch = MyRun.quick(.time(seconds: 1200), created: day + 5)
        watch.save(onWatch, now: day + 5)
        watch.markUsed(shared.id, at: day + 50)
        phone.rename(shared.id, to: "Sunday", now: day + 10)
        let merged = MyRunLibrary.merged(phone, watch)
        #expect(merged == MyRunLibrary.merged(watch, phone))
        #expect(merged.runs.count == 2)
        #expect(merged.run(shared.id)?.name == "Sunday")
        #expect(merged.run(shared.id)?.lastUsed == day + 50)
        #expect(MyRunLibrary.merged(merged, merged) == merged)
        // A deletion wins over the other side's old copy, and stays.
        phone = merged
        phone.delete(shared.id, now: day + 100)
        let after = MyRunLibrary.merged(phone, watch)
        #expect(after.run(shared.id) == nil && after.run(onWatch.id) != nil)
        #expect(MyRunLibrary.merged(after, watch).run(shared.id) == nil)
        // An edit made after the deletion brings the run back.
        var edited = watch
        edited.rename(shared.id, to: "Again", now: day + 200)
        #expect(MyRunLibrary.merged(phone, edited).run(shared.id)?.name == "Again")
    }

    @Test func mergeStaysAtTheCap() {
        var a = MyRunLibrary(), b = MyRunLibrary()
        for i in 0..<RunLimits.savedRuns {
            a.save(MyRun.quick(.time(seconds: 60 + i), created: day), now: day + Double(i))
            b.save(MyRun.quick(.time(seconds: 600 + i), created: day), now: day + 1000 + Double(i))
        }
        let merged = MyRunLibrary.merged(a, b)
        #expect(merged.runs.count == RunLimits.savedRuns)
        #expect(Set(merged.runs.map(\.id)) == Set(b.runs.map(\.id)))
    }

    @Test func restoreBringsBackADeletedRun() {
        var backup = MyRunLibrary()
        let run = intervals
        backup.save(run, now: day)
        var phone = backup
        phone.delete(run.id, now: day + 10)
        let restored = MyRunLibrary.restored(phone: phone, backup: backup, now: day + 20)
        #expect(restored.run(run.id) != nil && restored.deleted.isEmpty)
        #expect(MyRunLibrary.merged(restored, phone).run(run.id) != nil)
    }

    @Test func settingsCarryTheLibraryAndOldSettingsLoad() throws {
        var settings = AppSettings()
        settings.myRuns.save(intervals, now: day)
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(back.myRuns == settings.myRuns)
        #expect(try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8)).myRuns.isEmpty)
    }

    // MARK: Plan and engine

    @Test func planWritesEveryStepOutAndRoundTrips() throws {
        let plan = intervals.plan(created: day)
        #expect(plan.workout == .ownRun && plan.usesGPS && plan.steps.count == 14)
        let blocks = plan.blocks
        #expect(blocks.count == 14)
        #expect(blocks[1].meters == 400 && blocks[1].kind == .work && blocks[1].bout == 1 && blocks[1].bouts == 6)
        #expect(blocks[2].kind == .rest && blocks[2].seconds == 90)
        #expect(plan.workBlockCount == 8)
        #expect(!plan.takesPaceTarget && !plan.takesHeartRateRest)
        let back = try #require(GuidedPlan.decode(plan.encoded()))
        #expect(back == plan && back.blocks == blocks)
        #expect(GuidedFormat.title(plan, language: .en) == "6 × 400 m")
        #expect(!GuidedFormat.lines(plan, language: .de).isEmpty)
    }

    @Test func aWatchThatDoesNotKnowOwnRunsCannotReadThePlan() throws {
        // What an older app sees: a workout id it does not have.
        let text = String(decoding: try intervals.plan().encoded(), as: UTF8.self)
        #expect(text.contains("\"w\":\"ownRun\""))
        let unknown = text.replacingOccurrences(of: "\"w\":\"ownRun\"", with: "\"w\":\"somethingNewer\"")
        #expect(GuidedPlanDelivery(userInfo: [GuidedPlan.userInfoKey: Data(unknown.utf8)]) == .unreadable)
    }

    @Test func distanceAndEnergyEndTheBlockByThemselves() {
        let run = MyRun(blocks: [RunBlock(steps: [RunStep(.work, .distance(400)), RunStep(.work, .energy(50)), RunStep(.work, .open)])])
        var engine = GuidedRun(blocks: run.plan().blocks)
        var now = GuidedRun.countdownSeconds
        _ = engine.tick(at: now)
        engine.measure(meters: 390, kcal: nil)
        #expect(engine.tick(at: now + 60).isEmpty && engine.index == 0)
        engine.measure(meters: 410, kcal: 20)
        now += 62
        #expect(engine.tick(at: now) == [.started(.work)])
        #expect(engine.index == 1 && engine.blockMeters == 10)
        // The kcal of this block count from its start.
        engine.measure(meters: 500, kcal: 69)
        #expect(engine.tick(at: now + 30).isEmpty)
        engine.measure(meters: 520, kcal: 70)
        #expect(engine.tick(at: now + 31) == [.started(.work)])
        // The open step waits for the player.
        engine.measure(meters: 9_000, kcal: 900)
        #expect(engine.tick(at: now + 3_000).isEmpty)
        #expect(engine.complete(at: now + 3_001) == [.finished])
        #expect(engine.completedWork == 3)
    }

    @Test func withoutEnergyFromHealthTheGoalDoesNotEndAndSaysSo() {
        var engine = GuidedRun(blocks: MyRun.quick(.energy(kcal: 100)).plan().blocks)
        _ = engine.tick(at: GuidedRun.countdownSeconds)
        engine.measure(meters: 3_000, kcal: nil)
        #expect(engine.tick(at: 4_000).isEmpty && engine.blockKcal == nil)
        #expect(!RunProgress.energyIsMissing(kcal: nil, seconds: 30))
        #expect(RunProgress.energyIsMissing(kcal: nil, seconds: 90))
        #expect(!RunProgress.energyIsMissing(kcal: 0, seconds: 900))
    }

    @Test func progressAndSingleGoal() {
        let block = MyRun.quick(.distance(meters: 1000)).plan().blocks[0]
        #expect(RunProgress.fraction(block, elapsed: 100, meters: 500, kcal: nil) == 0.5)
        let timed = MyRun.quick(.time(seconds: 600)).plan().blocks[0]
        #expect(RunProgress.fraction(timed, elapsed: 900, meters: 0, kcal: nil) == 1)
        #expect(MyRun.quick(.open).plan().singleGoalStep == nil)
        #expect(MyRun.quick(.time(seconds: 600)).plan().singleGoalStep != nil)
        #expect(intervals.plan().singleGoalStep == nil)
        #expect(MyRun.quick(.energy(kcal: 100)).plan().needsEnergy)
        #expect(RunProgress.averagePaceSeconds(meters: 2000, seconds: 600) == 300)
        #expect(RunProgress.averagePaceSeconds(meters: 50, seconds: 60) == nil)
    }

    @Test func pacerSaysAheadOrBehind() {
        let ahead = PacerStatus(goalMeters: 5000, goalSeconds: 1500, meters: 1100, elapsed: 300)
        #expect(ahead.seconds == 30 && ahead.meters == 100 && !ahead.isOnPace)
        let behind = PacerStatus(goalMeters: 5000, goalSeconds: 1500, meters: 900, elapsed: 300)
        #expect(behind.seconds == -30)
        #expect(MyRunFormat.pacer(behind, language: .en) == "0:30 behind")
        #expect(PacerStatus(goalMeters: 5000, goalSeconds: 1500, meters: 1001, elapsed: 300).isOnPace)
    }

    @Test func splitsInterpolateTheCrossing() {
        var tracker = RunSplitTracker()
        #expect(tracker.add(meters: 900, time: 300).isEmpty)
        let first = tracker.add(meters: 1100, time: 360)
        #expect(first == [RunSplit(kilometer: 1, seconds: 330)])
        // Two kilometres in one update.
        let more = tracker.add(meters: 3100, time: 960)
        #expect(more.map(\.kilometer) == [2, 3])
        #expect(abs(more[0].seconds - 300) < 0.001 && abs(more[1].seconds - 300) < 0.001)
        // Standing still counts into the next split.
        #expect(tracker.add(meters: 3100, time: 1060).isEmpty)
        let fourth = tracker.add(meters: 4000, time: 1360)
        #expect(fourth.count == 1 && fourth[0].seconds > 380)
    }

    // MARK: Result, load and record

    private func result(_ effort: Int?, done: Int, at end: Date) -> GuidedResult {
        GuidedResult(planID: UUID(), workout: .ownRun, end: end, minutes: 25, effort: effort, completedWork: done, totalWork: 1)
    }

    @Test func ownRunsCountEachAndAreNeverPartial() {
        let calendar = Calendar(identifier: .gregorian)
        var log = result(5, done: 0, at: day).adding(to: [], calendar: calendar)
        #expect(log.count == 1 && log[0].partial == nil && log[0].workShare == nil && log[0].kind == .easyRun)
        #expect(!log[0].isAbortedAttempt)
        log = result(8, done: 1, at: day + 3600).adding(to: log, calendar: calendar)
        #expect(log.count == 2)
        // A second delivery adds nothing.
        #expect(result(8, done: 1, at: day + 3600).adding(to: log, calendar: calendar).count == 2)
        #expect(WorkoutHistory.isHard(log[1]) && !WorkoutHistory.isHard(log[0]))
        #expect(!WorkoutLoad.sessionLoads(log).isEmpty)
    }

    @Test func theLibraryNeverOffersTheOwnRun() {
        #expect(!WorkoutCatalog.all.contains { $0.id == .ownRun })
        #expect(WorkoutID.ownRun.workout.activity == .running)
    }

    @Test func anOwnRunWithoutARecordingStaysListedBesideARecordedOne() {
        let recorded = GuidedRunRecord(id: UUID(), planID: nil, workout: .ownRun, start: day, seconds: 1800, meters: 5000)
        let first = ActivityLogEntry(day: day.addingTimeInterval(1802), kind: .easyRun, done: true, workout: .ownRun, minutes: 30, effort: 5)
        let second = ActivityLogEntry(day: day.addingTimeInterval(9000), kind: .easyRun, done: true, workout: .ownRun, minutes: 20, effort: 4)
        let rows = SessionListing.otherActivities(log: [first, second], runs: [recorded])
        #expect(rows.map(\.entry) == [second])
    }

    @Test func theRecordKeepsTheRunAndItsSplits() {
        let run = MyRun.quick(.distance(meters: 2000))
        // About 3.3 m/s due north for 700 s.
        let fixes = (0...700).map {
            LocationSample(time: Double($0), coordinate: GeoCoordinate(latitude: 49 + Double($0) * 0.00003, longitude: 16),
                           horizontalAccuracy: 5)
        }
        let recording = GuidedRunRecording(planID: UUID(), workout: .ownRun, start: day, seconds: 700, effort: 5, locations: fixes,
                                           heartRates: [], blocks: [], own: run)
        let record = GuidedRunBuilder.build(recording, heartZones: .heartRate(maxHeartRate: 190))
        #expect(record.own == run && record.title == MyRunFormat.name(run))
        #expect(record.splits?.count == 2)
        #expect((record.splits?[0]).map { $0 > 250 && $0 < 350 } == true)
    }
}
