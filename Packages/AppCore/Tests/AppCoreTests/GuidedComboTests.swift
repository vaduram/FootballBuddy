@testable import AppCore
import Foundation
import Testing

/// Several running workouts in one guided session (WORKOUTS.md §5.8).
struct GuidedComboTests {
    let anchors = WorkoutAnchors(maxHeartRate: 190, maxHeartRateBasis: .measured, viftKmh: 19)
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }
    /// A Wednesday at 09:00 UTC.
    let now = Date(timeIntervalSince1970: 1_796_202_000)

    func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: now)! }

    func planner(matches: [Int] = [], log: [ActivityLogEntry] = [], pain: [BodyRegion: Int] = [:]) -> WorkoutPlanner {
        WorkoutPlanner(today: now, calendar: calendar, matchDays: Set(matches.map { day($0) }), schedule: WeeklySchedule(sessions: []),
                       readiness: .green, pain: pain, log: log)
    }

    func combined(_ ids: [WorkoutID] = [.fourByFour, .maxSpeed]) throws -> GuidedPlan {
        try #require(planner().guidedPlan(ids, anchors: anchors, created: now))
    }

    @Test func oneWarmUpTheMainPartsWithAWalkAndDrillsBetweenAndOneCoolDown() throws {
        let plan = try combined()
        #expect(plan.workoutIDs == [.fourByFour, .maxSpeed])
        #expect(plan.isCombined)
        #expect(plan.workout == .fourByFour)
        let parts = plan.steps.map(\.part)
        #expect(parts == parts.sorted { [.warmUp, .main, .coolDown].firstIndex(of: $0)! < [.warmUp, .main, .coolDown].firstIndex(of: $1)! })
        // One shared jog, and the sprint's own progressive runs and build-ups after the walk.
        #expect(plan.steps.filter { $0.exercise == .easyJogOrBike }.count == 1)
        #expect(plan.steps.filter { $0.exercise == .easyCoolDown }.count == 1)
        let transition = plan.steps.filter(\.isTransition)
        #expect(transition.map(\.exercise) == [.walk, .progressiveRuns, .buildUps])
        #expect(transition.allSatisfy { $0.segment == 1 })
        let walk = try #require(plan.blocks.first { $0.restRole == .part })
        #expect(walk.seconds == GuidedCombo.transitionSeconds)
        #expect(walk.kind == .rest)
        #expect(!plan.allowsHeartRateRest(walk))
        // The walk replaces the set rest of the part before it.
        let index = try #require(plan.blocks.firstIndex(of: walk))
        #expect(plan.blocks[index - 1].kind == .work)
    }

    @Test func eachPartKeepsItsOwnRestsAndTargets() throws {
        let plan = try combined()
        let single = try #require(planner().guidedPlan([.fourByFour], anchors: anchors, created: now))
        let hard = try #require(plan.steps.first { $0.exercise == .hardRun })
        #expect(hard.rest == single.steps.first { $0.exercise == .hardRun }?.rest)
        #expect(hard.heartRate == 171...181)
        #expect(plan.steps.first { $0.exercise == .flyingSprint }?.rest == 150)
        #expect(plan.workout(of: try #require(plan.steps.first { $0.exercise == .flyingSprint })) == .maxSpeed)
        #expect(plan.takesHeartRateRest)
        #expect(plan.plannedMinutes > single.plannedMinutes)
        #expect(GuidedFormat.title(plan, language: .en) == GuidedCombo.title([.fourByFour, .maxSpeed], language: .en))
    }

    @Test func thePlanDecodesAndAnOldPlanStillDoes() throws {
        let plan = try combined()
        #expect(GuidedPlan.decode(try plan.encoded()) == plan)
        let plain = GuidedPlanner.plan(WorkoutID.fourByFour.workout, progress: .fresh, permit: nil, anchors: anchors, created: now)
        let decoded = try #require(GuidedPlan.decode(try plain.encoded()))
        #expect(decoded.parts == nil)
        #expect(decoded.workoutIDs == [.fourByFour])
        let text = try #require(String(data: try plain.encoded(), encoding: .utf8))
        #expect(!text.contains("\"sg\"") && !text.contains("\"tn\"") && !text.contains("\"pt\""))
    }

    @Test func theRulesApplyToEveryPartAndToTheSession() {
        // MD-3: one hard extra, so the second part does not fit.
        #expect(planner(matches: [3]).availability(.maxSpeed, after: [.fourByFour]).block == .oneHardPerDay)
        #expect(planner(matches: [1]).availability(.maxSpeed, after: [.easyRun]).block == .matchTomorrow)
        #expect(planner(matches: [0]).block(forParts: [.fourByFour, .maxSpeed])?.workout == .fourByFour)
        // One interval workout a session.
        #expect(planner().availability(.fifteenFifteen, after: [.fourByFour]).block == .oneHardPerDay)
        #expect(planner().availability(.fourByFour, after: [.fourByFour]).block != nil)
        #expect(planner(pain: [.hamstring: 2]).availability(.maxSpeed, after: [.easyRun]).block == .sore(.hamstring))
        #expect(planner().block(forParts: [.fourByFour, .maxSpeed]) == nil)
    }

    @Test func thePhoneOffersTheWatchOnlyWhatFitsTogether() throws {
        let md3 = try #require(planner(matches: [3]).guidedPlan([.easyRun], anchors: anchors, created: now))
        let sprints = try #require(md3.addable?.first { $0.workout == .maxSpeed })
        #expect(sprints.excludes.contains(.fourByFour))
        let plan = try #require(planner().guidedPlan([.easyRun], anchors: anchors, created: now))
        let offered = plan.addableSegments(now: now, calendar: calendar).map(\.workout)
        #expect(offered.contains(.maxSpeed))
        #expect(!offered.contains(.easyRun))
        // A day later the rules may differ: nothing is offered.
        #expect(plan.addableSegments(now: day(1), calendar: calendar).isEmpty)
        let four = try #require(plan.addable?.first { $0.workout == .fourByFour })
        #expect(four.excludes.contains(.fifteenFifteen))
        let added = GuidedCombo.plan([GuidedSegment(plan: plan), four], base: plan)
        #expect(!added.addableSegments(now: now, calendar: calendar).map(\.workout).contains(.fifteenFifteen))
    }

    @Test func speedGoesFirstAsAdviceOnly() {
        #expect(GuidedCombo.speedFirst([.fourByFour, .maxSpeed]) == [.maxSpeed, .fourByFour])
        #expect(GuidedCombo.speedFirst([.maxSpeed, .fourByFour]) == nil)
        #expect(GuidedCombo.speedFirst([.easyRun, .fourByFour]) == nil)
    }

    /// Runs the combined plan to the end, stopping the clock at every block.
    func finished(_ plan: GuidedPlan) -> (GuidedRun, [Int: Double]) {
        var run = GuidedRun(blocks: plan.blocks)
        var time = GuidedRun.countdownSeconds
        _ = run.tick(at: time)
        var starts: [Int: Double] = [:]
        while let block = run.current {
            if let segment = plan.steps[block.step].segment, starts[segment] == nil { starts[segment] = time }
            time += 60
            _ = run.complete(at: time)
        }
        return (run, starts)
    }

    @Test func theResultCountsEveryPartOnceWithOneEffort() throws {
        let plan = try combined()
        let (run, starts) = finished(plan)
        let parts = try #require(GuidedResultPart.split(plan: plan, run: run, starts: starts, minutes: 60))
        #expect(parts.map(\.workout) == [.fourByFour, .maxSpeed])
        #expect(parts.reduce(0) { $0 + $1.minutes } == 60)
        #expect(parts.allSatisfy { $0.completedWork == $0.totalWork && $0.totalWork > 0 })
        let result = GuidedResult(planID: plan.id, workout: plan.workout, end: now, minutes: 60, effort: 7,
                                  completedWork: run.completedWork, totalWork: run.totalWork, parts: parts)
        let log = result.adding(to: [], calendar: calendar)
        #expect(log.map(\.workout) == [.fourByFour, .maxSpeed])
        #expect(log.allSatisfy { $0.session == plan.id && $0.effort == 7 && $0.partial == nil })
        #expect(log.last?.day == now)
        #expect(WorkoutLoad.sessionLoads(log).reduce(0) { $0 + $1.load } == 420)
        #expect(result.adding(to: log, calendar: calendar) == log)
        let decoded = try #require(GuidedResult(userInfo: try result.userInfo()))
        #expect(decoded == result)
    }

    @Test func aPartNeverReachedIsNotLoggedAndOneRatingCoversBoth() throws {
        let plan = try combined()
        var early = GuidedRun(blocks: plan.blocks)
        _ = early.tick(at: GuidedRun.countdownSeconds)
        _ = early.complete(at: 100)
        let only = try #require(GuidedResultPart.split(plan: plan, run: early, starts: [0: 0], minutes: 12))
        #expect(only.map(\.workout) == [.fourByFour])
        #expect(only[0].minutes == 12)

        let (run, starts) = finished(plan)
        let parts = try #require(GuidedResultPart.split(plan: plan, run: run, starts: starts, minutes: 50))
        let result = GuidedResult(planID: plan.id, workout: plan.workout, end: now, minutes: 50, effort: nil,
                                  completedWork: run.completedWork, totalWork: run.totalWork, parts: parts)
        let log = result.adding(to: [], calendar: calendar)
        #expect(log.allSatisfy { $0.awaitsEffort })
        #expect(!result.countsInLoad)
        let rated = try #require(log.last).rated(effort: 6, minutes: 100, in: log)
        #expect(rated.allSatisfy { $0.effort == 6 })
        #expect(rated.reduce(0) { $0 + ($1.minutes ?? 0) } == 100)
        let done = ActivityLogEntry(day: now, kind: WorkoutID.fourByFour.workout.logKind, done: true, workout: .fourByFour, minutes: 30,
                                    effort: 8)
        #expect(done.addingDone(to: log, calendar: calendar).allSatisfy { $0.effort == 8 })
    }

    @Test func aCheckpointKeepsTheParts() throws {
        let parts = [GuidedResultPart(workout: .fourByFour, minutes: 30, completedWork: 4, totalWork: 4),
                     GuidedResultPart(workout: .maxSpeed, minutes: 10, completedWork: 1, totalWork: 3)]
        let checkpoint = GuidedCheckpoint(planID: UUID(), workout: .fourByFour, activeSeconds: 2400, completedWork: 5, totalWork: 7,
                                          savedAt: now, parts: parts)
        let data = try JSONEncoder().encode(checkpoint)
        let result = try JSONDecoder().decode(GuidedCheckpoint.self, from: data).result
        #expect(result.parts == parts)
        #expect(result.logEntries.map(\.partial) == [nil, true])
    }

    @Test func aPartAddedAtTheEndGoesOnInTheSameRun() throws {
        let plan = try #require(planner().guidedPlan([.easyRun], anchors: anchors, created: now))
        var (run, _) = finished(plan)
        #expect(run.isFinished)
        let done = run.completedWork
        let segment = try #require(plan.addableSegments(now: now, calendar: calendar).first { $0.workout == .maxSpeed })
        let longer = plan.appending(segment)
        #expect(longer.workoutIDs == [.easyRun, .maxSpeed])
        #expect(Array(longer.steps.prefix(plan.steps.count).map(\.exercise)) == plan.steps.map(\.exercise))
        let more = longer.blocks(fromStep: plan.steps.count, restUntil: nil)
        #expect(more.first?.restRole == .part)
        #expect(more.allSatisfy { $0.step >= plan.steps.count })
        let events = run.append(more, at: 5_000)
        #expect(events == [.started(.rest)])
        #expect(!run.isFinished)
        #expect(run.current == more.first)
        #expect(run.completedWork == done)
        #expect(run.elapsed(at: 5_010) == 10)
    }

    @Test func addingBeforeTheStartMatchesThePhonesOwnPlan() throws {
        let plan = try #require(planner().guidedPlan([.fourByFour], anchors: anchors, created: now))
        let segment = try #require(plan.addableSegments(now: now, calendar: calendar).first { $0.workout == .maxSpeed })
        let added = plan.adding(segment)
        let phone = try combined()
        #expect(added.blocks.map(\.seconds) == phone.blocks.map(\.seconds))
        #expect(added.steps.filter { $0.part == .coolDown }.count == 1)
        #expect(GuidedFormat.lines(added, language: .en).contains { $0.segment == 1 })
    }

    @Test func theRunKeepsItsPartsForTheRepTable() throws {
        let plan = try combined()
        var marks: [GuidedBlockMark] = []
        var start = 0.0
        for block in plan.blocks {
            marks.append(GuidedBlockMark(block: block, step: plan.steps[block.step], pace: nil, start: start, end: start + 60))
            start += 60
        }
        let recording = GuidedRunRecording(planID: plan.id, workout: plan.workout, start: now, seconds: start, effort: 7,
                                           locations: [], heartRates: [], blocks: marks, workouts: plan.workoutIDs)
        let record = GuidedRunBuilder.build(try #require(GuidedRunRecording.decode(try recording.encoded())),
                                            heartZones: ZoneScale.heartRate(maxHeartRate: 190))
        #expect(record.workoutIDs == [.fourByFour, .maxSpeed])
        #expect(record.title == GuidedCombo.title([.fourByFour, .maxSpeed]))
        let segments = record.reps.compactMap(\.segment)
        #expect(segments.filter { $0 == 0 }.count == 3)
        #expect(segments.filter { $0 == 1 }.count == 3)
        #expect(record.reps.count == 6)
    }
}
