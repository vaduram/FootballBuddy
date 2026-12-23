import Foundation

/// What the player did in one kick recording: the label of the whole file.
public enum KickDrill: String, Codable, Sendable, CaseIterable, Identifiable {
    case shortPass, longPass, shot
    /// Running, turns and dribbling, so a detector learns what is not a kick.
    case noKicks

    public var id: String { rawValue }
}

/// Three minutes of one kind of kick, the wrist's motion without gaps, with the number of kicks the player counted. Made only
/// with "Collect kick data" on; no heart rate and no place. It stays on the watch and the iPhone until the player shares it or chooses a folder for it (`KickFolder.swift`).
public struct KickRecording: Codable, Sendable, Hashable, Identifiable {
    /// WatchConnectivity file metadata `type`.
    public static let transferType = "kickRecording"
    /// Design choice: 25 to 40 kicks with a pause of a few seconds between them.
    public static let seconds = 180.0
    public static let countdownSeconds = 3

    public var id: UUID
    public var drill: KickDrill
    /// Wall clock of time 0 of both streams, to find the place in a video.
    public var start: Date
    /// Seconds from `start` to the end, shorter than `seconds` when the player stopped it.
    public var duration: Double
    /// The player's own count; `nil` when it was not given.
    public var kicks: Int?
    /// "left" or "right", from the watch's settings.
    public var wrist: String?
    public var watchModel: String?
    /// Raw acceleration, 800 Hz on Series 8, Ultra and newer; `nil` on an older watch. `start` is its first sample, seconds after
    /// the recording's start; `sampleRate` is measured from the time stamps, so a lost batch shows as a lower rate.
    public var acceleration: MotionWindow?
    /// Device motion (acceleration without gravity, gravity, rotation), 200 Hz or 100 Hz on an older watch.
    public var motionStart: Double
    public var motionCount: Int
    public var motion: Data
    /// What `StrongKickDetector` found in `acceleration`, seconds after the recording's start; `nil` without 800 Hz acceleration
    /// and in files from before the detector.
    public var strongKicks: [Double]?

    public init(id: UUID = UUID(), drill: KickDrill, start: Date, duration: Double, kicks: Int?, wrist: String?, watchModel: String?,
                acceleration: [(time: Double, x: Double, y: Double, z: Double)], motion: [RepMotionSample], strongKicks: [Double]? = nil) {
        self.id = id
        self.drill = drill
        self.start = start
        self.duration = duration
        self.kicks = kicks
        self.strongKicks = strongKicks
        self.wrist = wrist
        self.watchModel = watchModel
        if let first = acceleration.first, let last = acceleration.last, last.time > first.time {
            self.acceleration = MotionWindow(start: first.time, sampleRate: Double(acceleration.count - 1) / (last.time - first.time),
                                             accelerations: acceleration.map { ($0.x, $0.y, $0.z) })
        }
        motionStart = motion.first?.time ?? 0
        motionCount = motion.count
        self.motion = RepSetRecording.encode(motion)
    }

    /// The device motion back, time counted from the recording's start.
    public func motionSamples() throws -> [RepMotionSample] {
        try RepSetRecording.decode(motion, count: motionCount).map {
            var sample = $0
            sample.time += motionStart
            return sample
        }
    }

    public var isEmpty: Bool { acceleration == nil && motionCount == 0 }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    public static func decode(_ data: Data) -> KickRecording? { try? JSONDecoder().decode(KickRecording.self, from: data) }

    /// "FootballBuddy-kick-2026-12-23-151204-shot-1a2b3c4d.json" (UTC), so files sort in the order they were made.
    public var fileName: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let d = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: start)
        func two(_ n: Int?) -> String { (n ?? 0) < 10 ? "0\(n ?? 0)" : "\(n ?? 0)" }
        return "FootballBuddy-kick-\(d.year ?? 0)-\(two(d.month))-\(two(d.day))-\(two(d.hour))\(two(d.minute))\(two(d.second))"
            + "-\(drill.rawValue)-\(id.uuidString.prefix(8)).json"
    }
}
