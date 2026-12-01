import Foundation

// Counting strength repetitions from wrist motion (docs/research/GYM.md §4 and §4.7). The plan knows which
// exercise is on, so the counter only counts, it never recognises. Approach: the wrist's displacement along
// one axis (vertical, or the main axis of the movement), band-passed, and a peak detector with a minimum
// swing and a minimum period per movement class. Counting peaks on top of a period or amplitude check is
// the common approach in the literature (RecoFit: "autocorrelation-based period estimation combined with
// peak counting", Morris 2014). Every number below is an app default (evidence D) tuned on synthetic sets
// only; real recordings must confirm or replace it.

/// x, y, z in the watch's frame.
public struct MotionVector: Sendable, Hashable, Codable {
    public var x: Double
    public var y: Double
    public var z: Double

    public init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    public static let zero = MotionVector(0, 0, 0)

    public var length: Double { (x * x + y * y + z * z).squareRoot() }

    public func dot(_ o: MotionVector) -> Double { x * o.x + y * o.y + z * o.z }

    public static func + (a: MotionVector, b: MotionVector) -> MotionVector { MotionVector(a.x + b.x, a.y + b.y, a.z + b.z) }
    public static func - (a: MotionVector, b: MotionVector) -> MotionVector { MotionVector(a.x - b.x, a.y - b.y, a.z - b.z) }
    public static func * (a: MotionVector, k: Double) -> MotionVector { MotionVector(a.x * k, a.y * k, a.z * k) }
}

/// One Core Motion device-motion sample. Core Motion's `gravity` points down (a watch lying face up reads
/// z = −1) and `userAcceleration` uses the same sign convention, so `acceleration · gravity` is the upward
/// acceleration. The second half is inferred (a third-party conversion table, not Apple's text): to check on
/// a watch. If it is the other way round, the counter counts the other end of each rep, not more or fewer reps.
public struct RepMotionSample: Sendable, Hashable {
    /// Seconds, any monotonic clock.
    public var time: Double
    /// `userAcceleration`, in g.
    public var acceleration: MotionVector
    /// `gravity`, in g.
    public var gravity: MotionVector
    /// `rotationRate`, rad/s. Not used for counting yet; recordings keep it for tuning.
    public var rotationRate: MotionVector

    public init(time: Double, acceleration: MotionVector, gravity: MotionVector, rotationRate: MotionVector = .zero) {
        self.time = time
        self.acceleration = acceleration
        self.gravity = gravity
        self.rotationRate = rotationRate
    }
}

/// Movement classes the counter knows. The gym catalogue (GymExerciseInfo.countProfile, GYM.md §6.1) keys its
/// exercises to these raw values; the mapping for the exercises of today's library is `RepCountingCatalog`.
public enum RepProfileID: String, Codable, Sendable, CaseIterable {
    /// The wrist goes down with the body or the weight, then up: split squat, Bulgarian split squat, lunges,
    /// goblet squat, Romanian deadlift.
    case lowerBodyDown
    /// The wrist goes up with the body, then down: step-up.
    case lowerBodyUp
    /// The hand goes up with the weight, then down: overhead press, rows, curls, lateral raises.
    case armsUp
    /// The hand goes down first: bench press from the top, lat pulldown, triceps pushdown.
    case armsDown
    /// Single jumps with a reset: the arm swing and the body go up, then down.
    case jump
    /// Continuous small hops (pogo hops).
    case hops
    /// A push or a roll along the main axis of the movement, not along gravity: Pallof press, rollout.
    case push
    /// A small rise: calf raises.
    case calfRaise
}

/// How one movement class is counted (all values D, tuned on synthetic sets: GYM.md §4.7).
public struct RepProfile: Sendable, Hashable {
    public enum Axis: Sendable, Hashable {
        /// Displacement along gravity.
        case vertical
        /// Displacement along the main axis of the recent movement, in the watch's frame.
        case principal
    }

    /// Which end of a rep is counted: the end away from where the set starts.
    public enum FarEnd: Sendable, Hashable {
        case top, bottom
        /// The first clear movement decides (principal axis has no up or down).
        case firstMove
    }

    public var id: RepProfileID
    public var axis: Axis
    public var farEnd: FarEnd
    /// Smallest swing (band-passed metres, peak to trough) that can be a rep.
    public var minSwing: Double
    /// Two reps closer than this are one (a double peak at a paused bottom).
    public var minPeriod: Double
    /// Upper corner of the band, Hz.
    public var lowPassHz: Double
    /// Lower corner of the band, Hz: removes the sensor offset and the drift of the integration.
    public var highPassHz: Double = 0.08
    /// A rep counts when its swing is within this share of the set's typical swing (the lower median):
    /// leaves out an aborted attempt below it and picking up or putting down the weights above it.
    public var swingRatio: ClosedRange<Double> = 0.5...1.45
    /// A reversal smaller than this share of the typical swing is a wobble, not the end of a rep; never more than
    /// `reversalCap` × `minSwing`, so a big first move (lifting the weights) cannot hide the reps after it.
    public var reversalShare = 0.35
    public var reversalCap = 1.2
    /// A top this close to Done is the wrist coming up to tap it. Profiles counting bottoms drop a last bottom
    /// recognised this close to Done when it is smaller than `settleShare` × the set's typical swing.
    public var doneGuard = 2.0
    /// The band-pass settles after the last rep; standing still and then raising the wrist turns that into a shallow
    /// bottom (about 0.6 × a rep on synthetic sets). A real last rep is about as deep as the others.
    public var settleShare = 0.8
    /// Raised when the counting changes, so a player's corrections of the old version stop counting against it.
    public var version = 1

    public static func profile(_ id: RepProfileID) -> RepProfile {
        switch id {
        // Version 2: the guard before Done for bottoms.
        case .lowerBodyDown: RepProfile(id: id, axis: .vertical, farEnd: .bottom, minSwing: 0.10, minPeriod: 1.2, lowPassHz: 2, version: 2)
        case .lowerBodyUp: RepProfile(id: id, axis: .vertical, farEnd: .top, minSwing: 0.10, minPeriod: 1.2, lowPassHz: 2)
        case .armsUp: RepProfile(id: id, axis: .vertical, farEnd: .top, minSwing: 0.08, minPeriod: 0.9, lowPassHz: 2.5)
        case .armsDown: RepProfile(id: id, axis: .vertical, farEnd: .bottom, minSwing: 0.08, minPeriod: 0.9, lowPassHz: 2.5, version: 2)
        // Arm swing and landing make the swings of jumps uneven; a set of jumps has no weights to pick up.
        case .jump: RepProfile(id: id, axis: .vertical, farEnd: .top, minSwing: 0.20, minPeriod: 1.0, lowPassHz: 3,
                               swingRatio: 0.35...2.5)
        case .hops: RepProfile(id: id, axis: .vertical, farEnd: .top, minSwing: 0.012, minPeriod: 0.25, lowPassHz: 6,
                               highPassHz: 0.5, doneGuard: 0)
        case .push: RepProfile(id: id, axis: .principal, farEnd: .firstMove, minSwing: 0.10, minPeriod: 1.0, lowPassHz: 2.5, version: 2)
        case .calfRaise: RepProfile(id: id, axis: .vertical, farEnd: .top, minSwing: 0.03, minPeriod: 0.8, lowPassHz: 2.5)
        }
    }
}

/// One far end of a rep: when, and how far it is from the turns at the near end before and after it.
public struct RepCandidate: Sendable, Hashable {
    public var time: Double
    /// Displacement at the far end, band-passed metres.
    public var value: Double
    /// From the near-end turn before it.
    public var before: Double
    /// To the near-end turn after it, once there is one.
    public var after: Double?
    /// When the turn was recognised: some way into the movement back from the far end.
    public var confirmed: Double = 0

    /// The smaller of the two: the band-pass overshoots after every rep, which inflates the swing on one side of a
    /// small movement. The first rep starts from rest, without the overshoot, so it takes the larger.
    func swing(first: Bool) -> Double {
        guard let after else { return before }
        return first ? max(before, after) : min(before, after)
    }
}

/// Counts reps of one set from the samples as they arrive (50 Hz on every supported watch; see
/// SENSORS_AND_SAMPLING.md). Cheap: a few filters and a turning-point detector per sample.
public struct RepCounter: Sendable {
    public static let gravity = 9.80665

    public let profile: RepProfile
    /// Far ends found so far, double peaks merged.
    public private(set) var candidates: [RepCandidate] = []
    /// Reps of the set so far: the candidates whose swing fits the set's typical swing.
    public private(set) var count = 0

    /// The first `settleSeconds` only measure the sensor's offset; the filters then start from it.
    public static let settleSeconds = 0.4
    private var lastTime: Double?
    private var firstTime: Double?
    private var offsetSum = MotionVector.zero
    private var offsetCount = 0
    // Band-pass per axis (principal) or on the vertical acceleration.
    private var lowPass1 = MotionVector.zero
    private var lowPass2 = MotionVector.zero
    private var highPassIn = MotionVector.zero
    private var highPassOut = MotionVector.zero
    private var velocity = 0.0
    private var position = 0.0
    // Main axis of the movement (principal axis only).
    private var covariance: [Double] = [0, 0, 0, 0, 0, 0]
    private var axis = MotionVector(1, 0, 0)
    // Turning points of the displacement.
    private enum Direction { case unknown, rising, falling }
    private var direction = Direction.unknown
    private var extreme = 0.0
    private var extremeTime = 0.0
    private var runMin = 0.0
    private var runMax = 0.0
    private var lastNearEnd = 0.0
    /// +1 counts maxima of the displacement, −1 minima; 0 until the first move decides.
    private var sign: Double

    public init(profile: RepProfile) {
        self.profile = profile
        switch profile.farEnd {
        case .top: sign = 1
        case .bottom: sign = -1
        case .firstMove: sign = 0
        }
    }

    public init(_ id: RepProfileID) { self.init(profile: .profile(id)) }

    /// Counts a whole recorded set, as on Done.
    public static func count(_ samples: [RepMotionSample], profile: RepProfile) -> Int {
        var counter = RepCounter(profile: profile)
        for sample in samples { counter.add(sample) }
        return counter.finalCount()
    }

    /// The typical swing of the set: the lower median, because the outliers are mostly bigger (lifting the
    /// weights from the floor, putting them down).
    static func typicalSwing(_ swings: [Double]) -> Double? {
        guard !swings.isEmpty else { return nil }
        return swings.sorted()[(swings.count - 1) / 2]
    }

    var swings: [Double] { candidates.indices.map { candidates[$0].swing(first: $0 == 0) } }

    static func consistentCount(_ swings: [Double], ratio: ClosedRange<Double>) -> Int {
        guard let typical = typicalSwing(swings), typical > 0 else { return 0 }
        return swings.filter { ratio.contains($0 / typical) }.count
    }

    /// The count when the player taps Done: a top in the last `doneGuard` seconds was the wrist coming up to the
    /// screen. For bottoms, a shallow last bottom recognised only as the wrist came up was the filters settling after a
    /// still moment. The live `count` may show either for a moment.
    public func finalCount() -> Int {
        guard profile.doneGuard > 0, let end = lastTime else { return count }
        var kept = self
        if sign > 0 {
            kept.candidates.removeAll { $0.time > end - profile.doneGuard }
        } else if sign < 0, let last = candidates.last, last.confirmed > end - profile.doneGuard {
            let others = Array(candidates.dropLast())
            guard let typical = Self.typicalSwing(others.indices.map { others[$0].swing(first: $0 == 0) }),
                  last.swing(first: candidates.count == 1) < profile.settleShare * typical else { return count }
            kept.candidates.removeLast()
        } else {
            return count
        }
        return Self.consistentCount(kept.swings, ratio: profile.swingRatio)
    }

    public mutating func add(_ sample: RepMotionSample) {
        let g = sample.gravity.length
        guard g > 0.5, sample.time.isFinite else { return }
        let dt = min(0.1, max(0.002, sample.time - (lastTime ?? (sample.time - 0.02))))
        guard lastTime.map({ sample.time > $0 }) ?? true else { return }
        lastTime = sample.time

        let acceleration = sample.acceleration * Self.gravity
        let input: MotionVector
        switch profile.axis {
        case .vertical:
            input = MotionVector(acceleration.dot(sample.gravity * (1 / g)), 0, 0)
        case .principal:
            input = acceleration
        }
        // An offset of the sensor would be a step for the filters, and twice integrated it looks like a big first
        // move; one noisy sample is no better a start. So the first moments only average it.
        let start = firstTime ?? sample.time
        firstTime = start
        if sample.time - start < Self.settleSeconds {
            offsetSum = offsetSum + input
            offsetCount += 1
            let offset = offsetSum * (1 / Double(offsetCount))
            lowPass1 = offset
            lowPass2 = offset
            highPassIn = offset
            return
        }
        // Two low-pass poles, then one high-pass pole against the offset.
        let lp = 1 - exp(-2 * Double.pi * profile.lowPassHz * dt)
        lowPass1 = lowPass1 + (input - lowPass1) * lp
        lowPass2 = lowPass2 + (lowPass1 - lowPass2) * lp
        let hp = exp(-2 * Double.pi * profile.highPassHz * dt)
        highPassOut = (highPassOut + lowPass2 - highPassIn) * hp
        highPassIn = lowPass2

        let a: Double
        switch profile.axis {
        case .vertical:
            a = highPassOut.x
        case .principal:
            a = principal(highPassOut, dt: dt)
        }
        // Leaky integration twice: velocity, then displacement, both with the high-pass corner.
        let leak = exp(-2 * Double.pi * profile.highPassHz * dt)
        velocity = velocity * leak + a * dt
        position = position * leak + velocity * dt
        turningPoints(position, time: sample.time)
    }

    /// Power iteration on a running covariance: one step a sample keeps the axis current, and the sign
    /// follows the previous axis so the displacement does not jump.
    private mutating func principal(_ v: MotionVector, dt: Double) -> Double {
        let w = 1 - exp(-dt / 4)
        let products = [v.x * v.x, v.y * v.y, v.z * v.z, v.x * v.y, v.x * v.z, v.y * v.z]
        for i in 0..<6 { covariance[i] += (products[i] - covariance[i]) * w }
        let c = covariance
        let next = MotionVector(c[0] * axis.x + c[3] * axis.y + c[4] * axis.z,
                                c[3] * axis.x + c[1] * axis.y + c[5] * axis.z,
                                c[4] * axis.x + c[5] * axis.y + c[2] * axis.z)
        let length = next.length
        if length > 1e-9 {
            let unit = next * (1 / length)
            axis = unit.dot(axis) < 0 ? unit * -1 : unit
        }
        return v.dot(axis)
    }

    private var reversal: Double {
        let typical = Self.typicalSwing(swings) ?? 0
        return max(profile.minSwing * 0.5, min(profile.reversalShare * typical, profile.minSwing * profile.reversalCap))
    }

    private mutating func turningPoints(_ q: Double, time: Double) {
        var threshold = reversal
        switch direction {
        case .unknown:
            if q < runMin { runMin = q }
            if q > runMax { runMax = q }
            // Only a full-size move may decide which end counts, not a fidget.
            if sign == 0 { threshold = max(threshold, profile.minSwing) }
            if q - runMin >= threshold {
                if sign == 0 { sign = 1 }
                turned(minimumAt: runMin, time: time)
                direction = .rising
                extreme = q
                extremeTime = time
            } else if runMax - q >= threshold {
                if sign == 0 { sign = -1 }
                turned(maximumAt: runMax, time: time)
                direction = .falling
                extreme = q
                extremeTime = time
            }
        case .rising:
            if q > extreme {
                extreme = q
                extremeTime = time
            } else if extreme - q >= threshold {
                turned(maximumAt: extreme, time: extremeTime)
                direction = .falling
                extreme = q
                extremeTime = time
            }
        case .falling:
            if q < extreme {
                extreme = q
                extremeTime = time
            } else if q - extreme >= threshold {
                turned(minimumAt: extreme, time: extremeTime)
                direction = .rising
                extreme = q
                extremeTime = time
            }
        }
    }

    private mutating func turned(maximumAt value: Double, time: Double) {
        if sign > 0 { farEnd(value, time: time) } else { nearEnd(value) }
    }

    private mutating func turned(minimumAt value: Double, time: Double) {
        if sign < 0 { farEnd(value, time: time) } else { nearEnd(value) }
    }

    private mutating func nearEnd(_ value: Double) {
        lastNearEnd = value
        guard let last = candidates.indices.last, candidates[last].after == nil else { return }
        candidates[last].after = abs(candidates[last].value - value)
        count = Self.consistentCount(swings, ratio: profile.swingRatio)
    }

    private mutating func farEnd(_ value: Double, time: Double) {
        let swing = abs(value - lastNearEnd)
        guard swing >= profile.minSwing else { return }
        let candidate = RepCandidate(time: time, value: value, before: swing, confirmed: lastTime ?? time)
        if let last = candidates.last, time - last.time < profile.minPeriod {
            if swing > last.before { candidates[candidates.count - 1] = candidate }
        } else {
            candidates.append(candidate)
        }
        count = Self.consistentCount(swings, ratio: profile.swingRatio)
    }
}
