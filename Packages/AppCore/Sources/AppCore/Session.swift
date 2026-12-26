import Foundation

public enum SessionKind: String, Codable, Sendable, CaseIterable {
    case match
    case training

    public var title: String { title(in: .current) }

    public func title(in language: AppLanguage) -> String {
        let s = L10n.strings(language)
        return switch self {
        case .match: s.kindMatch
        case .training: s.kindTraining
        }
    }

    /// The name the player gave the session: nil for the one every session starts with (in any language) and for the opponent's.
    public func ownName(_ name: String, opponent: String?) -> String? {
        let given = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !given.isEmpty, given != opponent, !AppLanguage.allCases.contains(where: { title(in: $0) == given }) else { return nil }
        return given
    }
}

/// A moment the player marks on the watch; also labels data for kick detection later.
public enum MarkKind: String, Codable, Sendable, CaseIterable {
    case shot
    case goal
    case longPass

    public var title: String {
        switch self {
        case .shot: L10n.s.markShot
        case .goal: L10n.s.markGoal
        case .longPass: L10n.s.markLongPass
        }
    }
}

public struct SessionMark: Codable, Sendable, Hashable {
    public var time: Double
    public var kind: MarkKind

    public init(time: Double, kind: MarkKind) {
        self.time = time
        self.kind = kind
    }
}

/// A stretch of recording without a pause. `start` and `end` are seconds since the session start.
public struct ActiveInterval: Codable, Sendable, Hashable {
    public var period: Int
    public var start: Double
    public var end: Double

    public init(period: Int, start: Double, end: Double) {
        self.period = period
        self.start = start
        self.end = end
    }

    public var duration: Double { max(0, end - start) }

    public func contains(_ time: Double) -> Bool {
        time >= start && time <= end
    }
}

/// What the player adds after the session on the phone.
public struct SessionDetails: Codable, Sendable, Hashable {
    public var name: String
    public var opponent: String?
    public var goalsFor: Int?
    public var goalsAgainst: Int?
    /// The club fixture this match was matched to by time (home/away, competition). Optional, so
    /// older sessions still decode.
    public var fixture: FixtureLink?
    /// Session RPE on the CR-10 scale, 1...10.
    public var effort: Int?
    /// When the player gave or changed `effort` on the phone (`SessionLibrary.updateDetails`); `nil` for a rating from the
    /// watch, which comes right after the session. Read by `LateRating`. Optional, so older sessions still decode.
    public var effortRatedAt: Date?
    public var notes: String
    public var pitchID: UUID?
    /// This session's own outline, adjusted on the map; wins over `pitchID`. Optional, so older
    /// sessions still decode.
    public var pitchOverride: PitchCalibration?
    /// Who chose `pitchID`; `nil` for sessions from before the choice was recorded. Optional, so
    /// older sessions still decode.
    public var pitchChoice: PitchChoice?
    /// The player said the app shows the attacking direction the wrong way round for this session.
    public var attackingDirectionFlipped: Bool?
    /// What the player did in a match: minutes, goals, assists, own rating. Optional, so older
    /// sessions still decode.
    public var diary: MatchDiary?
    /// Air temperature the player noted, °C; fitness tests compare only under similar conditions.
    /// Wins over `weather` (`effectiveTemperatureC`).
    public var temperatureC: Double?
    /// Weather looked up for the session's place and hour. Optional, so older sessions still decode.
    public var weather: WeatherSample?
    /// Litres the player drank during the session; with weigh-ins before and after it turns the
    /// body-mass loss into a sweat estimate. Optional, so older sessions still decode.
    public var drankLitres: Double?

    public init(name: String, opponent: String? = nil, goalsFor: Int? = nil, goalsAgainst: Int? = nil,
                effort: Int? = nil, notes: String = "", pitchID: UUID? = nil, pitchOverride: PitchCalibration? = nil,
                diary: MatchDiary? = nil, temperatureC: Double? = nil) {
        self.name = name
        self.opponent = opponent
        self.goalsFor = goalsFor
        self.goalsAgainst = goalsAgainst
        self.effort = effort.map { min(10, max(1, $0)) }
        self.notes = notes
        self.pitchID = pitchID
        self.pitchOverride = pitchOverride
        self.diary = diary
        self.temperatureC = temperatureC
    }

    /// The outline the analysis uses: this session's own, else the saved pitch it points to.
    public func pitch(in settings: AppSettings) -> PitchCalibration? {
        pitchOverride ?? settings.pitch(pitchID)
    }
}

/// The file a session was imported from when it came from another device (decision O9, 4 Dec 2026).
public enum ActivityFileFormat: String, Codable, Sendable, Hashable, CaseIterable {
    case gpx, tcx, fit
}

/// Everything the watch records in one session. This is also the transfer format to the phone.
public struct SessionRecord: Codable, Sendable, Hashable, Identifiable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var id: UUID
    public var kind: SessionKind
    public var startDate: Date
    public var plannedPeriods: Int
    public var plannedPeriodMinutes: Int?
    public var intervals: [ActiveInterval]
    public var locations: [LocationSample]
    public var heartRates: [HeartRateSample]
    public var marks: [SessionMark]
    public var details: SessionDetails
    public var capabilities: DeviceCapabilities?
    /// High-rate accelerometer bursts around possible kicks (Series 8 and newer, when enabled).
    /// Optional so sessions saved before it existed still decode.
    public var motionWindows: [MotionWindow]?
    /// Times of the strong kicks `StrongKickDetector` found while the watch recorded with kick data on; empty when it listened and
    /// found none, `nil` when it did not listen. Optional so older records still decode.
    public var strongKicks: [Double]?
    /// The 2 s of wrist motion around strong kicks that no window of `motionWindows` already holds (`KickData.swift`).
    public var strongKickWindows: [MotionWindow]?
    /// The wrist the watch was on, "left" or "right"; set only with kick data on.
    public var wrist: String?
    /// Set when the session is a guided fitness test (optional for the same reason).
    public var fitnessTest: FitnessTestRecord?
    /// Set by the importers of another device's file (GPX, TCX, FIT); the card, the per-90 numbers and the trends leave
    /// such a match out (decision O9). Optional: the watch never sets it, and records saved before it existed decode
    /// without it.
    public var importedFrom: ActivityFileFormat?
    /// The hardware identifier of the watch that recorded the session (`hw.machine`, e.g. "Watch7,5"). Optional: files
    /// from before it existed and imported files have none. Nothing reads it yet.
    public var watchModel: String?
    /// The player added this session by hand (kind, start, length, effort): it has no recording, so no distance, heart rate
    /// or places (`ManualSession`). Optional: every recorded session decodes without it.
    public var addedByHand: Bool?
    /// The stretches the watch recorded, kept when the player edited the time on the pitch after the match
    /// (`RecordingEdit`): `intervals` then holds the edited stretches and this the way back. `nil` for a recording nobody
    /// edited, which stores nothing new. Optional, so older records decode; an older app reads the edited `intervals` and
    /// ignores this.
    public var watchIntervals: [ActiveInterval]?

    /// The record without what only the device keeps: the receiver fields of the fixes and the watch model. The
    /// payload of anything that leaves the device is built from this, so it stays as it was before those fields.
    public var withoutReceiverData: SessionRecord {
        var copy = self
        copy.watchModel = nil
        copy.locations = locations.map(\.withoutReceiverFields)
        return copy
    }

    /// What the "Full recording for analysis" file holds: the record without the receiver data, without the match format,
    /// type and enjoyment answer, without the three counters and the two reflection answers (package D7a), without the AED answer
    /// and note of a pitch outline, without the strong kicks, their windows and the wrist, and without the watch's own stretches of an edited recording, which stay on the device and in the player's own backup (packages B7a, B9 and D1: nothing
    /// new leaves the device without a decision). The shared file carries the edited stretches, what the player sees.
    public var forSharing: SessionRecord {
        var copy = withoutReceiverData
        copy.details.diary?.format = nil
        copy.details.diary?.type = nil
        copy.details.diary?.enjoyment = nil
        copy.details.diary?.shotsOnTarget = nil
        copy.details.diary?.saves = nil
        copy.details.diary?.goalsConceded = nil
        copy.details.diary?.wentWell = nil
        copy.details.diary?.nextTime = nil
        copy.details.pitchOverride?.setAED(answer: nil, note: nil)
        copy.watchIntervals = nil
        copy.strongKicks = nil
        copy.strongKickWindows = nil
        copy.wrist = nil
        return copy
    }

    public init(
        id: UUID = UUID(),
        kind: SessionKind,
        startDate: Date,
        plannedPeriods: Int = 1,
        plannedPeriodMinutes: Int? = nil,
        intervals: [ActiveInterval] = [],
        locations: [LocationSample] = [],
        heartRates: [HeartRateSample] = [],
        marks: [SessionMark] = [],
        details: SessionDetails? = nil,
        capabilities: DeviceCapabilities? = nil
    ) {
        schemaVersion = Self.currentSchemaVersion
        self.id = id
        self.kind = kind
        self.startDate = startDate
        self.plannedPeriods = plannedPeriods
        self.plannedPeriodMinutes = plannedPeriodMinutes
        self.intervals = intervals
        self.locations = locations
        self.heartRates = heartRates
        self.marks = marks
        self.details = details ?? SessionDetails(name: kind.title)
        self.capabilities = capabilities
    }

    /// The strong kicks inside the time on the pitch, so a player's edit of that time applies to them too.
    public var playedStrongKicks: [Double]? {
        strongKicks?.filter { time in intervals.contains { $0.contains(time) } }
    }

    /// The stretches the watch recorded: the edit's way back, else the stretches as they are.
    public var originalIntervals: [ActiveInterval] { watchIntervals ?? intervals }

    /// The player changed the time on the pitch after the match (`RecordingEdit`).
    public var isEdited: Bool { watchIntervals != nil }

    /// Recorded time without pauses and breaks between periods.
    public var activeSeconds: Double {
        intervals.reduce(0) { $0 + $1.duration }
    }

    /// The whole recorded session: from its start to the end of its last active interval, pauses and the break between
    /// periods included. The duration in the product of effort and minutes (decisions P13 and Q1 of the December 2026 research).
    public var recordedSeconds: Double {
        SessionDuration.recorded(intervals: intervals)
    }

    public var periodCount: Int {
        (intervals.map(\.period).max() ?? -1) + 1
    }

    public func intervals(inPeriod period: Int) -> [ActiveInterval] {
        intervals.filter { $0.period == period }
    }

    /// The period a moment belongs to, or `nil` during a pause or break.
    public func period(at time: Double) -> Int? {
        intervals.first { $0.contains(time) }?.period
    }

    /// The fixes inside the played intervals (all of them when there are none), so a pause or the break
    /// of a split match does not count as a place the player was.
    public var playedLocations: [LocationSample] {
        intervals.isEmpty ? locations : locations.filter { sample in intervals.contains { $0.contains(sample.time) } }
    }

    /// The pitch estimated from the played fixes, the one `SessionAnalysis` draws the heatmap on.
    public func estimatedPitch(name: String) -> PitchCalibration? {
        PitchFinder.estimatedPitch(from: playedLocations, name: name)
    }

    /// Active seconds from the session start up to `time`, the base of the minute shown to the player.
    public func activeTime(at time: Double) -> Double {
        intervals.reduce(0) { total, interval in
            guard time > interval.start else { return total }
            return total + min(time, interval.end) - interval.start
        }
    }

    /// Seconds on the match clock: the second half starts at the planned half length.
    public func matchClock(at time: Double) -> Double {
        guard let period = period(at: time) ?? intervals.last(where: { $0.end < time })?.period else {
            return activeTime(at: time)
        }
        let periodStart = intervals(inPeriod: period).first?.start ?? 0
        let inPeriod = activeTime(at: time) - activeTime(at: periodStart)
        if let minutes = plannedPeriodMinutes {
            return Double(period * minutes) * 60 + inPeriod
        }
        return activeTime(at: periodStart) + inPeriod
    }

    /// Match minute as players count it, starting at 1.
    public func minute(at time: Double) -> Int {
        Int(matchClock(at: time) / 60) + 1
    }
}
