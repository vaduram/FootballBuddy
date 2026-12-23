import Foundation

/// A point in the upright video frame, in pixels.
public struct ImagePoint: Codable, Sendable, Hashable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    func distance(to other: ImagePoint) -> Double {
        ((x - other.x) * (x - other.x) + (y - other.y) * (y - other.y)).squareRoot()
    }
}

/// Image position → metres along the lane, from the markers the player placed on a frame of the clip.
/// Each marker's line is perpendicular to the lane in the image, which holds when the phone is level
/// and the runner runs over the markers (flat discs or lines): then the torso is at the markers'
/// depth and perspective cancels at each line. Between lines the mapping is linear, or with three
/// points from `init(points:)` the projective map through them.
public struct LaneMapping: Sendable, Equatable {
    public let origin: ImagePoint
    /// Unit vector from the first to the last marker.
    public let axis: ImagePoint
    /// Marker positions along the axis, ascending, and their distances.
    public let along: [Double]
    public let distances: [Double]
    /// `u = a·m / (c·m + 1)` with `m` metres past the first marker and `u` pixels along the axis.
    private var projective: (a: Double, c: Double)?

    public static func == (lhs: LaneMapping, rhs: LaneMapping) -> Bool {
        lhs.origin == rhs.origin && lhs.axis == rhs.axis && lhs.along == rhs.along && lhs.distances == rhs.distances
            && lhs.projective?.a == rhs.projective?.a && lhs.projective?.c == rhs.projective?.c
    }

    /// From two markers (linear) or three (a phone that does not stand square to the lane: the 1-D
    /// projective map through all three). `nil` unless they lie in running order along one direction
    /// and a perspective view of the lane can put them there.
    public init?(points: [(point: ImagePoint, distance: Double)]) {
        guard points.count == 2 || points.count == 3 else { return nil }
        self.init(markers: points)
        guard points.count == 3 else { return }
        let d1 = distances[1] - distances[0], d2 = distances[2] - distances[0]
        let u1 = along[1], u2 = along[2]
        let determinant = d1 * d2 * (u1 - u2)
        guard d1 > 0, d2 > d1, determinant != 0 else { return nil }
        let a = u1 * u2 * (d1 - d2) / determinant
        let c = (d1 * u2 - d2 * u1) / determinant
        // `c·d2 + 1` is how much farther from the phone the last marker is than the first (squared
        // scale ratio); beyond 4× either way the points are not a filmed lane [Inferred].
        guard a > 0, (0.25...4).contains(c * d2 + 1) else { return nil }
        projective = (a, c)
    }

    /// `nil` unless the markers lie in running order along one direction.
    public init?(markers: [(point: ImagePoint, distance: Double)]) {
        let sorted = markers.sorted { $0.distance < $1.distance }
        guard sorted.count >= 2, let first = sorted.first, let last = sorted.last, last.distance > first.distance else { return nil }
        let dx = last.point.x - first.point.x, dy = last.point.y - first.point.y
        let length = (dx * dx + dy * dy).squareRoot()
        guard length > 1 else { return nil }
        let axis = ImagePoint(x: dx / length, y: dy / length)
        let along = sorted.map { ($0.point.x - first.point.x) * axis.x + ($0.point.y - first.point.y) * axis.y }
        guard zip(along, along.dropFirst()).allSatisfy({ $1 > $0 }) else { return nil }
        origin = first.point
        self.axis = axis
        self.along = along
        distances = sorted.map(\.distance)
    }

    /// Pixels per metre between the first and the last marker.
    public var pixelsPerMeter: Double {
        guard let a = along.last, let d = distances.last, let d0 = distances.first, d > d0 else { return 0 }
        return a / (d - d0)
    }

    public func meters(_ point: ImagePoint) -> Double {
        let u = (point.x - origin.x) * axis.x + (point.y - origin.y) * axis.y
        // Past the horizon the map has no answer; the linear one below stands in.
        if let projective, projective.a - projective.c * u > 1e-9 {
            return distances[0] + u / (projective.a - projective.c * u)
        }
        var k = 0
        while k < along.count - 2, u > along[k + 1] { k += 1 }
        let u0 = along[k], u1 = along[k + 1]
        return distances[k] + (u - u0) / (u1 - u0) * (distances[k + 1] - distances[k])
    }

    /// Pixels along the axis at a distance.
    private func along(meters: Double) -> Double {
        if let projective {
            let m = meters - distances[0]
            if projective.c * m + 1 > 0.05 { return projective.a * m / (projective.c * m + 1) }
        }
        var k = 0
        while k < distances.count - 2, meters > distances[k + 1] { k += 1 }
        return along[k] + (meters - distances[k]) / (distances[k + 1] - distances[k]) * (along[k + 1] - along[k])
    }

    /// The point on the marker line at a distance.
    public func point(meters: Double) -> ImagePoint {
        let u = along(meters: meters)
        return ImagePoint(x: origin.x + axis.x * u, y: origin.y + axis.y * u)
    }
}

/// Follows one runner through frames that may show several people: starts with the person nearest
/// the start marker and then takes the nearest detection to the last known position each frame.
public enum PersonTracker {
    /// `frames[i]`: torso points found in frame i. `maxStep`: pixels the runner can move per frame.
    public static func track(_ frames: [[ImagePoint]], near start: ImagePoint, maxStep: Double) -> [ImagePoint?] {
        var result = [ImagePoint?](repeating: nil, count: frames.count)
        var last: (point: ImagePoint, frame: Int)?
        for (i, candidates) in frames.enumerated() where !candidates.isEmpty {
            if let previous = last {
                let reach = maxStep * Double(i - previous.frame)
                guard let best = candidates.min(by: { $0.distance(to: previous.point) < $1.distance(to: previous.point) }),
                      best.distance(to: previous.point) <= reach else { continue }
                result[i] = best
                last = (best, i)
            } else if let best = candidates.min(by: { $0.distance(to: start) < $1.distance(to: start) }) {
                result[i] = best
                last = (best, i)
            }
        }
        return result
    }

    /// Follows the runner the motion search found. `expected[i]` is where their torso should be in
    /// frame i and `running[i]` whether that frame lies in the run. The track is seeded where a
    /// person in `seedFrames` (far down the lane) is nearest the expectation, and then follows that
    /// person frame by frame both ways: someone standing near the start is never picked up, and outside
    /// the run nobody is taken who is not the continuation of the runner.
    public static func follow(_ frames: [[ImagePoint]], expected: [ImagePoint], running: [Bool], seedFrames: Range<Int>,
                              reach: Double, maxStep: Double) -> [ImagePoint?] {
        var result = [ImagePoint?](repeating: nil, count: frames.count)
        guard expected.count == frames.count, running.count == frames.count else { return result }
        var seed: (frame: Int, point: ImagePoint, off: Double)?
        for i in seedFrames.clamped(to: 0..<frames.count) {
            for candidate in frames[i] {
                let off = candidate.distance(to: expected[i])
                if off <= reach, off < (seed?.off ?? .infinity) { seed = (i, candidate, off) }
            }
        }
        guard let seed else { return result }
        result[seed.frame] = seed.point
        for direction in [1, -1] {
            var last = (point: seed.point, frame: seed.frame)
            // Pixels per frame: the runner passing somebody is told apart by where they are heading.
            var velocity = (x: 0.0, y: 0.0)
            var i = seed.frame + direction
            while i >= 0, i < frames.count {
                let gap = Double(abs(i - last.frame))
                // Outside the run the runner stands or walks: no jump to somebody a step away, however
                // long they were unseen.
                let step = running[i] ? maxStep * gap : min(maxStep * gap, reach / 3)
                let ahead = ImagePoint(x: last.point.x + velocity.x * gap, y: last.point.y + velocity.y * gap)
                var best = frames[i].min { $0.distance(to: ahead) < $1.distance(to: ahead) }
                if let found = best, found.distance(to: last.point) > step { best = nil }
                if best == nil, running[i] {
                    best = frames[i].filter { $0.distance(to: expected[i]) <= reach }
                        .min { $0.distance(to: expected[i]) < $1.distance(to: expected[i]) }
                }
                if let best {
                    result[i] = best
                    velocity = (x: (velocity.x + (best.x - last.point.x) / gap) / 2,
                                y: (velocity.y + (best.y - last.point.y) / gap) / 2)
                    last = (best, i)
                }
                i += direction
            }
        }
        return result
    }
}

/// Time base of a per-frame series: frame `i` is at `firstTime + i / fps` video seconds, or at the
/// frame's own presentation time when the clock has them.
public struct FrameClock: Sendable, Equatable {
    public var fps: Double
    public var firstTime: Double
    /// The frames' video times, ascending. A frame the camera dropped leaves a gap here, which a
    /// fixed rate would turn into a time error for every later frame.
    public var times: [Double]?

    public init(fps: Double, firstTime: Double = 0) {
        self.fps = fps
        self.firstTime = firstTime
    }

    /// From the frames' presentation times; the rate becomes their mean rate. `fps`, the nominal
    /// rate, is used instead when the times are too few or out of order.
    public init(times: [Double], fps: Double) {
        firstTime = times.first ?? 0
        let ascending = times.count >= 2 && zip(times, times.dropFirst()).allSatisfy { $1 > $0 }
        self.times = ascending ? times : nil
        if ascending, let last = times.last {
            self.fps = Double(times.count - 1) / (last - firstTime)
        } else {
            self.fps = fps
        }
    }

    /// Video seconds at a (fractional) frame index, interpolated between the frames' times.
    public func time(_ frame: Double) -> Double {
        guard let times, let last = times.last else { return firstTime + frame / fps }
        if frame <= 0 { return firstTime + frame / fps }
        let end = Double(times.count - 1)
        if frame >= end { return last + (frame - end) / fps }
        let i = Int(frame.rounded(.down))
        return times[i] + (times[i + 1] - times[i]) * (frame - Double(i))
    }

    /// The last frame at or before `time`; 0 before the first frame.
    public func frame(atOrBefore time: Double) -> Int {
        guard let times else { return max(0, Int(((time - firstTime) * fps).rounded(.down))) }
        var low = 0, high = times.count - 1
        guard time >= times[0] else { return 0 }
        while low < high {
            let mid = (low + high + 1) / 2
            if times[mid] <= time { low = mid } else { high = mid - 1 }
        }
        return low
    }
}

public enum SprintDetector {
    /// Metres the torso must have moved before it counts as running; then the start is searched back.
    static let surelyMoving = 0.3
    /// Floor of the "still standing" band, metres [Inferred: about 2 px at 64 px/m, above keypoint jitter].
    static let stillFloor = 0.03
    static let stillNoiseFactor = 4.0
    /// Where the runner stood is taken from this window before the sure movement, seconds; it ends
    /// early enough that a lean back before the start is not part of it. The player stands still 2 s.
    static let baseFrom = 1.0
    static let baseTo = 0.6

    /// The coarse pass: the time span from the runner leaving the start area to passing the last
    /// marker, so the slow full-rate pass covers only that. `positions` in metres.
    /// The run ends the first time the torso reaches `endMeters`; it began the last time before that
    /// (within 8 s) that the torso was near `startMeters`, so walking to the start does not count.
    public static func runWindow(positions: [Double?], clock: FrameClock, from startMeters: Double, to endMeters: Double)
        -> ClosedRange<Double>? {
        guard let end = positions.firstIndex(where: { ($0 ?? -.infinity) >= endMeters }) else { return nil }
        let earliest = max(0, end - Int(8 * clock.fps))
        guard end > earliest,
              let start = positions[earliest..<end].lastIndex(where: { ($0 ?? .infinity) <= startMeters + 1 }) else { return nil }
        return clock.time(Double(start))...clock.time(Double(end))
    }

    /// The first movement. The torso's displacement from where it stood still is found once it is
    /// surely running (0.3 m), then traced back to where it left the still band. Forward from rest the
    /// displacement grows about with the square of time, so the band is left late; √displacement is
    /// close to a straight line in time and its zero is taken as the start, at most 0.3 s before the
    /// band was left. A lean back before going forward is a first movement too: then the band exit
    /// itself is the start [Inferred; the error source Stockdale et al. 2025 name for video starts].
    public static func movementOnset(positions: [Double?], clock: FrameClock) -> Double? {
        let p = SeriesTools.median3(SeriesTools.fillGaps(positions, maxGap: max(2, Int(0.04 * clock.fps))))
        let fromFrames = Int(baseFrom * clock.fps), toFrames = Int(baseTo * clock.fps)
        guard let firstSeen = p.firstIndex(where: { $0 != nil }) else { return nil }
        func baseWindow(_ i: Int) -> [Double] { p[max(firstSeen, i - fromFrames)..<(i - toFrames + 1)].compactMap { $0 } }
        var sure: Int?
        for i in (firstSeen + toFrames)..<max(firstSeen + toFrames, p.count) {
            let window = baseWindow(i)
            guard window.count >= (fromFrames - toFrames) / 2, let base = Stats.median(window), let v = p[i] else { continue }
            if abs(v - base) >= surelyMoving {
                sure = i
                break
            }
        }
        guard let sure else { return nil }
        let baseValues = baseWindow(sure)
        guard let base = Stats.median(baseValues) else { return nil }
        let band = max(stillFloor, stillNoiseFactor * Stats.robustSpread(baseValues))
        var j = sure
        while j > firstSeen, let v = p[j - 1], abs(v - base) > band { j -= 1 }
        // A lean back in the half second before: its own band exit is the start.
        let leanWindow = max(firstSeen, j - Int(0.5 * clock.fps))..<j
        if let back = leanWindow.first(where: { (p[$0] ?? base) < base - band }) {
            j = back
            while j > firstSeen, let v = p[j - 1], abs(v - base) > band { j -= 1 }
        }
        // Frame j is the first out of the band; the band edge is crossed between j-1 and j.
        guard j > firstSeen, let inside = p[j - 1], let outside = p[j] else { return clock.time(Double(j)) }
        let fraction = (band - abs(inside - base)) / max(1e-9, abs(outside - base) - abs(inside - base))
        let exit = clock.time(Double(j - 1) + min(max(fraction, 0), 1))
        guard outside > base else { return exit }
        let rising = (j...sure).compactMap { i in p[i].map { (x: clock.time(Double(i)), y: max(0, $0 - base).squareRoot()) } }
        guard rising.count >= 4, let line = LineFit.leastSquares(rising), line.slope > 0 else { return exit }
        let zero = -line.intercept / line.slope
        return min(exit, max(zero, exit - 0.3))
    }

    /// Where to open the clap scrubber: the frame before `before` where the wrists were closest.
    public static func clapCandidate(wristGaps: [Double?], times: [Double], before: Double) -> Double? {
        zip(wristGaps, times).filter { $0.1 < before }.compactMap { gap, time in gap.map { (gap: $0, time: time) } }
            .min { $0.gap < $1.gap }?.time
    }

    /// The clap scrubber's window, `span` seconds either side of the candidate (3 s before the run
    /// without one) and cut at the movie's start, and the candidate's frame in it, where it opens.
    public static func clapScrubber(candidate: Double?, videoStart: Double?, span: Double, fps: Double) -> (start: Double, frame: Int) {
        let centre = candidate ?? (videoStart ?? 2) - 3
        let start = max(0, centre - span)
        return (start, max(0, Int(((centre - start) * fps).rounded())))
    }

    /// The tracked torso in metres along the lane.
    public static func positions(_ track: [ImagePoint?], lane: LaneMapping) -> [Double?] {
        track.map { $0.map(lane.meters) }
    }

    /// The moment the torso crosses each marker line after `start`, interpolated between frames.
    /// A crossing counts only when the torso stays past the line for 0.1 s (no keypoint jitter).
    public static func crossings(positions: [Double?], clock: FrameClock, markers: [Double], after start: Double?) -> [Double?] {
        let p = SeriesTools.median3(SeriesTools.fillGaps(positions, maxGap: max(2, Int(0.1 * clock.fps))))
        let hold = max(1, Int(0.1 * clock.fps))
        let firstFrame = start.map { clock.frame(atOrBefore: $0) } ?? 0
        return markers.map { marker in
            guard firstFrame + 1 < p.count else { return nil }
            for i in (firstFrame + 1)..<p.count {
                guard let before = p[i - 1], let now = p[i], before < marker, now >= marker else { continue }
                let stays = p[i..<min(p.count, i + hold)].allSatisfy { ($0 ?? marker) >= marker - 0.2 }
                guard stays else { continue }
                let fraction = (marker - before) / max(1e-9, now - before)
                let time = clock.time(Double(i - 1) + fraction)
                if let start, time <= start { continue }
                return time
            }
            return nil
        }
    }
}

/// Where the phone stands for the sprint.
public enum SprintPlacement {
    /// The view must span the markers plus 10 % [Inferred margin].
    static let margin = 1.1

    public static func span(_ setup: SprintSetup) -> Double {
        switch setup {
        case .wholeRun: SprintTest.lengthMeters
        case .finishZone: 10
        }
    }

    /// Metres between the phone and the running line so the picture's width covers the setup's
    /// markers, from the camera's horizontal field of view; rounded up to half metres.
    public static func distance(fieldOfViewDegrees fov: Double, setup: SprintSetup) -> Double? {
        guard fov > 1, fov < 179 else { return nil }
        let half = fov / 2 * .pi / 180
        let meters = span(setup) * margin / 2 / tan(half)
        return (meters * 2).rounded(.up) / 2
    }

    /// The marker the phone stands level with.
    public static func standAt(_ setup: SprintSetup) -> Double {
        switch setup {
        case .wholeRun: SprintTest.lengthMeters / 2
        case .finishZone: SprintTest.lengthMeters - 5
        }
    }
}

// MARK: Results

public struct SprintSplit: Sendable, Equatable {
    /// Marker distance, metres.
    public var distance: Double
    /// Seconds from the start; `nil` without a start (finish-zone camera without the watch).
    public var time: Double?
    /// The segment from the previous seen marker.
    public var fromDistance: Double
    public var segmentTime: Double
    /// m/s over the segment.
    public var segmentSpeed: Double
}

public struct SprintResult: Sendable, Equatable {
    public var splits: [SprintSplit]
    /// Seconds from the start to the 30 m line.
    public var time30: Double?
    /// m/s, the fastest segment between two markers.
    public var topSpeed: Double?
    public var topSpeedFrom: Double?
    public var topSpeedTo: Double?
    public var profile: SprintProfile?
    public var startSource: SprintStartSource?

    /// The start came from the video: a misjudged first movement inflates F0 and lowers V0
    /// (Stockdale et al. 2025, PLOS ONE 20:e0325611), so the profile is shown as approximate.
    public var profileApproximate: Bool { startSource != .watch }
}

/// Fastest plausible segment speed [Inferred: about 44 km/h, beyond any footballer].
public enum SprintChecks {
    public static let maxSpeed = 12.0
    public static let minSpeed = 2.0
    /// Below 120 fps the timing error grows (Johansen 2022: SD ±0.001 s at 240 fps, ±0.003 s at 120 fps).
    public static let minimumFPS = 100.0
}

extension SprintTest {
    /// Splits, 30 m time, top speed and, with 4+ timed splits including one at 10 m or less, the F–v profile.
    public var result: SprintResult? {
        let seen = gates.compactMap { gate in gate.time.map { (distance: gate.distance, time: $0) } }.sorted { $0.distance < $1.distance }
        guard seen.count >= 2 else { return nil }
        let start = self.start
        var splits: [SprintSplit] = []
        for (previous, gate) in zip(seen, seen.dropFirst()) {
            let segment = gate.time - previous.time
            guard segment > 0 else { return nil }
            let speed = (gate.distance - previous.distance) / segment
            guard speed <= SprintChecks.maxSpeed, speed >= SprintChecks.minSpeed else { return nil }
            splits.append(SprintSplit(distance: gate.distance, time: start.map { gate.time - $0 }, fromDistance: previous.distance,
                                      segmentTime: segment, segmentSpeed: speed))
        }
        // The segment from the start marker includes the standing start, so it never is the top speed.
        let flying = splits.filter { $0.fromDistance > 0 }
        let fastest = (flying.isEmpty ? splits : flying).max { $0.segmentSpeed < $1.segmentSpeed }
        let time30 = splits.first { abs($0.distance - Self.lengthMeters) < 0.01 }?.time
        var profile: SprintProfile?
        if let start {
            let timed = seen.filter { $0.distance > 0 }.map { (distance: $0.distance, time: $0.time - start) }
            if timed.count >= SprintModel.minimumSplits, timed.contains(where: { $0.distance <= 10 }),
               timed.allSatisfy({ $0.time > 0 }), let fit = SprintModel.fit(timed) {
                if fit.rmse <= SprintModel.maxRMSE {
                    profile = SprintModel.profile(fit, bodyMassKg: modelBodyMassKg, heightM: heightM, temperatureC: airTemperatureC)
                }
            }
        }
        return SprintResult(splits: splits, time30: time30, topSpeed: fastest?.segmentSpeed, topSpeedFrom: fastest?.fromDistance,
                            topSpeedTo: fastest?.distance, profile: profile, startSource: startSource)
    }
}

// MARK: Force–velocity profile

/// The sprint's mechanical profile from split times (Samozino et al. 2016, Scand J Med Sci Sports
/// 26:648; validated against force plates). Velocity rises as v(t) = vmax·(1 − e^(−t/τ)); the
/// horizontal force is F(v) = m·(vmax − v)/τ + k·v², where k is the air resistance; F0 = F(0),
/// V0 is where F(v) = 0, Pmax = F0·V0/4. F0 and V0 are computed in closed form as in the shorts R
/// package (Jovanović & Vescovi 2022), whose published example the tests reproduce.
public struct SprintProfile: Sendable, Equatable {
    /// m/s, the model's maximal sprint speed.
    public var vmax: Double
    /// s, the time constant.
    public var tau: Double
    public var bodyMassKg: Double
    /// N.
    public var f0: Double
    /// m/s.
    public var v0: Double
    /// W.
    public var pmax: Double
    /// Root-mean-square difference between measured and modelled split times, s.
    public var rmse: Double

    /// m/s², the acceleration at the start.
    public var maxAcceleration: Double { vmax / tau }
    public var f0PerKg: Double { f0 / bodyMassKg }
    public var pmaxPerKg: Double { pmax / bodyMassKg }
    /// Sfv = −(F0/m)/V0, N/kg per m/s: more negative is a more force-oriented profile.
    public var slopePerKg: Double { v0 > 0 ? -f0PerKg / v0 : 0 }
}

public enum SprintModel {
    /// Morin's spreadsheet: "may be done with only 4 split times (5, 10, 20, and 30m)".
    public static let minimumSplits = 4
    public static let defaultTemperatureC = 20.0
    public static let defaultPressureTorr = 760.0
    /// Seconds; split times further off the model than this mean a missed marker or a bad start [Inferred;
    /// the shorts example fits to 0.028 s].
    public static let maxRMSE = 0.06

    public struct Fit: Sendable, Equatable {
        public var vmax: Double
        public var tau: Double
        public var rmse: Double
    }

    public static func distance(at t: Double, vmax: Double, tau: Double) -> Double {
        vmax * (t + tau * exp(-t / tau) - tau)
    }

    /// Inverse of `distance(at:)` by Newton's method; the distance grows monotonically with time.
    public static func time(at d: Double, vmax: Double, tau: Double) -> Double {
        var t = d / vmax + tau
        for _ in 0..<50 {
            let f = distance(at: t, vmax: vmax, tau: tau) - d
            let v = vmax * (1 - exp(-t / tau))
            guard v > 1e-9 else { t += tau; continue }
            let step = f / v
            t = max(t - step, 1e-6)
            if abs(step) < 1e-12 { break }
        }
        return t
    }

    /// Least squares on the split times (as shorts' `model_timing_gates`), by Nelder–Mead on
    /// log(vmax) and log(τ) so both stay positive.
    public static func fit(_ splits: [(distance: Double, time: Double)]) -> Fit? {
        guard splits.count >= 2, let last = splits.max(by: { $0.distance < $1.distance }), last.time > 0 else { return nil }
        func cost(_ p: [Double]) -> Double {
            let vmax = exp(p[0]), tau = exp(p[1])
            guard vmax.isFinite, tau.isFinite, vmax < 20, tau < 5 else { return .infinity }
            return splits.reduce(0) { sum, split in
                let r = time(at: split.distance, vmax: vmax, tau: tau) - split.time
                return sum + r * r
            }
        }
        let guess = [log(last.distance / last.time * 1.2), log(1.0)]
        let best = NelderMead.minimize(cost, start: guess, step: [0.2, 0.3])
        let vmax = exp(best[0]), tau = exp(best[1])
        let sse = cost(best)
        guard sse.isFinite, vmax > 0, tau > 0 else { return nil }
        return Fit(vmax: vmax, tau: tau, rmse: (sse / Double(splits.count)).squareRoot())
    }

    /// k in F = k·v²: ½·ρ·Af·Cd with the frontal area from height and mass and Cd = 0.9
    /// (constants as in Samozino 2016 and shorts' `get_air_resistance`).
    public static func airResistance(bodyMassKg: Double, heightM: Double, temperatureC: Double,
                                     pressureTorr: Double = defaultPressureTorr) -> Double {
        let density = 1.293 * (pressureTorr / 760) * (273 / (273 + temperatureC))
        let frontalArea = 0.2025 * pow(heightM, 0.725) * pow(bodyMassKg, 0.425) * 0.266
        return 0.5 * density * frontalArea * 0.9
    }

    public static func profile(_ fit: Fit, bodyMassKg: Double, heightM: Double, temperatureC: Double,
                               pressureTorr: Double = defaultPressureTorr) -> SprintProfile {
        let m = bodyMassKg
        let k = airResistance(bodyMassKg: m, heightM: heightM, temperatureC: temperatureC, pressureTorr: pressureTorr)
        let f0 = m * fit.vmax / fit.tau
        // k·v² − (m/τ)·v + m·vmax/τ = 0; the smaller root is where the runner can no longer push.
        let b = m / fit.tau
        let discriminant = b * b - 4 * k * f0
        let v0 = k > 0 && discriminant >= 0 ? (b - discriminant.squareRoot()) / (2 * k) : fit.vmax
        return SprintProfile(vmax: fit.vmax, tau: fit.tau, bodyMassKg: m, f0: f0, v0: v0, pmax: f0 * v0 / 4, rmse: fit.rmse)
    }
}

enum NelderMead {
    static func minimize(_ f: ([Double]) -> Double, start: [Double], step: [Double], iterations: Int = 2000,
                         tolerance: Double = 1e-14) -> [Double] {
        let n = start.count
        var simplex = [start]
        for i in 0..<n {
            var p = start
            p[i] += step[i]
            simplex.append(p)
        }
        var values = simplex.map(f)
        for _ in 0..<iterations {
            let order = values.indices.sorted { values[$0] < values[$1] }
            simplex = order.map { simplex[$0] }
            values = order.map { values[$0] }
            if abs(values[n] - values[0]) <= tolerance * (abs(values[0]) + tolerance) { break }
            var centroid = [Double](repeating: 0, count: n)
            for p in simplex.dropLast() { for i in 0..<n { centroid[i] += p[i] / Double(n) } }
            func along(_ t: Double) -> [Double] { (0..<n).map { centroid[$0] + t * (simplex[n][$0] - centroid[$0]) } }
            let reflected = along(-1), fr = f(reflected)
            if fr < values[0] {
                let expanded = along(-2), fe = f(expanded)
                if fe < fr { simplex[n] = expanded; values[n] = fe } else { simplex[n] = reflected; values[n] = fr }
            } else if fr < values[n - 1] {
                simplex[n] = reflected
                values[n] = fr
            } else {
                let contracted = fr < values[n] ? along(-0.5) : along(0.5)
                let fc = f(contracted)
                if fc < min(fr, values[n]) {
                    simplex[n] = contracted
                    values[n] = fc
                } else {
                    for k in 1...n {
                        simplex[k] = (0..<n).map { simplex[0][$0] + 0.5 * (simplex[k][$0] - simplex[0][$0]) }
                        values[k] = f(simplex[k])
                    }
                }
            }
        }
        return simplex[values.indices.min { values[$0] < values[$1] } ?? 0]
    }
}

// MARK: Trend

public struct SprintComparison: Sendable, Equatable {
    /// 30 m time, s (lower is better).
    public var latestTime: Double?
    public var baselineTime: Double?
    public var timeChangePercent: Double?
    public var timeVerdict: VideoTrendVerdict?
    /// Top speed, m/s.
    public var latestSpeed: Double?
    public var baselineSpeed: Double?
    public var speedChangePercent: Double?
    public var speedVerdict: VideoTrendVerdict?
    public var baselineTests: Int
    public var days: Int
}

/// Sprint trends against typical error (Haugen & Buchheit 2016, Sports Med 46:641, Table 2):
/// typical error 1.9 % for 20 m and 0.7 % for 40 m with photocells (30 m not listed; we take the
/// 20 m value) and 2.9 % for maximal sprint speed; smallest worthwhile change about 1 % for 10–40 m
/// and maximal speed. Automatic video timing adds about 0.03 s (Yamaki 2025, preprint), roughly
/// 0.7 % of a 30 m time, so the 30 m typical error is taken as 2.0 % [Inferred]. Only tests with the
/// same setup, marker spacing and kind of start are compared.
public enum SprintTrend {
    public static let timeTypicalErrorPercent = 2.0
    public static let speedTypicalErrorPercent = 2.9
    public static let smallestChangePercent = 1.0

    public static func compare(_ tests: [SprintTest], calendar: Calendar = Calendar(identifier: .gregorian)) -> SprintComparison? {
        let sorted = tests.sorted { $0.date < $1.date }
        guard let latest = sorted.last, let latestResult = latest.result else { return nil }
        let same = sorted.dropLast().filter {
            $0.setup == latest.setup && $0.spacing == latest.spacing && $0.startSource == latest.startSource
                && JumpTrend.days(from: $0.date, to: latest.date, calendar: calendar) <= JumpTrend.windowDays
        }.suffix(JumpTrend.baselineTests)
        let results = same.compactMap(\.result)
        guard let oldest = same.first, !results.isEmpty else { return nil }
        func mean(_ values: [Double]) -> Double? { values.isEmpty ? nil : values.reduce(0, +) / Double(values.count) }
        let baselineTime = mean(results.compactMap(\.time30))
        let baselineSpeed = mean(results.compactMap(\.topSpeed))
        var comparison = SprintComparison(latestTime: latestResult.time30, baselineTime: baselineTime, latestSpeed: latestResult.topSpeed,
                                          baselineSpeed: baselineSpeed, baselineTests: results.count,
                                          days: JumpTrend.days(from: oldest.date, to: latest.date, calendar: calendar))
        if let now = latestResult.time30, let before = baselineTime, before > 0 {
            let change = (now - before) / before * 100
            let probable = max(timeTypicalErrorPercent, smallestChangePercent)
            comparison.timeChangePercent = change
            comparison.timeVerdict = JumpTrend.verdict(changePercent: change, higherIsBetter: false, probable: probable, clear: 2 * probable)
        }
        if let now = latestResult.topSpeed, let before = baselineSpeed, before > 0 {
            let change = (now - before) / before * 100
            let probable = max(speedTypicalErrorPercent, smallestChangePercent)
            comparison.speedChangePercent = change
            comparison.speedVerdict = JumpTrend.verdict(changePercent: change, probable: probable, clear: 2 * probable)
        }
        guard comparison.timeVerdict != nil || comparison.speedVerdict != nil else { return nil }
        return comparison
    }
}
