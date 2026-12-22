@testable import AppCore
import Foundation
import Testing

/// A countermovement jump seen as the ankle's height per frame: standing, push-off with the heel
/// rising at constant acceleration, a parabola in the air, then the heel coming down after landing.
struct SyntheticJump {
    var fps = 240.0
    var heightMeters = 0.35
    var toeOff = 1.5021
    var pushOffSeconds = 0.12
    var landingSeconds = 0.08
    /// Image units per metre and the ground's image height.
    var scale = 400.0
    var groundLevel = 1000.0
    var noise = 0.0
    var seconds = 3.0
    var seed: UInt64 = 7

    var takeOffVelocity: Double { (2 * JumpMath.gravity * heightMeters).squareRoot() }
    var flightTime: Double { 2 * takeOffVelocity / JumpMath.gravity }
    var touchdown: Double { toeOff + flightTime }
    /// First frame in the air and first frame back on the ground.
    var takeOffFrame: Int { Int((toeOff * fps).rounded(.up)) }
    var landingFrame: Int { Int((touchdown * fps).rounded(.up)) }

    func ankle(at t: Double) -> Double {
        let v = takeOffVelocity
        let rise = v * pushOffSeconds / 2
        let fall = v * landingSeconds / 2
        let meters: Double
        if t < toeOff - pushOffSeconds {
            meters = 0
        } else if t < toeOff {
            let s = t - (toeOff - pushOffSeconds)
            meters = 0.5 * (v / pushOffSeconds) * s * s
        } else if t < touchdown {
            let s = t - toeOff
            meters = rise + v * s - 0.5 * JumpMath.gravity * s * s
        } else if t < touchdown + landingSeconds {
            let s = t - touchdown
            meters = rise - v * s + 0.5 * (v / landingSeconds) * s * s
        } else {
            meters = rise - fall
        }
        return groundLevel + meters * scale
    }

    var heights: [Double?] {
        var random = DemoRandom(seed: seed)
        return (0..<Int(seconds * fps)).map { i in
            let gaussian = (-2 * log(max(random.next(), 1e-12))).squareRoot() * cos(2 * .pi * random.next())
            return ankle(at: Double(i) / fps) + noise * gaussian
        }
    }
}

struct VideoJumpTests {
    // MARK: Height

    /// My Jump: h = g·t²/8 (Balsalobre-Fernández et al. 2015).
    @Test func heightFromFlightTime() {
        #expect(isClose(JumpMath.heightCm(flightTime: 0.5), 30.65625))
        #expect(isClose(JumpMath.heightCm(flightTime: 0.6), 44.145))
        let trial = JumpTrial(takeOffFrame: 100, landingFrame: 220, fps: 240, source: .automatic)
        #expect(isClose(trial.flightTime, 0.5))
        #expect(isClose(trial.heightCm, 30.65625))
        // dh/dt = g·t/4: at 0.5 s one 240 fps frame is about 0.5 cm.
        #expect(isClose(trial.frameResolutionCm, 0.5109375))
    }

    @Test func bestOfThreeSkipsImplausibleJumps() {
        let test = JumpTest(date: Date(), trials: [
            JumpTrial(takeOffFrame: 0, landingFrame: 120, fps: 240, source: .automatic),
            JumpTrial(takeOffFrame: 0, landingFrame: 130, fps: 240, source: .adjusted),
            JumpTrial(takeOffFrame: 0, landingFrame: 300, fps: 240, source: .automatic),
        ])
        let bestFrame = test.best?.landingFrame
        let expected: Int? = 130
        #expect(bestFrame == expected)
        let height = test.bestHeightCm ?? 0
        #expect(isClose(height, 35.978515625, tolerance: 1e-6))
        let none = JumpTest(date: Date(), trials: [JumpTrial(takeOffFrame: 0, landingFrame: 10, fps: 240, source: .automatic)])
        #expect(none.best == nil)
    }

    // MARK: Detection

    @Test func findsTakeOffAndLandingOnACleanJump() throws {
        let jump = SyntheticJump()
        let found = try #require(JumpFlightDetector.detect(heights: jump.heights, fps: jump.fps, legLength: 0.9 * jump.scale))
        #expect(abs(found.takeOffFrame - jump.takeOffFrame) <= 1)
        #expect(abs(found.landingFrame - jump.landingFrame) <= 1)
        #expect(abs(found.scale - jump.scale) < 2)
        #expect(!found.legsBent)
    }

    /// Keypoint jitter of 1.5 px (about 4 mm here): within three frames, 12 ms or about 1.5 cm of height.
    @Test func findsTheJumpThroughKeypointNoise() throws {
        for seed in UInt64(1)...6 {
            let jump = SyntheticJump(heightMeters: 0.28 + Double(seed) * 0.02, noise: 1.5, seed: seed)
            let found = try #require(JumpFlightDetector.detect(heights: jump.heights, fps: jump.fps))
            #expect(abs(found.takeOffFrame - jump.takeOffFrame) <= 3, "seed \(seed): take-off \(found.takeOffFrame) vs \(jump.takeOffFrame)")
            #expect(abs(found.landingFrame - jump.landingFrame) <= 3, "seed \(seed): landing \(found.landingFrame) vs \(jump.landingFrame)")
        }
    }

    @Test func worksAt120FramesPerSecondAndWithGaps() throws {
        let jump = SyntheticJump(fps: 120, noise: 1)
        var heights = jump.heights
        heights[40] = nil
        heights[41] = nil
        heights[250] = nil
        let found = try #require(JumpFlightDetector.detect(heights: heights, fps: jump.fps))
        #expect(abs(found.takeOffFrame - jump.takeOffFrame) <= 1)
        #expect(abs(found.landingFrame - jump.landingFrame) <= 1)
    }

    /// A leg length that is not a straight leg at the parabola's scale means bent legs in the air.
    @Test func flagsLegsThatAreNotStraight() throws {
        let jump = SyntheticJump()
        let found = try #require(JumpFlightDetector.detect(heights: jump.heights, fps: jump.fps, legLength: 1.5 * jump.scale))
        #expect(found.legsBent)
    }

    @Test func noJumpNoDetection() {
        var random = DemoRandom(seed: 3)
        let still = (0..<720).map { _ in Optional(1000 + random.next() * 2) }
        let flat = JumpFlightDetector.detect(heights: still, fps: 240)
        let empty = JumpFlightDetector.detect(heights: [], fps: 240)
        #expect(flat == nil)
        #expect(empty == nil)
    }

    /// The ankle's height of a clip that starts at the top of a jump: it only falls, then stays down.
    private static func fallFromTheTop(fps: Double) -> [Double?] {
        (0..<Int(4 * fps)).map { i in
            let t = Double(i) / fps
            return 1000 + 400 * max(0, 0.4 - JumpMath.gravity * t * t / 2)
        }
    }

    /// No take-off in the clip: the highest point is its first frame.
    @Test func noDetectionWhenTheClipStartsInTheAir() {
        for fps in [240.0, 120, 60] {
            #expect(JumpFlightDetector.detect(heights: Self.fallFromTheTop(fps: fps), fps: fps) == nil, "\(fps) fps")
        }
    }

    /// No landing in the clip: the highest point is its last frame.
    @Test func noDetectionWhenTheClipEndsInTheAir() {
        for fps in [240.0, 120, 60] {
            let rising = Array(Self.fallFromTheTop(fps: fps).reversed())
            #expect(JumpFlightDetector.detect(heights: rising, fps: fps) == nil, "\(fps) fps")
        }
    }

    /// Not found: both marks start on one frame, so the jump reads 0 cm and cannot be kept untouched.
    @Test func undetectedJumpStartsWithNoHeight() {
        let marks = JumpDetection.reviewMarks(nil, frameCount: 960)
        #expect(marks.takeOff == marks.landing)
        let untouched = JumpTrial(takeOffFrame: marks.takeOff, landingFrame: marks.landing, fps: 240, source: .automatic)
        #expect(!untouched.isPlausible)
        let found = JumpDetection(takeOffFrame: 360, landingFrame: 490, scale: 400, legsBent: false)
        let kept = JumpDetection.reviewMarks(found, frameCount: 960)
        #expect(kept.takeOff == 360 && kept.landing == 490)
    }

    /// A bystander standing in the picture and listed first in every other frame: the series stays
    /// the jumper's, and a frame without the jumper stays empty instead of taking the bystander.
    @Test func followsTheJumperPastABystander() throws {
        let jump = SyntheticJump()
        let frames: [[JumpBody]] = jump.heights.enumerated().map { i, height in
            let ankleY = 2000 - (height ?? 0)
            let jumper = JumpBody(hips: ImagePoint(x: 500, y: ankleY - 0.9 * jump.scale), ankles: ImagePoint(x: 500, y: ankleY))
            let bystander = JumpBody(hips: ImagePoint(x: 900, y: 700), ankles: ImagePoint(x: 900, y: 1000))
            if i == 300 { return [bystander] }
            return i.isMultiple(of: 2) ? [bystander, jumper] : [jumper, bystander]
        }
        let people = JumpSeries.jumper(frames, maxStep: 1.5 * 1920 / jump.fps)
        #expect(people[300] == nil)
        #expect(people.enumerated().allSatisfy { i, body in i == 300 || body?.ankles?.x == 500 })
        let series = try #require(JumpSeries.heights(ankles: people.map { $0?.ankles }, hips: people.map { $0?.hips }))
        let found = try #require(JumpFlightDetector.detect(heights: series.heights, fps: jump.fps, legLength: series.legLength))
        #expect(abs(found.takeOffFrame - jump.takeOffFrame) <= 1)
        #expect(abs(found.landingFrame - jump.landingFrame) <= 1)
        #expect(JumpSeries.jumper([[], [JumpBody(hips: nil, ankles: ImagePoint(x: 1, y: 1))]], maxStep: 10) == [nil, nil])
    }

    /// A phone held sideways: "up" runs along +x in the picture; heights still rise with the jump.
    @Test func heightsFollowTheBodyAxis() throws {
        let ankles: [ImagePoint?] = [ImagePoint(x: 100, y: 50), ImagePoint(x: 100, y: 52), nil, ImagePoint(x: 140, y: 50)]
        let hips: [ImagePoint?] = [ImagePoint(x: 190, y: 50), ImagePoint(x: 190, y: 52), ImagePoint(x: 230, y: 50), ImagePoint(x: 230, y: 50)]
        let series = try #require(JumpSeries.heights(ankles: ankles, hips: hips))
        #expect(isClose(series.legLength, 90))
        #expect(isClose(series.heights[3] ?? 0, 140))
        #expect(isClose(series.heights[0] ?? 0, 100))
        #expect(series.heights[2] == nil)
    }

    // MARK: Trend

    /// Probable beyond 2.8 % (single-trial CV, Markovic et al. 2004), clear beyond twice that.
    @Test func trendThresholds() {
        #expect(JumpTrend.probablePercent == 2.8)
        #expect(isClose(JumpTrend.clearPercent, 5.6))
        #expect(JumpTrend.verdict(changePercent: 2.0) == .noClearChange)
        #expect(JumpTrend.verdict(changePercent: 3.0) == .probablyBetter)
        #expect(JumpTrend.verdict(changePercent: 6.0) == .better)
        #expect(JumpTrend.verdict(changePercent: -3.0) == .probablyWorse)
        #expect(JumpTrend.verdict(changePercent: -6.0) == .worse)
        // A sprint time: lower is better.
        #expect(JumpTrend.verdict(changePercent: -3.0, higherIsBetter: false, probable: 2, clear: 4) == .probablyBetter)
    }

    @Test func latestTestAgainstTheAverageOfTheLastThree() throws {
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        func test(_ daysAgo: Double, _ cm: Double) -> JumpTest {
            let frames = Int(((8 * cm / 100 / JumpMath.gravity).squareRoot() * 1000).rounded())
            return JumpTest(date: now.addingTimeInterval(-daysAgo * 86_400),
                            trials: [JumpTrial(takeOffFrame: 0, landingFrame: frames, fps: 1000, source: .automatic)])
        }
        let comparison = try #require(JumpTrend.compare([test(200, 20), test(60, 35), test(40, 35.4), test(20, 34.8), test(0, 37.5)]))
        #expect(comparison.baselineTests == 3)
        #expect(abs(comparison.baselineCm - 35.07) < 0.05)
        #expect(comparison.verdict == .better)
        #expect(comparison.days == 60)
        let one = try #require(JumpTrend.compare([test(10, 35), test(0, 35.5)]))
        #expect(one.verdict == .noClearChange)
        let single = JumpTrend.compare([test(0, 35)])
        #expect(single == nil)
    }
}

struct JumpFrameTimeTests {
    @Test func flightTimeFollowsFrameTimesWhenAFrameWasDropped() {
        let byIndex = JumpTrial(takeOffFrame: 10, landingFrame: 130, fps: 240, source: .automatic)
        #expect(abs(byIndex.flightTime - 0.5) < 1e-9)
        // One frame was dropped inside the flight: the same 120 indices span 0.5 s + one period of real time.
        let timed = JumpTrial(takeOffFrame: 10, landingFrame: 130, fps: 240, source: .automatic,
                              takeOffTime: 1.0, landingTime: 1.0 + 0.5 + 1.0 / 240)
        #expect(abs(timed.flightTime - (0.5 + 1.0 / 240)) < 1e-9)
        #expect(timed.heightCm > byIndex.heightCm)
    }

    @Test func olderTrialWithoutTimesStillDecodes() throws {
        let json = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","takeOffFrame":5,"landingFrame":65,"fps":240,"source":"automatic"}"#
        let trial = try JSONDecoder().decode(JumpTrial.self, from: Data(json.utf8))
        #expect(trial.takeOffTime == nil)
        #expect(abs(trial.flightTime - 0.25) < 1e-9)
    }
}
