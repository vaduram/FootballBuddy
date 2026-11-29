import Foundation

/// A joint from the phone's 2D body pose (Vision `VNDetectHumanBodyPoseRequest`): joint centres
/// only. Vision has no heel, toe or pelvis orientation, so nothing here judges those.
public enum PoseJoint: String, Codable, Sendable, CaseIterable {
    case neck, root, leftShoulder, rightShoulder, leftHip, rightHip, leftKnee, rightKnee, leftAnkle, rightAnkle
}

public struct PosePoint: Sendable, Hashable {
    /// Pixels of the upright picture, y down.
    public var x: Double
    public var y: Double
    /// Vision's 0–1 score for this joint.
    public var confidence: Double

    public init(x: Double, y: Double, confidence: Double) {
        self.x = x
        self.y = y
        self.confidence = confidence
    }
}

/// The runner's joints in one analysed frame.
public struct PoseSample: Sendable, Hashable {
    /// Seconds on the video's clock.
    public var time: Double
    public var joints: [PoseJoint: PosePoint]

    public init(time: Double, joints: [PoseJoint: PosePoint]) {
        self.time = time
        self.joints = joints
    }
}

/// What a technique hint is about. Only checks that one side camera with joint centres can judge
/// and that sources tie to speed (docs/VIDEO_TESTS.md, "Technique hints").
public enum TechniqueCheck: String, Codable, Sendable, CaseIterable {
    /// The ankle lands in front of the knee at touchdown (S-MAS item "shin angle").
    case footAhead
}

public enum TechniqueConfidence: String, Codable, Sendable, CaseIterable {
    case medium, high
}

/// Why a video gave no hints at all.
public enum TechniqueNotice: String, Codable, Sendable, CaseIterable {
    case lowFrameRate
    case zoneNotSeen
    case runnerTooSmall
    case lowConfidence
    case tooFewSteps
}

/// The body at a hint's touchdown, in metres from the hip centre: x forward along the run, y up.
/// Stored instead of the frame, which is deleted with the video.
public struct TechniqueFigure: Codable, Sendable, Hashable {
    /// Keyed by `PoseJoint` raw value.
    public var points: [String: ImagePoint]
    /// The joints of the measured segment, in order (knee, ankle).
    public var highlight: [String]

    public init(points: [String: ImagePoint], highlight: [String]) {
        self.points = points
        self.highlight = highlight
    }

    public func point(_ joint: PoseJoint) -> ImagePoint? { points[joint.rawValue] }
}

public struct TechniqueHint: Codable, Sendable, Hashable, Identifiable {
    public var check: TechniqueCheck
    public var confidence: TechniqueConfidence
    /// Median over the measured steps: degrees the ankle was in front of the knee.
    public var value: Double
    /// The threshold `value` was judged against.
    public var threshold: Double
    public var steps: Int
    public var flagged: Int
    /// The example touchdown: video seconds, metres along the lane (hip), and the body.
    public var frameTime: Double
    public var distance: Double
    /// Metres the ankle landed ahead of the hip centre, median.
    public var aheadOfHips: Double?
    public var figure: TechniqueFigure?

    public var id: TechniqueCheck { check }

    public init(check: TechniqueCheck, confidence: TechniqueConfidence, value: Double, threshold: Double, steps: Int, flagged: Int,
                frameTime: Double, distance: Double, aheadOfHips: Double? = nil, figure: TechniqueFigure? = nil) {
        self.check = check
        self.confidence = confidence
        self.value = value
        self.threshold = threshold
        self.steps = steps
        self.flagged = flagged
        self.frameTime = frameTime
        self.distance = distance
        self.aheadOfHips = aheadOfHips
        self.figure = figure
    }
}

/// Technique hints (beta) from the 30 m sprint video: at most three, strongest first, or a notice
/// saying why there are none. Only numbers are stored.
public struct SprintTechnique: Codable, Sendable, Hashable {
    public var hints: [TechniqueHint]
    public var notice: TechniqueNotice?
    public var zoneFrom: Double
    public var zoneTo: Double
    /// Frames per second the poses were read at.
    public var analysedFPS: Double
    /// Touchdowns found in the zone, and those measured with clear knee and ankle points.
    public var stepsFound: Int
    public var steps: Int
    /// Medians in the zone, shown as numbers and not judged.
    public var speed: Double?
    public var stepRate: Double?
    public var stepLength: Double?
    /// Degrees forward of vertical, hip centre to neck, at touchdown.
    public var trunkLean: Double?
    /// Degrees the ankle was in front of the knee at touchdown (negative: behind).
    public var shinAngle: Double?

    public init(hints: [TechniqueHint] = [], notice: TechniqueNotice? = nil, zoneFrom: Double = TechniqueAnalyzer.zone.lowerBound,
                zoneTo: Double = TechniqueAnalyzer.zone.upperBound, analysedFPS: Double, stepsFound: Int = 0, steps: Int = 0,
                speed: Double? = nil, stepRate: Double? = nil, stepLength: Double? = nil, trunkLean: Double? = nil,
                shinAngle: Double? = nil) {
        self.hints = hints
        self.notice = notice
        self.zoneFrom = zoneFrom
        self.zoneTo = zoneTo
        self.analysedFPS = analysedFPS
        self.stepsFound = stepsFound
        self.steps = steps
        self.speed = speed
        self.stepRate = stepRate
        self.stepLength = stepLength
        self.trunkLean = trunkLean
        self.shinAngle = shinAngle
    }

    /// The steps were measured; there may still be no hint.
    public var measured: Bool { notice == nil }
}

/// Finds touchdowns in the top-speed zone and judges what one side camera can see there.
/// Thresholds marked [Inferred] are app defaults that no source gives; they were set on simulated
/// runs only (docs/VIDEO_TESTS.md).
public enum TechniqueAnalyzer {
    /// S-MAS films 25–30 m as the end of the transition for team-sport players (Bramah et al. 2024);
    /// both camera setups see 20–30 m.
    public static let zone: ClosedRange<Double> = 20...30
    public static let maxHints = 3
    /// Below this a frame is over 10 ms and touchdown is not pinned down (as SprintChecks).
    public static let minimumFPS = SprintChecks.minimumFPS
    /// [Inferred] Hip centre to ankle in pixels; below it a 3–4 px keypoint error tilts the shin by
    /// more than about 4°. A whole-run 1080p picture (about 58 px/m) gives about 50 px.
    public static let minimumLegPixels = 100.0
    /// [Inferred] Joints below this Vision score are not used for a measurement.
    public static let minimumConfidence = 0.5
    public static let minimumSteps = 3
    /// S-MAS flags "an ankle joint centre in front of the knee" at touchdown; [Inferred] it counts
    /// here beyond 5°, about the 2D angle error of a pose model in sprinting (3.2–5.5°, VideoRun2D).
    public static let shinThreshold = 5.0
    /// [Inferred] Share of the measured steps that must show it.
    static let mediumShare = 0.6
    static let highShare = 0.75
    static let highMargin = 5.0
    static let highLegPixels = 140.0
    /// [Inferred] The ankle counts as planted while its speed along the lane is below this share of
    /// the hip's speed.
    static let stillShare = 0.25
    /// [Inferred] Plausible sprint contacts, seconds.
    static let contactRange = 0.05...0.30
    /// [Inferred] A first planted frame this much higher than the rest of the contact is the foot
    /// still coming down.
    static let landingSlack = 0.03

    struct Frame {
        var sample: PoseSample
        var hip: Double
    }

    struct Step {
        var time: Double
        var hip: Double
        var shin: Double?
        var aheadOfHips: Double?
        var trunk: Double?
        var figure: TechniqueFigure?
    }

    /// `samples`: the tracked runner, in time order, read at `fps`. `lane`: the tapped markers.
    public static func analyze(_ samples: [PoseSample], fps: Double, lane: LaneMapping) -> SprintTechnique {
        func notice(_ reason: TechniqueNotice, found: Int = 0) -> SprintTechnique {
            SprintTechnique(notice: reason, analysedFPS: fps, stepsFound: found)
        }
        guard fps >= minimumFPS else { return notice(.lowFrameRate) }
        let geometry = Geometry(lane: lane)
        guard geometry.ppm > 0 else { return notice(.zoneNotSeen) }

        let frames: [Frame] = samples.sorted { $0.time < $1.time }.compactMap { sample in
            guard let root = sample.joints[.root] else { return nil }
            let hip = lane.meters(ImagePoint(x: root.x, y: root.y))
            guard hip >= zone.lowerBound - 2, hip <= zone.upperBound + 2 else { return nil }
            return Frame(sample: sample, hip: hip)
        }
        let inZone = frames.filter { zone.contains($0.hip) }
        guard let first = inZone.first, let last = inZone.last,
              last.hip - first.hip >= 0.6 * (zone.upperBound - zone.lowerBound),
              Double(inZone.count) >= 0.3 * fps else { return notice(.zoneNotSeen) }

        let legs = inZone.compactMap { frame in geometry.lowestAnkle(frame.sample, minimum: 0).map { geometry.length(frame.sample.joints[.root], $0.point) } }
            .compactMap { $0 }
        guard let leg = Stats.median(legs), leg >= minimumLegPixels else { return notice(.runnerTooSmall) }
        let clear = inZone.filter { isClear($0.sample) }
        let clearShare = Double(clear.count) / Double(inZone.count)
        guard clearShare >= 0.5 else { return notice(.lowConfidence) }

        let speed = LineFit.leastSquares(inZone.map { (x: $0.sample.time, y: $0.hip) })?.slope ?? 0
        guard speed > SprintChecks.minSpeed, speed < SprintChecks.maxSpeed else { return notice(.zoneNotSeen) }

        let steps = touchdowns(frames, fps: fps, speed: speed, geometry: geometry).filter { zone.contains($0.hip) }
        guard steps.count >= minimumSteps else { return notice(.tooFewSteps, found: steps.count) }
        let measured = steps.filter { $0.shin != nil }
        guard measured.count >= minimumSteps else { return notice(.lowConfidence, found: steps.count) }

        let shins = measured.compactMap(\.shin)
        let gaps = zip(steps, steps.dropFirst()).map { $1.time - $0.time }.filter { $0 > 0.15 && $0 < 0.45 }
        let stepRate = Stats.median(gaps).map { 1 / $0 }
        var result = SprintTechnique(analysedFPS: fps, stepsFound: steps.count, steps: measured.count, speed: speed,
                                     stepRate: stepRate, stepLength: stepRate.map { speed / $0 },
                                     trunkLean: Stats.median(steps.compactMap(\.trunk)), shinAngle: Stats.median(shins))
        var hints: [TechniqueHint] = []
        if let hint = footAhead(measured, leg: leg, clearShare: clearShare) { hints.append(hint) }
        result.hints = Array(hints.prefix(maxHints))
        return result
    }

    static func footAhead(_ steps: [Step], leg: Double, clearShare: Double) -> TechniqueHint? {
        let shins = steps.compactMap(\.shin)
        guard let median = Stats.median(shins), median > shinThreshold else { return nil }
        let flagged = steps.filter { ($0.shin ?? -.infinity) > shinThreshold }
        let share = Double(flagged.count) / Double(steps.count)
        guard share >= mediumShare else { return nil }
        let high = steps.count >= 4 && share >= highShare && median >= shinThreshold + highMargin && leg >= highLegPixels
            && clearShare >= 0.8
        guard let example = flagged.min(by: { abs(($0.shin ?? 0) - median) < abs(($1.shin ?? 0) - median) }) else { return nil }
        return TechniqueHint(check: .footAhead, confidence: high ? .high : .medium, value: median, threshold: shinThreshold,
                             steps: steps.count, flagged: flagged.count, frameTime: example.time, distance: example.hip,
                             aheadOfHips: Stats.median(steps.compactMap(\.aheadOfHips)), figure: example.figure)
    }

    static func isClear(_ sample: PoseSample) -> Bool {
        func ok(_ joint: PoseJoint) -> Bool { (sample.joints[joint]?.confidence ?? 0) >= minimumConfidence }
        return ok(.root) && ok(.neck) && (ok(.leftKnee) || ok(.rightKnee)) && (ok(.leftAnkle) || ok(.rightAnkle))
    }

    /// Contacts: runs of frames where the lowest ankle stands still on the ground while the hips move
    /// on. Touchdown is the first such frame that is not still higher than the rest of the contact.
    static func touchdowns(_ frames: [Frame], fps: Double, speed: Double, geometry: Geometry) -> [Step] {
        guard let start = frames.first?.sample.time else { return [] }
        let count = Int(((frames.last?.sample.time ?? start) - start) * fps + 1.5)
        guard count > 4 else { return [] }
        var byIndex = [Frame?](repeating: nil, count: count)
        for frame in frames {
            let i = Int(((frame.sample.time - start) * fps).rounded())
            if i >= 0, i < count { byIndex[i] = frame }
        }
        let ankles = byIndex.map { frame in frame.flatMap { geometry.lowestAnkle($0.sample, minimum: minimumConfidence) } }
        let forward = SeriesTools.median3(ankles.map { $0.map { geometry.forward($0.point) / geometry.ppm } })
        let height = ankles.map { $0.map { geometry.up($0.point) / geometry.ppm } }
        let w = max(1, Int((0.01 * fps).rounded()))
        var still = [Bool](repeating: false, count: count)
        for i in w..<max(w, count - w) {
            guard let a = forward[i - w], let b = forward[i + w] else { continue }
            still[i] = abs(b - a) / (Double(2 * w) / fps) < stillShare * speed
        }
        var steps: [Step] = []
        var i = 0
        while i < count {
            guard still[i] else { i += 1; continue }
            var end = i
            while end + 1 < count, still[end + 1] { end += 1 }
            defer { i = end + 1 }
            let duration = Double(end - i + 1) / fps
            guard i > w, end < count - w - 1, contactRange.contains(duration) else { continue }
            let contactHeights = (i...end).compactMap { height[$0] }
            guard let planted = Stats.median(contactHeights) else { continue }
            var touchdown = i
            while touchdown < end, let h = height[touchdown], h > planted + landingSlack { touchdown += 1 }
            guard let frame = byIndex[touchdown], let ankle = ankles[touchdown] else { continue }
            steps.append(measure(frame, ankle: ankle, geometry: geometry))
        }
        return steps
    }

    static func measure(_ frame: Frame, ankle: (joint: PoseJoint, point: ImagePoint), geometry g: Geometry) -> Step {
        let joints = frame.sample.joints
        var step = Step(time: frame.sample.time, hip: frame.hip)
        func usable(_ joint: PoseJoint) -> ImagePoint? {
            guard let p = joints[joint], p.confidence >= minimumConfidence else { return nil }
            return ImagePoint(x: p.x, y: p.y)
        }
        if let root = usable(.root), let neck = usable(.neck) {
            step.trunk = g.angleFromUp(from: root, to: neck)
        }
        if let root = usable(.root) {
            step.aheadOfHips = g.forward(ankle.point, from: root) / g.ppm
        }
        // The stance knee is the one nearest the planted ankle: Vision's left and right can swap from
        // the side, and at touchdown the swing knee is up near the hips.
        let knees = [PoseJoint.leftKnee, .rightKnee].compactMap { joint in usable(joint).map { (joint: joint, point: $0) } }
        if let knee = knees.min(by: { $0.point.distance(to: ankle.point) < $1.point.distance(to: ankle.point) }) {
            let shank = knee.point.distance(to: ankle.point) / g.ppm
            let rise = g.up(knee.point, from: ankle.point) / g.ppm
            if (0.25...0.7).contains(shank), rise > 0.2 {
                step.shin = -g.angleFromUp(from: ankle.point, to: knee.point)
                step.figure = g.figure(joints, highlight: [knee.joint, ankle.joint])
            }
        }
        return step
    }

    /// The picture's axes from the markers: forward along the lane, up perpendicular to it, so a
    /// phone that is not quite level does not tilt the angles.
    struct Geometry {
        let origin: ImagePoint
        let axis: ImagePoint
        let upAxis: ImagePoint
        let ppm: Double

        init(lane: LaneMapping) {
            origin = lane.origin
            axis = lane.axis
            let a = ImagePoint(x: lane.axis.y, y: -lane.axis.x), b = ImagePoint(x: -lane.axis.y, y: lane.axis.x)
            upAxis = a.y < 0 ? a : b
            ppm = lane.pixelsPerMeter
        }

        func forward(_ p: ImagePoint, from o: ImagePoint? = nil) -> Double {
            let base = o ?? origin
            return (p.x - base.x) * axis.x + (p.y - base.y) * axis.y
        }

        func up(_ p: ImagePoint, from o: ImagePoint? = nil) -> Double {
            let base = o ?? origin
            return (p.x - base.x) * upAxis.x + (p.y - base.y) * upAxis.y
        }

        /// Degrees between up and the line from `a` to `b`, positive when `b` is ahead.
        func angleFromUp(from a: ImagePoint, to b: ImagePoint) -> Double {
            atan2(forward(b, from: a), up(b, from: a)) * 180 / .pi
        }

        func length(_ a: PosePoint?, _ b: ImagePoint) -> Double? {
            guard let a else { return nil }
            return ImagePoint(x: a.x, y: a.y).distance(to: b)
        }

        /// The ankle nearer the ground: the stance foot during a contact, whatever Vision calls it.
        func lowestAnkle(_ sample: PoseSample, minimum: Double) -> (joint: PoseJoint, point: ImagePoint)? {
            [PoseJoint.leftAnkle, .rightAnkle].compactMap { joint -> (joint: PoseJoint, point: ImagePoint)? in
                guard let p = sample.joints[joint], p.confidence >= minimum else { return nil }
                return (joint, ImagePoint(x: p.x, y: p.y))
            }
            .min { up($0.point) < up($1.point) }
        }

        func figure(_ joints: [PoseJoint: PosePoint], highlight: [PoseJoint]) -> TechniqueFigure? {
            guard let root = joints[.root] else { return nil }
            let hip = ImagePoint(x: root.x, y: root.y)
            var points: [String: ImagePoint] = [:]
            for (joint, p) in joints where p.confidence >= TechniqueAnalyzer.minimumConfidence || joint == .root {
                let point = ImagePoint(x: p.x, y: p.y)
                points[joint.rawValue] = ImagePoint(x: forward(point, from: hip) / ppm, y: up(point, from: hip) / ppm)
            }
            return TechniqueFigure(points: points, highlight: highlight.map(\.rawValue))
        }
    }
}

extension VideoTestLog {
    /// The sprint whose technique the results screen shows: the latest one that was measured, else
    /// the latest one that says why it was not.
    public var techniqueTest: SprintTest? {
        sprints.last { $0.technique?.measured == true } ?? sprints.last { $0.technique != nil }
    }
}
