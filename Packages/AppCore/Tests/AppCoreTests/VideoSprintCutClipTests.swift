@testable import AppCore
import Foundation
import Testing

/// Clips that start or end in the middle of the run, are nearly empty or lose the runner: the sprint
/// analysis gives a result or nothing, and never stops the app.
struct VideoSprintCutClipTests {
    static let markers = [0.0, 5, 10, 20, 30]

    /// Stands until 2.0 s, then runs past 30 m.
    static func run(fps: Double) -> [Double?] {
        (0..<Int(8 * fps)).map { i in
            let t = Double(i) / fps
            return -0.3 + (t > 2 ? SprintModel.distance(at: t - 2, vmax: 8.5, tau: 1.1) : 0)
        }
    }

    /// Everything the screen computes from the torso's positions.
    static func analyse(_ positions: [Double?], fps: Double, from first: Int) {
        let times = positions.indices.map { Double(first + $0) / fps }
        for clock in [FrameClock(times: times, fps: fps), FrameClock(fps: fps, firstTime: times.first ?? 0)] {
            if let window = SprintDetector.runWindow(positions: positions, clock: clock, from: 0, to: 30) {
                #expect(window.lowerBound < window.upperBound)
            }
            let start = SprintDetector.movementOnset(positions: positions, clock: clock)
            #expect(start?.isFinite != false)
            let last = (times.last ?? 0) + 1
            for after in [nil, start, 0, last] {
                let crossings = SprintDetector.crossings(positions: positions, clock: clock, markers: markers, after: after)
                #expect(crossings.count == markers.count)
                let test = SprintTest(date: Date(timeIntervalSince1970: 0), setup: .wholeRun, spacing: 5, fps: fps,
                                      gates: zip(markers, crossings).map { SprintGateTime(distance: $0, time: $1) },
                                      videoStart: after, bodyMassKg: 75, heightM: 1.8, technique: nil)
                _ = test.result
            }
        }
    }

    @Test(arguments: [30.0, 120, 240])
    func clipCutAnywhere(fps: Double) {
        let all = Self.run(fps: fps)
        let step = max(1, Int(fps / 10))
        for from in stride(from: 0, to: all.count, by: step * 3) {
            for to in stride(from: from, through: all.count, by: step * 3) { Self.analyse(Array(all[from..<to]), fps: fps, from: from) }
        }
    }

    @Test(arguments: [30.0, 240])
    func clipOfAFewFrames(fps: Double) {
        let all = Self.run(fps: fps)
        for count in 0...6 {
            for from in stride(from: 0, to: all.count - count, by: Int(fps / 5)) {
                Self.analyse(Array(all[from..<(from + count)]), fps: fps, from: from)
            }
            Self.analyse([Double?](repeating: nil, count: count), fps: fps, from: 0)
        }
    }

    @Test func runnerLostForAWhile() {
        let fps = 120.0
        let all = Self.run(fps: fps)
        for from in stride(from: 0, to: all.count, by: 24) {
            for length in [1, 5, 40, 200, all.count] {
                var positions = all
                for i in from..<min(all.count, from + length) { positions[i] = nil }
                Self.analyse(positions, fps: fps, from: 0)
            }
        }
        Self.analyse([Double?](repeating: nil, count: 500), fps: fps, from: 0)
    }

    @Test(arguments: [120.0, 240])
    func techniqueOnACutClip(fps: Double) {
        var sprinter = SyntheticSprinter()
        sprinter.fps = fps
        let samples = sprinter.samples()
        #expect(samples.count > 100)
        let step = samples.count / 25
        for from in stride(from: 0, through: samples.count, by: step) {
            for to in Set(Array(stride(from: from, through: samples.count, by: step)) + (0...6).map { min(samples.count, from + $0) }) {
                let cut = Array(samples[from..<to])
                _ = TechniqueAnalyzer.analyze(cut, fps: fps, lane: sprinter.lane)
                _ = TechniqueAnalyzer.startLean(cut, lane: sprinter.lane)
            }
        }
    }

    /// The watch keeps only a short window around a burst; the burst may be its first or last sample.
    @Test func watchWindowCutAnywhere() {
        for count in [0, 1, 2, 5, 160, 400, 801] {
            for burst in Set([0, 1, count / 2, count - 1]) where burst >= 0 && burst < count {
                var samples = [(x: Double, y: Double, z: Double)](repeating: (x: 0, y: 0, z: 1), count: count)
                samples[burst] = (x: 0, y: 0, z: 6)
                let window = MotionWindow(start: 3, sampleRate: 800, accelerations: samples)
                _ = SprintWatchStart.spike(in: window)
                #expect(SprintWatchStart.onset(in: window)?.isFinite != false)
            }
        }
    }
}
