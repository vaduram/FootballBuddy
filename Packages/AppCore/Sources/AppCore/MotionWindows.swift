import Foundation

/// A short burst of high-rate accelerometer data around a possible kick, kept to label and
/// train kick detection later. Storing every sample of a match would be 13–23 MB even
/// compressed (docs/research/STORAGE_TRANSFER_BATTERY.md); windows keep it near 1 MB.
public struct MotionWindow: Codable, Sendable, Hashable {
    /// Session time of the first sample, seconds.
    public var start: Double
    public var sampleRate: Double
    /// x, y, z per sample as Int16 at `scale` g per unit, delta + varint encoded.
    public var samples: Data
    public var count: Int

    /// ±16 g in Int16.
    public static let scale = 16.0 / 32767.0

    public init(start: Double, sampleRate: Double, accelerations: [(x: Double, y: Double, z: Double)]) {
        self.start = start
        self.sampleRate = sampleRate
        count = accelerations.count
        var w = ByteWriter()
        var previous: (Int64, Int64, Int64) = (0, 0, 0)
        for a in accelerations {
            let q = (Self.quantise(a.x), Self.quantise(a.y), Self.quantise(a.z))
            w.signed(q.0 - previous.0)
            w.signed(q.1 - previous.1)
            w.signed(q.2 - previous.2)
            previous = q
        }
        samples = w.data
    }

    /// Already encoded samples, e.g. read back from the journal.
    public init(start: Double, sampleRate: Double, count: Int, samples: Data) {
        self.start = start
        self.sampleRate = sampleRate
        self.count = count
        self.samples = samples
    }

    public func accelerations() throws -> [(x: Double, y: Double, z: Double)] {
        var r = ByteReader(samples)
        var current: (Int64, Int64, Int64) = (0, 0, 0)
        return try (0..<count).map { _ in
            current.0 &+= try r.signed()
            current.1 &+= try r.signed()
            current.2 &+= try r.signed()
            return (Double(current.0) * Self.scale, Double(current.1) * Self.scale, Double(current.2) * Self.scale)
        }
    }

    private static func quantise(_ g: Double) -> Int64 {
        Int64((min(max(g, -16), 16) / scale).rounded())
    }

    /// The marks this window can serve as an example of (a marked shot within `tolerance` seconds).
    public func labels(from marks: [SessionMark], tolerance: Double = 3) -> [MarkKind] {
        let end = start + Double(count) / sampleRate
        return marks.filter { $0.time >= start - tolerance && $0.time <= end + tolerance }.map(\.kind)
    }
}

/// Finds possible kicks in a stream of accelerometer samples: a spike in total acceleration,
/// then keeps one second before and after it. The threshold is an app default to collect
/// candidates generously; the classifier comes later from labelled windows.
public struct KickCandidateDetector: Sendable {
    private typealias Sample = (time: Double, a: (x: Double, y: Double, z: Double))

    public let sampleRate: Double
    public let thresholdG: Double
    public let refractory: Double
    private let half: Int
    /// The last `half` samples as a ring buffer: it runs at 800 Hz on the watch, so no
    /// per-sample shifting or copying.
    private var ring: [Sample] = []
    private var ringStart = 0
    private var isPending = false
    private var pending: [Sample] = []
    private var lastTrigger = -Double.infinity

    public init(sampleRate: Double = 800, thresholdG: Double = 3, refractory: Double = 1, windowSeconds: Double = 2) {
        self.sampleRate = sampleRate
        self.thresholdG = thresholdG
        self.refractory = refractory
        half = max(Int(sampleRate * windowSeconds / 2), 0)
        ring.reserveCapacity(half)
    }

    /// Feeds samples in time order; returns the windows completed by them.
    public mutating func add(time: Double, x: Double, y: Double, z: Double) -> MotionWindow? {
        let sample: Sample = (time: time, a: (x: x, y: y, z: z))
        if isPending {
            pending.append(sample)
            guard pending.count >= 2 * half else { return nil }
            let window = MotionWindow(start: pending[0].time, sampleRate: sampleRate, accelerations: pending.map(\.a))
            ring = Array(pending.suffix(half))
            ringStart = 0
            pending = []
            isPending = false
            return window
        }
        if ring.count < half {
            ring.append(sample)
        } else if half > 0 {
            ring[ringStart] = sample
            ringStart = (ringStart + 1) % half
        }
        let magnitude = (x * x + y * y + z * z).squareRoot()
        if magnitude >= thresholdG, time - lastTrigger >= refractory {
            lastTrigger = time
            isPending = true
            pending.reserveCapacity(2 * half)
            pending.append(contentsOf: ring[ringStart...])
            pending.append(contentsOf: ring[..<ringStart])
        }
        return nil
    }
}
