import AppCore
import Foundation
import Testing

struct WatchBughuntTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: Heart rate on the live screen (#513)

    @Test func liveHeartRateIsDroppedWhenItIsOld() {
        var r = SessionRecorder(kind: .match, startDate: start, plannedPeriods: 2, plannedPeriodMinutes: 45)
        r.start(at: 0)
        r.add(heartRate: HeartRateSample(time: 0, bpm: 172))

        #expect(r.metrics(at: 10).heartRate == 172)
        #expect(r.metrics(at: SessionRecorder.heartRateStaleSeconds).heartRate == 172)
        #expect(r.metrics(at: SessionRecorder.heartRateStaleSeconds + 1).heartRate == nil)
        #expect(r.metrics(at: 1200).heartRate == nil)

        r.add(heartRate: HeartRateSample(time: 1200, bpm: 140))
        #expect(r.metrics(at: 1202).heartRate == 140)
    }

    // MARK: Route in Health (#458)

    @Test func routeKeepsOnlyUsableFixes() {
        #expect(RouteFixFilter.keeps(horizontalAccuracy: 8, secondsSinceStart: 3))
        #expect(RouteFixFilter.keeps(horizontalAccuracy: 50, secondsSinceStart: 0))
        #expect(!RouteFixFilter.keeps(horizontalAccuracy: 51, secondsSinceStart: 3))
        #expect(!RouteFixFilter.keeps(horizontalAccuracy: -1, secondsSinceStart: 3))
        #expect(!RouteFixFilter.keeps(horizontalAccuracy: 8, secondsSinceStart: -180))
    }

    // MARK: 30-15 IFT beeps on their own time (#465)

    @Test func nextCueIsTheNextBeep() throws {
        let first = try #require(IFT3015.secondsToNextCue(after: 0))
        #expect(first > 0 && first <= 30)
        // Every cue is found by walking from one to the next, and none is missed.
        var t = -1.0
        var found = 0
        while let wait = IFT3015.secondsToNextCue(after: t), found < 5000 {
            let cues = IFT3015.cues(from: t, to: t + wait + 1e-9)
            #expect(cues.count >= 1, "no cue \(wait) s after \(t)")
            t += wait + 1e-9
            found += 1
        }
        #expect(found > 100)
        #expect(IFT3015.cues(from: t, to: 1_000_000).isEmpty)
    }
}
