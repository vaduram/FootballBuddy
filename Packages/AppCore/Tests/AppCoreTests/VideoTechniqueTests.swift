@testable import AppCore
import Foundation
import Testing

/// A side-on 2D runner at constant speed, as Vision would report it: joint centres in pixels with
/// noise. The stance ankle stays put; the swing ankle follows a smooth path from toe-off to the
/// next touchdown, where the shin has the chosen angle.
struct SyntheticSprinter {
    var speed = 8.0
    var stepRate = 4.3
    var contact = 0.11
    /// Degrees the ankle is in front of the knee at touchdown.
    var shinAtTouchdown = 12.0
    /// Metres the ankle lands ahead of the hip centre.
    var footAhead = 0.32
    var trunkLean = 8.0
    var fps = 240.0
    var ppm = 175.0
    /// +1 runs left to right in the picture, -1 right to left.
    var direction = 1.0
    /// Degrees the phone is turned from level.
    var roll = 0.0
    var noise = 1.0
    var confidence = 0.85
    var from = 16.5
    var to = 33.5
    var seed: UInt64 = 1

    let hipHeight = 0.95, ankleHeight = 0.1, thigh = 0.44, shank = 0.44

    var origin: ImagePoint { ImagePoint(x: direction > 0 ? 200 : 3000, y: 900) }

    /// Lane metres and height in metres → picture pixels.
    func pixel(_ x: Double, _ y: Double) -> ImagePoint {
        let dx = direction * (x - 20) * ppm, dy = -y * ppm
        let a = roll * .pi / 180
        return ImagePoint(x: origin.x + dx * cos(a) - dy * sin(a), y: origin.y + dx * sin(a) + dy * cos(a))
    }

    var lane: LaneMapping {
        LaneMapping(markers: [20.0, 25, 30].map { (point: pixel($0, 0), distance: $0) })!
    }

    var duration: Double { (to - from) / speed }
    func hipX(_ t: Double) -> Double { from + speed * t }
    func touchdown(_ n: Int) -> Double { 0.05 + Double(n) / stepRate }
    func landing(_ n: Int) -> Double { hipX(touchdown(n)) + footAhead }

    /// Touchdowns with the hip inside the zone.
    var zoneTouchdowns: [Double] {
        (0..<200).map(touchdown).filter { TechniqueAnalyzer.zone.contains(hipX($0)) && $0 < duration }
    }

    /// Ankle and knee of the leg that lands on steps n, n+2, … (`parity` 0 or 1).
    func leg(_ parity: Int, at t: Double) -> (ankle: (Double, Double), knee: (Double, Double)) {
        var n = parity - 4
        while touchdown(n + 2) <= t { n += 2 }
        let hip = (hipX(t), hipHeight + 0.015 * cos(2 * .pi * stepRate * t))
        let toeOff = touchdown(n) + contact
        func stanceKnee(_ ankle: (Double, Double), _ degrees: Double) -> (Double, Double) {
            let a = degrees * .pi / 180
            return (ankle.0 - shank * sin(a), ankle.1 + shank * cos(a))
        }
        if t <= toeOff {
            let p = (t - touchdown(n)) / contact
            let late = max(0, p - 0.7) / 0.3
            let ankle = (landing(n) + 0.04 * late, ankleHeight + 0.03 * late)
            return (ankle, stanceKnee(ankle, shinAtTouchdown + (-35 - shinAtTouchdown) * p))
        }
        let start = (landing(n) + 0.04, ankleHeight + 0.03), end = (landing(n + 2), ankleHeight)
        let s = (t - toeOff) / (touchdown(n + 2) - toeOff)
        let ankle = (start.0 + (end.0 - start.0) * (s - 0.8 * sin(2 * .pi * s) / (2 * .pi)),
                     ankleHeight + 0.03 * (1 - s) + 0.42 * sin(.pi * s))
        var knee = Self.inverseKinematics(hip: hip, ankle: ankle, thigh: thigh, shank: shank)
        if s > 0.8 {
            let w = (s - 0.8) / 0.2, target = stanceKnee(ankle, shinAtTouchdown)
            knee = (knee.0 + (target.0 - knee.0) * w, knee.1 + (target.1 - knee.1) * w)
        }
        return (ankle, knee)
    }

    static func inverseKinematics(hip: (Double, Double), ankle: (Double, Double), thigh: Double, shank: Double) -> (Double, Double) {
        let dx = ankle.0 - hip.0, dy = ankle.1 - hip.1
        let d = (dx * dx + dy * dy).squareRoot()
        guard d < thigh + shank - 1e-6 else { return (hip.0 + dx * thigh / (thigh + shank), hip.1 + dy * thigh / (thigh + shank)) }
        let a = (thigh * thigh - shank * shank + d * d) / (2 * d)
        let h = max(0, thigh * thigh - a * a).squareRoot()
        let base = (hip.0 + dx * a / d, hip.1 + dy * a / d)
        let first = (base.0 - dy / d * h, base.1 + dx / d * h), second = (base.0 + dy / d * h, base.1 - dx / d * h)
        return first.0 > second.0 ? first : second
    }

    func samples() -> [PoseSample] {
        var random = DemoRandom(seed: seed)
        func gauss() -> Double {
            let u = max(1e-12, random.next()), v = random.next()
            return (-2 * log(u)).squareRoot() * cos(2 * .pi * v)
        }
        let frames = Int(duration * fps)
        return (0...frames).map { k in
            let t = Double(k) / fps
            let hip = (hipX(t), hipHeight + 0.015 * cos(2 * .pi * stepRate * t))
            let lean = trunkLean * .pi / 180
            let neck = (hip.0 + 0.5 * sin(lean), hip.1 + 0.5 * cos(lean))
            let right = leg(0, at: t), left = leg(1, at: t)
            let world: [PoseJoint: (Double, Double)] = [
                .root: hip, .leftHip: hip, .rightHip: hip, .neck: neck, .leftShoulder: neck, .rightShoulder: neck,
                .rightKnee: right.knee, .rightAnkle: right.ankle, .leftKnee: left.knee, .leftAnkle: left.ankle,
            ]
            var joints: [PoseJoint: PosePoint] = [:]
            for joint in PoseJoint.allCases {
                guard let w = world[joint] else { continue }
                let p = pixel(w.0, w.1)
                joints[joint] = PosePoint(x: p.x + noise * gauss(), y: p.y + noise * gauss(), confidence: confidence)
            }
            return PoseSample(time: 3 + t, joints: joints)
        }
    }

    func analyze() -> SprintTechnique {
        TechniqueAnalyzer.analyze(samples(), fps: fps, lane: lane)
    }
}

struct VideoTechniqueTests {
    // MARK: Hints

    @Test func footLandingInFrontOfTheKneeGivesTheHint() throws {
        let runner = SyntheticSprinter()
        let technique = runner.analyze()
        #expect(technique.notice == nil)
        let hint = try #require(technique.hints.first)
        #expect(hint.check == .footAhead)
        #expect(abs(hint.value - 12) < 2.5, "\(hint.value)")
        #expect(hint.confidence == .high)
        #expect(hint.flagged == hint.steps)
        #expect(hint.steps >= 4)
        let ahead = try #require(hint.aheadOfHips)
        #expect(abs(ahead - 0.32) < 0.05)
        // The example frame is a touchdown of the zone, at most two frames off.
        let truth = runner.zoneTouchdowns.map { $0 + 3 }
        let nearest = truth.map { abs($0 - hint.frameTime) }.min() ?? 1
        #expect(nearest <= 2 / runner.fps + 1e-9, "\(hint.frameTime) vs \(truth)")
        #expect(TechniqueAnalyzer.zone.contains(hint.distance))
        let figure = try #require(hint.figure)
        let root = try #require(figure.point(.root))
        #expect(isClose(root.x, 0) && isClose(root.y, 0))
        #expect(figure.highlight.count == 2)
        let ankle = try #require(figure.points[figure.highlight[1]])
        #expect(ankle.x > 0.2 && ankle.y < -0.7, "ankle ahead of and below the hip: \(ankle)")
    }

    @Test func footLandingUnderTheBodyGivesNoHint() throws {
        let runner = SyntheticSprinter(shinAtTouchdown: -4, footAhead: 0.12)
        let technique = runner.analyze()
        #expect(technique.notice == nil)
        #expect(technique.hints.isEmpty)
        #expect(technique.steps >= 4)
        let shin = try #require(technique.shinAngle)
        #expect(abs(shin - -4) < 2.5, "\(shin)")
    }

    @Test func measuresStepRateLengthAndTrunkLean() throws {
        let runner = SyntheticSprinter(trunkLean: 6)
        let technique = runner.analyze()
        let rate = try #require(technique.stepRate)
        let length = try #require(technique.stepLength)
        let lean = try #require(technique.trunkLean)
        let speed = try #require(technique.speed)
        #expect(abs(rate - 4.3) < 0.15, "\(rate)")
        #expect(abs(speed - 8) < 0.1, "\(speed)")
        #expect(abs(length - 8 / 4.3) < 0.08, "\(length)")
        #expect(abs(lean - 6) < 1.5, "\(lean)")
        #expect(technique.stepsFound == runner.zoneTouchdowns.count)
    }

    @Test func runningRightToLeftWithATiltedPhoneGivesTheSame() throws {
        for (direction, roll) in [(-1.0, 0.0), (1.0, 4.0), (-1.0, -5.0)] {
            let technique = SyntheticSprinter(direction: direction, roll: roll).analyze()
            let hint = try #require(technique.hints.first, "\(direction) \(roll)")
            #expect(abs(hint.value - 12) < 2.5, "\(direction) \(roll): \(hint.value)")
            let lean = try #require(technique.trunkLean)
            #expect(abs(lean - 8) < 1.5, "\(direction) \(roll): \(lean)")
        }
    }

    @Test func at120FramesPerSecondTheHintHolds() throws {
        let technique = SyntheticSprinter(fps: 120).analyze()
        let hint = try #require(technique.hints.first)
        #expect(abs(hint.value - 12) < 3.5, "\(hint.value)")
    }

    /// Keypoint noise of 3 px on a runner about 300 px tall must not invent a hint.
    @Test func noisyGoodRunnerGetsNoFalseHint() {
        for seed: UInt64 in 1...6 {
            let technique = SyntheticSprinter(shinAtTouchdown: -4, footAhead: 0.12, noise: 3, seed: seed).analyze()
            #expect(technique.hints.isEmpty, "seed \(seed): \(technique.hints)")
            #expect(technique.notice == nil, "seed \(seed): \(String(describing: technique.notice))")
        }
    }

    @Test func borderlineReachIsMediumConfidence() throws {
        let technique = SyntheticSprinter(shinAtTouchdown: 7.5, footAhead: 0.25).analyze()
        let hint = try #require(technique.hints.first)
        #expect(hint.confidence == .medium)
    }

    @Test func neverMoreThanThreeHints() {
        let technique = SyntheticSprinter().analyze()
        #expect(technique.hints.count <= TechniqueAnalyzer.maxHints)
        #expect(Set(technique.hints.map(\.check)).count == technique.hints.count)
    }

    // MARK: Nothing to say, and why

    @Test func lowFrameRateGivesNoHints() {
        let technique = SyntheticSprinter(fps: 60).analyze()
        #expect(technique.notice == .lowFrameRate)
        #expect(technique.hints.isEmpty)
    }

    /// The whole-run camera at 1080p: about 58 px per metre.
    @Test func runnerTooSmallInThePicture() {
        let technique = SyntheticSprinter(ppm: 58).analyze()
        #expect(technique.notice == .runnerTooSmall)
        #expect(technique.hints.isEmpty)
    }

    @Test func unclearBodyPointsGiveNoHints() {
        let technique = SyntheticSprinter(confidence: 0.4).analyze()
        #expect(technique.notice == .lowConfidence)
        #expect(technique.hints.isEmpty)
    }

    @Test func zoneNotFilmed() {
        let technique = SyntheticSprinter(from: 8, to: 19).analyze()
        #expect(technique.notice == .zoneNotSeen)
    }

    @Test func noPlantedFootMeansTooFewSteps() {
        let technique = SyntheticSprinter(contact: 0.02).analyze()
        #expect(technique.notice == .tooFewSteps)
        #expect(technique.hints.isEmpty)
    }

    // MARK: Storage

    @Test func techniqueIsStoredWithTheTest() throws {
        let technique = SyntheticSprinter().analyze()
        let test = SprintTest(date: Date(timeIntervalSince1970: 1_795_600_000), setup: .finishZone, spacing: 5, fps: 240,
                              gates: [SprintGateTime(distance: 20, time: 5), SprintGateTime(distance: 30, time: 6.2)],
                              videoStart: nil, technique: technique)
        let decoded = try JSONDecoder().decode(SprintTest.self, from: JSONEncoder().encode(test))
        #expect(decoded == test)
        var old = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(test)) as? [String: Any])
        old["technique"] = nil
        let older = try JSONDecoder().decode(SprintTest.self, from: JSONSerialization.data(withJSONObject: old))
        #expect(older.technique == nil)
    }

    @Test func resultsShowTheLatestMeasuredTechnique() {
        let day = Date(timeIntervalSince1970: 1_795_600_000)
        func test(_ minutes: Double, _ technique: SprintTechnique?) -> SprintTest {
            SprintTest(date: day.addingTimeInterval(minutes * 60), setup: .wholeRun, spacing: 5, fps: 240, gates: [], videoStart: nil,
                       technique: technique)
        }
        let measured = SprintTechnique(analysedFPS: 240, stepsFound: 5, steps: 5)
        let small = SprintTechnique(notice: .runnerTooSmall, analysedFPS: 120)
        var log = VideoTestLog(sprints: [test(0, measured), test(10, small), test(20, nil)])
        #expect(log.techniqueTest?.date == day)
        log.sprints.removeFirst()
        #expect(log.techniqueTest?.technique?.notice == .runnerTooSmall)
        #expect(VideoTestLog().techniqueTest == nil)
    }

    // MARK: Air temperature

    @Test func airTemperatureComesFromTheCoveringSession() throws {
        let start = Date(timeIntervalSince1970: 1_795_600_000)
        var record = SessionRecord(kind: .training, startDate: start, intervals: [ActiveInterval(period: 0, start: 0, end: 600)])
        record.details.weather = WeatherSample(temperatureC: 6, source: .openMeteo, time: start, fetchedAt: start)
        let splits = [0.0, 5, 10, 15, 20, 25, 30].map { d in
            SprintGateTime(distance: d, time: d == 0 ? 2.3 : 2 + SprintModel.time(at: d, vmax: 8.5, tau: 1.1))
        }
        let test = SprintTest(date: start.addingTimeInterval(120), setup: .wholeRun, spacing: 5, fps: 240, gates: splits, videoStart: 2)
        #expect(test.airTemperatureC == SprintModel.defaultTemperatureC)
        let warm = test.withAirTemperature(from: record)
        let warmTemperature = try #require(warm.temperatureC)
        #expect(warmTemperature == 6)
        // The player's own value wins over the looked-up one.
        record.details.temperatureC = 2
        let own = try #require(test.withAirTemperature(from: record).temperatureC)
        #expect(own == 2)
        // Colder air is denser: more drag, so a slightly higher V0 for the same splits.
        let v0Default = try #require(test.result?.profile?.v0)
        let v0Cold = try #require(test.withAirTemperature(from: record).result?.profile?.v0)
        #expect(v0Cold > v0Default)
        // A session that ended before the test leaves it alone.
        let earlier = SessionRecord(kind: .training, startDate: start.addingTimeInterval(-3600),
                                    intervals: [ActiveInterval(period: 0, start: 0, end: 600)])
        #expect(test.withAirTemperature(from: earlier).temperatureC == nil)
        #expect(L10n.video(.en).air(test).contains("20 °C"))
        #expect(L10n.video(.en).air(warm).contains("6 °C"))
    }
}
