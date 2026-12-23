import Foundation

/// The wrist motion of one counted set with the count the player confirmed, kept only while "Help improve rep
/// counting" is on (off by default). It labels real sets for tuning `RepCounter` later; it stays on the watch and
/// the iPhone and leaves them only when the player shares the recordings himself (GYM.md §4.6, §4.7).
public struct RepSetRecording: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var date: Date
    /// `Exercise` raw value today; the gym catalogue's id later.
    public var exercise: String
    public var profile: RepProfileID
    public var profileVersion: Int
    public var counted: Int
    /// What the player confirmed with the crown: the label.
    public var confirmed: Int
    /// False when the player went on without confirming: `confirmed` is then only the counted number.
    public var playerConfirmed = true
    public var target: Int?
    /// Both sides of a one-sided set in one block.
    public var bothSides: Bool
    /// "left" or "right", from the watch's settings.
    public var wrist: String?
    public var sampleCount: Int
    /// Time, userAcceleration, gravity and rotationRate per sample, delta and varint encoded.
    public var samples: Data

    /// Quantisation: 0.1 ms, 0.0001 g, 0.001 rad/s.
    static let timeStep = 0.0001
    static let gStep = 0.0001
    static let radStep = 0.001

    public init(id: UUID = UUID(), date: Date, exercise: String, profile: RepProfile, counted: Int, confirmed: Int,
                target: Int?, bothSides: Bool, wrist: String?, motion: [RepMotionSample]) {
        self.id = id
        self.date = date
        self.exercise = exercise
        self.profile = profile.id
        profileVersion = profile.version
        self.counted = counted
        self.confirmed = confirmed
        self.target = target
        self.bothSides = bothSides
        self.wrist = wrist
        sampleCount = motion.count
        samples = Self.encode(motion)
    }

    static func encode(_ motion: [RepMotionSample]) -> Data {
        var w = ByteWriter()
        var previous = [Int64](repeating: 0, count: 10)
        let start = motion.first?.time ?? 0
        for s in motion {
            let q: [Int64] = [
                quantise(s.time - start, timeStep),
                quantise(s.acceleration.x, gStep), quantise(s.acceleration.y, gStep),
                quantise(s.acceleration.z, gStep),
                quantise(s.gravity.x, gStep), quantise(s.gravity.y, gStep), quantise(s.gravity.z, gStep),
                quantise(s.rotationRate.x, radStep), quantise(s.rotationRate.y, radStep),
                quantise(s.rotationRate.z, radStep),
            ]
            for i in 0..<10 { w.signed(q[i] &- previous[i]) }
            previous = q
        }
        return w.data
    }

    private static func quantise(_ value: Double, _ step: Double) -> Int64 {
        guard value.isFinite else { return 0 }
        return Int64((min(max(value, -1e6), 1e6) / step).rounded())
    }

    /// The samples back, time counted from the first one.
    public func motion() throws -> [RepMotionSample] { try Self.decode(samples, count: sampleCount) }

    static func decode(_ samples: Data, count: Int) throws -> [RepMotionSample] {
        var r = ByteReader(samples)
        var current = [Int64](repeating: 0, count: 10)
        return try (0..<count).map { _ in
            for i in 0..<10 { current[i] &+= try r.signed() }
            let v = current.map(Double.init)
            return RepMotionSample(time: v[0] * timeStep,
                                   acceleration: MotionVector(v[1] * gStep, v[2] * gStep, v[3] * gStep),
                                   gravity: MotionVector(v[4] * gStep, v[5] * gStep, v[6] * gStep),
                                   rotationRate: MotionVector(v[7] * radStep, v[8] * radStep, v[9] * radStep))
        }
    }
}

/// The recorded sets of one guided workout: one file from the watch to the phone.
public struct RepRecordingBatch: Codable, Sendable, Hashable {
    /// WatchConnectivity file metadata `type`.
    public static let transferType = "repSets"
    /// A set longer than this is not kept (at 50 Hz: 15 000 samples, about 0.3 MB in memory).
    public static let maxSetSeconds = 300.0

    public var planID: UUID
    public var workout: String
    public var created: Date
    public var sets: [RepSetRecording]

    public init(planID: UUID, workout: String, created: Date, sets: [RepSetRecording]) {
        self.planID = planID
        self.workout = workout
        self.created = created
        self.sets = sets
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    public static func decode(_ data: Data) -> RepRecordingBatch? { try? JSONDecoder().decode(RepRecordingBatch.self, from: data) }

    /// "FootballBuddy-reps-2026-11-30-1a2b3c4d.json": shared next to the session recordings.
    public var fileName: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let d = calendar.dateComponents([.year, .month, .day], from: created)
        let padded = { (n: Int?, width: Int) in
            let s = String(n ?? 0)
            return String(repeating: "0", count: max(0, width - s.count)) + s
        }
        let day = "\(padded(d.year, 4))-\(padded(d.month, 2))-\(padded(d.day, 2))"
        return "FootballBuddy-reps-\(day)-\(planID.uuidString.prefix(8)).json"
    }
}
