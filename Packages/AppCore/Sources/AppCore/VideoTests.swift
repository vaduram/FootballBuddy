import Foundation

/// The two phone-camera tests (docs/research/VIDEO_ANALYSIS.md, plan slices 1 and 2; the app's
/// rules in docs/VIDEO_TESTS.md). Only numbers are stored: the video is a temporary file that is
/// deleted after the analysis unless the player saves it to Photos.
public enum VideoTestKind: String, Codable, Sendable, CaseIterable {
    case jump, sprint
}

/// How a frame or a moment was chosen.
public enum MarkSource: String, Codable, Sendable {
    /// Found by the detector and accepted as it was.
    case automatic
    /// Moved by the player with the frame scrubber.
    case adjusted
}

// MARK: Jump

/// One countermovement jump: the first frame in the air and the first frame back on the ground.
public struct JumpTrial: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var takeOffFrame: Int
    public var landingFrame: Int
    public var fps: Double
    public var source: MarkSource
    /// Video seconds of the two frames, from the frames' own presentation times. With them a frame the
    /// camera dropped inside the flight does not shorten it; `nil` in older trials (index ÷ rate).
    public var takeOffTime: Double?
    public var landingTime: Double?

    public init(id: UUID = UUID(), takeOffFrame: Int, landingFrame: Int, fps: Double, source: MarkSource,
                takeOffTime: Double? = nil, landingTime: Double? = nil) {
        self.id = id
        self.takeOffFrame = takeOffFrame
        self.landingFrame = landingFrame
        self.fps = fps
        self.source = source
        self.takeOffTime = takeOffTime
        self.landingTime = landingTime
    }

    public var flightTime: Double {
        if let takeOffTime, let landingTime, landingFrame >= takeOffFrame { return max(0, landingTime - takeOffTime) }
        guard fps > 0 else { return 0 }
        return Double(max(0, landingFrame - takeOffFrame)) / fps
    }

    public var heightCm: Double { JumpMath.heightCm(flightTime: flightTime) }

    public var isPlausible: Bool { JumpMath.plausibleFlight.contains(flightTime) }

    /// The height a one-frame error on either end would change, in cm.
    public var frameResolutionCm: Double { JumpMath.cmPerFrame(flightTime: flightTime, fps: fps) }
}

/// A jump test: up to three jumps, the best one counts.
public struct JumpTest: Codable, Sendable, Hashable, Identifiable {
    public static let trialsPerTest = 3

    public var id: UUID
    public var date: Date
    public var trials: [JumpTrial]

    public init(id: UUID = UUID(), date: Date, trials: [JumpTrial]) {
        self.id = id
        self.date = date
        self.trials = trials
    }

    /// Best of the plausible jumps (Balsalobre-Fernández 2015 also kept the best of the trials).
    public var best: JumpTrial? {
        trials.filter(\.isPlausible).max { $0.flightTime < $1.flightTime }
    }

    public var bestHeightCm: Double? { best?.heightCm }
}

// MARK: Sprint

/// Where the phone stands for the 30 m sprint.
public enum SprintSetup: String, Codable, Sendable, CaseIterable {
    /// Side-on at the 15 m marker, far enough back to see 0–30 m: start, splits and the F–v profile.
    case wholeRun
    /// Side-on at the 25 m marker, close: sees about 20–30 m. The 30 m time needs the watch's start.
    case finishZone
}

public enum SprintStartSource: String, Codable, Sendable {
    /// The wrist's acceleration burst, put on the video clock with the clap.
    case watch
    /// The runner's first movement in the video.
    case video
}

/// One marker the runner passes; `time` is the video second the torso crossed its line.
public struct SprintGateTime: Codable, Sendable, Hashable {
    public var distance: Double
    public var time: Double?

    public init(distance: Double, time: Double?) {
        self.distance = distance
        self.time = time
    }
}

/// A recorded 30 m sprint. Times are seconds on the video's clock; results are derived from them,
/// so a better start (from the watch, later) re-scores the same test.
public struct SprintTest: Codable, Sendable, Hashable, Identifiable {
    public static let lengthMeters = 30.0
    /// Used for the air resistance when the player has not entered their own [Inferred].
    public static let defaultBodyMassKg = 75.0
    public static let defaultHeightM = 1.78

    public var id: UUID
    /// The phone's clock at video second 0.
    public var date: Date
    public var setup: SprintSetup
    /// Metres between markers: 5 or 10.
    public var spacing: Double
    public var fps: Double
    public var gates: [SprintGateTime]
    /// Some crossing times come from the moving shape in the picture, not from the body pose: less
    /// accurate. `nil` in older tests.
    public var approximateTiming: Bool?
    /// First movement seen in the video.
    public var videoStart: Double?
    /// The watch's movement onset on the video clock.
    public var watchStart: Double?
    /// The clap the player made for the watch, on the video clock.
    public var clapTime: Double?
    /// A watch session covering the test was already looked at; `watchNote` says how it went.
    public var watchChecked: Bool
    public var watchNote: SprintWatchNote?
    /// `nil`: not given. A player under 18 is never shown or asked for kilograms (`setupBodyMass`);
    /// the profile then uses `defaultBodyMassKg` for the air resistance and is shown per kg only.
    public var bodyMassKg: Double?
    public var heightM: Double
    /// Air temperature for the drag term, from a session that covers the test; 20 °C without one.
    public var temperatureC: Double?
    /// The weather service `temperatureC` was looked up with, to be named next to it. `nil` for the player's own value.
    public var temperatureSource: WeatherSource?
    /// Technique hints (beta) from the same video.
    public var technique: SprintTechnique?

    public init(id: UUID = UUID(), date: Date, setup: SprintSetup, spacing: Double, fps: Double, gates: [SprintGateTime],
                videoStart: Double?, watchStart: Double? = nil, clapTime: Double? = nil, watchChecked: Bool = false,
                watchNote: SprintWatchNote? = nil, bodyMassKg: Double? = SprintTest.defaultBodyMassKg,
                heightM: Double = SprintTest.defaultHeightM, temperatureC: Double? = nil, technique: SprintTechnique? = nil) {
        self.id = id
        self.date = date
        self.setup = setup
        self.spacing = spacing
        self.fps = fps
        self.gates = gates
        self.videoStart = videoStart
        self.watchStart = watchStart
        self.clapTime = clapTime
        self.watchChecked = watchChecked
        self.watchNote = watchNote
        self.bodyMassKg = bodyMassKg
        self.heightM = heightM
        self.temperatureC = temperatureC
        self.technique = technique
    }

    public var startSource: SprintStartSource? {
        watchStart != nil ? .watch : videoStart != nil ? .video : nil
    }

    /// The watch's start wins: the research blames most video timing error on the start moment.
    public var start: Double? { watchStart ?? videoStart }

    /// Marker distances for a setup and spacing: 0, 5, …, 30 m or the ones a finish-zone camera sees.
    public static func markers(setup: SprintSetup, spacing: Double) -> [Double] {
        let step = spacing > 0 ? spacing : 5
        let all = stride(from: 0.0, through: lengthMeters + 0.001, by: step).map { $0 }
        switch setup {
        case .wholeRun: return all
        case .finishZone: return all.filter { $0 >= lengthMeters - 10 - 0.001 }
        }
    }
}

extension SprintTest {
    /// The temperature the air resistance uses.
    public var airTemperatureC: Double { temperatureC ?? SprintModel.defaultTemperatureC }

    /// The mass the force–velocity model uses.
    public var modelBodyMassKg: Double { bodyMassKg ?? Self.defaultBodyMassKg }

    /// The body mass the sprint setup starts with: the latest scale reading, else the previous
    /// test's, else the default. `nil` under 18: the setup shows no mass and the test is saved
    /// without one, the rule of the after-training card (BODY_COMPOSITION.md §4, rule 7).
    public static func setupBodyMass(isMinor: Bool, scaleKg: Double?, previousTestKg: Double?) -> Double? {
        guard !isMinor else { return nil }
        return scaleKg ?? previousTestKg ?? defaultBodyMassKg
    }

    /// Takes the temperature of a session that covers the test: the player's own value or the
    /// looked-up weather. Unchanged when the session has neither or does not cover the test.
    public func withAirTemperature(from session: SessionRecord) -> SprintTest {
        guard SprintWatchStart.covers(session, test: self), let temperature = session.details.effectiveTemperatureC else { return self }
        var out = self
        out.temperatureC = temperature
        out.temperatureSource = session.details.temperatureC == nil ? session.details.weather?.source : nil
        return out
    }
}

/// What looking for the watch's start found, for the result screen.
public enum SprintWatchNote: String, Codable, Sendable {
    case used
    case noMotionData
    case noClap
    case clapNotFound
    case startNotFound
    case startMismatch
}

/// Everything the camera tests stored, oldest first.
public struct VideoTestLog: Codable, Sendable, Hashable {
    public var jumps: [JumpTest]
    public var sprints: [SprintTest]

    public init(jumps: [JumpTest] = [], sprints: [SprintTest] = []) {
        self.jumps = jumps
        self.sprints = sprints
    }

    private enum CodingKeys: String, CodingKey { case jumps, sprints }

    /// A test this version cannot read is left out; the others stay.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        jumps = c.decodeLenientList(JumpTest.self, forKey: .jumps, in: decoder)
        sprints = c.decodeLenientList(SprintTest.self, forKey: .sprints, in: decoder)
    }

    public var isEmpty: Bool { jumps.isEmpty && sprints.isEmpty }

    public mutating func add(_ jump: JumpTest) {
        jumps.removeAll { $0.id == jump.id }
        jumps.append(jump)
        jumps.sort { $0.date < $1.date }
    }

    public mutating func add(_ sprint: SprintTest) {
        sprints.removeAll { $0.id == sprint.id }
        sprints.append(sprint)
        sprints.sort { $0.date < $1.date }
    }

    public mutating func remove(_ id: UUID) {
        jumps.removeAll { $0.id == id }
        sprints.removeAll { $0.id == id }
    }

    /// Restore: tests already on the phone win, the backup adds the others.
    public static func merged(phone: VideoTestLog, other: VideoTestLog) -> VideoTestLog {
        var result = phone
        let jumpIDs = Set(phone.jumps.map(\.id)), sprintIDs = Set(phone.sprints.map(\.id))
        result.jumps += other.jumps.filter { !jumpIDs.contains($0.id) }
        result.sprints += other.sprints.filter { !sprintIDs.contains($0.id) }
        result.jumps.sort { $0.date < $1.date }
        result.sprints.sort { $0.date < $1.date }
        return result
    }

    /// Top speeds of sprint tests for the MSS rule (VideoSprintMSSRule).
    public var guidedSprintSpeeds: [GuidedSprintSpeed] {
        sprints.compactMap { test in
            test.result?.topSpeed.map { GuidedSprintSpeed(date: test.date, kmh: $0 * 3.6) }
        }
    }
}
