import Foundation

// Kick data collection: the default and the player's choice, the windows around strong kicks and what "share" hands out.

extension AppSettings {
    /// While the app is in testing, kick data is collected unless the player says no (decision of 23 Dec 2026).
    public static let kickDataDefault = true

    /// Whether the watch collects: the player's choice, else the default once the card has been answered. Setting it is the
    /// player's choice.
    public var collectKickData: Bool {
        get { kickDataChoice ?? (kickNoticeAnswered != nil && Self.kickDataDefault) }
        set {
            kickDataChoice = newValue
            if kickNoticeAnswered == nil { kickNoticeAnswered = Date() }
        }
    }

    /// The card is shown once, and only to a player whose watch can collect.
    public func kickNoticeDue(watchHasSensor: Bool) -> Bool {
        watchHasSensor && kickNoticeAnswered == nil && kickDataChoice == nil
    }

    /// "OK" leaves the choice to the default; "Turn off" is a choice.
    public mutating func answerKickNotice(turnOff: Bool, at date: Date = Date()) {
        kickNoticeAnswered = date
        if turnOff { kickDataChoice = false }
    }

    /// The same number for every share until "Delete all data".
    public mutating func makeKickPlayerNumber<G: RandomNumberGenerator>(using generator: inout G) -> Int {
        if let kickPlayerNumber { return kickPlayerNumber }
        let number = Int.random(in: 100_000...999_999, using: &generator)
        kickPlayerNumber = number
        return number
    }
}

enum KickWindows {
    /// Seconds kept either side of a strong kick.
    static let halfSeconds = 1.0
}

extension MotionWindow {
    /// Whether the window has all but the outer quarter second of the 2 s around a kick.
    func holds(kickAt time: Double) -> Bool {
        let reach = KickWindows.halfSeconds - 0.25
        return start <= time - reach && start + Double(count) / sampleRate >= time + reach
    }
}

/// `StrongKickDetector` with the last seconds of raw samples, so the motion around a kick can still be cut out when the
/// detector reports it 4–5 s later. Constant memory; nothing is allocated per sample.
public struct StrongKickTracker: Sendable {
    public struct Kick: Sendable, Equatable {
        public var time: Double
        /// `nil` when the samples are gone (a hole in the stream).
        public var window: MotionWindow?
    }

    /// Longer than the detector's delay plus the window.
    static let keptSeconds = 10.0

    private var detector: StrongKickDetector
    private var times: [Double]
    private var x: [Float]
    private var y: [Float]
    private var z: [Float]
    private var next = 0
    private var filled = 0

    public init(sampleRate: Double = 800) {
        detector = StrongKickDetector(sampleRate: sampleRate)
        let capacity = Int(max(sampleRate, 800) * Self.keptSeconds)
        times = Array(repeating: 0, count: capacity)
        x = Array(repeating: 0, count: capacity)
        y = x
        z = x
    }

    public mutating func add(time: Double, x ax: Double, y ay: Double, z az: Double) -> [Kick] {
        times[next] = time
        x[next] = Float(ax)
        y[next] = Float(ay)
        z[next] = Float(az)
        next = (next + 1) % times.count
        filled = min(filled + 1, times.count)
        return detector.add(time: time, x: ax, y: ay, z: az).map(kick)
    }

    public mutating func finish() -> [Kick] {
        detector.finish().map(kick)
    }

    private func kick(at time: Double) -> Kick {
        var samples: [(x: Double, y: Double, z: Double)] = []
        var first = 0.0, last = 0.0
        let oldest = (next - filled + times.count) % times.count
        for k in 0..<filled {
            let i = (oldest + k) % times.count
            guard abs(times[i] - time) <= KickWindows.halfSeconds else { continue }
            if samples.isEmpty { first = times[i] }
            last = times[i]
            samples.append((Double(x[i]), Double(y[i]), Double(z[i])))
        }
        guard samples.count > 1, last > first else { return Kick(time: time) }
        return Kick(time: time, window: MotionWindow(start: first, sampleRate: Double(samples.count - 1) / (last - first),
                                                     accelerations: samples))
    }
}

/// The one file "Share collected kick data" hands out: the kick recordings and the sessions' kick windows. No name, date of
/// birth, place, heart rate or session title. It leaves the phone only through the share sheet or into the folder the player chose.
public struct KickDataExport: Codable, Sendable, Hashable {
    public struct Session: Codable, Sendable, Hashable {
        /// Wall clock of time 0, to find the place in a video.
        public var start: Date
        public var kind: SessionKind
        public var wrist: String?
        public var watchModel: String?
        /// Seconds from `start`; `nil` when the detector did not listen.
        public var strongKicks: [Double]?
        public var windows: [MotionWindow]
        public var strongKickWindows: [MotionWindow]

        /// `nil` for a session without kick data.
        public init?(_ record: SessionRecord) {
            windows = record.motionWindows ?? []
            strongKickWindows = record.strongKickWindows ?? []
            strongKicks = record.strongKicks
            guard !windows.isEmpty || !strongKickWindows.isEmpty || strongKicks?.isEmpty == false else { return nil }
            start = record.startDate
            kind = record.kind
            wrist = record.wrist
            watchModel = record.watchModel
        }
    }

    public var version = 1
    public var player: Int
    public var recordings: [KickRecording]
    public var sessions: [Session]

    public init(player: Int, recordings: [KickRecording], sessions: [Session]) {
        self.player = player
        self.recordings = recordings
        self.sessions = sessions
    }

    public var fileName: String { "\(TemporaryExports.sessionPrefix)kickdata-\(player).json" }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }
}

/// A `KickDataExport` file written piece by piece, so only one session's windows are in memory.
/// Every recording is added before the first session.
public final class KickDataExportWriter {
    private let handle: FileHandle
    private var separator = ""
    private var inSessions = false

    public init(url: URL, player: Int) throws {
        try Data().write(to: url)
        handle = try FileHandle(forWritingTo: url)
        let version = KickDataExport(player: player, recordings: [], sessions: []).version
        try write("{\"version\":\(version),\"player\":\(player),\"recordings\":[")
    }

    deinit { try? handle.close() }

    public func add(_ recording: KickRecording) throws {
        precondition(!inSessions)
        try element(recording)
    }

    public func add(_ session: KickDataExport.Session) throws {
        try startSessions()
        try element(session)
    }

    public func finish() throws {
        try startSessions()
        try write("]}")
        try handle.close()
    }

    private func startSessions() throws {
        guard !inSessions else { return }
        inSessions = true
        separator = ""
        try write("],\"sessions\":[")
    }

    private func element<T: Encodable>(_ value: T) throws {
        let data = try JSONEncoder().encode(value)
        try write(separator)
        try handle.write(contentsOf: data)
        separator = ","
    }

    private func write(_ text: String) throws {
        try handle.write(contentsOf: Data(text.utf8))
    }
}
