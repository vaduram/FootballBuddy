import Foundation

/// The part of the phone's settings the watch needs, sent as WatchConnectivity application context.
public struct WatchSettings: Codable, Sendable, Equatable {
    public static let contextKey = "settings"
    /// Session IDs the phone has saved, sent in the same application context (it is replaced as a whole).
    public static let ackedKey = "acked"

    public var maxHeartRate: Double
    public var halfMinutes: Int
    /// Record accelerometer windows around possible kicks. Optional: older phones do not send it.
    public var collectMotion: Bool?
    /// Keep the motion of counted strength sets (`AppSettings.collectRepMotion`). Optional: older phones do not send it.
    public var collectRepMotion: Bool?
    /// The team's trainings, for the start prompt at training time. Optional: older phones do not send it.
    public var teamSessions: [TeamSession]?
    /// Upcoming matches, for the start prompt before kick-off.
    public var upcomingMatches: [WatchMatch]?
    /// The saved pitches nearest to where the player played last (`PitchMemory.forWatch`), so a
    /// session started on one gets it without asking. Optional: older phones do not send it.
    public var pitches: [WatchPitch]?
    /// The weeks a break plan pauses the team (`TrainingPlanner.teamPause`): no start prompt at team training time in them.
    /// Optional: older phones do not send it, and their watch keeps prompting.
    public var teamPause: DateInterval?
    /// What the half-time and end screens need to count sprints the way the phone will: the zone mode, the
    /// sprint duration and the anchors a new session gets (`SessionLibrary.context`). Optional: older phones
    /// do not send them, and their watch keeps the standard zones and 2 s.
    public var speedZoneMode: SpeedZoneMode?
    public var sprintMinDuration: Double?
    public var personalTopSpeedKmh: Double?
    public var aerobicSpeedKmh: Double?

    public init(maxHeartRate: Double, halfMinutes: Int, collectMotion: Bool? = nil) {
        self.maxHeartRate = maxHeartRate
        self.halfMinutes = halfMinutes
        self.collectMotion = collectMotion
    }

    /// `analysis` is the context the phone gives a session that arrives now (`SessionLibrary.context`).
    public init(settings: AppSettings, maxHeartRate: Double, upcomingMatches: [WatchMatch]? = nil, now: Date = Date(),
                calendar: Calendar = Trends.weekCalendar(), analysis: AnalysisContext? = nil) {
        self.init(maxHeartRate: maxHeartRate, halfMinutes: settings.defaultHalfMinutes, collectMotion: settings.collectKickData)
        collectRepMotion = settings.collectRepMotion
        teamSessions = settings.schedule.sessions
        teamPause = TrainingPlanner.teamPause(settings.trainingPlan, from: now, calendar: calendar)
        self.upcomingMatches = upcomingMatches
        speedZoneMode = settings.speedZoneMode
        sprintMinDuration = settings.sprintMinDuration
        personalTopSpeedKmh = analysis?.personalTopSpeedKmh
        aerobicSpeedKmh = analysis?.aerobicSpeedKmh
    }

    /// The analysis behind the watch's half-time and end screens: distance, sprints, heart rate and top speed
    /// as the phone will show them for the same recording.
    public func analysis(of record: SessionRecord, currentYear: Int) -> SessionAnalysis {
        SessionAnalysis(record: record, settings: analysisSettings,
                        context: AnalysisContext(currentYear: currentYear, personalTopSpeedKmh: personalTopSpeedKmh,
                                                 aerobicSpeedKmh: aerobicSpeedKmh))
    }

    /// The sprint rule of `analysis(of:currentYear:)`, for the live count while recording.
    public var sprintRule: SprintRule {
        let settings = analysisSettings
        let thresholds = settings.speedThresholds(personalTopSpeedKmh: personalTopSpeedKmh, aerobicSpeedKmh: aerobicSpeedKmh)
        return SprintRule(thresholdKmh: thresholds.sprintKmh, minDuration: settings.sprintMinDuration)
    }

    private var analysisSettings: AppSettings {
        var settings = AppSettings()
        settings.maxHeartRateSource = .custom(maxHeartRate)
        if let speedZoneMode { settings.speedZoneMode = speedZoneMode }
        if let sprintMinDuration { settings.sprintMinDuration = max(SprintRule.minimumDuration, sprintMinDuration) }
        return settings
    }

    /// Application context only carries property-list values, so the settings travel as JSON data.
    public func context() throws -> [String: Any] {
        [Self.contextKey: try JSONEncoder().encode(self)]
    }

    public init?(context: [String: Any]) {
        guard let data = context[Self.contextKey] as? Data,
              let decoded = try? JSONDecoder().decode(WatchSettings.self, from: data) else { return nil }
        self = decoded
    }
}
