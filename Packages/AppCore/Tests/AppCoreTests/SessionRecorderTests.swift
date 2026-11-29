import AppCore
import Foundation
import Testing

struct SessionRecorderTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func recorder(kind: SessionKind = .match) -> SessionRecorder {
        SessionRecorder(kind: kind, startDate: start, plannedPeriods: 2, plannedPeriodMinutes: 45)
    }

    func runNorth(_ recorder: inout SessionRecorder, from: Int, to: Int, speed: Double, startMeters: Double = 0) {
        for second in from...to {
            recorder.add(location: LocationSample(
                time: Double(second),
                coordinate: Fixture.north(startMeters + Double(second - from) * speed),
                horizontalAccuracy: 5
            ))
        }
    }

    @Test func fullMatchFlow() throws {
        var r = recorder()
        let started = r.start(at: 0)
        let running = r.state
        let paused = r.pause(at: 100)
        let resumed = r.resume(at: 160)
        let ended = r.endPeriod(at: 2760)
        let between = r.state
        let secondHalf = r.startNextPeriod(at: 3660)
        let finished = r.finish(at: 6360)

        #expect(started && paused && resumed && ended && secondHalf)
        #expect(running == .running(period: 0))
        #expect(between == .betweenPeriods(next: 1))
        let record = try #require(finished)

        #expect(r.state == .finished)
        #expect(record.intervals == [
            ActiveInterval(period: 0, start: 0, end: 100),
            ActiveInterval(period: 0, start: 160, end: 2760),
            ActiveInterval(period: 1, start: 3660, end: 6360),
        ])
        #expect(record.activeSeconds == 100 + 2600 + 2700)
        #expect(record.periodCount == 2)
    }

    @Test func transitionsThatDoNotFitAreIgnored() {
        var r = recorder()
        let early = [r.pause(at: 1), r.endPeriod(at: 1), r.finish(at: 1) != nil]
        r.start(at: 0)
        let late = [r.start(at: 5), r.startNextPeriod(at: 5), r.resume(at: 5)]

        #expect(early == [false, false, false])
        #expect(late == [false, false, false])
        #expect(r.state == .running(period: 0))
    }

    @Test func samplesOutsideRunningAreDropped() {
        var r = recorder()
        r.add(heartRate: HeartRateSample(time: 0, bpm: 90))
        r.start(at: 1)
        r.add(heartRate: HeartRateSample(time: 2, bpm: 120))
        r.pause(at: 3)
        r.add(heartRate: HeartRateSample(time: 4, bpm: 130))
        r.mark(.shot, at: 4)
        r.resume(at: 5)
        r.mark(.goal, at: 6)

        #expect(r.record.heartRates.map(\.bpm) == [120])
        #expect(r.record.marks == [SessionMark(time: 6, kind: .goal)])
    }

    @Test func liveMetricsFollowTheClock() {
        var r = recorder()
        r.start(at: 0)
        runNorth(&r, from: 0, to: 10, speed: 4)
        r.add(heartRate: HeartRateSample(time: 10, bpm: 150))

        let live = r.metrics(at: 12)

        #expect(live.period == 0)
        #expect(live.periodSeconds == 12)
        #expect(isClose(live.meters, 40))
        #expect(live.heartRate == 150)
        #expect(isClose(live.speed ?? 0, 4))
    }

    @Test func pausedTimeDoesNotCount() {
        var r = recorder()
        r.start(at: 0)
        r.pause(at: 30)

        #expect(r.metrics(at: 90).periodSeconds == 30)
        #expect(r.metrics(at: 90).heartRate == nil)
    }

    @Test func gpsTrackRestartsAfterPause() {
        var r = recorder()
        r.start(at: 0)
        runNorth(&r, from: 0, to: 2, speed: 3)
        r.pause(at: 2)
        r.resume(at: 4)
        // 50 m further after a 2 s pause would be an implausible jump if bridged
        runNorth(&r, from: 4, to: 6, speed: 3, startMeters: 56)

        #expect(isClose(r.metrics(at: 6).meters, 12))
    }

    @Test func liveSprintCountMatchesAnalysis() {
        var r = recorder(kind: .training)
        r.start(at: 0)
        let speeds: [Double] = [3, 7.5, 7.5, 3, 8, 8, 8, 3, 7.5, 3]
        var meters = 0.0
        for (second, speed) in speeds.enumerated() {
            r.add(location: LocationSample(time: Double(second), coordinate: Fixture.north(meters), horizontalAccuracy: 5))
            meters += speed
        }
        let record = r.finish(at: 10)!
        let analysed = MovementAnalyzer.summarize(MovementAnalyzer.segments(record.locations))

        #expect(r.metrics(at: 10).sprints == analysed.sprints.count)
        // The last 7.5 m/s second is a single fix, too short for a sprint.
        #expect(analysed.sprints.count == 2)
    }

    @Test func secondHalfMinutesStartAtHalfLength() {
        var r = recorder()
        r.start(at: 0)
        r.endPeriod(at: 2700)
        r.startNextPeriod(at: 3600)
        let record = r.finish(at: 6300)!

        #expect(record.minute(at: 0) == 1)
        #expect(record.minute(at: 2699) == 45)
        #expect(record.minute(at: 3600) == 46)
        #expect(record.minute(at: 3600 + 600) == 56)
        #expect(record.period(at: 3000) == nil)
        #expect(record.activeTime(at: 3700) == 2800)
    }
}
