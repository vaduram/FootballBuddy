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
    /// Turn Water Lock on after an activity starts (`AppSettings.waterLock`). Optional: older phones do not send it, and
    /// their watch leaves the screen unlocked.
    public var waterLock: Bool?
    /// Show the half-time lines and play the break vibration (`AppSettings.halfTimeTips`). Optional: older phones do not send it,
    /// and their watch shows neither.
    public var halfTimeTips: Bool?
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
    /// Days with a match that has no kick-off time (`MatchSchedule.untimedMatchDays`): no team-training prompt on them.
    /// Optional: older phones do not send it, and their watch keeps prompting.
    public var matchDays: [Date]?
    /// What the half-time and end screens need to count sprints the way the phone will: the zone mode, the
    /// sprint duration and the anchors a new session gets (`SessionLibrary.context`). Optional: older phones
    /// do not send them, and their watch keeps the standard zones and 2 s.
    public var speedZoneMode: SpeedZoneMode?
    public var sprintMinDuration: Double?
    public var personalTopSpeedKmh: Double?
    public var aerobicSpeedKmh: Double?
    /// Heart-rate zones as on the phone (decision H16, 4 Dec 2026): the zone mode and the resting heart rate reserve zones
    /// need (`RestingHeartRateBaseline`). Optional: older phones do not send them, and their watch keeps shares of the maximum.
    public var heartRateZoneMode: HeartRateZoneMode?
    public var restingHeartRate: Double?
    /// The standard fast-running and sprint entries while the player's own anchors are missing (`ReferenceValues`). Only the two
    /// numbers go to the watch for zones and sprints (the choice itself only as `effortScale`'s weighting), and only when they differ from the men's 19.8 and 25.2 km/h. Optional:
    /// older phones do not send them and an older watch app ignores them (it then counts with the men's).
    public var standardHighSpeedKmh: Double?
    public var standardSprintKmh: Double?
    /// What the watch needs for the effort its pickers open on (`EffortEstimate`): the resting heart rate and ratio of the
    /// iPhone's load, and the women's TRIMP weighting when chosen (paired devices only). Optional: older phones do not send
    /// it, and their watch takes the defaults.
    public var effortScale: EffortScale?
    /// The iPhone has asked for Health access: the watch may now ask for its own part, when the system does not share the
    /// answer, before a workout needs it. Optional: with an older phone the watch asks at the first start.
    public var healthAsked: Bool?
    /// What the live screen shows (`AppSettings.liveScreens`). Optional: older phones do not send it, and their watch shows
    /// the defaults.
    public var liveScreens: LiveScreenLayouts?
    /// For the praise on the watch's summary. Optional: older phones do not send it, and their watch praises no record.
    public var footballBests: FootballBests?
    /// What this player has only with Plus (`PlusAccess.locked`); `nil` keeps everything open.
    public var plusLocked: [PlusFeature]?

    /// The one key of the watch's application context to the phone: whether this watch has the 800 Hz accelerometer.
    public static let kickSensorKey = "kickSensor"

    public init(maxHeartRate: Double, halfMinutes: Int, collectMotion: Bool? = nil) {
        self.maxHeartRate = maxHeartRate
        self.halfMinutes = halfMinutes
        self.collectMotion = collectMotion
    }

    /// The watch app can be older than the phone's: each optional field decodes on its own, so a value this version
    /// does not know (a new zone mode) drops that field, not all the settings.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        maxHeartRate = try c.decode(Double.self, forKey: .maxHeartRate)
        halfMinutes = try c.decode(Int.self, forKey: .halfMinutes)
        collectMotion = try? c.decodeIfPresent(Bool.self, forKey: .collectMotion)
        collectRepMotion = try? c.decodeIfPresent(Bool.self, forKey: .collectRepMotion)
        waterLock = try? c.decodeIfPresent(Bool.self, forKey: .waterLock)
        halfTimeTips = try? c.decodeIfPresent(Bool.self, forKey: .halfTimeTips)
        teamSessions = try? c.decodeIfPresent([TeamSession].self, forKey: .teamSessions)
        upcomingMatches = try? c.decodeIfPresent([WatchMatch].self, forKey: .upcomingMatches)
        pitches = try? c.decodeIfPresent([WatchPitch].self, forKey: .pitches)
        teamPause = try? c.decodeIfPresent(DateInterval.self, forKey: .teamPause)
        matchDays = try? c.decodeIfPresent([Date].self, forKey: .matchDays)
        speedZoneMode = try? c.decodeIfPresent(SpeedZoneMode.self, forKey: .speedZoneMode)
        sprintMinDuration = try? c.decodeIfPresent(Double.self, forKey: .sprintMinDuration)
        personalTopSpeedKmh = try? c.decodeIfPresent(Double.self, forKey: .personalTopSpeedKmh)
        aerobicSpeedKmh = try? c.decodeIfPresent(Double.self, forKey: .aerobicSpeedKmh)
        heartRateZoneMode = try? c.decodeIfPresent(HeartRateZoneMode.self, forKey: .heartRateZoneMode)
        restingHeartRate = try? c.decodeIfPresent(Double.self, forKey: .restingHeartRate)
        standardHighSpeedKmh = try? c.decodeIfPresent(Double.self, forKey: .standardHighSpeedKmh)
        standardSprintKmh = try? c.decodeIfPresent(Double.self, forKey: .standardSprintKmh)
        effortScale = try? c.decodeIfPresent(EffortScale.self, forKey: .effortScale)
        healthAsked = try? c.decodeIfPresent(Bool.self, forKey: .healthAsked)
        liveScreens = try? c.decodeIfPresent(LiveScreenLayouts.self, forKey: .liveScreens)
        footballBests = try? c.decodeIfPresent(FootballBests.self, forKey: .footballBests)
        plusLocked = try? c.decodeIfPresent([PlusFeature].self, forKey: .plusLocked)
    }

    public func allows(_ feature: PlusFeature) -> Bool { plusLocked?.contains(feature) != true }

    /// `analysis` is the context the phone gives a session that arrives now (`SessionLibrary.context`).
    public init(settings: AppSettings, maxHeartRate: Double, upcomingMatches: [WatchMatch]? = nil, now: Date = Date(),
                calendar: Calendar = Trends.weekCalendar(), analysis: AnalysisContext? = nil) {
        self.init(maxHeartRate: maxHeartRate, halfMinutes: settings.defaultHalfMinutes, collectMotion: settings.collectKickData)
        collectRepMotion = settings.collectRepMotion
        waterLock = settings.waterLock
        halfTimeTips = settings.halfTimeTips
        liveScreens = settings.liveScreens
        teamSessions = settings.schedule.sessions
        teamPause = TrainingPlanner.teamPause(settings.trainingPlan, from: now, calendar: calendar)
        self.upcomingMatches = upcomingMatches
        speedZoneMode = settings.speedZoneMode
        sprintMinDuration = settings.sprintMinDuration
        personalTopSpeedKmh = analysis?.personalTopSpeedKmh
        aerobicSpeedKmh = analysis?.aerobicSpeedKmh
        heartRateZoneMode = settings.heartRateZoneMode
        restingHeartRate = analysis?.restingHeartRate
        if settings.referenceValues != .men {
            standardHighSpeedKmh = settings.referenceValues.standardHighSpeedKmh
            standardSprintKmh = settings.referenceValues.standardSprintKmh
        }
    }

    /// The analysis behind the watch's half-time and end screens: distance, sprints, heart rate and top speed
    /// as the phone will show them for the same recording.
    public func analysis(of record: SessionRecord, currentYear: Int) -> SessionAnalysis {
        SessionAnalysis(record: record, settings: analysisSettings,
                        context: AnalysisContext(currentYear: currentYear, personalTopSpeedKmh: personalTopSpeedKmh,
                                                 aerobicSpeedKmh: aerobicSpeedKmh, restingHeartRate: restingHeartRate))
    }

    /// The sprint rule of `analysis(of:currentYear:)`, for the live count while recording.
    public var sprintRule: SprintRule {
        let settings = analysisSettings
        let thresholds = settings.speedThresholds(personalTopSpeedKmh: personalTopSpeedKmh, aerobicSpeedKmh: aerobicSpeedKmh)
        return SprintRule(thresholdKmh: thresholds.sprintKmh, minDuration: settings.sprintMinDuration)
    }

    /// The rule of the live acceleration count, with the player's own top speed when the phone knows it.
    public var speedChangeRule: SpeedChangeRule { SpeedChangeRule(topSpeedKmh: personalTopSpeedKmh) }

    /// The live heart-rate zones: the phone's mode and resting heart rate, with the phone's fallback to shares of the maximum
    /// (`AppSettings.heartRateZones`), so the watch shows the zone the iPhone will show for the same beat.
    public var heartRateZones: ZoneScale {
        analysisSettings.heartRateZones(maxHeartRate: maxHeartRate, restingHeartRate: restingHeartRate)
    }

    private var analysisSettings: AppSettings {
        var settings = AppSettings()
        settings.maxHeartRateSource = .custom(maxHeartRate)
        if let speedZoneMode { settings.speedZoneMode = speedZoneMode }
        if let sprintMinDuration { settings.sprintMinDuration = max(SprintRule.minimumDuration, sprintMinDuration) }
        if let heartRateZoneMode { settings.heartRateZoneMode = heartRateZoneMode }
        if let standardHighSpeedKmh, let standardSprintKmh,
           let values = ReferenceValues(standardHighSpeedKmh: standardHighSpeedKmh, sprintKmh: standardSprintKmh) {
            settings.setReferenceValues(values)
        }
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
