import Foundation

/// Jump height from flight time, the My Jump method: h = g·t²/8 (Balsalobre-Fernández et al. 2015,
/// J Sports Sci 33:1574; against a force plate ICC 0.997, bias 1.1 ± 0.5 cm, 20 active men).
/// It assumes the jumper lands in the take-off posture: hands on hips, legs straight in the air.
public enum JumpMath {
    public static let gravity = 9.81
    /// 0.2 s ≈ 5 cm and 0.9 s ≈ 99 cm; outside that a wrong frame was picked [Inferred].
    public static let plausibleFlight: ClosedRange<Double> = 0.2...0.9

    public static func heightMeters(flightTime t: Double) -> Double {
        gravity * t * t / 8
    }

    public static func heightCm(flightTime t: Double) -> Double {
        heightMeters(flightTime: t) * 100
    }

    /// dh/dt = g·t/4: what one frame of error on either end changes, in cm.
    public static func cmPerFrame(flightTime t: Double, fps: Double) -> Double {
        guard fps > 0 else { return 0 }
        return gravity * t / 4 / fps * 100
    }
}

/// Where the detector put take-off and landing in one clip.
public struct JumpDetection: Sendable, Equatable {
    /// First frame in the air.
    public var takeOffFrame: Int
    /// First frame back on the ground.
    public var landingFrame: Int
    /// Height units per metre, from the flight parabola's curvature (it falls with g).
    public var scale: Double
    /// The leg length the scale implies is not a straight leg: the player bent the legs in the air,
    /// which lengthens the flight time and inflates the height.
    public var legsBent: Bool

    public var flightFrames: Int { landingFrame - takeOffFrame }

    /// Where the review scrubber's two marks start: the detected frames, or both on one frame a third
    /// into the clip when nothing was found. Then the height reads 0 and the jump cannot be kept until
    /// the player sets both frames; two default frames apart would show a made-up height that looks real.
    public static func reviewMarks(_ detection: JumpDetection?, frameCount: Int) -> (takeOff: Int, landing: Int) {
        guard let detection else {
            let frame = max(0, frameCount / 3)
            return (frame, frame)
        }
        return (detection.takeOffFrame, detection.landingFrame)
    }
}

/// One person Vision found in a jump frame.
public struct JumpBody: Sendable, Equatable {
    public var hips: ImagePoint?
    public var ankles: ImagePoint?

    public init(hips: ImagePoint?, ankles: ImagePoint?) {
        self.hips = hips
        self.ankles = ankles
    }
}

/// Finds take-off and landing from the ankle's height in each frame (Vision body pose, the ankle
/// midpoint projected on the body's up axis).
///
/// In the air the ankle follows a parabola; at take-off its upward speed stops rising and at landing
/// its downward speed stops growing. Each moment is where the straight line through the flight
/// velocities meets the line through the push-off (or landing) velocities. Fitting lines through
/// samples away from the kink keeps the smoothing from shifting the moment [Inferred; the player
/// confirms or moves both frames with the scrubber, as in My Jump].
public enum JumpFlightDetector {
    /// Fraction of the jump above ground level that is surely in the air.
    static let flightCore = 0.6
    /// The band of push-off and landing speeds the side lines are fitted through.
    static let bandLow = 0.3
    static let bandHigh = 0.7
    /// A straight leg (hip to ankle) is about 0.7–1.0 m; outside this the legs were bent [Inferred].
    static let legMeters: ClosedRange<Double> = 0.6...1.2

    /// `heights[i]`: ankle height in frame i (any unit, larger is higher); `nil` where no pose was found.
    /// `legLength`: hip-to-ankle distance in the same unit while standing, for the bent-legs check.
    public static func detect(heights: [Double?], fps: Double, legLength: Double? = nil) -> JumpDetection? {
        guard fps > 0, heights.count >= Int(0.5 * fps) else { return nil }
        let y = SeriesTools.median3(SeriesTools.fillGaps(heights, maxGap: max(2, Int(0.02 * fps))))
        let values = y.compactMap { $0 }
        guard values.count >= Int(0.5 * fps),
              let ground = Stats.percentile(values, 0.25),
              let peak = y.indices.filter({ y[$0] != nil }).max(by: { y[$0]! < y[$1]! }),
              let apex = y[peak] else { return nil }
        let jump = apex - ground
        let steps = zip(values, values.dropFirst()).map { $1 - $0 }
        let noise = Stats.robustSpread(steps) / 2.0.squareRoot()
        guard jump > 0, jump > 8 * noise else { return nil }

        // The surely-airborne part around the apex, and the parabola through it.
        var first = peak, last = peak
        while first > 0, let v = y[first - 1], v >= ground + flightCore * jump { first -= 1 }
        while last < y.count - 1, let v = y[last + 1], v >= ground + flightCore * jump { last += 1 }
        guard last - first + 1 >= max(6, Int(0.08 * fps)),
              let parabola = Parabola.fit((first...last).compactMap { i in y[i].map { (x: Double(i - peak) / fps, y: $0) } }),
              parabola.a < 0 else { return nil }
        let flightVelocity = { (x: Double) in 2 * parabola.a * x + parabola.b }

        let h = max(1, Int((fps / 120).rounded()))
        var raw = [Double?](repeating: nil, count: y.count)
        for i in h..<max(h, y.count - h) {
            if let a = y[i - h], let b = y[i + h] { raw[i] = (b - a) * fps / Double(2 * h) }
        }
        // A short moving average: the peak of noisy velocities would sit too high and too late.
        let w = max(1, Int((fps / 60).rounded()))
        let velocity = raw.indices.map { i -> Double? in
            let window = raw[max(0, i - w)...min(raw.count - 1, i + w)].compactMap { $0 }
            return window.count > w ? window.reduce(0, +) / Double(window.count) : nil
        }
        let reach = Int(0.4 * fps)
        let x = { (i: Int) in Double(i - peak) / fps }

        // Take-off: the fastest upward ankle before the apex; the push-off band before it is measured
        // against the flight line's speed there, not the noisy peak. A clip that starts at the top of
        // the jump has no push-off in it.
        guard peak >= h else { return nil }
        let before = max(h, peak - reach)..<peak
        guard let upIndex = before.filter({ velocity[$0] != nil }).max(by: { velocity[$0]! < velocity[$1]! }) else { return nil }
        let up = flightVelocity(x(upIndex))
        guard up > 0 else { return nil }
        var push: [(x: Double, y: Double)] = []
        var i = upIndex - 1
        while i >= before.lowerBound, let v = velocity[i], v >= bandLow * up {
            if v <= bandHigh * up { push.append((x: x(i), y: v)) }
            i -= 1
        }
        let takeOffX = intersection(push, flightVelocity) ?? x(upIndex)

        // Landing: the fastest downward ankle after the apex, then the landing band after it. A clip
        // that ends at the top of the jump has no landing in it.
        let afterEnd = min(y.count - h, peak + reach)
        guard afterEnd > peak + 1 else { return nil }
        let after = (peak + 1)..<afterEnd
        guard let downIndex = after.filter({ velocity[$0] != nil }).min(by: { velocity[$0]! < velocity[$1]! }) else { return nil }
        let down = flightVelocity(x(downIndex))
        guard down < 0 else { return nil }
        var land: [(x: Double, y: Double)] = []
        i = downIndex + 1
        while i < y.count, let v = velocity[i], v <= bandLow * down {
            if v >= bandHigh * down { land.append((x: x(i), y: v)) }
            i += 1
        }
        let landingX = intersection(land, flightVelocity) ?? x(downIndex)

        let takeOff = peak + Int((takeOffX * fps).rounded(.up))
        let landing = peak + Int((landingX * fps).rounded(.up))
        guard takeOff < peak, landing > peak, landing > takeOff else { return nil }
        let scale = -2 * parabola.a / JumpMath.gravity
        var legsBent = false
        if let legLength, legLength > 0, scale > 0 {
            legsBent = !legMeters.contains(legLength / scale)
        }
        return JumpDetection(takeOffFrame: takeOff, landingFrame: landing, scale: scale, legsBent: legsBent)
    }

    /// x where the line through `points` meets the flight velocity line; `nil` without a usable line.
    private static func intersection(_ points: [(x: Double, y: Double)], _ flight: (Double) -> Double) -> Double? {
        guard points.count >= 2, let line = LineFit.leastSquares(points), line.slope > 0 else { return nil }
        // flight(x) = b + 2a·x; line(x) = c + d·x.
        let b = flight(0), slope = flight(1) - b
        guard abs(line.slope - slope) > 1e-9 else { return nil }
        return (b - line.intercept) / (line.slope - slope)
    }
}

/// From pose keypoints to the detector's input, whichever way the phone was held.
public enum JumpSeries {
    /// Ankle height along the body's up axis (from the ankles to the hips while standing) per frame,
    /// and the hip-to-ankle length for the bent-legs check. `nil` without a standing pose.
    public static func heights(ankles: [ImagePoint?], hips: [ImagePoint?]) -> (heights: [Double?], legLength: Double)? {
        let pairs = zip(ankles, hips).compactMap { a, h -> (dx: Double, dy: Double)? in
            guard let a, let h else { return nil }
            return (h.x - a.x, h.y - a.y)
        }
        guard pairs.count >= 3, let dx = Stats.median(pairs.map(\.dx)), let dy = Stats.median(pairs.map(\.dy)) else { return nil }
        let length = (dx * dx + dy * dy).squareRoot()
        guard length > 1, let leg = Stats.median(pairs.map { ($0.dx * $0.dx + $0.dy * $0.dy).squareRoot() }) else { return nil }
        let up = (x: dx / length, y: dy / length)
        return (ankles.map { $0.map { $0.x * up.x + $0.y * up.y } }, leg)
    }

    /// The jumper in each frame: the tallest person (hips to ankles) where someone first shows both,
    /// then whoever's hips are nearest the jumper's last ones, as the sprint follows its runner.
    /// Taking the person with the most joints in each frame can switch to a bystander mid-jump.
    /// `maxStep`: pixels the hips can move per frame.
    public static func jumper(_ frames: [[JumpBody]], maxStep: Double) -> [JumpBody?] {
        func height(_ body: JumpBody) -> Double? {
            guard let hips = body.hips, let ankles = body.ankles else { return nil }
            return hips.distance(to: ankles)
        }
        guard let first = frames.first(where: { $0.contains { height($0) != nil } }),
              let start = first.max(by: { (height($0) ?? -1) < (height($1) ?? -1) })?.hips else {
            return frames.map { _ in nil }
        }
        let track = PersonTracker.track(frames.map { $0.compactMap(\.hips) }, near: start, maxStep: maxStep)
        return zip(frames, track).map { bodies, hips in hips.flatMap { point in bodies.first { $0.hips == point } } }
    }
}

/// y = a·x² + b·x + c by least squares.
struct Parabola: Sendable, Equatable {
    var a: Double
    var b: Double
    var c: Double

    func value(at x: Double) -> Double { (a * x + b) * x + c }

    static func fit(_ points: [(x: Double, y: Double)]) -> Parabola? {
        guard points.count >= 3 else { return nil }
        var s = [Double](repeating: 0, count: 5)
        var t = [Double](repeating: 0, count: 3)
        for p in points {
            var power = 1.0
            for k in 0..<5 {
                s[k] += power
                if k < 3 { t[k] += power * p.y }
                power *= p.x
            }
        }
        // Normal equations for (c, b, a).
        let m = [[s[0], s[1], s[2]], [s[1], s[2], s[3]], [s[2], s[3], s[4]]]
        guard let solution = LinearSolve.solve(m, t) else { return nil }
        return Parabola(a: solution[2], b: solution[1], c: solution[0])
    }
}

enum LinearSolve {
    /// Gaussian elimination with partial pivoting; `nil` for a singular matrix.
    static func solve(_ matrix: [[Double]], _ rhs: [Double]) -> [Double]? {
        let n = rhs.count
        var a = matrix.map { $0 }
        var b = rhs
        for col in 0..<n {
            guard let pivot = (col..<n).max(by: { abs(a[$0][col]) < abs(a[$1][col]) }), abs(a[pivot][col]) > 1e-12 else { return nil }
            a.swapAt(col, pivot)
            b.swapAt(col, pivot)
            for row in (col + 1)..<n {
                let f = a[row][col] / a[col][col]
                for k in col..<n { a[row][k] -= f * a[col][k] }
                b[row] -= f * b[col]
            }
        }
        var x = [Double](repeating: 0, count: n)
        for row in stride(from: n - 1, through: 0, by: -1) {
            var sum = b[row]
            for k in (row + 1)..<n { sum -= a[row][k] * x[k] }
            x[row] = sum / a[row][row]
        }
        return x
    }
}

/// Small helpers for per-frame series with gaps.
enum SeriesTools {
    /// Linear interpolation across gaps of at most `maxGap` frames; longer gaps stay empty.
    static func fillGaps(_ values: [Double?], maxGap: Int) -> [Double?] {
        var result = values
        var lastIndex: Int?
        for (i, value) in values.enumerated() {
            guard let value else { continue }
            if let last = lastIndex, i - last > 1, i - last - 1 <= maxGap, let before = values[last] {
                for k in (last + 1)..<i {
                    result[k] = before + (value - before) * Double(k - last) / Double(i - last)
                }
            }
            lastIndex = i
        }
        return result
    }

    /// Median of each value and its two neighbours where all three exist.
    static func median3(_ values: [Double?]) -> [Double?] {
        guard values.count >= 3 else { return values }
        var result = values
        for i in 1..<(values.count - 1) {
            if let a = values[i - 1], let b = values[i], let c = values[i + 1] {
                result[i] = max(min(a, b), min(max(a, b), c))
            }
        }
        return result
    }

    /// Mean of each value and its two neighbours where all three exist.
    static func mean3(_ values: [Double?]) -> [Double?] {
        guard values.count >= 3 else { return values }
        var result = values
        for i in 1..<(values.count - 1) {
            if let a = values[i - 1], let b = values[i], let c = values[i + 1] { result[i] = (a + b + c) / 3 }
        }
        return result
    }
}

// MARK: Trend

public enum VideoTrendVerdict: String, Sendable, Equatable, CaseIterable {
    case better, probablyBetter, noClearChange, probablyWorse, worse
}

/// The latest test against the player's own earlier tests, never a single-jump "improvement".
public struct JumpComparison: Sendable, Equatable {
    public var latestCm: Double
    /// Mean of the best jumps of up to `JumpTrend.baselineTests` earlier tests.
    public var baselineCm: Double
    public var baselineTests: Int
    public var changePercent: Double
    public var days: Int
    public var verdict: VideoTrendVerdict
}

/// CMJ height varies 2.8 % between single trials (within-subject CV; Markovic et al. 2004, J Strength
/// Cond Res 18:551, 93 active men on a contact mat, 35.3 ± 4.5 cm). The smallest worthwhile change
/// as 0.2 × the between-subject SD of that study is 0.9 cm ≈ 2.5 % [Inferred, Hopkins' convention].
/// A change counts as probable beyond the larger of the two, and as clear beyond twice that: with
/// noise equal to the smallest change, 2× gives about a 76 % chance of a real change (Haugen &
/// Buchheit 2016, Sports Med 46:641, Fig. 2) [Inferred transfer to jumps].
public enum JumpTrend {
    public static let typicalErrorPercent = 2.8
    public static let smallestChangePercent = 2.5
    public static let baselineTests = 3
    public static let windowDays = 84

    public static var probablePercent: Double { max(typicalErrorPercent, smallestChangePercent) }
    public static var clearPercent: Double { 2 * probablePercent }

    public static func verdict(changePercent change: Double, higherIsBetter: Bool = true,
                               probable: Double = probablePercent, clear: Double = clearPercent) -> VideoTrendVerdict {
        let gain = higherIsBetter ? change : -change
        if gain >= clear { return .better }
        if gain >= probable { return .probablyBetter }
        if gain <= -clear { return .worse }
        if gain <= -probable { return .probablyWorse }
        return .noClearChange
    }

    public static func compare(_ tests: [JumpTest], calendar: Calendar = Calendar(identifier: .gregorian)) -> JumpComparison? {
        let scored = tests.compactMap { test in test.bestHeightCm.map { (date: test.date, cm: $0) } }.sorted { $0.date < $1.date }
        guard let latest = scored.last else { return nil }
        let earlier = scored.dropLast().filter { days(from: $0.date, to: latest.date, calendar: calendar) <= windowDays }.suffix(baselineTests)
        guard let oldest = earlier.first, !earlier.isEmpty else { return nil }
        let baseline = earlier.reduce(0) { $0 + $1.cm } / Double(earlier.count)
        guard baseline > 0 else { return nil }
        let change = (latest.cm - baseline) / baseline * 100
        return JumpComparison(latestCm: latest.cm, baselineCm: baseline, baselineTests: earlier.count, changePercent: change,
                              days: days(from: oldest.date, to: latest.date, calendar: calendar), verdict: verdict(changePercent: change))
    }

    static func days(from: Date, to: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day ?? 0
    }
}
