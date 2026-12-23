import Foundation
import Testing
@testable import AppCore

struct EffortEstimateTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 18))!)!
    }

    private let scale = EffortScale(restingHeartRate: 60, ratio: 3)

    /// Heart rate as (bpm, minutes) stretches, one sample every 5 s; maximum 190.
    private func estimate(_ stretches: [(Double, Int)], scale: EffortScale? = nil) -> Int? {
        var samples: [HeartRateSample] = []
        var time = 0.0
        for (bpm, minutes) in stretches {
            for second in stride(from: 0, to: minutes * 60, by: 5) {
                samples.append(HeartRateSample(time: time + Double(second), bpm: bpm))
            }
            time += Double(minutes * 60)
        }
        return EffortEstimate.fromHeartRate(samples: samples, seconds: time, maxHeartRate: 190, scale: scale ?? self.scale)
    }

    // MARK: Heart rate

    /// Martin's example, 22 Dec 2026: most of a run in zone 4 (80-90 % of the maximum, here its middle, 162 bpm).
    @Test func eightyPercentInZoneFour() {
        // The other 20 % in zone 3 (75 %, 143 bpm), then easy (65 %, 124 bpm).
        #expect(estimate([(162, 40), (143, 10)]) == 6)
        #expect(estimate([(162, 40), (124, 10)]) == 6)
        #expect(estimate([(162, 50)]) == 7)
        #expect(estimate([(162, 40), (175, 10)]) == 7)
    }

    /// The limit of the average: a 4 x 4 whose plan asks for effort 8 reads 5 once the warm-up and the rests are in.
    @Test func longRestsPullIntervalsDown() {
        let work = (175.0, 4), rest = (133.0, 3)
        #expect(estimate([(124, 10), work, rest, work, rest, work, rest, work, (114, 5)]) == 5)
    }

    /// So a finished interval plan reads at least its target's lower end; an unfinished one and a steady run keep the average.
    @Test func finishedIntervalsReadAtLeastTheirTarget() {
        func plan(_ id: WorkoutID) -> GuidedPlan {
            GuidedPlanner.plan(id.workout, progress: .fresh, permit: nil, anchors: WorkoutAnchors(maxHeartRate: 190), created: day(0))
        }
        let intervals = plan(.fourByFour)
        let work = intervals.blocks.filter { $0.kind == .work }
        let coolDown = work.filter { $0.part == .coolDown }.count
        let target = intervals.targetEffort.lowerBound
        #expect(intervals.hasIntervals)
        #expect(target > 5)
        #expect(intervals.effortEstimate(heartRate: 5, completedWork: work.count, totalWork: work.count) == target)
        #expect(intervals.effortEstimate(heartRate: 5, completedWork: work.count - coolDown, totalWork: work.count) == target)
        #expect(intervals.effortEstimate(heartRate: 10, completedWork: work.count, totalWork: work.count) == 10)
        #expect(intervals.effortEstimate(heartRate: 5, completedWork: work.count - coolDown - 1, totalWork: work.count) == 5)
        let steady = plan(.easyRun)
        #expect(!steady.hasIntervals)
        #expect(steady.effortEstimate(heartRate: 2, completedWork: 1, totalWork: 1) == 2)
    }

    @Test func clampedAndGated() {
        #expect(estimate([(70, 30)]) == 1)
        #expect(estimate([(189, 30)], scale: EffortScale(restingHeartRate: 60, ratio: 6)) == 10)
        #expect(estimate([]) == nil)
        // Heart rate for only the first 10 of 30 minutes fails the quality gate.
        let samples = (0..<120).map { HeartRateSample(time: Double($0 * 5), bpm: 160) }
        #expect(EffortEstimate.fromHeartRate(samples: samples, seconds: 1800, maxHeartRate: 190, scale: scale) == nil)
    }

    @Test func theWatchGetsTheCalibrationOfTheLoad() throws {
        var calibration = LoadCalibration(restingHeartRate: 55, ratio: 3.4)
        #expect(EffortScale(calibration) == EffortScale(restingHeartRate: 55, ratio: 3.4))
        calibration.weighting = .women
        #expect(EffortScale(calibration).weighting == .women)
        var settings = WatchSettings(maxHeartRate: 190, halfMinutes: 45)
        #expect(WatchSettings(context: try settings.context())?.effortScale == nil)
        settings.effortScale = EffortScale(calibration)
        #expect(WatchSettings(context: try settings.context())?.effortScale == settings.effortScale)
    }

    // MARK: Gym

    @Test func gymStartsAtTheTargetAndFollowsTheSets() {
        #expect(EffortEstimate.gym(target: 6...7, ratings: []) == 7)
        #expect(EffortEstimate.gym(target: 6...7, ratings: [.right, .hard]) == 7)
        #expect(EffortEstimate.gym(target: 6...7, ratings: [.hard, .hard, .right]) == 8)
        #expect(EffortEstimate.gym(target: 6...7, ratings: [.easy, .easy, .right]) == 6)
        #expect(EffortEstimate.gym(target: 9...10, ratings: [.hard]) == 10)
    }

    // MARK: A skipped question

    private func result(effort: Int?, estimate: Int?, on date: Date) -> GuidedResult {
        GuidedResult(planID: UUID(), workout: .fourByFour, end: date, minutes: 40, effort: effort, completedWork: 4, totalWork: 4,
                     estimatedEffort: estimate)
    }

    @Test func skippedGuidedWorkoutSavesAFlaggedEstimate() throws {
        let entry = result(effort: nil, estimate: 7, on: day(0)).logEntry
        #expect(entry.effort == 7)
        #expect(entry.effortEstimated == true)
        #expect(!entry.awaitsEffort)
        #expect(entry.awaitsRating)
        let load = try #require(WorkoutLoad.sessionLoads([entry]).first)
        #expect(load.load == 280)
        #expect(load.source == .estimatedEffort)
        #expect(load.isEstimated)

        let rating = result(effort: 9, estimate: 7, on: day(0)).logEntry
        #expect(rating.effort == 9)
        #expect(rating.effortEstimated == nil)
        #expect(!rating.awaitsRating)

        let rated = try #require(entry.rated(effort: 8, minutes: 40, in: [entry]).first)
        #expect(rated.effort == 8)
        #expect(rated.effortEstimated == nil)

        let done = ActivityLogEntry(day: day(0), kind: entry.kind, done: true, workout: .fourByFour, minutes: 30, effort: 6)
        let merged = done.addingDone(to: [entry], calendar: calendar)
        #expect(merged.count == 1)
        #expect(merged.first?.effort == 6)
        #expect(merged.first?.effortEstimated == nil)
    }

    /// A combined session has one estimate for all its parts; rating one of them rates them all and drops the flag.
    @Test func aSkippedCombinedSessionIsEstimatedOnceAndRatedOnce() throws {
        let parts = [GuidedResultPart(workout: .fourByFour, minutes: 40, completedWork: 4, totalWork: 4),
                     GuidedResultPart(workout: .easyRun, minutes: 20, completedWork: 1, totalWork: 1)]
        let result = GuidedResult(planID: UUID(), workout: .fourByFour, end: day(0).addingTimeInterval(7200), minutes: 60, effort: nil,
                                  completedWork: 5, totalWork: 5, estimatedEffort: 7, parts: parts)
        let log = result.logEntries
        #expect(log.map(\.effort) == [7, 7])
        #expect(log.allSatisfy { $0.effortEstimated == true && $0.awaitsRating })
        #expect(WorkoutLoad.sessionLoads(log).reduce(0) { $0 + $1.load } == 420)
        let rated = try #require(log.first).rated(effort: 9, minutes: 60, in: log)
        #expect(rated.map(\.effort) == [9, 9])
        #expect(rated.allSatisfy { $0.effortEstimated == nil })
        #expect(rated.compactMap(\.minutes).reduce(0, +) == 60)
    }

    /// A crash or a dead battery leaves only the checkpoint: no estimate, the attempt stays unrated.
    @Test func recoveredAttemptStaysUnrated() {
        let checkpoint = GuidedCheckpoint(planID: UUID(), workout: .fourByFour, activeSeconds: 600, completedWork: 1,
                                          totalWork: 4, savedAt: day(0))
        #expect(checkpoint.result.logEntry.effort == nil)
        #expect(checkpoint.result.logEntry.effortEstimated == nil)
    }

    @Test func oldDataDecodes() throws {
        let entry = ActivityLogEntry(day: day(0), kind: .intervals, done: true, workout: .fourByFour, minutes: 40, effort: 7)
        let json = String(decoding: try JSONEncoder().encode(entry), as: UTF8.self)
        #expect(!json.contains("effortEstimated"))
        #expect(try JSONDecoder().decode(ActivityLogEntry.self, from: Data(json.utf8)) == entry)
        #expect(try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8)).openGymOnWatch)
    }

    /// The player's progression and the plan's usual efforts learn from ratings only.
    @Test func nothingLearnsFromAnEstimate() {
        func log(estimated: Bool) -> [ActivityLogEntry] {
            (0..<6).map {
                ActivityLogEntry(day: day($0 * 7), kind: .intervals, done: true, workout: .fourByFour, minutes: 40, effort: 6,
                                 effortEstimated: estimated ? true : nil)
            }
        }
        let workout = WorkoutID.fourByFour.workout
        let rated = WorkoutProgression.progress(workout, log: log(estimated: false), on: day(42), calendar: calendar)
        let estimated = WorkoutProgression.progress(workout, log: log(estimated: true), on: day(42), calendar: calendar)
        let unrated = WorkoutProgression.progress(workout, log: log(estimated: false).map {
            var entry = $0
            entry.effort = nil
            return entry
        }, on: day(42), calendar: calendar)
        #expect(estimated == unrated)
        #expect(rated.level > estimated.level)

        let loads = WorkoutLoad.sessionLoads(log(estimated: true))
        let anchor = PlanProgress.anchor(start: day(42), loads: loads, extras: [], usualWeek: nil, calendar: calendar)
        #expect(anchor.effortOverall == nil)
        #expect(anchor.effortByWeekday.isEmpty)
    }

    @Test func anEstimatedHardSessionStillMakesAHardDay() {
        let entry = ActivityLogEntry(day: day(0), kind: .intervals, done: true, workout: .fourByFour, minutes: 30, effort: 8,
                                     effortEstimated: true)
        #expect(HardDays.hardReason(WorkoutLoad.sessionLoads([entry]), matchLoad: 1000) == .effort)
    }

    // MARK: The gym session

    private func gymSession() -> GymSessionState {
        let plan = GymGenerator.generate(GymSetRequest(part: .legs, variant: .strength, mechanics: .mix, place: .gym),
                                         disliked: [], recent: [:])
        var state = GymSessionState(plan: plan, started: day(0))
        state.log(GymSetLog(load: 40, reps: 5, rating: .hard, time: day(0).addingTimeInterval(600)), at: 0)
        return state
    }

    @Test func skippedGymSessionSavesAFlaggedEstimate() throws {
        let state = gymSession()
        let estimate = EffortEstimate.gym(state)
        var session = state.finished(minutes: 30, effort: nil, estimate: estimate, at: day(0))
        #expect(session.effort == estimate)
        #expect(session.effortEstimated == true)
        #expect(GymRules.logEntry(session, plan: state.plan).effortEstimated == true)
        #expect(GymRules.logEntry(session, plan: state.plan).awaitsRating)
        let decoded = try JSONDecoder().decode(GymSessionLog.self, from: JSONEncoder().encode(session))
        #expect(decoded.effortEstimated == true)

        var log = GymLog(sessions: [session])
        log.rate(session.id, effort: 4, minutes: 35)
        #expect(log.sessions.first?.effort == 4)
        #expect(log.sessions.first?.effortEstimated == nil)

        session = state.finished(minutes: 30, effort: 6, estimate: estimate, at: day(0))
        #expect(session.effort == 6)
        #expect(session.effortEstimated == nil)
    }

    @Test func theWatchsEstimateTravelsApartFromARating() throws {
        let id = UUID()
        let message = GymWatchMessage(kind: .finished, id: id, estimatedEffort: 7)
        let back = try #require(GymWatchMessage(userInfo: try message.userInfo()))
        #expect(back.effort == nil)
        #expect(back.estimatedEffort == 7)
        let guided = try #require(GuidedResult(userInfo: try result(effort: nil, estimate: 5, on: day(0)).userInfo()))
        #expect(guided.effort == nil)
        #expect(guided.estimatedEffort == 5)
    }
}
