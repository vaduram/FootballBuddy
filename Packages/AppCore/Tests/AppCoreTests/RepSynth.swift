@testable import AppCore
import Foundation

/// Synthetic wrist motion of strength sets, for the rep counter (GYM.md §4.7). The wrist follows minimum-jerk
/// moves; the watch sits at a random angle and rolls with the movement; Core Motion's gravity estimate is off by a
/// slowly wandering angle (and more while the wrist turns fast), which leaks into `userAcceleration`; samples
/// arrive at 50 Hz with jitter and the odd gap. This is a model of my own, not recorded data: it checks that the
/// counter handles the effects it models, nothing more.
struct RepSynth {
    /// A minimum-jerk move of the wrist (metres, world frame, z up), with a roll of the forearm (radians).
    struct Move {
        var duration: Double
        var dx = 0.0, dy = 0.0, dz = 0.0
        var roll = 0.0
    }

    /// A landing felt at the wrist: a short up-down jolt with no net change of speed.
    struct Jolt {
        var time: Double
        var g: Double
        var width = 0.025
    }

    /// Vertical bobbing (walking, hops).
    struct Bounce {
        var start: Double
        var end: Double
        var amplitude: Double
        var hz: Double
    }

    var moves: [Move] = []
    var jolts: [Jolt] = []
    var bounces: [Bounce] = []
    /// The reps a player would enter for this set.
    var truth = 0

    var duration: Double { moves.reduce(0) { $0 + $1.duration } }

    mutating func hold(_ seconds: Double) { moves.append(Move(duration: seconds)) }

    mutating func move(_ seconds: Double, dz: Double, dx: Double = 0, dy: Double = 0, roll: Double = 0) {
        moves.append(Move(duration: seconds, dx: dx, dy: dy, dz: dz, roll: roll))
    }

    struct Options {
        var rate = 50.0
        /// White noise of `userAcceleration`, g per axis.
        var noise = 0.012
        /// Standard deviation of the gravity estimate's error, degrees.
        var leakDegrees = 1.5
        /// Extra error per rad/s of roll, degrees.
        var leakPerRotation = 1.5
        var jitter = 0.001
        var dropShare = 0.01
    }

    // MARK: Sampling

    func samples(_ options: Options = Options(), random: inout RepRandom) -> [RepMotionSample] {
        let base = random.rotation()
        let total = duration
        var out: [RepMotionSample] = []
        var index = 0
        var moveStart = 0.0
        var position = (x: 0.0, y: 0.0, z: 0.0, roll: 0.0)
        var error = (x: random.gaussian() * options.leakDegrees, y: random.gaussian() * options.leakDegrees)
        var lastTime = 0.0
        let steps = Int(total * options.rate)
        for k in 0..<steps {
            let t = max(0, Double(k) / options.rate + random.gaussian() * options.jitter)
            if random.next() < options.dropShare { continue }
            while index < moves.count && t >= moveStart + moves[index].duration {
                let m = moves[index]
                position = (position.x + m.dx, position.y + m.dy, position.z + m.dz, position.roll + m.roll)
                moveStart += m.duration
                index += 1
            }
            var a = (x: 0.0, y: 0.0, z: 0.0)
            var roll = position.roll
            var rollRate = 0.0
            if index < moves.count {
                let m = moves[index]
                let s = min(1, max(0, (t - moveStart) / m.duration))
                let shape = 10 * pow(s, 3) - 15 * pow(s, 4) + 6 * pow(s, 5)
                let accelerationShape = (60 * s - 180 * s * s + 120 * s * s * s) / (m.duration * m.duration)
                let speedShape = (30 * s * s - 60 * s * s * s + 30 * pow(s, 4)) / m.duration
                a = (m.dx * accelerationShape, m.dy * accelerationShape, m.dz * accelerationShape)
                roll += m.roll * shape
                rollRate = m.roll * speedShape
            }
            for b in bounces where t >= b.start && t < b.end {
                let w = 2 * Double.pi * b.hz
                a.z += -b.amplitude * w * w * sin(w * (t - b.start))
            }
            for j in jolts where abs(t - j.time) < 6 * j.width {
                let u = (t - j.time) / j.width
                a.z += j.g * RepCounter.gravity * (-u) * exp(0.5 - u * u / 2)
            }
            // The gravity estimate wanders (Ornstein–Uhlenbeck, 3 s) and errs more while the wrist rolls.
            let dt = max(0.001, t - lastTime)
            lastTime = t
            let pull = exp(-dt / 3)
            let spread = options.leakDegrees * (1 - pull * pull).squareRoot()
            error.x = error.x * pull + random.gaussian() * spread
            error.y = error.y * pull + random.gaussian() * spread
            let extra = options.leakPerRotation * rollRate
            let ex = (error.x + extra) * Double.pi / 180
            let ey = error.y * Double.pi / 180
            // World: true gravity (0, 0, −1); estimated gravity tilted by the error; userAcceleration = −a/g + leak.
            let gravityEstimate = normalised(MotionVector(-ey, ex, -1))
            let user = MotionVector(-a.x / RepCounter.gravity, -a.y / RepCounter.gravity, -a.z / RepCounter.gravity)
                + (MotionVector(0, 0, -1) - gravityEstimate)
            let attitude = multiply(base, rollMatrix(roll))
            let noise = MotionVector(random.gaussian(), random.gaussian(), random.gaussian()) * options.noise
            out.append(RepMotionSample(time: t,
                                       acceleration: toDevice(attitude, user) + noise,
                                       gravity: toDevice(attitude, gravityEstimate),
                                       rotationRate: MotionVector(rollRate, 0, 0)))
        }
        return out.sorted { $0.time < $1.time }
    }

    private func normalised(_ v: MotionVector) -> MotionVector { v * (1 / v.length) }

    /// Rows of a device-to-world matrix.
    typealias Matrix = [[Double]]

    private func rollMatrix(_ angle: Double) -> Matrix {
        [[1, 0, 0], [0, cos(angle), -sin(angle)], [0, sin(angle), cos(angle)]]
    }

    private func multiply(_ a: Matrix, _ b: Matrix) -> Matrix {
        (0..<3).map { i in (0..<3).map { j in (0..<3).reduce(0) { $0 + a[i][$1] * b[$1][j] } } }
    }

    /// World vector into the device frame (transpose of device-to-world).
    private func toDevice(_ r: Matrix, _ v: MotionVector) -> MotionVector {
        MotionVector(r[0][0] * v.x + r[1][0] * v.y + r[2][0] * v.z,
                     r[0][1] * v.x + r[1][1] * v.y + r[2][1] * v.z,
                     r[0][2] * v.x + r[1][2] * v.y + r[2][2] * v.z)
    }
}

/// SplitMix64 with Box–Muller: every run sees the same sets.
struct RepRandom {
    var state: UInt64

    init(seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 &+ 1 }

    mutating func next() -> Double {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return Double((z ^ (z >> 31)) >> 11) / Double(UInt64(1) << 53)
    }

    mutating func range(_ r: ClosedRange<Double>) -> Double { r.lowerBound + (r.upperBound - r.lowerBound) * next() }

    mutating func int(_ r: ClosedRange<Int>) -> Int { r.lowerBound + Int(next() * Double(r.count)) % r.count }

    mutating func gaussian() -> Double {
        let u = max(1e-12, next()), v = next()
        return (-2 * log(u)).squareRoot() * cos(2 * Double.pi * v)
    }

    /// A random orientation of the watch (uniform quaternion).
    mutating func rotation() -> RepSynth.Matrix {
        let u1 = next(), u2 = next(), u3 = next()
        let a = (1 - u1).squareRoot(), b = u1.squareRoot()
        let (w, x, y, z) = (a * sin(2 * .pi * u2), a * cos(2 * .pi * u2), b * sin(2 * .pi * u3), b * cos(2 * .pi * u3))
        return [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    }
}

// MARK: Sets that model real lifts

/// What happens in a set besides the reps.
enum RepScenario: String, CaseIterable {
    /// Even reps, small tempo and depth changes.
    case steady
    /// Tempo ±35 %, the last two reps grind (concentric 2–2.8× slower, a little shallower).
    case tempo
    /// One break of 5–10 s at the start position (holding the bar, a breath).
    case pauseNear
    /// Every rep held 1.5–2.5 s at the far end (paused squat, a press held overhead).
    case pauseFar
    /// One aborted attempt at 30 % depth (not a rep) and one shallow rep at 70 % (a rep).
    case partial
    /// Weights picked up from the floor before and put down after.
    case setup
    /// Three times the noise and twice the gravity error.
    case noisy
    /// A 3-s lowering on every rep.
    case slowLowering
    /// Standing still 2–3.5 s after the last rep before the wrist comes up to tap Done.
    case stillBeforeDone
}

/// The movement of one class, in metres and seconds.
struct RepMovement {
    var profile: RepProfileID
    var depth: ClosedRange<Double>
    /// Away from the start position.
    var go: ClosedRange<Double>
    /// Back to it.
    var back: ClosedRange<Double>
    var reps: ClosedRange<Int>
    /// Up first (+1) or down first (−1); 0: horizontal push.
    var direction: Double
    /// Forearm roll over the movement, radians.
    var roll: Double
    /// Both sides in one block, with a change of side between.
    var bothSides = false
    var scenarios: [RepScenario] = RepScenario.allCases

    static let all: [RepMovement] = [
        // Split squat, Bulgarian split squat: the wrist drops with the hips.
        RepMovement(profile: .lowerBodyDown, depth: 0.28...0.45, go: 1.0...2.0, back: 0.7...1.3, reps: 5...10, direction: -1,
                    roll: 0.1, bothSides: true),
        // Step-up: the wrist rises with the body onto the box and comes back down.
        RepMovement(profile: .lowerBodyUp, depth: 0.30...0.45, go: 0.8...1.3, back: 0.8...1.3, reps: 5...8, direction: 1,
                    roll: 0.1, bothSides: true),
        // Overhead press and rows: the hand goes up with the weight.
        RepMovement(profile: .armsUp, depth: 0.25...0.55, go: 0.6...1.2, back: 0.9...1.8, reps: 6...10, direction: 1, roll: 0.4),
        // Countermovement and squat jumps with a reset: arm swing, take-off, landing.
        RepMovement(profile: .jump, depth: 0.7...1.1, go: 0.3...0.45, back: 0.4...0.7, reps: 3...6, direction: 1, roll: 0.6,
                    scenarios: [.steady, .tempo, .pauseNear, .noisy, .stillBeforeDone]),
        // Pogo hops: small continuous bounces.
        RepMovement(profile: .hops, depth: 0.04...0.08, go: 0.2...0.25, back: 0.2...0.25, reps: 10...20, direction: 1, roll: 0,
                    scenarios: [.steady, .tempo, .pauseNear, .noisy]),
        // Pallof press and rollout: a push along the forearm, not along gravity.
        RepMovement(profile: .push, depth: 0.30...0.50, go: 0.8...1.3, back: 0.8...1.3, reps: 6...10, direction: 0, roll: 0.05,
                    bothSides: true, scenarios: [.steady, .tempo, .pauseNear, .pauseFar, .partial, .noisy, .slowLowering]),
    ]

    /// One random set of this movement.
    func set(_ scenario: RepScenario, random: inout RepRandom) -> (synth: RepSynth, options: RepSynth.Options) {
        var s = RepSynth()
        var options = RepSynth.Options()
        if scenario == .noisy {
            options.noise = 0.036
            options.leakDegrees = 3
        }
        // A horizontal push goes along a fixed direction in the room, a little off level.
        let heading = random.range(0...(2 * .pi))
        let pushTilt = random.range(-0.15...0.15)
        func displacement(_ size: Double) -> (dx: Double, dy: Double, dz: Double) {
            if direction == 0 { return (size * cos(heading), size * sin(heading), size * pushTilt) }
            let sway = random.range(-0.08...0.08)
            return (size * sway, size * random.range(-0.08...0.08), size * direction)
        }
        func fidget() {
            for _ in 0..<random.int(1...3) {
                let d = random.range(-0.05...0.05)
                s.move(random.range(0.3...0.6), dz: d, dx: random.range(-0.05...0.05))
                s.move(random.range(0.3...0.6), dz: -d)
                s.hold(random.range(0.2...0.8))
            }
        }
        let depth = random.range(self.depth)
        let reps = random.int(self.reps)
        let sides = bothSides && random.next() < 0.5 ? 2 : 1
        let jitter = scenario == .tempo ? 0.35 : 0.12
        s.hold(random.range(0.8...2.5))
        fidget()
        if scenario == .setup && profile != .jump && profile != .hops {
            // Bend down to the floor for the weights and stand up with them (a clean to the shoulders for a press).
            let floor = random.range(0.55...0.75)
            s.move(random.range(0.8...1.2), dz: -floor, dx: 0.1, roll: 0.3)
            s.hold(random.range(0.3...0.8))
            s.move(random.range(0.8...1.2), dz: floor, dx: -0.1, roll: -0.3)
            if profile == .armsUp { s.move(0.5, dz: 0.45, roll: 0.8) }
            s.hold(random.range(1...3))
        }
        var truth = 0
        for side in 1...sides {
            if side == 2 {
                // Change of side: a few steps and a turn.
                s.bounces.append(RepSynth.Bounce(start: s.duration, end: s.duration + 3, amplitude: 0.02, hz: 1.8))
                s.move(1.5, dz: 0, dx: 0.4)
                s.move(1.5, dz: 0, dx: -0.4)
                s.hold(random.range(1...3))
            }
            let pauseAfter = scenario == .pauseNear ? random.int(1...max(1, reps - 1)) : -1
            let partialAt = scenario == .partial ? random.int(1...max(1, reps - 1)) : -1
            for rep in 1...reps {
                var size = depth * random.range(0.92...1.08)
                var goTime = random.range(go) * random.range((1 - jitter)...(1 + jitter))
                var backTime = random.range(back) * random.range((1 - jitter)...(1 + jitter))
                if scenario == .tempo && rep > reps - 2 {
                    size *= 0.9
                    if direction < 0 { backTime *= random.range(2...2.8) } else { goTime *= random.range(2...2.8) }
                }
                if scenario == .slowLowering {
                    if direction < 0 { goTime = random.range(2.7...3.3) } else { backTime = random.range(2.7...3.3) }
                }
                switch profile {
                case .jump:
                    // Arms swing down and back, then up with the take-off; flight; landing; arms down; reset.
                    s.move(random.range(0.35...0.5), dz: -0.25, dx: -0.2, roll: -roll / 2)
                    s.move(goTime, dz: size + 0.25, dx: 0.4, roll: roll)
                    s.move(random.range(0.35...0.45), dz: 0.1)
                    let landing = s.duration
                    s.jolts.append(RepSynth.Jolt(time: landing, g: random.range(1.5...3.5)))
                    s.move(backTime, dz: -size - 0.1, dx: -0.2, roll: -roll / 2)
                    s.hold(random.range(1.0...3.5))
                    fidget()
                case .hops:
                    let d = displacement(size)
                    s.move(goTime, dz: d.dz)
                    s.move(backTime, dz: -d.dz)
                    s.jolts.append(RepSynth.Jolt(time: s.duration, g: random.range(1...2.5), width: 0.02))
                default:
                    let d = displacement(size)
                    s.move(goTime, dz: d.dz, dx: d.dx, dy: d.dy, roll: roll)
                    if scenario == .pauseFar { s.hold(random.range(1.5...2.5)) } else { s.hold(random.range(0.05...0.3)) }
                    s.move(backTime, dz: -d.dz, dx: -d.dx, dy: -d.dy, roll: -roll)
                    s.hold(random.range(0.1...0.6))
                }
                truth += 1
                if rep == partialAt {
                    // An attempt that stops at 30 %, then a shallow rep at 70 % that the player counts.
                    let small = displacement(depth * 0.3)
                    s.move(random.range(go) * 0.5, dz: small.dz, dx: small.dx, dy: small.dy)
                    s.move(random.range(back) * 0.5, dz: -small.dz, dx: -small.dx, dy: -small.dy)
                    s.hold(random.range(0.8...1.5))
                    let shallow = displacement(depth * 0.7)
                    s.move(random.range(go), dz: shallow.dz, dx: shallow.dx, dy: shallow.dy, roll: roll)
                    s.hold(0.1)
                    s.move(random.range(back), dz: -shallow.dz, dx: -shallow.dx, dy: -shallow.dy, roll: -roll)
                    s.hold(random.range(0.2...0.6))
                    truth += 1
                }
                if rep == pauseAfter { s.hold(random.range(5...10)) }
            }
        }
        s.hold(random.range(scenario == .stillBeforeDone ? 2...3.5 : 0.5...2))
        if scenario == .setup && profile != .jump && profile != .hops {
            let floor = random.range(0.55...0.75) + (profile == .armsUp ? 0.45 : 0)
            s.move(random.range(0.9...1.3), dz: -floor, dx: 0.1, roll: 0.3)
            s.hold(random.range(0.3...0.8))
            s.move(random.range(0.9...1.3), dz: floor - (profile == .armsUp ? 0.45 : 0), dx: -0.1, roll: -0.3)
            s.hold(random.range(0.5...1.5))
        }
        // The wrist comes up to look at the watch and tap Done.
        s.move(random.range(0.5...0.8), dz: random.range(0.15...0.3), dx: 0.1, roll: 1.2)
        s.hold(random.range(0.8...1.5))
        s.truth = truth
        return (s, options)
    }
}
