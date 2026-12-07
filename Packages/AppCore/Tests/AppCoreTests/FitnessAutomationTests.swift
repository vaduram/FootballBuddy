@testable import AppCore
import Foundation
import Testing

/// IFT auto-end on synthetic wrist cadence and GPS speed, the GPS course check, and the
/// heart-rate source in the trend.
struct IFTAutoEndTests {
    /// Z14: "Still running" lasts until the stage the automatic end happened in is over (its run and its walk).
    @Test func stillRunningLastsUntilTheStageIsOver() {
        let inRun = IFT3015.stageStart(12) + 17
        #expect(IFTAutoEnd.resumeDeadline(endedAt: inRun) == IFT3015.stageStart(13))
        #expect(IFTAutoEnd.canResume(endedAt: inRun, now: inRun))
        #expect(IFTAutoEnd.canResume(endedAt: inRun, now: IFT3015.stageStart(13) - 0.1))
        #expect(!IFTAutoEnd.canResume(endedAt: inRun, now: IFT3015.stageStart(13)))
        #expect(!IFTAutoEnd.canResume(endedAt: inRun, now: inRun - 1))
        let inWalk = IFT3015.stageStart(5) + 40
        #expect(IFTAutoEnd.resumeDeadline(endedAt: inWalk) == IFT3015.stageStart(6))
        #expect(IFTAutoEnd.resumeDeadline(endedAt: 0) == IFT3015.stageStart(2))
        #expect(IFTAutoEnd.resumeDeadline(endedAt: -3) == IFT3015.stageStart(2))
    }

    /// 1 Hz cadence readings on the test clock from `from` to `to`; `cadence(t)` steps per second.
    func readings(from: Double = 0, to: Double, cadence: (Double) -> Double?) -> [IFTAutoEnd.Sample] {
        stride(from: from, through: to, by: 1).map { IFTAutoEnd.Sample(time: $0, cadence: cadence($0)) }
    }

    /// Runs (2.7 steps/s) in every run phase and walks (1.6) in every break, then stops (0.3) from `stop` on.
    func player(stoppingAt stop: Double) -> (Double) -> Double? {
        { t in
            if t >= stop { return 0.3 }
            if case .run = IFT3015.phase(at: t) { return 2.7 }
            return 1.6
        }
    }

    @Test func runningThroughTheTestNeverEndsIt() {
        let samples = readings(to: IFT3015.stageStart(16), cadence: player(stoppingAt: .infinity))
        for now in stride(from: 10.0, through: IFT3015.stageStart(16), by: 3) {
            #expect(IFTAutoEnd.stopMoment(samples, now: now) == nil, "ended at \(now)")
        }
    }

    @Test func stoppingMidStageEndsTheTestAndCountsThePreviousStage() throws {
        let stop = IFT3015.stageStart(14) + 20
        let now = IFT3015.stageStart(14) + 29
        let samples = readings(to: now, cadence: player(stoppingAt: stop))
        #expect(IFTAutoEnd.stopMoment(samples, now: stop + 5) == nil)
        let moment = try #require(IFTAutoEnd.stopMoment(samples, now: now))
        #expect(moment == stop)
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: moment) == 13)
    }

    @Test func aStopLateInARunIsConfirmedInTheNextAndDatedToTheFirst() throws {
        // Stage 14 (14.5 km/h): the last line comes 26.2 s into the run.
        let early = IFT3015.stageStart(14) + 25
        let next = IFT3015.stageStart(15) + IFTAutoEnd.settleSeconds + IFTAutoEnd.stoppedSeconds
        let samples = readings(to: next, cadence: player(stoppingAt: early))
        let moment = try #require(IFTAutoEnd.stopMoment(samples, now: next))
        #expect(moment == early)
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: moment) == 13)

        let afterLastLine = IFT3015.stageStart(14) + 27
        let late = readings(to: next, cadence: player(stoppingAt: afterLastLine))
        let lateMoment = try #require(IFTAutoEnd.stopMoment(late, now: next))
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: lateMoment) == 14)
    }

    @Test func aStageFromTheMiddleLineEndsAtItsOwnLastLine() {
        // Stage 2 starts at the middle line: its last line is at 26.11 s, the 3 m zone 1.27 s before it.
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: IFT3015.stageStart(2) + 24.5) == 1)
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: IFT3015.stageStart(2) + 25) == 2)
    }

    /// Every line beep comes when the paced runner, pausing 0.7 s at each end line, is on that line.
    @Test func lineBeepsMatchThePacedRunnerOnEveryStage() {
        for stage in 1...IFT3015.maxStage {
            let speed = IFT3015.speedKmh(stage: stage) / 3.6
            let middle = IFT3015.startsAtMiddle(stage: stage)
            for (index, time) in IFT3015.lineTimes(stage: stage).enumerated() {
                let meters = IFT3015.pacedMeters(after: time, metersPerSecond: speed, fromMiddle: middle)
                #expect(isClose(meters, Double(index + 1) * IFT3015.lineMeters, tolerance: 0.001), "stage \(stage) line \(index + 1)")
            }
        }
    }

    @Test func notStartingTheNextRunCountsTheStageJustFinished() throws {
        let stop = IFT3015.stageStart(14) + IFT3015.runSeconds
        let now = IFT3015.stageStart(15) + 15
        let samples = readings(to: now, cadence: player(stoppingAt: stop))
        let moment = try #require(IFTAutoEnd.stopMoment(samples, now: now))
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: moment) == 14)
    }

    @Test func turnsAndShortSlowdownsDoNotEndTheTest() {
        // Two slow seconds out of every eight, as around a turn, in every run.
        let cadence: (Double) -> Double? = { t in
            guard case .run(_, let inStage, _) = IFT3015.phase(at: t) else { return 1.6 }
            return Int(inStage) % 8 < 2 ? 1.2 : 2.7
        }
        let samples = readings(to: IFT3015.stageStart(10), cadence: cadence)
        for now in stride(from: 20.0, through: IFT3015.stageStart(10), by: 2) {
            #expect(IFTAutoEnd.stopMoment(samples, now: now) == nil, "ended at \(now)")
        }
    }

    @Test func walkingInTheBreaksIsNotAStop() {
        let samples = readings(to: IFT3015.stageStart(5) + 2, cadence: player(stoppingAt: .infinity))
        #expect(IFTAutoEnd.stopMoment(samples, now: IFT3015.stageStart(4) + IFT3015.runSeconds + 10) == nil)
    }

    @Test func gpsSpeedDecidesWithoutCadence() throws {
        let stop = IFT3015.stageStart(8) + 15
        let now = IFT3015.stageStart(8) + 26
        let stageKmh = IFT3015.speedKmh(stage: 8)
        let samples = stride(from: 0.0, through: now, by: 1).map { t -> IFTAutoEnd.Sample in
            // Shuttles read low on GPS: 70 % of the stage speed still counts as running.
            IFTAutoEnd.Sample(time: t, speedKmh: t >= stop ? 0.8 : stageKmh * 0.7)
        }
        let moment = try #require(IFTAutoEnd.stopMoment(samples, now: now))
        #expect(moment == stop)
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: moment) == 7)
    }

    @Test func staleOrMissingDataNeverEndsTheTest() {
        let now = IFT3015.stageStart(6) + 25
        let stale = readings(to: now - 10, cadence: player(stoppingAt: IFT3015.stageStart(6) + 6))
        #expect(IFTAutoEnd.stopMoment(stale, now: now) == nil)
        let empty = readings(to: now, cadence: { _ in nil })
        #expect(IFTAutoEnd.stopMoment(empty, now: now) == nil)
        #expect(IFTAutoEnd.stopMoment([], now: now) == nil)
    }

    @Test func noStageBeforeTheFirstOneIsDone() {
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: -2) == 0)
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: 8) == 0)
        #expect(IFTAutoEnd.lastCompletedStage(stoppedAt: IFT3015.runSeconds + 5) == 1)
    }
}

struct IFTCourseTests {
    func cone(at meters: Double, accuracy: Double = 5, count: Int = 6) -> [LocationSample] {
        (0..<count).map { i in
            // ±1 m of jitter around the cone, as a watch standing still reports.
            LocationSample(time: Double(i), coordinate: Fixture.north(meters + Double(i % 3) - 1), horizontalAccuracy: accuracy)
        }
    }

    @Test func aFortyMetreCourseIsPlausible() throws {
        let check = try #require(IFTCourse.check(first: cone(at: 0), second: cone(at: IFTCourse.penaltyAreaWidthMeters)))
        #expect(abs(check.meters - 40.32) < 1.5)
        #expect(check.verdict == .plausible)
        #expect(check.uncertaintyMeters < 8)
    }

    @Test func clearlyWrongCoursesAreFlagged() throws {
        #expect(try #require(IFTCourse.check(first: cone(at: 0), second: cone(at: 22))).verdict == .tooShort)
        #expect(try #require(IFTCourse.check(first: cone(at: 0), second: cone(at: 62))).verdict == .tooLong)
    }

    @Test func weakGPSGivesNoVerdict() throws {
        let check = try #require(IFTCourse.check(first: cone(at: 0, accuracy: 15), second: cone(at: 40, accuracy: 15)))
        #expect(check.verdict == .gpsTooWeak)
    }

    @Test func fixesWithoutAUsableAccuracyAreIgnored() {
        #expect(IFTCourse.check(first: cone(at: 0, accuracy: 40), second: cone(at: 40)) == nil)
        #expect(IFTCourse.check(first: [], second: cone(at: 40)) == nil)
        let invalid = [LocationSample(time: 0, coordinate: GeoCoordinate(latitude: .nan, longitude: 15), horizontalAccuracy: 5)]
        #expect(IFTCourse.check(first: invalid, second: cone(at: 40)) == nil)
    }
}

struct FitnessHeartRateSourceTests {
    func dated(_ days: Int, bpm12: Double, source: FitnessHeartRateSource?) -> DatedFitnessTest {
        let stages = [
            SubmaxStageResult(targetKmh: 10, heartRate: bpm12 - 20, speedKmh: 10),
            SubmaxStageResult(targetKmh: 11, heartRate: bpm12 - 10, speedKmh: 11),
            SubmaxStageResult(targetKmh: 12, heartRate: bpm12, speedKmh: 12),
        ]
        let date = Date(timeIntervalSince1970: 1_790_000_000 + Double(days) * 86_400)
        return DatedFitnessTest(date: date, outcome: FitnessTestOutcome(kind: .submax, stages: stages, complete: true,
                                                                        heartRateSource: source))
    }

    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    @Test func strapTestsAreNotComparedWithWatchSensorTests() throws {
        let mixed = [dated(0, bpm12: 168, source: nil), dated(28, bpm12: 160, source: .strap)]
        #expect(FitnessTestTrend.trend(mixed, calendar: utc) == nil)

        let same = try #require(FitnessTestTrend.trend([dated(0, bpm12: 168, source: nil), dated(28, bpm12: 160, source: .watch)], calendar: utc))
        #expect(same.otherSourceTests == 0)
        #expect(!L10n.fitness(.en).trendNotes(same).contains(L10n.fitness(.en).trendSources))
    }

    @Test func theScorerCarriesTheSourceAndOldRecordsDecodeWithout() throws {
        var record = SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_800_000_000))
        record.fitnessTest = FitnessTestRecord(kind: .ift3015, start: 5, completedStages: 12, heartRateSource: .strap)
        #expect(FitnessTestScorer.outcome(record)?.heartRateSource == .strap)

        let old = #"{"kind":"submax","start":30,"completedStages":3}"#
        let decoded = try JSONDecoder().decode(FitnessTestRecord.self, from: Data(old.utf8))
        #expect(decoded.heartRateSource == nil)
        let roundTrip = try JSONDecoder().decode(FitnessTestRecord.self, from: JSONEncoder().encode(record.fitnessTest))
        #expect(roundTrip.heartRateSource == .strap)
    }
}
