@testable import AppCore
import Foundation

/// Synthetic watch recordings with a known truth, for sweeping the GPS analysis
/// (SessionScenarioTests). Positions are metres east (x) and north (y) of a point in Prague.
enum SessionSim {
    static let projection = LocalProjection(origin: GeoCoordinate(latitude: 50.08, longitude: 14.42))

    static func coordinate(_ x: Double, _ y: Double) -> GeoCoordinate {
        projection.coordinate(x: x, y: y)
    }

    /// SplitMix64: the same numbers on every platform, so a failing seed can be replayed.
    struct Random {
        private var state: UInt64

        init(seed: UInt64) { state = seed }

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }

        /// 0..<1
        mutating func unit() -> Double { Double(next() >> 11) * 0x1p-53 }

        mutating func uniform(_ range: ClosedRange<Double>) -> Double {
            range.lowerBound + unit() * (range.upperBound - range.lowerBound)
        }

        mutating func int(_ range: ClosedRange<Int>) -> Int {
            range.lowerBound + Int(next() % UInt64(range.count))
        }

        mutating func chance(_ p: Double) -> Bool { unit() < p }

        /// Standard normal (Box–Muller).
        mutating func normal() -> Double {
            let u = max(unit(), 1e-300)
            return (-2 * log(u)).squareRoot() * cos(2 * .pi * unit())
        }
    }

    /// The player's true path, sampled every `step` seconds.
    struct Path {
        static let step = 0.1
        var x: [Double] = [0]
        var y: [Double] = [0]
        var speed: [Double] = [0]

        var duration: Double { Double(x.count - 1) * Self.step }

        var distance: Double {
            zip(zip(x, y), zip(x.dropFirst(), y.dropFirst())).reduce(0) { total, pair in
                total + hypot(pair.1.0 - pair.0.0, pair.1.1 - pair.0.1)
            }
        }

        var maxSpeed: Double { speed.max() ?? 0 }

        /// Metres covered between two moments.
        func distance(from start: Double, to end: Double) -> Double {
            let a = max(0, Int((start / Self.step).rounded())), b = min(x.count - 1, Int((end / Self.step).rounded()))
            guard a < b else { return 0 }
            return (a..<b).reduce(0) { $0 + hypot(x[$1 + 1] - x[$1], y[$1 + 1] - y[$1]) }
        }

        func position(at time: Double) -> (x: Double, y: Double) {
            guard x.count > 1 else { return (x[0], y[0]) }
            let f = min(max(time / Self.step, 0), Double(x.count - 1))
            let i = min(Int(f), x.count - 2)
            let w = f - Double(i)
            return (x[i] + (x[i + 1] - x[i]) * w, y[i] + (y[i + 1] - y[i]) * w)
        }

        func speed(at time: Double) -> Double {
            speed[min(max(Int((time / Self.step).rounded()), 0), speed.count - 1)]
        }

        /// The highest true speed between two moments.
        func maxSpeed(from start: Double, to end: Double) -> Double {
            let a = max(0, Int((start / Self.step).rounded(.down)))
            let b = min(speed.count - 1, Int((end / Self.step).rounded(.up)))
            guard a <= b else { return 0 }
            return speed[a...b].max() ?? 0
        }

        /// Stretches where the true speed stays at or above `threshold` for at least `seconds`.
        func runs(atLeast threshold: Double, for seconds: Double) -> [ClosedRange<Double>] {
            var result: [ClosedRange<Double>] = []
            var start: Int?
            for i in speed.indices {
                if speed[i] >= threshold {
                    if start == nil { start = i }
                } else if let s = start {
                    if Double(i - s) * Self.step >= seconds { result.append(Double(s) * Self.step...Double(i - 1) * Self.step) }
                    start = nil
                }
            }
            if let s = start, Double(speed.count - s) * Self.step >= seconds {
                result.append(Double(s) * Self.step...Double(speed.count - 1) * Self.step)
            }
            return result
        }
    }

    /// Moves a player with limited acceleration and turning, as a footballer can.
    struct Mover {
        /// m/s², the most a player's speed changes per second.
        static let maxAcceleration = 4.0
        /// m/s², the most sideways acceleration in a turn.
        static let maxLateral = 4.0

        var random: Random
        var path = Path()
        var heading = 0.0
        /// Steer back towards the middle when the player leaves this box (half sizes around 0,0).
        var bounds: (halfX: Double, halfY: Double)?

        init(seed: UInt64, bounds: (halfX: Double, halfY: Double)? = nil) {
            random = Random(seed: seed)
            self.bounds = bounds
            heading = random.uniform(0...(2 * .pi))
        }

        var x: Double { path.x.last ?? 0 }
        var y: Double { path.y.last ?? 0 }
        var v: Double { path.speed.last ?? 0 }

        /// Speeds up or slows down to `target` at `acceleration` and holds it; `turn` rad/s steers.
        mutating func move(seconds: Double, speed target: Double, acceleration: Double = 3, turn: Double = 0) {
            let steps = Int((seconds / Path.step).rounded())
            for _ in 0..<steps {
                let dv = min(acceleration, Self.maxAcceleration) * Path.step
                let speed = v < target ? min(target, v + dv) : max(target, v - dv)
                var rate = turn
                if let bounds, abs(x) > bounds.halfX || abs(y) > bounds.halfY {
                    let home = atan2(-y, -x)
                    var off = home - heading
                    while off > .pi { off -= 2 * .pi }
                    while off < -.pi { off += 2 * .pi }
                    rate = off > 0 ? 10 : -10
                }
                let limit = Self.maxLateral / max(speed, 0.5)
                heading += min(max(rate, -limit), limit) * Path.step
                let mean = (v + speed) / 2
                path.x.append(x + mean * cos(heading) * Path.step)
                path.y.append(y + mean * sin(heading) * Path.step)
                path.speed.append(speed)
            }
        }
    }

    /// A 105 × 68 m pitch centred on the origin, its length along x (east).
    static func pitch(length: Double = 105, width: Double = 68) -> PitchCalibration {
        let (l, w) = (length / 2, width / 2)
        return PitchCalibration(name: "Sim", corners: [coordinate(-l, -w), coordinate(l, -w), coordinate(l, w), coordinate(-l, w)],
                                source: .manual)
    }

    enum Activity: CaseIterable {
        case stand, walk, jog, run, highSpeed, sprint

        var speeds: ClosedRange<Double> {
            switch self {
            case .stand: 0...0.2
            case .walk: 1.0...1.8
            case .jog: 2.2...3.8
            case .run: 4.0...5.4
            case .highSpeed: 5.6...6.8
            case .sprint: 7.3...8.4
            }
        }

        var seconds: ClosedRange<Double> {
            switch self {
            case .stand: 4...20
            case .walk: 8...40
            case .jog: 6...30
            case .run: 3...10
            case .highSpeed: 3...6
            case .sprint: 3...6
            }
        }
    }

    /// Bouts of a football session: mostly walking and jogging, some running, rare sprints.
    static func footballBout(_ random: inout Random, sprintShare: Double = 0.03) -> Activity {
        let r = random.unit()
        switch r {
        case ..<0.12: return .stand
        case ..<0.47: return .walk
        case ..<0.80: return .jog
        case ..<(0.97 - sprintShare): return .run
        case ..<0.97: return .sprint
        default: return .highSpeed
        }
    }

    /// One bout: the player turns a little while moving, more while slow.
    static func play(_ activity: Activity, on mover: inout Mover) {
        let speed = mover.random.uniform(activity.speeds)
        let seconds = mover.random.uniform(activity.seconds)
        let turn = activity == .sprint || activity == .highSpeed ? mover.random.uniform(-0.1...0.1) : mover.random.uniform(-0.6...0.6)
        mover.move(seconds: seconds, speed: speed, acceleration: mover.random.uniform(2...4), turn: turn)
    }

    /// How the watch sees the path.
    struct Watch {
        /// Seconds between fixes.
        var interval = 1.0
        /// Standard deviation of the position error per axis, metres; the error drifts slowly
        /// (first-order autoregressive with `correlation` per second), as filtered GPS does.
        var noise = 0.0
        var correlation = 0.95
        /// Chance per fix of a single fix off by `jumpMeters` in a random direction.
        var jumps = 0.0
        var jumpMeters: ClosedRange<Double> = 4...8
        /// Chance per fix that it is missing.
        var dropouts = 0.0
        var accuracy: Double? = 5

        func record(_ path: Path, seed: UInt64, from start: Double = 0, to end: Double? = nil) -> [LocationSample] {
            var random = Random(seed: seed)
            let rho = pow(correlation, interval)
            let innovation = noise * (1 - rho * rho).squareRoot()
            var ex = noise * random.normal(), ey = noise * random.normal()
            var samples: [LocationSample] = []
            var t = start
            let last = end ?? path.duration
            while t <= last + 1e-9 {
                ex = rho * ex + innovation * random.normal()
                ey = rho * ey + innovation * random.normal()
                let p = path.position(at: t)
                var px = p.x + ex, py = p.y + ey
                if random.chance(jumps) {
                    let d = random.uniform(jumpMeters), angle = random.uniform(0...(2 * .pi))
                    px += d * cos(angle)
                    py += d * sin(angle)
                }
                if !random.chance(dropouts) {
                    samples.append(LocationSample(time: t, coordinate: SessionSim.coordinate(px, py), horizontalAccuracy: accuracy))
                }
                t += interval
            }
            return samples
        }
    }

    /// Heart rate that follows speed with a lag, as the optical sensor (about every 5 s) or a strap (every second) sends it.
    static func heartRates(_ path: Path, every interval: Double, rest: Double = 70, peak: Double = 195,
                           gaps: [ClosedRange<Double>] = [], seed: UInt64) -> [HeartRateSample] {
        var random = Random(seed: seed)
        var samples: [HeartRateSample] = []
        var level = rest + 20
        var t = 0.0
        var last = 0.0
        while t <= path.duration {
            let target = rest + 25 + (peak - rest - 25) * min(1, path.speed(at: t) / 7.5)
            let k = 1 - exp(-(t - last) / 25)
            level += (target - level) * k
            last = t
            if !gaps.contains(where: { $0.contains(t) }) {
                samples.append(HeartRateSample(time: t, bpm: (level + random.normal() * 2).rounded()))
            }
            t += interval
        }
        return samples
    }
}
