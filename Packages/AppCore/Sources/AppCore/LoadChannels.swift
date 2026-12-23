import Foundation

// Session load in three channels (docs/research/algorithms/LOAD.md 3.1): effort × minutes stays the
// headline number; heart-rate TRIMP shows that not every minute weighs the same; high-speed running
// and accelerations give the mechanical side. Defaults marked "app default" are our choices, not
// validated thresholds. Nothing here says anything about injuries.

/// Where a session's heart rate came from. Only fitness tests store it; for other sessions the
/// sampling rate tells: a chest strap sends every second, the watch's optical sensor about every 5 s.
public enum HeartRateSensor: String, Codable, Sendable, Hashable {
    case strap
    case optical
}

/// Seconds spent at each heart rate (1-bpm bins) during the active time. Stored in the session index
/// instead of a TRIMP, so the load can be recomputed when resting or maximum heart rate is learned later.
public struct HeartRateProfile: Codable, Sendable, Hashable {
    /// The beats per minute the analysis counts; the GPX and TCX imports keep only these (a design choice: a wider
    /// band would hold sensor dropouts and artefacts the analysis drops anyway).
    public static let validBpm: ClosedRange<Double> = 25...250

    /// The one rule for a stored sample: outside `validBpm` it does not count in the analysis, and the compact codec
    /// (`Binary`) does not write it, so a session reads the same before a backup and after a restore.
    public static func valid(_ samples: [HeartRateSample]) -> [HeartRateSample] {
        samples.filter { validBpm.contains($0.bpm) }
    }

    public var firstBpm: Int
    /// Seconds per bpm, starting at `firstBpm`.
    public var seconds: [Int]
    /// Active seconds without a usable heart rate.
    public var gapSeconds: Int
    public var sensor: HeartRateSensor

    public init(firstBpm: Int, seconds: [Int], gapSeconds: Int, sensor: HeartRateSensor) {
        self.firstBpm = firstBpm
        self.seconds = seconds
        self.gapSeconds = gapSeconds
        self.sensor = sensor
    }

    /// App default: samples at most this far apart are joined by a straight line.
    public static let interpolateSeconds = 10.0
    /// App default: across a longer gap a sample stands for this long on each side, about one optical
    /// sample interval; the rest is a gap. A held spike would otherwise count for half a minute.
    public static let holdSeconds = 5.0
    /// A median sample interval up to this means a chest strap.
    public static let strapMedianInterval = 2.0

    public var coveredSeconds: Int { seconds.reduce(0, +) }

    /// Per-second walk over the active intervals; `nil` without heart rate.
    public static func build(samples: [HeartRateSample], intervals: [ActiveInterval],
                             sensor known: HeartRateSensor? = nil) -> HeartRateProfile? {
        let sorted = samples.filter { Self.validBpm.contains($0.bpm) }.sorted { $0.time < $1.time }
        guard let first = sorted.first, let last = sorted.last else { return nil }
        let spans: [(Double, Double)] = intervals.isEmpty
            ? [(first.time, last.time)]
            : intervals.map { ($0.start, $0.end) }.sorted { $0.0 < $1.0 }
        var bins: [Int: Double] = [:]
        var gap = 0.0
        var index = 0
        for (start, end) in spans where end > start {
            var t = start
            while t < end {
                let step = min(1, end - t)
                let mid = t + step / 2
                if let bpm = value(at: mid, in: sorted, index: &index) {
                    bins[Int(bpm.rounded()), default: 0] += step
                } else {
                    gap += step
                }
                t += step
            }
        }
        guard let low = bins.keys.min(), let high = bins.keys.max() else { return nil }
        let seconds = (low...high).map { Int((bins[$0] ?? 0).rounded()) }
        return HeartRateProfile(firstBpm: low, seconds: seconds, gapSeconds: Int(gap.rounded()),
                                sensor: known ?? detectSensor(sorted))
    }

    /// The heart rate at `time` by the rules above, `nil` inside a gap. `index` is a cursor into `sorted` that only moves
    /// forward, so a walk over increasing times stays linear.
    static func value(at time: Double, in sorted: [HeartRateSample], index: inout Int) -> Double? {
        while index + 1 < sorted.count && sorted[index + 1].time <= time { index += 1 }
        let previous = sorted[index].time <= time ? sorted[index] : nil
        let next = previous == nil ? sorted[index] : (index + 1 < sorted.count ? sorted[index + 1] : nil)
        if let previous, let next, next.time - previous.time <= interpolateSeconds, next.time > previous.time {
            let share = (time - previous.time) / (next.time - previous.time)
            return previous.bpm + (next.bpm - previous.bpm) * share
        } else if let previous, time - previous.time <= holdSeconds {
            return previous.bpm
        } else if let next, next.time - time <= holdSeconds {
            return next.bpm
        }
        return nil
    }

    static func detectSensor(_ sorted: [HeartRateSample]) -> HeartRateSensor {
        let steps = zip(sorted.dropFirst(), sorted).map { $0.time - $1.time }.filter { $0 > 0 }
        guard let median = Stats.median(steps) else { return .optical }
        return median <= strapMedianInterval ? .strap : .optical
    }
}

/// Banister's exponential weighting (LOAD.md 2.1 [SS R5]). The player's "Values from" choice picks the set
/// (`ReferenceValues.weighting`); without a choice it is the men's.
public enum TRIMPWeighting: String, Sendable, Hashable {
    case men, women

    var coefficients: (a: Double, b: Double) {
        switch self {
        case .men: (0.64, 1.92)
        case .women: (0.86, 1.67)
        }
    }
}

/// Heart-rate load of one session for a given resting and maximum heart rate.
public struct HeartRateLoad: Sendable, Hashable {
    public var trimp: Double
    public var minutes: Double
    public var easyMinutes: Double
    public var moderateMinutes: Double
    /// Minutes at or above `BanisterTRIMP.hardReserve` of heart-rate reserve.
    public var hardMinutes: Double
    /// Share of the TRIMP that came from the hard minutes.
    public var hardShare: Double
    public var sensor: HeartRateSensor

    public var trimpPerMinute: Double { minutes > 0 ? trimp / minutes : 0 }
}

public enum BanisterTRIMP {
    /// Block limits as fractions of heart-rate reserve (LOAD.md 3.1): ≥ 0.8 is hard (≈ 86 % of maximum
    /// for 60/190 bpm), 0.6–0.8 moderate.
    public static let hardReserve = 0.8
    public static let moderateReserve = 0.6
    /// Quality gate (LOAD.md 3.1): heart-rate load only counts when gaps stay under this share of the
    /// active time and no more than `artifactShare` of it reads above maximum + 5.
    public static let maxGapShare = 0.2
    public static let artifactShare = 0.02
    public static let artifactMargin = 5.0

    public static func perMinute(reserve x: Double, weighting: TRIMPWeighting = .men) -> Double {
        let c = weighting.coefficients
        return x * c.a * exp(c.b * x)
    }

    /// `nil` when the heart rate fails the quality gate or the reserve is implausible.
    public static func load(_ profile: HeartRateProfile, restingHeartRate: Double, maxHeartRate: Double,
                            weighting: TRIMPWeighting = .men) -> HeartRateLoad? {
        let reserve = maxHeartRate - restingHeartRate
        let covered = Double(profile.coveredSeconds)
        guard reserve >= 40, covered >= 60 else { return nil }
        guard Double(profile.gapSeconds) / (covered + Double(profile.gapSeconds)) < maxGapShare else { return nil }
        var trimp = 0.0, hardTrimp = 0.0, easy = 0.0, moderate = 0.0, hard = 0.0, artifact = 0.0
        for (offset, seconds) in profile.seconds.enumerated() where seconds > 0 {
            let bpm = Double(profile.firstBpm + offset)
            let minutes = Double(seconds) / 60
            if bpm > maxHeartRate + artifactMargin { artifact += Double(seconds) }
            let x = min(1, max(0, (bpm - restingHeartRate) / reserve))
            let value = minutes * perMinute(reserve: x, weighting: weighting)
            trimp += value
            if x >= hardReserve {
                hard += minutes
                hardTrimp += value
            } else if x >= moderateReserve {
                moderate += minutes
            } else {
                easy += minutes
            }
        }
        guard artifact / covered <= artifactShare else { return nil }
        return HeartRateLoad(trimp: trimp, minutes: covered / 60, easyMinutes: easy, moderateMinutes: moderate,
                             hardMinutes: hard, hardShare: trimp > 0 ? hardTrimp / trimp : 0, sensor: profile.sensor)
    }
}

/// How hard a session was, for the fatigue time constants (LOAD.md 3.6).
public enum IntensityClass: String, Sendable, Hashable, CaseIterable {
    case easy, moderate, hard
}

/// Where the headline load of a session comes from.
public enum LoadSource: String, Sendable, Hashable {
    /// The player's effort rating × active minutes.
    case rated
    /// An effort filled in from the data after a skipped question (`EffortEstimate`) × minutes.
    case estimatedEffort
    /// Heart-rate TRIMP × the player's effort-per-TRIMP ratio.
    case heartRate
    /// The player's usual load per minute for that kind of session × active minutes.
    case duration
}

/// One session in all three channels.
public struct SessionLoad: Sendable, Hashable, Identifiable {
    public var id: UUID
    public var kind: SessionKind
    public var start: Date
    public var end: Date
    public var activeMinutes: Double
    /// Effort × minutes, rated or estimated (see `source`).
    public var load: Double
    public var source: LoadSource
    public var effort: Int?
    public var heartRate: HeartRateLoad?
    /// High-speed running and accelerations as a share of the player's typical match; `nil` without GPS.
    public var mechanical: Double?
    /// High-speed running alone as a share of the typical match.
    public var highSpeedShare: Double?
    public var intensity: IntensityClass
    /// The effort was entered long after the session (`LateRating`); the load still counts.
    public var ratedLate = false

    public var isEstimated: Bool { source != .rated }
}

/// Medians of the player's own matches (≥ 60 active minutes, the last ≤ 8), the references for
/// "a typical match" (LOAD.md 3.1 c, 3.6).
public struct MatchReference: Sendable, Hashable {
    /// Effort × minutes of a typical match; `loadMatches == 0` means the default.
    public var load: Double
    public var loadMatches: Int
    public var highSpeedMeters: Double
    public var highSpeedMatches: Int
    /// Speed-gain count (accelerations only: 1 Hz GPS cannot measure decelerations, `ACCELERATIONS.md`); `nil` until
    /// three matches have it.
    public var accelerations: Double?

    public static let minimumMinutes = 60.0
    public static let recentMatches = 8
    public static let minimumMatches = 3
    /// Effort 8 × 90 minutes (LOAD.md 3.6).
    public static let defaultLoad = 720.0
    /// Amateur regional players at 19.8–25.2 km/h with 10 Hz GPS [SS R68]; a 1 Hz watch probably reads
    /// lower, so this is a placeholder until three own matches exist.
    public static let defaultHighSpeedMeters = 500.0

    public static let typical = MatchReference(load: defaultLoad, loadMatches: 0, highSpeedMeters: defaultHighSpeedMeters,
                                               highSpeedMatches: 0, accelerations: nil)

    public static func learn(_ sessions: [SessionSummary], now: Date) -> MatchReference {
        let matches = sessions.filter { $0.kind == .match && $0.startDate <= now && $0.activeSeconds >= minimumMinutes * 60 }
            .sorted { $0.startDate > $1.startDate }
        let rated = matches.compactMap(\.load).filter { $0 > 0 }.prefix(recentMatches)
        let withGPS = matches.filter { $0.meters > 0 }.prefix(recentMatches)
        let changes = withGPS.compactMap { $0.accelerations.map(Double.init) }
        var reference = typical
        if rated.count >= minimumMatches, let median = Stats.median(Array(rated)) {
            reference.load = median
            reference.loadMatches = rated.count
        }
        if withGPS.count >= minimumMatches, let median = Stats.median(withGPS.map(SeasonCalculator.highSpeed)), median > 0 {
            reference.highSpeedMeters = median
            reference.highSpeedMatches = withGPS.count
        }
        if changes.count >= minimumMatches, let median = Stats.median(changes), median > 0 {
            reference.accelerations = median
        }
        return reference
    }
}

/// Everything learned from the player's history that turns a session into its channels.
public struct LoadCalibration: Sendable, Hashable {
    public var restingHeartRate: Double
    /// No two weeks of resting heart rate in Health yet: 60 bpm is assumed.
    public var restingIsDefault: Bool
    public var maxHeartRate: Double
    public var weighting: TRIMPWeighting
    /// Effort × minutes per TRIMP unit; `ratioSessions == 0` means the default.
    public var ratio: Double
    public var ratioSessions: Int
    public var match: MatchReference
    /// Usual effort × minutes per active minute, by kind of session.
    public var loadPerMinute: [SessionKind: Double]
    /// Goalkeepers barely run fast, so their mechanical channel stays off (LOAD.md 3.1 pitfalls).
    public var mechanicalEnabled: Bool
    public var fatigue: FatigueParameters

    public static let defaultRestingHeartRate = 60.0
    public static let restingWindowDays = 30
    public static let restingMinimumDays = 14
    /// Placeholder until the player rates sessions that also have heart rate (LOAD.md 3.1 a): for 60/190
    /// bpm, LOAD.md's 90-minute example (163 TRIMP) then reads 490, close to effort 5.5 × 90 min.
    public static let defaultRatio = 3.0
    /// The product owner asked for three rated sessions with heart rate (LOAD.md suggests five).
    public static let minimumRatioSessions = 3
    public static let recentRatioSessions = 10
    public static let historyDays = 42
    /// Effort 6 × 75 min and effort 8 × 90 min per minute, until three sessions of the kind are rated.
    public static let defaultLoadPerMinute: [SessionKind: Double] = [.training: 6, .match: 8]
    /// LOAD.md 3.1 c: high-speed running weighs more than accelerations, which 1 Hz GPS measures worse.
    public static let highSpeedWeight = 0.6
    /// Easy sessions longer than this count as moderate (LOAD.md 3.6: only ≤ 120 min was tested).
    public static let longEasyMinutes = 120.0

    public init(restingHeartRate: Double = defaultRestingHeartRate, restingIsDefault: Bool = true,
                maxHeartRate: Double = AppSettings.fallbackMaxHeartRate, weighting: TRIMPWeighting = .men,
                ratio: Double = defaultRatio, ratioSessions: Int = 0, match: MatchReference = .typical,
                loadPerMinute: [SessionKind: Double] = defaultLoadPerMinute, mechanicalEnabled: Bool = true,
                fatigue: FatigueParameters = .typical) {
        self.restingHeartRate = restingHeartRate
        self.restingIsDefault = restingIsDefault
        self.maxHeartRate = maxHeartRate
        self.weighting = weighting
        self.ratio = ratio
        self.ratioSessions = ratioSessions
        self.match = match
        self.loadPerMinute = loadPerMinute
        self.mechanicalEnabled = mechanicalEnabled
        self.fatigue = fatigue
    }

    /// Median of the last 30 days of resting heart rate from Health, once 14 days exist.
    public static func restingHeartRate(_ days: [DailyValue], now: Date) -> Double? {
        let start = now.addingTimeInterval(-Double(restingWindowDays) * 86_400)
        let recent = days.filter { $0.day > start && $0.day <= now && $0.value > 25 }.map(\.value)
        return recent.count >= restingMinimumDays ? Stats.median(recent) : nil
    }

    /// Learns every personal value the history allows; the residual-fatigue fit runs on the check-ins.
    /// `weighting` is the player's choice (`AppSettings.loadWeighting`); it has no default, so a call cannot leave it out.
    public static func learn(sessions: [SessionSummary], restingHeartRates: [DailyValue], maxHeartRate: Double,
                             weighting: TRIMPWeighting, position: PlayingPosition? = nil, wellness: [WellnessEntry] = [],
                             fixtures: [Fixture] = [], now: Date, calendar: Calendar) -> LoadCalibration {
        var calibration = LoadCalibration(maxHeartRate: maxHeartRate, weighting: weighting)
        if let resting = restingHeartRate(restingHeartRates, now: now) {
            calibration.restingHeartRate = resting
            calibration.restingIsDefault = false
        }
        calibration.mechanicalEnabled = position != .goalkeeper
        let past = sessions.filter { $0.startDate <= now }.sorted { $0.startDate > $1.startDate }
        calibration.match = MatchReference.learn(past, now: now)

        let paired = past.compactMap { s -> Double? in
            guard let load = s.load, load > 0, let trimp = calibration.heartRate(s)?.trimp, trimp > 0 else { return nil }
            return load / trimp
        }.prefix(recentRatioSessions)
        if paired.count >= minimumRatioSessions, let median = Stats.median(Array(paired)) {
            calibration.ratio = median
            calibration.ratioSessions = paired.count
        }

        let historyStart = now.addingTimeInterval(-Double(historyDays) * 86_400)
        for kind in SessionKind.allCases {
            let rated = past.filter { $0.kind == kind && $0.startDate >= historyStart && ($0.load ?? 0) > 0 && $0.activeSeconds >= 600 }
            if rated.count >= TargetLoad.minimumSessions, let load = Stats.median(rated.compactMap(\.load)),
               let minutes = Stats.median(rated.map { $0.recordedSeconds / 60 }), minutes > 0 {
                calibration.loadPerMinute[kind] = load / minutes
            }
        }
        if !wellness.isEmpty {
            let matches = PlayedMatch.from(sessions: past, fixtures: fixtures, now: now, calendar: calendar)
            calibration.fatigue = FatigueCalibration.fit(loads: past.map(calibration.load), wellness: wellness,
                                                         matchLoad: calibration.match.load, now: now, calendar: calendar,
                                                         context: ReadinessContext(matches: matches, wellness: wellness, calendar: calendar))
        }
        return calibration
    }

    public func heartRate(_ session: SessionSummary) -> HeartRateLoad? {
        session.heartRateProfile.flatMap {
            BanisterTRIMP.load($0, restingHeartRate: restingHeartRate, maxHeartRate: maxHeartRate, weighting: weighting)
        }
    }

    /// The session in all channels: effort × minutes when rated, otherwise estimated and flagged.
    public func load(_ session: SessionSummary) -> SessionLoad {
        let minutes = session.activeSeconds / 60
        let recordedMinutes = session.recordedSeconds / 60
        let heartRate = heartRate(session)
        let load: Double
        let source: LoadSource
        if let rated = session.load, rated > 0 {
            load = rated
            source = .rated
        } else if let heartRate {
            load = heartRate.trimp * ratio
            source = .heartRate
        } else {
            load = (loadPerMinute[session.kind] ?? Self.defaultLoadPerMinute[.training] ?? 6) * recordedMinutes
            source = .duration
        }
        var mechanical: Double?
        var highSpeed: Double?
        if mechanicalEnabled, session.meters > 0 {
            let hsr = SeasonCalculator.highSpeed(session) / match.highSpeedMeters
            highSpeed = hsr
            if let reference = match.accelerations, let a = session.accelerations {
                mechanical = Self.highSpeedWeight * hsr + (1 - Self.highSpeedWeight) * Double(a) / reference
            } else {
                mechanical = hsr
            }
        }
        return SessionLoad(id: session.id, kind: session.kind, start: session.startDate,
                           end: session.startDate.addingTimeInterval(session.activeSeconds), activeMinutes: minutes,
                           load: load, source: source, effort: session.effort, heartRate: heartRate, mechanical: mechanical,
                           highSpeedShare: highSpeed,
                           intensity: Self.intensity(effort: session.load == nil ? nil : session.effort, heartRate: heartRate,
                                                     kind: session.kind, minutes: minutes),
                           ratedLate: session.ratedLate)
    }

    /// LOAD.md 3.6, first rule that applies. A match of 45 minutes or more is hard like in the hard-day
    /// rule (PLANNING.md B2); without effort and heart rate a session is moderate.
    static func intensity(effort: Int?, heartRate: HeartRateLoad?, kind: SessionKind, minutes: Double) -> IntensityClass {
        if let effort, effort >= 7 { return .hard }
        if let heartRate, heartRate.hardMinutes >= 15 || heartRate.trimpPerMinute >= 1.7 { return .hard }
        if kind == .match && minutes >= HardDays.matchMinutes && effort == nil && heartRate == nil { return .hard }
        // A rating wins over the wrist: heart rate can make a rated session harder, never easier.
        let easy = effort.map { $0 <= 4 } ?? (heartRate.map { $0.trimpPerMinute < 0.85 } ?? false)
        if easy { return minutes > longEasyMinutes ? .moderate : .easy }
        return .moderate
    }
}

extension SessionSummary {
    /// Summaries saved before the heart-rate profile existed need one reindex to get it.
    public var needsHeartRateProfile: Bool {
        heartRateProfile == nil && averageHeartRate != nil
    }
}
