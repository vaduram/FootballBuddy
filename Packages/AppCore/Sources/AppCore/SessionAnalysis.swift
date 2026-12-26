import Foundation

/// Facts about the player that analysis needs but a single session does not carry.
public struct AnalysisContext: Codable, Sendable, Hashable {
    public var currentYear: Int
    /// The player's calibrated maximal sprint speed (`PersonalSpeeds.calibratedMSSKmh`), km/h.
    public var personalTopSpeedKmh: Double?
    /// Highest heart rate of the last 12 months that `PlayerProfile` accepts.
    public var measuredMaxHeartRate: Double?
    /// Maximal aerobic speed from a recent 30-15 IFT (`PersonalSpeeds.masKmh`), km/h.
    public var aerobicSpeedKmh: Double?
    /// Resting heart rate for heart-rate-reserve zones (`RestingHeartRateBaseline`).
    public var restingHeartRate: Double?

    public init(currentYear: Int, personalTopSpeedKmh: Double? = nil, measuredMaxHeartRate: Double? = nil,
                aerobicSpeedKmh: Double? = nil, restingHeartRate: Double? = nil) {
        self.currentYear = currentYear
        self.personalTopSpeedKmh = personalTopSpeedKmh
        self.measuredMaxHeartRate = measuredMaxHeartRate
        self.aerobicSpeedKmh = aerobicSpeedKmh
        self.restingHeartRate = restingHeartRate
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
    /// The outline the heatmap, the zones and the sprint arrows share: the saved pitch, else the estimate from
    /// the played fixes. `nil` without either.
    public var pitchProjector: PitchProjector?
    /// The outline is a guess from the player's own track (no marked, remembered or mapped pitch). Such an outline
    /// draws no lines, thirds or zones and says nothing about where on the pitch the player played (research Dec 2026,
    /// topic 25: a guess from the track makes every player a midfielder).
    public var pitchIsEstimated = false
    /// What to draw for the outline: its real proportions, and its lines only when they are known (`PitchDrawing`).
    public var pitchDrawing = PitchDrawing.fullSize
    /// Time and distance by third and channel; `nil` without any outline and on an estimated one.
    public var pitchZones: PitchZones?
    /// Session RPE × the minutes of the whole recorded session (Foster's sRPE; `SessionRecord.recordedSeconds`), when the
    /// player entered an effort.
    public var load: Double?
    /// Metres at or above the high-speed entry of the zones in use (personal or standard).
    public var highSpeedMeters: Double
    public var maxHeartRateUsed: Double
    public var maxHeartRateBasis: MaxHeartRateBasis
    public var heartRateZones: ZoneScale
    /// The high-speed and sprint entries this analysis used.
    public var thresholds: SpeedThresholds
    /// Always on the standard bands, for comparisons with other players and with studies:
    /// metres at or above 19.8 km/h, metres at or above 25.2 km/h, sprints at 25.2 km/h held 2 s.
    public var standardHighSpeedMeters: Double
    public var standardSprintMeters: Double
    public var standardSprints: Int
    /// The same three numbers on the women's standard bands (19.0 and 23.0 km/h) for the player's own screens; `nil` unless
    /// the player chose women's values (`ReferenceValues`). What is shared and what the load model reads stays on the men's
    /// numbers above.
    public var womenStandardHighSpeedMeters: Double?
    public var womenStandardSprintMeters: Double?
    public var womenStandardSprints: Int?
    /// Time at or above 85 % and 90 % of maximum heart rate; `nil` without heart rate.
    public var secondsAbove85: Double?
    public var secondsAbove90: Double?
    /// Time at each heart rate, for the heart-rate load (LoadChannels.swift).
    public var heartRateProfile: HeartRateProfile?
    /// Stretches of played time with no heart-rate sample, from the sample times; `nil` without heart rate.
    public var heartRateGaps: HeartRateGaps?
    /// The share of the played time with a heart-rate value, also while running fast; `nil` without heart rate.
    public var heartRateCoverage: HeartRateCoverage?
    /// Whether the minutes above 90 % of the maximum may be shown as a number (`HeartRateTrust`).
    public var showsMinutesAbove90: Bool {
        HeartRateTrust.showsMinutesAbove90(sensor: heartRateProfile?.sensor, basis: maxHeartRateBasis)
    }
    /// The player's anchors this analysis used.
    public var context: AnalysisContext

    /// A standard sprint must hold 25.2 km/h for at least this long (FITNESS.md §2.6).
    public static let standardSprintMinDuration = 2.0

    public init(record: SessionRecord, settings: AppSettings, context: AnalysisContext) {
        let maxHeartRate = settings.maxHeartRate(currentYear: context.currentYear, measured: context.measuredMaxHeartRate)
        let thresholds = settings.speedThresholds(personalTopSpeedKmh: context.personalTopSpeedKmh,
                                                  aerobicSpeedKmh: context.aerobicSpeedKmh)
        let zones = ZoneScale.speed(thresholds)
        let sprintRule = SprintRule(thresholdKmh: thresholds.sprintKmh, minDuration: settings.sprintMinDuration)
        let speedChange = SpeedChangeRule(topSpeedKmh: context.personalTopSpeedKmh)
        let heartZones = settings.heartRateZones(maxHeartRate: maxHeartRate, restingHeartRate: context.restingHeartRate)
        let filter = TrackFilter()
        self.context = context
        let heartRates = HeartRateProfile.valid(record.heartRates)

        var report = SessionReport(
            locations: record.locations, heartRates: heartRates, intervals: record.intervals,
            maxHeartRate: maxHeartRate, filter: filter, speedZones: zones, sprintRule: sprintRule,
            speedChangeRule: speedChange, fastRunningKmh: thresholds.highSpeedKmh
        )
        // Heart rate inside the played intervals only, like the report's own summary.
        let playedHeartRates = record.intervals.isEmpty
            ? heartRates
            : heartRates.filter { sample in record.intervals.contains { $0.contains(sample.time) } }
        if heartZones != .heartRate(maxHeartRate: maxHeartRate) {
            report.heartRate = HeartRateAnalyzer.summarize(playedHeartRates, zones: heartZones, intervals: record.intervals,
                                                           fastRunning: report.fastRunning)
        }
        self.report = report
        maxHeartRateUsed = maxHeartRate
        maxHeartRateBasis = settings.maxHeartRateBasis(currentYear: context.currentYear, measured: context.measuredMaxHeartRate)
        heartRateZones = heartZones
        self.thresholds = thresholds

        periods = (0..<record.periodCount).map { index in
            let intervals = record.intervals(inPeriod: index)
            let inPeriod: (Double) -> Bool = { time in intervals.contains { $0.contains(time) } }
            let periodHeartRates = heartRates.filter { inPeriod($0.time) }
            return PeriodReport(
                index: index,
                activeSeconds: intervals.reduce(0) { $0 + $1.duration },
                movement: MovementAnalyzer.summarize(
                    MovementAnalyzer.segments(record.locations, within: intervals, filter: filter), zones: zones, sprint: sprintRule, speedChange: speedChange
                ),
                heartRate: HeartRateAnalyzer.summarize(periodHeartRates, zones: heartZones, intervals: intervals,
                                                       fastRunning: report.fastRunning)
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
        let played = record.playedLocations
        let projector = pitch.flatMap { PitchProjector(calibration: $0) }
            ?? PitchProjector(fitting: played)
        pitchProjector = projector
        if let projector {
            let flipped = record.details.attackingDirectionFlipped == true
            heatmap = Heatmap.build(samples: played, projector: projector) { record.isPitchMirrored(at: $0) }
            let estimated = pitch == nil || pitch?.source == .estimated
            pitchIsEstimated = estimated
            pitchDrawing = PitchDrawing(projector: projector, estimated: estimated)
            pitchZones = estimated ? nil : PitchZones.build(record: record, projector: projector, estimatedPitch: false, flipped: flipped)
        } else {
            heatmap = nil
            pitchZones = nil
        }

        load = record.details.effort.map { Double($0) * record.recordedSeconds / 60 }
        highSpeedMeters = report.movement.zones
            .filter { $0.band.id == ZoneBand.highSpeedID || $0.band.id == ZoneBand.sprintID }
            .reduce(0) { $0 + $1.meters }

        let standard = thresholds.isMenStandard && settings.sprintMinDuration == Self.standardSprintMinDuration
            ? report.movement
            : MovementAnalyzer.summarize(MovementAnalyzer.segments(record.locations, within: record.intervals, filter: filter),
                                         zones: .footballSpeedKmh,
                                         sprint: SprintRule(thresholdKmh: SpeedThresholds.standardSprintKmh,
                                                            minDuration: Self.standardSprintMinDuration),
                                         speedChange: speedChange)
        standardHighSpeedMeters = standard.zones
            .filter { $0.band.id == ZoneBand.highSpeedID || $0.band.id == ZoneBand.sprintID }
            .reduce(0) { $0 + $1.meters }
        standardSprintMeters = standard.zones.filter { $0.band.id == ZoneBand.sprintID }.reduce(0) { $0 + $1.meters }
        standardSprints = standard.sprints.filter { $0.duration >= Self.standardSprintMinDuration }.count

        if settings.referenceValues == .women {
            let womenStandard = SpeedThresholds.standard(for: .women)
            let own = thresholds == womenStandard && settings.sprintMinDuration == Self.standardSprintMinDuration
                ? report.movement
                : MovementAnalyzer.summarize(MovementAnalyzer.segments(record.locations, within: record.intervals, filter: filter),
                                             zones: ZoneScale.speed(womenStandard),
                                             sprint: SprintRule(thresholdKmh: womenStandard.sprintKmh,
                                                                minDuration: Self.standardSprintMinDuration),
                                             speedChange: speedChange)
            womenStandardHighSpeedMeters = own.zones
                .filter { $0.band.id == ZoneBand.highSpeedID || $0.band.id == ZoneBand.sprintID }
                .reduce(0) { $0 + $1.meters }
            womenStandardSprintMeters = own.zones.filter { $0.band.id == ZoneBand.sprintID }.reduce(0) { $0 + $1.meters }
            womenStandardSprints = own.sprints.filter { $0.duration >= Self.standardSprintMinDuration }.count
        } else {
            womenStandardHighSpeedMeters = nil
            womenStandardSprintMeters = nil
            womenStandardSprints = nil
        }

        if playedHeartRates.isEmpty {
            secondsAbove85 = nil
            secondsAbove90 = nil
        } else {
            secondsAbove85 = HeartRateAnalyzer.secondsAtOrAbove(playedHeartRates, bpm: 0.85 * maxHeartRate, intervals: record.intervals)
            secondsAbove90 = HeartRateAnalyzer.secondsAtOrAbove(playedHeartRates, bpm: 0.90 * maxHeartRate, intervals: record.intervals)
        }
        heartRateGaps = HeartRateGaps.find(samples: heartRates, intervals: record.intervals)
        heartRateCoverage = HeartRateCoverage.build(samples: heartRates, intervals: record.intervals, fastRunning: report.fastRunning)
        heartRateProfile = HeartRateProfile.build(samples: heartRates, intervals: record.intervals,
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
    /// All sprints together (optional: older indexes lack it).
    public var sprintMeters: Double?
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
    /// When the player gave `effort` on the phone (`SessionDetails.effortRatedAt`); `nil` for a watch rating and in indexes
    /// from before it existed, which `LateRating` reads as given on time.
    public var effortRatedAt: Date?
    /// Added by hand, without a recording (`SessionRecord.addedByHand`).
    public var addedByHand: Bool?
    /// Effort × the minutes of the whole recorded session (`recordedSeconds`).
    public var load: Double?
    /// Gains of 9+ km/h within 3 s up to 60 % of the top speed (optional: older indexes lack them).
    public var accelerations: Int?
    /// Kept in the data; the app does not show them, 1 Hz GPS measures them worse still.
    public var decelerations: Int?
    /// Standard bands for comparisons (optional: older indexes lack them): metres at or above
    /// 19.8 km/h, metres at or above 25.2 km/h and sprints at 25.2 km/h held for 2 s.
    public var standardHighSpeedMeters: Double?
    public var standardSprintMeters: Double?
    public var standardSprints: Int?
    /// The same on the women's standard bands, only with women's values chosen (`SessionAnalysis.womenStandardHighSpeedMeters`).
    public var womenStandardHighSpeedMeters: Double?
    public var womenStandardSprintMeters: Double?
    public var womenStandardSprints: Int?
    /// The high-speed and sprint entries `highSpeedMeters` and `sprints` used.
    public var speedThresholds: SpeedThresholds?
    /// Time at or above 85 % and 90 % of the maximum heart rate used.
    public var secondsAbove85: Double?
    public var secondsAbove90: Double?
    /// From the details and the match diary, for the season (optional: older indexes lack them).
    public var opponent: String?
    public var goalsFor: Int?
    public var goalsAgainst: Int?
    public var diary: MatchDiary?
    /// Litres drunk during the session, from the details (optional: older indexes lack it).
    public var drankLitres: Double?
    /// The end of the last active interval, pauses included (optional: older indexes lack it).
    public var endDate: Date?
    /// Guided fitness tests only.
    public var fitnessTest: FitnessTestOutcome?
    /// The saved pitch the session counts for, for the pitch list (optional: older indexes lack it
    /// until `reindexIfOutdated` fills it).
    public var pitchLink: SessionPitchLink?
    /// Pitch zones with at least `Achievements.zoneSeconds` of play, one bit per zone (`PitchZoneTotals.mask`);
    /// `nil` without a saved or marked outline, and in indexes made before it existed.
    public var pitchZonesVisited: Int?
    /// The heat map in small, for the sessions list; `nil` without one and in indexes made before it existed.
    public var heat: HeatThumbnail?
    /// The analysis that produced this summary; older ones are recomputed when it changes.
    public var analysisVersion: Int?
    /// The player's anchors (MSS, MAS, maximum heart rate) the numbers above used. Opening or
    /// editing the session analyses it with them again, so its screen shows what its row shows until a
    /// reindex moves every session to today's anchors (optional: older indexes lack it).
    public var context: AnalysisContext?

    /// 2: steady runs replace the whole-session heart-rate regression; accelerations count speed gains.
    /// 3: every summary carries its heart-rate profile for the per-second load.
    /// 4: standard-band values, the zone thresholds used and the time above 85 % and 90 % of max heart rate.
    /// 5: the 2-s top speed skips GPS jumps; standard sprints always need 2 s.
    /// 6: a steady run ends at its last GPS speed, not in a trailing gap.
    /// 7: a fix that jumps out and back is dropped before distance, sprints, top speed and accelerations;
    ///    a heart-rate reading holds at most to the end of its active interval.
    /// 8: every summary keeps the anchors it was analysed with (`context`).
    /// 9: the personal sprint entry rises smoothly from its guard to 80 % of the MSS (decision Z1).
    /// 10: every summary keeps its GPS share and the file an imported session came from (decisions O8, O9).
    /// 11: a segment the sprint gates reject (accuracy over 10 m, a speed jump over 6 m/s per s) no longer adds metres to
    ///     the sprint band; it counts at its slower neighbour's speed.
    /// 12: such a segment adds no metres to the high-speed band either (it stays below its lower edge).
    /// 13: a heart-rate sample outside `HeartRateProfile.validBpm` (25-250) is ignored by every heart-rate figure, as the
    ///     compact codec already drops it.
    /// 14: the same rule for the heart rate of steady runs and of the submax test phases.
    /// 15: the stored load is effort × the whole recorded session (start to the end of the last active interval), not
    ///     × the active minutes (decisions P13, Q1).
    /// 16: the stored sustained maximum heart rate of a wrist recording skips windows that hold a jump of more than
    ///     `HeartRateAnalyzer.artefactJumpBpm` between neighbouring readings (the personal maximum is learned from it).
    /// 17: the stored pitch zones (`pitchZonesVisited`) count a fix as on the pitch up to `PitchFinder.edgeToleranceMeters` (4 m)
    ///     outside the lines, not 5 % of the length and the width (it was 5.3 m and 3.4 m on a 105 x 68 m pitch, 1.4 m across a 27 m one).
    /// 18: every summary with a heat map keeps a small one for the sessions list (`heat`).
    /// 19: every summary keeps the metres of all its sprints together (`sprintMeters`).
    public static let currentAnalysisVersion = 19

    /// Seconds per heart rate during the active time (optional: older indexes lack it).
    public var heartRateProfile: HeartRateProfile?
    /// Share of the played time covered by usable GPS fixes (`SessionReport.gpsShare`). A match under
    /// `SeasonCalculator.minimumGPSShare` stays out of the card, the per-90 numbers and the trends (decision O8).
    /// `nil` without played time, and in indexes made before analysis version 10.
    public var gpsShare: Double?
    /// The file a session imported from another device came from (`SessionRecord.importedFrom`); such a match
    /// stays out of the card, the per-90 numbers and the trends (decision O9). `nil` for the app's own sessions.
    public var importedFrom: ActivityFileFormat?

    /// m/s, the top speed every record, season, card and league figure uses: held for 2 s, so one
    /// GPS jump cannot set it. Indexes saved before the 2-s value existed fall back to the 1-s one.
    public var robustTopSpeed: Double { sustainedTopSpeed ?? topSpeed }

    /// The whole recorded session, as `SessionRecord.recordedSeconds`; indexes from before `endDate` was stored fall back
    /// to the active time until the reindex fills it.
    public var recordedSeconds: Double {
        max(activeSeconds, endDate.map { $0.timeIntervalSince(startDate) } ?? 0)
    }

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
        sprintMeters = analysis.report.movement.sprints.reduce(0) { $0 + $1.meters }
        topSpeed = analysis.report.movement.topSpeed
        averageHeartRate = analysis.report.heartRate?.average
        maxHeartRate = analysis.report.heartRate?.maximum
        sustainedTopSpeed = analysis.report.movement.sustainedTopSpeed
        sustainedMaxHeartRate = analysis.report.heartRate?.sustainedMaximum
        steadyRuns = SteadyRunDetector.runs(record, sprintStarts: analysis.report.movement.sprints.map(\.start))
        effort = record.details.effort
        effortRatedAt = record.details.effort == nil ? nil : record.details.effortRatedAt
        addedByHand = record.addedByHand
        load = analysis.load
        accelerations = analysis.report.movement.accelerations.count
        decelerations = analysis.report.movement.decelerations.count
        standardHighSpeedMeters = analysis.standardHighSpeedMeters
        standardSprintMeters = analysis.standardSprintMeters
        standardSprints = analysis.standardSprints
        womenStandardHighSpeedMeters = analysis.womenStandardHighSpeedMeters
        womenStandardSprintMeters = analysis.womenStandardSprintMeters
        womenStandardSprints = analysis.womenStandardSprints
        speedThresholds = analysis.thresholds
        secondsAbove85 = analysis.secondsAbove85
        secondsAbove90 = analysis.secondsAbove90
        opponent = record.details.opponent
        goalsFor = record.details.goalsFor
        goalsAgainst = record.details.goalsAgainst
        diary = record.details.diary
        drankLitres = record.details.drankLitres
        endDate = record.bodySessionWindow.end
        fitnessTest = FitnessTestScorer.outcome(record)
        pitchLink = SessionPitchLink(record.details)
        pitchZonesVisited = analysis.pitchZones.flatMap { $0.estimatedPitch ? nil : $0.total.mask(minSeconds: Achievements.zoneSeconds) }
        heat = analysis.heatmap.flatMap(HeatThumbnail.init)
        analysisVersion = Self.currentAnalysisVersion
        context = analysis.context
        heartRateProfile = analysis.heartRateProfile
        gpsShare = analysis.report.gpsShare
        importedFrom = record.importedFrom
    }
}
