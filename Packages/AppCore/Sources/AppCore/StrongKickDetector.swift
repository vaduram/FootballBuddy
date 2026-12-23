import Foundation

/// Finds strong kicks (long passes and shots, not told apart) in the wrist's raw acceleration, streaming and in constant memory.
/// Short passes look like running at the wrist and are not counted. The thresholds come from one player's recordings and were
/// chosen on the same data: method, evidence and limits in docs/KICKS.md.
public struct StrongKickDetector: Sendable {
    public static let minPeakG = 5.5
    /// Above it the peak is a knock or a clap.
    public static let maxPeakG = 15.0
    /// The peak against the median of the other peaks around it.
    public static let minProminence = 1.8
    /// The jolt is the rms of the change from one 800 Hz sample to the next, g.
    public static let joltRange = 0.12...0.65
    public static let maxBusyPeaks = 5

    /// Envelope steps of 10 ms; every distance below is in them.
    private static let binsPerSecond = 100.0
    private static let peakFloorG = 2.0
    private static let busyPeakG = 3.0
    private static let peakGap = 35
    private static let neighbourhood = 300
    private static let joltReach = 8
    /// Beyond the neighbourhood, so a peak at its edge is already thinned by its own larger neighbours.
    private static let margin = 50
    private static let mergeSeconds = 1.0
    private static let ringSize = 1024

    private typealias Vector = (x: Double, y: Double, z: Double)

    /// Samples between the two ends of a jolt difference: about 1.25 ms, as at 800 Hz.
    private let lag: Int
    private var history: [Vector]
    private var historyCount = 0
    private var origin: Double?
    private var bin = 0
    private var binPeakSquared = 0.0
    private var binChange = 0.0
    private var binChanges = 0
    private var magnitude = [Double](repeating: 0, count: ringSize)
    private var jolt = [Double](repeating: 0, count: ringSize)
    private var judged = 0
    private var pending: (time: Double, g: Double)?
    private var maxima: [Int] = []
    private var peaks: [Int] = []
    private var around: [Double] = []

    public init(sampleRate: Double = 800) {
        lag = max(1, Int((sampleRate / 800).rounded()))
        history = Array(repeating: (0, 0, 0), count: lag)
    }

    /// Feeds one sample, in time order, in g. Returns the kicks decided by it, about 4–5 s after they happened.
    public mutating func add(time: Double, x: Double, y: Double, z: Double) -> [Double] {
        var found: [Double] = []
        // A hole longer than what is looked at around a peak: both sides are judged on their own.
        if let origin, (time - origin) * Self.binsPerSecond - Double(bin) > Double(Self.neighbourhood * 2) {
            found = finish()
        }
        let start = origin ?? time
        origin = start
        let index = Int((time - start) * Self.binsPerSecond)
        while bin < index {
            closeBin()
            judge(upTo: bin - Self.neighbourhood - Self.margin, into: &found)
            bin += 1
        }
        binPeakSquared = max(binPeakSquared, x * x + y * y + z * z)
        let slot = historyCount % lag
        if historyCount >= lag {
            let before = history[slot]
            let (dx, dy, dz) = (x - before.x, y - before.y, z - before.z)
            binChange += dx * dx + dy * dy + dz * dz
            binChanges += 1
        }
        history[slot] = (x, y, z)
        historyCount += 1
        return found
    }

    /// The kicks still waiting at the end of the stream. The detector is then ready for a new one.
    public mutating func finish() -> [Double] {
        var found: [Double] = []
        if origin != nil {
            closeBin()
            // The last step has no neighbour after it, so it is never a peak.
            judge(upTo: bin - 1, into: &found)
            if let pending { found.append(pending.time) }
        }
        origin = nil
        pending = nil
        historyCount = 0
        bin = 0
        judged = 0
        return found
    }

    /// The kicks of a whole recording.
    public static func kicks(in samples: [(time: Double, x: Double, y: Double, z: Double)], sampleRate: Double = 800) -> [Double] {
        var detector = StrongKickDetector(sampleRate: sampleRate)
        var found: [Double] = []
        for s in samples { found += detector.add(time: s.time, x: s.x, y: s.y, z: s.z) }
        return found + detector.finish()
    }

    private mutating func closeBin() {
        magnitude[bin % Self.ringSize] = binPeakSquared.squareRoot()
        jolt[bin % Self.ringSize] = (binChange / Double(max(1, binChanges))).squareRoot()
        binPeakSquared = 0
        binChange = 0
        binChanges = 0
    }

    private func g(_ i: Int) -> Double { magnitude[i % Self.ringSize] }

    private func isMaximum(_ i: Int) -> Bool {
        g(i) >= Self.peakFloorG && g(i) >= g(i - 1) && g(i) >= g(i + 1)
    }

    /// Judges every step up to `last`; `bin` is the newest closed one.
    private mutating func judge(upTo last: Int, into found: inout [Double]) {
        while judged < last {
            judged += 1
            let time = (origin ?? 0) + Double(judged) / Self.binsPerSecond
            if let pending, time - pending.time >= Self.mergeSeconds {
                found.append(pending.time)
                self.pending = nil
            }
            guard judged < bin, g(judged) >= Self.minPeakG, g(judged) <= Self.maxPeakG, isMaximum(judged), isKick(judged) else { continue }
            if let pending {
                // Closer than `mergeSeconds`, else it left above.
                if g(judged) > pending.g { self.pending = (time, g(judged)) }
            } else {
                pending = (time, g(judged))
            }
        }
    }

    private mutating func isKick(_ i: Int) -> Bool {
        let joltNear = (max(0, i - Self.joltReach)...min(bin, i + Self.joltReach)).reduce(0) { max($0, jolt[$1 % Self.ringSize]) }
        guard Self.joltRange.contains(joltNear) else { return false }

        // Peaks at least `peakGap` apart, the largest first.
        maxima.removeAll(keepingCapacity: true)
        let reach = Self.neighbourhood + Self.margin
        for j in max(1, i - reach)...min(bin - 1, i + reach) where isMaximum(j) { maxima.append(j) }
        // A second reference, never written: the closure may not read `self` while `maxima` is sorted in place.
        let values = magnitude
        maxima.sort {
            let (a, b) = (values[$0 % Self.ringSize], values[$1 % Self.ringSize])
            return a != b ? a > b : $0 < $1
        }
        peaks.removeAll(keepingCapacity: true)
        for j in maxima where peaks.allSatisfy({ abs($0 - j) >= Self.peakGap }) { peaks.append(j) }
        guard peaks.contains(i) else { return false }

        around.removeAll(keepingCapacity: true)
        for j in peaks where j != i && abs(j - i) <= Self.neighbourhood { around.append(g(j)) }
        around.sort()
        let usual = around.isEmpty ? Self.peakFloorG : around[around.count / 2]
        return g(i) >= Self.minProminence * usual && around.filter { $0 >= Self.busyPeakG }.count <= Self.maxBusyPeaks
    }
}
