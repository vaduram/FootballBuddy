@testable import AppCore
import Foundation
import Testing

/// What the watch counts while recording has to be what the analysis finds afterwards.
struct LiveMovementTests {
    private struct Generator: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    /// Jogging, bursts and sprints with GPS gaps, poor fixes and jumps.
    private static func track(seed: UInt64, seconds: Int) -> [LocationSample] {
        var random = Generator(state: seed)
        var fixes: [LocationSample] = []
        var time = 0.0, meters = 0.0, speed = 2.0, target = 2.0
        for _ in 0..<seconds {
            if Int.random(in: 0..<8, using: &random) == 0 { target = [0.5, 2, 3, 5, 6.5, 8, 9].randomElement(using: &random)! }
            speed += max(-3, min(3, target - speed)) + Double.random(in: -0.4...0.4, using: &random)
            speed = max(0, speed)
            meters += speed
            time += 1
            if Int.random(in: 0..<150, using: &random) == 0 { time += 25 }
            var place = meters
            var accuracy = 5.0
            switch Int.random(in: 0..<60, using: &random) {
            case 0: place += 40
            case 1: accuracy = 15
            case 2: accuracy = 30
            case 3: place += 9
            default: break
            }
            fixes.append(LocationSample(time: time, coordinate: Fixture.north(place), horizontalAccuracy: accuracy))
        }
        return fixes
    }

    @Test(arguments: [UInt64(1), 2, 3, 4, 5, 6])
    func aWholeTrackFedLiveCountsWhatTheAnalysisCounts(seed: UInt64) {
        let fixes = Self.track(seed: seed, seconds: 1_500)
        var recorder = SessionRecorder(kind: .training, startDate: Date(timeIntervalSince1970: 0))
        recorder.start(at: 0)
        let pauses: [(Double, Double)] = [(400.5, 460.5), (900.5, 903.5)]
        var pause = 0
        for fix in fixes {
            if pause < pauses.count, fix.time > pauses[pause].0, recorder.isRecording { recorder.pause(at: pauses[pause].0) }
            if pause < pauses.count, fix.time > pauses[pause].1 {
                recorder.resume(at: pauses[pause].1)
                pause += 1
            }
            recorder.add(location: fix)
        }
        let end = fixes.last!.time
        let record = recorder.finish(at: end)!
        let live = recorder.metrics(at: end)
        let analysed = MovementAnalyzer.summarize(MovementAnalyzer.segments(record.locations, within: record.intervals))

        #expect(analysed.accelerations.count > 5)
        #expect(live.accelerations == analysed.accelerations.count)
        #expect(live.topSpeed == analysed.sustainedTopSpeed)
        #expect(live.sprints == analysed.sprints.count)
    }

    @Test(arguments: [UInt64(7), 8, 9])
    func thePlayersOwnTopSpeedChangesTheRule(seed: UInt64) {
        let fixes = Self.track(seed: seed, seconds: 1_200)
        let rule = SpeedChangeRule(topSpeedKmh: 32)
        var live = LiveMovement(speedChangeRule: rule)
        for fix in fixes { live.add(fix) }
        live.endInterval()
        let analysed = MovementAnalyzer.summarize(MovementAnalyzer.segments(fixes), speedChange: rule)

        #expect(live.accelerations == analysed.accelerations.count)
        #expect(live.topSpeed == analysed.sustainedTopSpeed)
    }

    @Test func theBufferStaysSmallAndTheCountNeverGoesBack() {
        var live = LiveMovement()
        var largest = 0, accelerations = 0, top = 0.0
        for fix in Self.track(seed: 11, seconds: 6_000) {
            live.add(fix)
            largest = max(largest, live.bufferedItems)
            #expect(live.accelerations >= accelerations)
            #expect((live.topSpeed ?? 0) >= top)
            accelerations = live.accelerations
            top = live.topSpeed ?? 0
        }
        #expect(accelerations > 20)
        #expect(largest < 20)
    }

    @Test func kicksAreUnknownUntilTheDetectorListens() {
        var recorder = SessionRecorder(kind: .training, startDate: Date(timeIntervalSince1970: 0))
        recorder.start(at: 0)
        #expect(recorder.metrics(at: 1).kicks == nil)
        #expect(recorder.metrics(at: 1).topSpeed == nil)
        recorder.add(strongKicks: [])
        #expect(recorder.metrics(at: 1).kicks == 0)
        recorder.add(strongKicks: [2, 3])
        #expect(recorder.metrics(at: 4).kicks == 2)
    }
}
