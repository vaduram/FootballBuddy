import Foundation

/// Facts about the player that analysis needs but a single session does not carry.
public struct AnalysisContext: Sendable, Hashable {
    public var currentYear: Int
    /// Best top speed of the last 12 months (`PlayerProfile`), km/h.
    public var personalTopSpeedKmh: Double?
    /// Highest heart rate of the last 12 months that `PlayerProfile` accepts.
    public var measuredMaxHeartRate: Double?

    public init(currentYear: Int, personalTopSpeedKmh: Double? = nil, measuredMaxHeartRate: Double? = nil) {
        self.currentYear = currentYear
        self.personalTopSpeedKmh = personalTopSpeedKmh
        self.measuredMaxHeartRate = measuredMaxHeartRate
    }
}

public struct PeriodReport: Sendable, Hashable {
    public var index: Int
    public var activeSeconds: Double
    public var movement: MovementSummary
    public var heartRate: HeartRateSummary?
}

public struct SprintDetail: Sendable, Hashable {
    public var minute: Int
    public var period: Int?
    public var meters: Double
    /// m/s
    public var topSpeed: Double
    public var start: Double
}

/// Everything the phone shows about one session.
public struct SessionAnalysis: Sendable {
    public var report: SessionReport
    public var periods: [PeriodReport]
    public var sprints: [SprintDetail]
    public var heatmap: Heatmap?
    /// Time and distance by third and channel; `nil` without any outline.
    public var pitchZones: PitchZones?
    /// Session RPE × active minutes (Foster's sRPE), when the player entered an effort.
    public var load: Double?
    public var highSpeedMeters: Double
    public var maxHeartRateUsed: Double
    /// Time at each heart rate, for the heart-rate load (LoadChannels.swift).
    public var heartRateProfile: HeartRateProfile?

    public init(record: SessionRecord, settings: AppSettings, context: AnalysisContext) {
        let maxHeartRate = settings.maxHeartRate(currentYear: context.currentYear, measured: context.measuredMaxHeartRate)
        let zones = settings.speedZones(personalTopSpeedKmh: context.personalTopSpeedKmh)
        let sprintRule = settings.sprintRule(personalTopSpeedKmh: context.personalTopSpeedKmh)
        let speedChange = SpeedChangeRule(topSpeedKmh: context.personalTopSpeedKmh)
        let filter = TrackFilter()

        let report = SessionReport(
            locations: record.locations, heartRates: record.heartRates, intervals: record.intervals,
            maxHeartRate: maxHeartRate, filter: filter, speedZones: zones, sprintRule: sprintRule,
            speedChangeRule: speedChange
        )
        self.report = report
        maxHeartRateUsed = maxHeartRate

        periods = (0..<record.periodCount).map { index in
            let intervals = record.intervals(inPeriod: index)
            let inPeriod: (Double) -> Bool = { time in intervals.contains { $0.contains(time) } }
            let heartRates = record.heartRates.filter { inPeriod($0.time) }
            return PeriodReport(
                index: index,
                activeSeconds: intervals.reduce(0) { $0 + $1.duration },
                movement: MovementAnalyzer.summarize(
                    MovementAnalyzer.segments(record.locations, within: intervals, filter: filter), zones: zones, sprint: sprintRule, speedChange: speedChange
                ),
                heartRate: HeartRateAnalyzer.summarize(heartRates, zones: .heartRate(maxHeartRate: maxHeartRate))
            )
        }

        sprints = report.movement.sprints.map { sprint in
            SprintDetail(
                minute: record.intervals.isEmpty ? Int(sprint.start / 60) + 1 : record.minute(at: sprint.start),
                period: record.period(at: sprint.start),
                meters: sprint.meters,
                topSpeed: sprint.topSpeed,
                start: sprint.start
            )
        }

        let pitch = record.details.pitch(in: settings)
        let projector = pitch.flatMap { PitchProjector(calibration: $0) }
            ?? PitchProjector(fitting: record.locations)
        if let projector {
            let swapsEnds = record.kind == .match
            let flipped = record.details.attackingDirectionFlipped == true
            heatmap = Heatmap.build(samples: record.locations, projector: projector) { time in
                (swapsEnds && (record.period(at: time) ?? 0) % 2 == 1) != flipped
            }
            let estimated = pitch == nil || pitch?.source == .estimated
            pitchZones = PitchZones.build(record: record, projector: projector, estimatedPitch: estimated, flipped: flipped)
        } else {
            heatmap = nil
            pitchZones = nil
        }

        load = record.details.effort.map { Double($0) * record.activeSeconds / 60 }
        highSpeedMeters = report.movement.zones
            .filter { $0.band.id == "hsr" || $0.band.id == "sprint" }
            .reduce(0) { $0 + $1.meters }
        heartRateProfile = HeartRateProfile.build(samples: record.heartRates, intervals: record.intervals,
                                                  sensor: record.fitnessTest?.heartRateSource.map { $0 == .strap ? .strap : .optical })
    }
}

/// The light version of a session kept in the index for lists, trends and records.
public struct SessionSummary: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var kind: SessionKind
    public var startDate: Date
    public var name: String
    public var activeSeconds: Double
    public var meters: Double
    public var highSpeedMeters: Double
    public var sprints: Int
    public var longestSprintMeters: Double
    /// m/s
    public var topSpeed: Double
    public var averageHeartRate: Double?
    public var maxHeartRate: Double?
    /// Robust versions the player's personal values are learned from (optional: older indexes lack them).
    public var sustainedTopSpeed: Double?
    public var sustainedMaxHeartRate: Double?
    /// Steady runs of 3+ minutes for the heart-rate-at-speed trend (optional: older indexes lack them).
    public var steadyRuns: [SteadyRun]?
    public var effort: Int?
    public var load: Double?
    /// Gains of 9+ km/h within 3 s up to 60 % of the top speed (optional: older indexes lack them).
    public var accelerations: Int?
    /// Kept in the data; the app does not show them, 1 Hz GPS measures them worse still.
    public var decelerations: Int?
    /// From the details and the match diary, for the season (optional: older indexes lack them).
    public var opponent: String?
    public var goalsFor: Int?
    public var goalsAgainst: Int?
    public var diary: MatchDiary?
    /// Guided fitness tests only.
    public var fitnessTest: FitnessTestOutcome?
    /// The saved pitch the session counts for, for the pitch list (optional: older indexes lack it
    /// until `reindexIfOutdated` fills it).
    public var pitchLink: SessionPitchLink?
    /// The analysis that produced this summary; older ones are recomputed when it changes.
    public var analysisVersion: Int?

    /// 2: steady runs replace the whole-session heart-rate regression; accelerations count speed gains.
    /// 3: every summary carries its heart-rate profile for the per-second load.
    public static let currentAnalysisVersion = 3

    /// Seconds per heart rate during the active time (optional: older indexes lack it).
    public var heartRateProfile: HeartRateProfile?

    /// m/s, the top speed every record, season, card and league figure uses: held for 2 s, so one
    /// GPS jump cannot set it. Indexes saved before the 2-s value existed fall back to the 1-s one.
    public var robustTopSpeed: Double { sustainedTopSpeed ?? topSpeed }

    public init(record: SessionRecord, analysis: SessionAnalysis) {
        id = record.id
        kind = record.kind
        startDate = record.startDate
        name = record.details.name
        activeSeconds = analysis.report.duration
        meters = analysis.report.movement.meters
        highSpeedMeters = analysis.highSpeedMeters
        sprints = analysis.report.movement.sprints.count
        longestSprintMeters = analysis.report.movement.sprints.map(\.meters).max() ?? 0
        topSpeed = analysis.report.movement.topSpeed
        averageHeartRate = analysis.report.heartRate?.average
        maxHeartRate = analysis.report.heartRate?.maximum
        sustainedTopSpeed = analysis.report.movement.sustainedTopSpeed
        sustainedMaxHeartRate = analysis.report.heartRate?.sustainedMaximum
        steadyRuns = SteadyRunDetector.runs(record, sprintStarts: analysis.report.movement.sprints.map(\.start))
        effort = record.details.effort
        load = analysis.load
        accelerations = analysis.report.movement.accelerations.count
        decelerations = analysis.report.movement.decelerations.count
        opponent = record.details.opponent
        goalsFor = record.details.goalsFor
        goalsAgainst = record.details.goalsAgainst
        diary = record.details.diary
        fitnessTest = FitnessTestScorer.outcome(record)
        pitchLink = SessionPitchLink(record.details)
        analysisVersion = Self.currentAnalysisVersion
        heartRateProfile = analysis.heartRateProfile
    }
}
