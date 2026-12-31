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
    /// The tapped markers: the finish zone by default, 0–30 m for the whole run.
    var markers = [20.0, 25, 30]

    let hipHeight = 0.95, ankleHeight = 0.1, thigh = 0.44, shank = 0.44

    var origin: ImagePoint { ImagePoint(x: direction > 0 ? 200 : 3000, y: 900) }

    /// Lane metres and height in metres → picture pixels.
    func pixel(_ x: Double, _ y: Double) -> ImagePoint {
        let dx = direction * (x - markers[0]) * ppm, dy = -y * ppm
        let a = roll * .pi / 180
        return ImagePoint(x: origin.x + dx * cos(a) - dy * sin(a), y: origin.y + dx * sin(a) + dy * cos(a))
    }

    var lane: LaneMapping {
        LaneMapping(markers: markers.map { (point: pixel($0, 0), distance: $0) })!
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
        func hipAt(_ time: Double) -> (Double, Double) { (hipX(time), hipHeight + 0.015 * cos(2 * .pi * stepRate * time)) }
        if t <= toeOff {
            let p = (t - touchdown(n)) / contact
            let late = max(0, p - 0.7) / 0.3
            let ankle = (landing(n) + 0.04 * late, ankleHeight + 0.03 * late)
            // The knee bends a little after touchdown and straightens until toe-off, where the shank
            // leans 35° forward.
            let ankleDown = (landing(n), ankleHeight), ankleOff = (landing(n) + 0.04, ankleHeight + 0.03)
            let bentDown = Self.interior(hipAt(touchdown(n)), stanceKnee(ankleDown, shinAtTouchdown), ankleDown)
            let bentOff = Self.interior(hipAt(toeOff), stanceKnee(ankleOff, -35), ankleOff)
            let bent = bentDown + (bentOff - bentDown) * p - 8 * .pi / 180 * sin(.pi * p)
            return (ankle, Self.knee(hip: hip, ankle: ankle, interior: bent, shank: shank))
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
        guard s < 0.75 else { return (ankle, knee) }
        // Early swing: the knee bends at once after toe-off and the heel comes up behind, so the
        // straightest knee of the step is at toe-off. Angles from straight down, forward positive.
        let hip0 = (hipX(toeOff), hipHeight + 0.015 * cos(2 * .pi * stepRate * toeOff))
        let knee0 = stanceKnee(start, -35)
        let thigh0 = (knee0.0 - hip0.0, knee0.1 - hip0.1)
        let phi0 = atan2(thigh0.0, -thigh0.1), psi0 = atan2(start.0 - knee0.0, -(start.1 - knee0.1))
        let theta0 = Double.pi - (phi0 - psi0)
        let length0 = (thigh0.0 * thigh0.0 + thigh0.1 * thigh0.1).squareRoot()
        let theta = theta0 - (theta0 - 45 * .pi / 180) * sin(.pi / 2 * min(1, s / 0.35))
        let phi = phi0 + (55 * .pi / 180 - phi0) * (1 - cos(.pi * min(1, s / 0.65))) / 2
        let length = length0 + (thigh - length0) * min(1, s / 0.3)
        let swingKnee = (hip.0 + length * sin(phi), hip.1 - length * cos(phi))
        let psi = phi - (.pi - theta)
        let swingAnkle = (swingKnee.0 + shank * sin(psi), swingKnee.1 - shank * cos(psi))
        let w = max(0, min(1, (s - 0.55) / 0.2))
        return ((swingAnkle.0 + (ankle.0 - swingAnkle.0) * w, swingAnkle.1 + (ankle.1 - swingAnkle.1) * w),
                (swingKnee.0 + (knee.0 - swingKnee.0) * w, swingKnee.1 + (knee.1 - swingKnee.1) * w))
    }

    /// Radians at `b` between the lines to `a` and `c`.
    static func interior(_ a: (Double, Double), _ b: (Double, Double), _ c: (Double, Double)) -> Double {
        let u = (a.0 - b.0, a.1 - b.1), v = (c.0 - b.0, c.1 - b.1)
        return acos((u.0 * v.0 + u.1 * v.1) / ((u.0 * u.0 + u.1 * u.1).squareRoot() * (v.0 * v.0 + v.1 * v.1).squareRoot()))
    }

    /// The knee `shank` above the ankle, in front of the ankle–hip line, with the knee angle `interior`.
    static func knee(hip: (Double, Double), ankle: (Double, Double), interior: Double, shank: Double) -> (Double, Double) {
        let dx = hip.0 - ankle.0, dy = hip.1 - ankle.1
        let d = (dx * dx + dy * dy).squareRoot()
        let atHip = asin(min(1, shank * sin(interior) / d))
        let atAnkle = Double.pi - interior - atHip
        let c = cos(atAnkle), s = sin(atAnkle)
        let forward = ((dx * c + dy * s) / d, (-dx * s + dy * c) / d)
        return (ankle.0 + shank * forward.0, ankle.1 + shank * forward.1)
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

    // MARK: Measured, not judged

    @Test func contactAndFlightTimesFromTheStraightestKnee() throws {
        let runner = SyntheticSprinter()
        let technique = runner.analyze()
        let contact = try #require(technique.measure(.contact))
        #expect(abs(contact.value - runner.contact) <= 1.5 / runner.fps, "\(contact.value)")
        let flight = try #require(contact.flight)
        let truth = 1 / runner.stepRate - runner.contact
        #expect(abs(flight - truth) <= 1.5 / runner.fps, "\(flight) vs \(truth)")
        #expect(contact.confidence == .high)
        #expect(contact.count >= 4)
        #expect(contact.figures.count == 2)
        #expect(TechniqueAnalyzer.zone.contains(contact.distance))
    }

    /// A longer contact at a lower speed, so the hips travel about as far over the planted foot.
    @Test func longerContactsMeasureLonger() throws {
        for (truth, speed) in [(0.09, 8.0), (0.13, 7.0)] {
            let contact = try #require(SyntheticSprinter(speed: speed, contact: truth).analyze().measure(.contact), "\(truth)")
            #expect(abs(contact.value - truth) <= 1.5 / 240, "\(truth): \(contact.value)")
        }
    }

    @Test func contactTimesAt120FramesPerSecondAreMediumConfidence() throws {
        let runner = SyntheticSprinter(fps: 120)
        let contact = try #require(runner.analyze().measure(.contact))
        #expect(abs(contact.value - runner.contact) <= 1.5 / runner.fps, "\(contact.value)")
        #expect(contact.confidence == .medium)
    }

    /// 3 px keypoint noise moves the straightest-knee frame by a few frames at most.
    @Test func noisyContactTimesStayClose() {
        for seed: UInt64 in 1...4 {
            let runner = SyntheticSprinter(noise: 3, seed: seed)
            guard let contact = runner.analyze().measure(.contact) else {
                Issue.record("seed \(seed): no contact time")
                continue
            }
            #expect(abs(contact.value - runner.contact) <= 3 / runner.fps, "seed \(seed): \(contact.value)")
        }
    }

    /// The far ankle unclear on every contact of one leg: only every second touchdown is found, and
    /// "toe-off to the next touchdown found" spans a whole step, so it is no flight.
    @Test func missedContactsGiveNoFlight() throws {
        let runner = SyntheticSprinter(speed: 6.5, stepRate: 4.6)
        let far = (-4..<40).filter { $0 % 2 != 0 }.map { (runner.touchdown($0) - 0.01)...(runner.touchdown($0) + runner.contact + 0.01) }
        let samples = runner.samples().map { sample -> PoseSample in
            var sample = sample
            if far.contains(where: { $0.contains(sample.time - 3) }) { sample.joints[.leftAnkle]?.confidence = 0.3 }
            return sample
        }

        let technique = TechniqueAnalyzer.analyze(samples, fps: runner.fps, lane: runner.lane)

        let contact = try #require(technique.measure(.contact))
        let noFlight = contact.flight == nil
        #expect(abs(contact.value - runner.contact) <= 1.5 / runner.fps, "\(contact.value)")
        #expect(noFlight, "\(contact.flight ?? 0)")
        // Nor is it one step: the rate would read half and the step length double.
        if let rate = technique.stepRate { #expect(abs(rate - runner.stepRate) < 0.3, "\(rate)") }
    }

    @Test func flightNeedsTheNextStepFound() throws {
        func steps(_ gap: Double) -> [TechniqueAnalyzer.Step] {
            (0..<4).map { n in TechniqueAnalyzer.Step(time: Double(n) * gap, hip: 22 + Double(n) * 2, toeOff: Double(n) * gap + 0.11) }
        }

        let next = try #require(TechniqueAnalyzer.contactMeasure(steps(1 / 4.6), fps: 240, leg: 150, clearShare: 0.9))
        let skipped = try #require(TechniqueAnalyzer.contactMeasure(steps(2 / 4.6), fps: 240, leg: 150, clearShare: 0.9))

        let flight = try #require(next.flight)
        let noFlight = skipped.flight == nil
        #expect(abs(flight - (1 / 4.6 - 0.11)) < 1e-9)
        #expect(noFlight)
        #expect(abs(skipped.value - 0.11) < 1e-9)
    }

    /// The sheet captions the first figure "Touchdown": a toe-off without its touchdown is not shown.
    @Test func contactFiguresAlwaysStartWithTheTouchdown() throws {
        let body = TechniqueFigure(points: [PoseJoint.root.rawValue: ImagePoint(x: 0, y: 0)], highlight: [])
        let gap = 1 / 4.6
        let toeOffOnly = (0..<4).map { n in
            TechniqueAnalyzer.Step(time: Double(n) * gap, hip: 22 + Double(n) * 2, toeOff: Double(n) * gap + 0.11, toeOffFigure: body)
        }
        let touchdownOnly = toeOffOnly.map { step -> TechniqueAnalyzer.Step in
            var step = step
            step.figure = body
            step.toeOffFigure = nil
            return step
        }

        let first = try #require(TechniqueAnalyzer.contactMeasure(toeOffOnly, fps: 240, leg: 150, clearShare: 0.9))
        let second = try #require(TechniqueAnalyzer.contactMeasure(touchdownOnly, fps: 240, leg: 150, clearShare: 0.9))

        #expect(first.figures.isEmpty)
        #expect(second.figures == [body])
    }

    @Test func footUnderTheBodyIsShownAsAMeasure() throws {
        let technique = SyntheticSprinter(shinAtTouchdown: -4, footAhead: 0.12).analyze()
        #expect(technique.hints.isEmpty)
        let touchdown = try #require(technique.measure(.touchdown))
        #expect(abs(touchdown.value - -4) < 2.5, "\(touchdown.value)")
        let ahead = try #require(touchdown.aheadOfHips)
        #expect(abs(ahead - 0.12) < 0.05, "\(ahead)")
        #expect(touchdown.confidence == .high)
        #expect(touchdown.figures.count == 1)
    }

    @Test func theHintCoversTheTouchdownMeasure() {
        let technique = SyntheticSprinter().analyze()
        #expect(technique.hints.first?.check == .footAhead)
        #expect(technique.measure(.touchdown) == nil)
    }

    /// The whole-run picture at 1080p: about 58 px per metre, a trunk of about 30 px.
    static func wholeRunStart(lean: Double = 35, direction: Double = 1, roll: Double = 0, ppm: Double = 58,
                              confidence: Double = 0.85, noise: Double = 1) -> SyntheticSprinter {
        SyntheticSprinter(speed: 5, stepRate: 4, trunkLean: lean, fps: 120, ppm: ppm, direction: direction, roll: roll, noise: noise,
                          confidence: confidence, from: -0.3, to: 7, markers: [0, 5, 10, 15, 20, 25, 30])
    }

    @Test func trunkLeanInTheFirstSteps() throws {
        for (direction, roll) in [(1.0, 0.0), (-1.0, 4.0), (1.0, -5.0)] {
            let runner = Self.wholeRunStart(direction: direction, roll: roll)
            let lean = try #require(TechniqueAnalyzer.startLean(runner.samples(), lane: runner.lane), "\(direction) \(roll)")
            #expect(abs(lean.value - 35) < 1.5, "\(direction) \(roll): \(lean.value)")
            #expect(lean.confidence == .medium)
            #expect(TechniqueAnalyzer.startZone.contains(lean.distance))
            #expect(lean.figures.first?.highlight == [PoseJoint.root.rawValue, PoseJoint.neck.rawValue])
        }
    }

    /// 3 px noise on a 30 px trunk tilts single frames by up to about 10°; the median holds.
    @Test func noisyTrunkLeanHoldsInTheMedian() throws {
        let runner = Self.wholeRunStart(noise: 3)
        let lean = try #require(TechniqueAnalyzer.startLean(runner.samples(), lane: runner.lane))
        #expect(abs(lean.value - 35) < 2.5, "\(lean.value)")
    }

    @Test func trunkLeanIsHighConfidenceWhenTheRunnerIsBig() throws {
        let runner = Self.wholeRunStart(ppm: 120)
        let lean = try #require(TechniqueAnalyzer.startLean(runner.samples(), lane: runner.lane))
        #expect(lean.confidence == .high)
    }

    @Test func noTrunkLeanWhenItCannotBeMeasured() {
        let tiny = Self.wholeRunStart(ppm: 40)
        #expect(TechniqueAnalyzer.startLean(tiny.samples(), lane: tiny.lane) == nil, "trunk about 20 px")
        let blurred = Self.wholeRunStart(confidence: 0.4)
        #expect(TechniqueAnalyzer.startLean(blurred.samples(), lane: blurred.lane) == nil)
        let finishZone = SyntheticSprinter()
        #expect(TechniqueAnalyzer.startLean(finishZone.samples(), lane: finishZone.lane) == nil, "1–5 m not filmed")
    }

    @Test func measuresKeepTheirOrderAndReplaceTheirKind() {
        var technique = SprintTechnique(analysedFPS: 240)
        let lean = TechniqueMeasure(kind: .startLean, confidence: .medium, value: 30, count: 50, frameTime: 3, distance: 3)
        let contact = TechniqueMeasure(kind: .contact, confidence: .high, value: 0.11, count: 5, frameTime: 5, distance: 24)
        technique.add(lean)
        technique.add(contact)
        technique.add(TechniqueMeasure(kind: .startLean, confidence: .high, value: 32, count: 60, frameTime: 3, distance: 3))
        #expect(technique.measures?.map(\.kind) == [.contact, .startLean])
        #expect(technique.measure(.startLean)?.value == 32)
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
        // Saved before the measures existed.
        #expect(technique.measures?.isEmpty == false)
        var stored = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(technique)) as? [String: Any])
        stored["measures"] = nil
        let beforeMeasures = try JSONDecoder().decode(SprintTechnique.self, from: JSONSerialization.data(withJSONObject: stored))
        #expect(beforeMeasures.measures == nil)
        #expect(beforeMeasures.hints == technique.hints)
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
        #expect(log.startLeanTest == nil)
        var withStart = small
        withStart.add(TechniqueMeasure(kind: .startLean, confidence: .medium, value: 33, count: 80, frameTime: 3.2, distance: 3))
        log.sprints.append(test(30, withStart))
        log.sprints.append(test(40, measured))
        #expect(log.startLeanTest?.date == day.addingTimeInterval(30 * 60))
        #expect(log.techniqueTest?.date == day.addingTimeInterval(40 * 60))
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
        let lookedUp = WeatherSource.openMeteo
        #expect(warm.temperatureSource == lookedUp)
        // The player's own value wins over the looked-up one.
        record.details.temperatureC = 2
        let own = try #require(test.withAirTemperature(from: record).temperatureC)
        #expect(own == 2)
        #expect(test.withAirTemperature(from: record).temperatureSource == nil)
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
