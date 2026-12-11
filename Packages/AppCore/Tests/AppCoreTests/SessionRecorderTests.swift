@testable import AppCore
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

    /// Records the fixes live and returns the live count next to the analysis's, for the same fixes.
    func liveAndAnalysed(_ fixes: [LocationSample]) -> (live: Int, analysed: Int) {
        var r = recorder(kind: .training)
        r.start(at: 0)
        for fix in fixes { r.add(location: fix) }
        let record = r.finish(at: (fixes.last?.time ?? 0) + 1)!
        let analysed = MovementAnalyzer.summarize(MovementAnalyzer.segments(record.locations, within: record.intervals)).sprints.count
        return (r.metrics(at: 0).sprints, analysed)
    }

    @Test func liveSprintCountDropsAFixThatJumpsOutAndBack() {
        // 3 m/s north; the fix at 4 s lands 8 m to the side: two segments of about 8.5 m/s, which the analysis drops.
        let fixes = (0...9).map { t -> LocationSample in
            let x = t == 4 ? 8.0 : 0
            return LocationSample(time: Double(t), coordinate: PitchZonesTests.at(x, 3 * Double(t)), horizontalAccuracy: 5)
        }
        let pair = liveAndAnalysed(fixes)

        #expect(pair.analysed == 0)
        #expect(pair.live == 0)
    }

    @Test func liveSprintCountIgnoresFixesWithPoorAccuracy() {
        let pair = liveAndAnalysed(Fixture.run(speeds: [3, 8, 8, 8, 3, 3], accuracy: 15))

        #expect(pair.analysed == 0)
        #expect(pair.live == 0)
    }

    @Test func liveSprintCountMatchesAnalysisOnALongTrack() {
        var speeds: [Double] = []
        for round in 0..<40 {
            speeds += Array(repeating: 3, count: 20 + round % 7)
            speeds += [5, 7.5, 8, 8, 7.8, 5, 3]
            if round % 5 == 0 { speeds += [3, 8, 3] }
            if round % 7 == 0 { speeds += [3, 7.5, 7.5, 3] }
        }
        let pair = liveAndAnalysed(Fixture.run(speeds: speeds))

        #expect(pair.analysed >= 40)
        #expect(pair.live == pair.analysed)
    }

    @Test func liveSprintBufferStaysSmallWhenEveryFixIsInaccurate() {
        var counter = LiveSprintCounter(rule: SprintRule(), filter: TrackFilter())
        for fix in Fixture.run(speeds: Array(repeating: 3, count: 5_000), accuracy: 30) {
            counter.add(fix)
            #expect(counter.bufferedFixes <= 3)
        }
        #expect(counter.count == 0)
    }

    @Test func liveSprintBufferStaysSmallOverLongGoodRunAndCountsTheSame() {
        var speeds: [Double] = []
        for _ in 0..<60 { speeds += Array(repeating: 3, count: 40) + [5, 7.5, 8, 8, 7.8, 5, 3] }
        let fixes = Fixture.run(speeds: speeds)
        var counter = LiveSprintCounter(rule: SprintRule(), filter: TrackFilter())
        var largest = 0
        for fix in fixes {
            counter.add(fix)
            largest = max(largest, counter.bufferedFixes)
        }
        counter.endInterval()
        let analysed = MovementAnalyzer.summarize(MovementAnalyzer.segments(fixes)).sprints.count

        #expect(analysed == 60)
        #expect(counter.count == analysed)
        #expect(largest < 30)
    }

    @Test func liveSprintCountSurvivesGapsAndInterleavedPoorFixes() {
        var fixes: [LocationSample] = []
        var offset = 0.0
        var meters = 0.0
        for round in 0..<20 {
            for (i, speed) in ([3, 3, 3, 5, 7.5, 8, 8, 7.8, 5, 3, 3, 3, 3] as [Double]).enumerated() {
                let time = offset + Double(i)
                fixes.append(LocationSample(time: time, coordinate: Fixture.north(meters), horizontalAccuracy: 5))
                if i % 4 == 1 {
                    fixes.append(LocationSample(time: time + 0.5, coordinate: Fixture.north(meters + 40), horizontalAccuracy: 30))
                }
                meters += speed
            }
            offset += 13 + (round % 2 == 0 ? 30 : 0)
        }
        var counter = LiveSprintCounter(rule: SprintRule(), filter: TrackFilter())
        var largest = 0
        for fix in fixes {
            counter.add(fix)
            largest = max(largest, counter.bufferedFixes)
        }
        counter.endInterval()
        let analysed = MovementAnalyzer.summarize(MovementAnalyzer.segments(fixes)).sprints.count

        #expect(analysed >= 10)
        #expect(counter.count == analysed)
        #expect(largest < 30)
    }

    @Test func liveSprintCountCountsASprintOnceItQualifies() {
        var r = recorder(kind: .training)
        r.start(at: 0)
        var counts: [Int] = []
        for fix in Fixture.run(speeds: [3, 3, 8, 8, 8, 8, 3, 3, 3, 3]) {
            r.add(location: fix)
            counts.append(r.metrics(at: fix.time).sprints)
        }

        #expect(counts.first == 0)
        #expect(counts.last == 1)
        #expect(counts.max() == 1)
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
