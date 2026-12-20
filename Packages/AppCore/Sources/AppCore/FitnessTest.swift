import Foundation

/// The two fitness tests the watch guides (research report section 4.2–4.4).
public enum FitnessTestKind: String, Codable, Sendable, CaseIterable {
    /// 3 × 3 min at 10, 11 and 12 km/h with 1 min rest; heart rate at each speed (HRex) is the result.
    case submax
    /// 30-15 Intermittent Fitness Test: maximal, the speed of the last completed stage (VIFT) is the result.
    case ift3015
}

/// What the watch stores with a test session. The result is computed from the samples, so a
/// better scorer later re-reads old tests the same way.
public struct FitnessTestRecord: Codable, Sendable, Hashable {
    public var kind: FitnessTestKind
    /// Session seconds when the first stage began.
    public var start: Double
    /// Submax only; the IFT speeds follow from the stage number.
    public var submax: SubmaxProtocol?
    /// Submax: stages run to the end. IFT: the last stage completed, as the player entered it.
    public var completedStages: Int
    /// `nil` in tests recorded before the source was stored: those used the watch sensor.
    public var heartRateSource: FitnessHeartRateSource?

    public init(kind: FitnessTestKind, start: Double, submax: SubmaxProtocol? = nil, completedStages: Int,
                heartRateSource: FitnessHeartRateSource? = nil) {
        self.kind = kind
        self.start = start
        self.submax = kind == .submax ? (submax ?? .standard) : nil
        self.completedStages = max(0, completedStages)
        self.heartRateSource = heartRateSource
    }
}

// MARK: Submaximal run

public enum SubmaxPhase: Sendable, Equatable {
    case stage(index: Int, elapsed: Double, remaining: Double)
    case rest(next: Int, remaining: Double)
    /// Standing still after the last stage while the heart-rate recovery is measured.
    case recovery(remaining: Double)
    case done
}

/// Shushan et al. 2022 list 3 × 3 min at 10, 11 and 12 km/h with 1 min between as a team-sport
/// protocol; heart rate is averaged over the last minute of each stage (Buchheit 2014).
public struct SubmaxProtocol: Codable, Sendable, Hashable {
    public var speedsKmh: [Double]
    public var stageSeconds: Double
    public var restSeconds: Double
    /// The end of each stage the heart rate is averaged over.
    public var captureSeconds: Double
    public var recoverySeconds: Double

    public static let standard = SubmaxProtocol(
        speedsKmh: [10, 11, 12], stageSeconds: 180, restSeconds: 60, captureSeconds: 60, recoverySeconds: 60
    )

    public init(speedsKmh: [Double], stageSeconds: Double, restSeconds: Double, captureSeconds: Double, recoverySeconds: Double) {
        self.speedsKmh = speedsKmh
        self.stageSeconds = stageSeconds
        self.restSeconds = restSeconds
        self.captureSeconds = min(captureSeconds, stageSeconds)
        self.recoverySeconds = recoverySeconds
    }

    public func stageStart(_ index: Int) -> Double {
        Double(index) * (stageSeconds + restSeconds)
    }

    public func stageEnd(_ index: Int) -> Double {
        stageStart(index) + stageSeconds
    }

    /// From the first stage's start to the end of the last stage.
    public var runSeconds: Double {
        speedsKmh.isEmpty ? 0 : stageEnd(speedsKmh.count - 1)
    }

    public var totalSeconds: Double { runSeconds + recoverySeconds }

    /// `elapsed` counts from the first stage's start.
    public func phase(at elapsed: Double) -> SubmaxPhase {
        guard !speedsKmh.isEmpty else { return .done }
        let t = max(0, elapsed)
        if t >= runSeconds {
            let left = totalSeconds - t
            return left > 0 ? .recovery(remaining: left) : .done
        }
        let block = stageSeconds + restSeconds
        let index = min(Int(t / block), speedsKmh.count - 1)
        let inBlock = t - stageStart(index)
        if inBlock < stageSeconds {
            return .stage(index: index, elapsed: inBlock, remaining: stageSeconds - inBlock)
        }
        return .rest(next: index + 1, remaining: block - inBlock)
    }

    /// The heart rate that counts is being recorded.
    public func isCapturing(at elapsed: Double) -> Bool {
        if case .stage(_, _, let remaining) = phase(at: elapsed) { return remaining <= captureSeconds }
        return false
    }
}

public enum PaceGuidance: Sendable, Equatable {
    case noSignal, tooSlow, onPace, tooFast
}

/// Live pace on the watch. 1 Hz GPS is noisy second to second, so the speed is taken over the
/// last few seconds and the band is wider than a running track would need.
public enum PaceGuide {
    public static let toleranceKmh = 0.5
    public static let windowSeconds = 10.0
    /// The first seconds of a stage are for speeding up; no haptic then.
    public static let settleSeconds = 15.0

    /// km/h over the last `window` seconds before `now`; `nil` with too little tracked time.
    public static func speedKmh(_ samples: [LocationSample], now: Double, window: Double = windowSeconds,
                                filter: TrackFilter = TrackFilter()) -> Double? {
        let recent = samples.filter { $0.time > now - window - 2 && $0.time <= now }
        let segments = MovementAnalyzer.segments(recent, filter: filter)
        var meters = 0.0, seconds = 0.0
        for segment in segments {
            let overlap = min(segment.end, now) - max(segment.start, now - window)
            guard overlap > 0, segment.duration > 0 else { continue }
            meters += segment.meters * overlap / segment.duration
            seconds += overlap
        }
        guard seconds >= window / 2 else { return nil }
        return meters / seconds * 3.6
    }

    public static func guidance(speedKmh: Double?, targetKmh: Double, tolerance: Double = toleranceKmh) -> PaceGuidance {
        guard let speedKmh else { return .noSignal }
        if speedKmh < targetKmh - tolerance { return .tooSlow }
        if speedKmh > targetKmh + tolerance { return .tooFast }
        return .onPace
    }
}

// MARK: 30-15 Intermittent Fitness Test

public enum IFTCue: Sendable, Equatable {
    /// Three seconds before a run starts.
    case getReady(stage: Int)
    case start(stage: Int)
    /// The player should be at the next 20 m line now.
    case line
    /// 30 s are over: walk to the nearest line.
    case stop(stage: Int)
}

public enum IFTPhase: Sendable, Equatable {
    case run(stage: Int, elapsed: Double, remaining: Double)
    case recover(next: Int, remaining: Double)
}

/// Buchheit 2008: 30 s shuttle runs over 40 m with 15 s walking recovery, starting at 8 km/h and
/// 0.5 km/h faster each 45 s stage; VIFT is the speed of the last completed stage. Each turn is
/// allowed 0.7 s. The line beeps are reconstructed from that geometry and allowance, not copied
/// from the official audio file, which stays the reference for results compared with other players.
public enum IFT3015 {
    public static let startKmh = 8.0
    public static let stepKmh = 0.5
    public static let runSeconds = 30.0
    public static let recoverySeconds = 15.0
    public static var stageSeconds: Double { runSeconds + recoverySeconds }
    public static let shuttleMeters = 40.0
    public static let lineMeters = 20.0
    public static let zoneMeters = 3.0
    public static let turnSeconds = 0.7
    public static let getReadySeconds = 3.0
    /// 8 km/h + 0.5 × 23 = 19.5 km/h; beyond what any footballer runs in this test.
    public static let maxStage = 24

    /// Stages count from 1.
    public static func speedKmh(stage: Int) -> Double {
        startKmh + stepKmh * Double(max(1, stage) - 1)
    }

    public static func stageStart(_ stage: Int) -> Double {
        Double(max(1, stage) - 1) * stageSeconds
    }

    public static func vift(lastCompletedStage: Int) -> Double? {
        lastCompletedStage >= 1 ? speedKmh(stage: min(lastCompletedStage, maxStage)) : nil
    }

    /// Seconds into the run at which each 20 m line is reached; a turn at every end line costs 0.7 s.
    /// From an end line the turns come after 40, 80, … m; from the middle line after 20, 60, … m.
    public static func lineTimes(stage: Int) -> [Double] {
        let metersPerSecond = speedKmh(stage: stage) / 3.6
        let fromMiddle = startsAtMiddle(stage: stage)
        var times: [Double] = []
        var k = 1
        while true {
            let turns = Double(fromMiddle ? k / 2 : (k - 1) / 2)
            let t = Double(k) * lineMeters / metersPerSecond + turns * turnSeconds
            guard t < runSeconds - 0.25 else { break }
            times.append(t)
            k += 1
        }
        return times
    }

    /// Whether the stage's run starts at the middle line. Stage 1 starts at an end line; each later run
    /// starts at the line nearest to where the beeps put the player when the previous run stopped,
    /// the line the 15 s walk goes to (Buchheit 2008; the app's step "walk to the nearest line").
    public static func startsAtMiddle(stage: Int) -> Bool {
        middleStarts[min(max(1, stage), middleStarts.count) - 1]
    }

    private static let middleStarts: [Bool] = {
        var fromMiddle = false
        var result: [Bool] = []
        for stage in 1...(maxStage + 1) {
            result.append(fromMiddle)
            let meters = pacedMeters(after: runSeconds, metersPerSecond: speedKmh(stage: stage) / 3.6, fromMiddle: fromMiddle)
            // Position between the end lines (0…40 m) on the back-and-forth course.
            let lap = ((fromMiddle ? lineMeters : 0) + meters).truncatingRemainder(dividingBy: 2 * shuttleMeters)
            let position = lap <= shuttleMeters ? lap : 2 * shuttleMeters - lap
            fromMiddle = abs(position - lineMeters) < min(position, shuttleMeters - position)
        }
        return result
    }()

    /// Metres from the start line the beeps have covered after `seconds` of a run, pausing 0.7 s at each end line.
    static func pacedMeters(after seconds: Double, metersPerSecond: Double, fromMiddle: Bool) -> Double {
        var time = 0.0, meters = 0.0
        var turnAt = fromMiddle ? lineMeters : shuttleMeters
        while true {
            let reached = time + (turnAt - meters) / metersPerSecond
            if reached >= seconds { return meters + (seconds - time) * metersPerSecond }
            meters = turnAt
            time = reached + turnSeconds
            if time >= seconds { return meters }
            turnAt += shuttleMeters
        }
    }

    /// `elapsed` counts from the first stage's start.
    public static func phase(at elapsed: Double) -> IFTPhase {
        let t = max(0, elapsed)
        let stage = Int(t / stageSeconds) + 1
        let inStage = t - stageStart(stage)
        if inStage < runSeconds {
            return .run(stage: stage, elapsed: inStage, remaining: runSeconds - inStage)
        }
        return .recover(next: stage + 1, remaining: stageSeconds - inStage)
    }

    /// The cues whose moment falls in (`from`, `to`]; the watch calls it on every tick with the
    /// previous and the current elapsed time, so a late tick never skips a beep.
    public static func cues(from: Double, to: Double) -> [IFTCue] {
        timedCues(from: from, to: to).map(\.1)
    }

    /// Seconds from `time` to the next cue, `nil` after the last one; the watch sleeps until then so a beep is played on
    /// its own moment, not at the next tick.
    public static func secondsToNextCue(after time: Double) -> Double? {
        let horizon = 2 * stageSeconds
        return timedCues(from: time, to: time + horizon).first.map { $0.0 - time }
    }

    private static func timedCues(from: Double, to: Double) -> [(Double, IFTCue)] {
        guard to > from else { return [] }
        var cues: [(Double, IFTCue)] = []
        let first = max(1, Int(max(0, from) / stageSeconds) + 1)
        let last = min(maxStage, Int(max(0, to) / stageSeconds) + 2)
        guard first <= last else { return [] }
        for stage in first...last {
            let start = stageStart(stage)
            if stage > 1 { cues.append((start - getReadySeconds, .getReady(stage: stage))) }
            cues.append((start, .start(stage: stage)))
            for line in lineTimes(stage: stage) { cues.append((start + line, .line)) }
            cues.append((start + runSeconds, .stop(stage: stage)))
        }
        return cues
            .filter { $0.0 > from && $0.0 <= to }
            .sorted { $0.0 < $1.0 }
    }
}

// MARK: Scoring

public struct SubmaxStageResult: Codable, Sendable, Hashable {
    public var targetKmh: Double
    /// Mean over the stage's last minute; `nil` with too few samples.
    public var heartRate: Double?
    /// GPS speed over the same minute.
    public var speedKmh: Double?
    /// Standard deviation of the heart rate over that minute; `nil` in tests scored before it was kept.
    public var heartRateSpread: Double?

    public init(targetKmh: Double, heartRate: Double?, speedKmh: Double?, heartRateSpread: Double? = nil) {
        self.targetKmh = targetKmh
        self.heartRate = heartRate
        self.speedKmh = speedKmh
        self.heartRateSpread = heartRateSpread
    }

    /// A stage run off pace says little about fitness and is left out of the trend.
    public var onPace: Bool {
        guard let speedKmh else { return false }
        return abs(speedKmh - targetKmh) <= FitnessTestScorer.paceToleranceKmh
    }

    /// A heart rate that swings this much within a minute is a loose band or cadence lock, not a steady state.
    public var steadyHeartRate: Bool {
        (heartRateSpread ?? 0) <= FitnessTestScorer.maxHeartRateSpread
    }

    public var comparable: Bool { onPace && heartRate != nil && steadyHeartRate }
}

/// A test's result; kept in the session summary so lists and the trend need no record.
public struct FitnessTestOutcome: Codable, Sendable, Hashable {
    public var kind: FitnessTestKind
    public var stages: [SubmaxStageResult]
    /// Heart-rate drop in the minute after the last stage (HRR60), bpm.
    public var recoveryDrop: Double?
    /// 30-15 IFT: speed of the last completed stage, km/h.
    public var viftKmh: Double?
    public var lastCompletedStage: Int?
    /// All stages of the protocol were run.
    public var complete: Bool
    /// The player's own value, else the looked-up weather.
    public var temperatureC: Double?
    public var heartRateSource: FitnessHeartRateSource?
    /// Relative humidity from the looked-up weather, %. Optional, so older summaries still decode.
    public var humidityPercent: Double?

    public init(kind: FitnessTestKind, stages: [SubmaxStageResult] = [], recoveryDrop: Double? = nil, viftKmh: Double? = nil,
                lastCompletedStage: Int? = nil, complete: Bool, temperatureC: Double? = nil,
                heartRateSource: FitnessHeartRateSource? = nil, humidityPercent: Double? = nil) {
        self.kind = kind
        self.stages = stages
        self.recoveryDrop = recoveryDrop
        self.viftKmh = viftKmh
        self.lastCompletedStage = lastCompletedStage
        self.complete = complete
        self.temperatureC = temperatureC
        self.heartRateSource = heartRateSource
        self.humidityPercent = humidityPercent
    }

    /// Old tests without a stored source all used the watch sensor.
    public var effectiveHeartRateSource: FitnessHeartRateSource { heartRateSource ?? .watch }

    /// The fastest stage that counts.
    public var keyStage: SubmaxStageResult? {
        stages.last { $0.comparable }
    }

    /// Heart rate at 11 km/h, corrected for the pace actually run. Computed from the stored
    /// stages, so tests saved before this scoring existed are scored the same way.
    public func score(historicalSlope: Double? = nil) -> SubmaxScore? {
        guard kind == .submax else { return nil }
        let valid = stages.compactMap { stage -> (speed: Double, bpm: Double)? in
            guard stage.comparable, let speed = stage.speedKmh, let bpm = stage.heartRate else { return nil }
            return (speed, bpm)
        }
        guard !valid.isEmpty else { return nil }
        let reference = SubmaxScore.referenceKmh
        if valid.count >= 2, let line = LineFit.leastSquares(valid.map { (x: $0.speed, y: $0.bpm) }),
           SubmaxScore.plausibleSlope.contains(line.slope) {
            return SubmaxScore(heartRate: line.intercept + line.slope * reference, slope: line.slope, lessPrecise: false,
                               stages: valid.count)
        }
        let slope = historicalSlope ?? SubmaxScore.defaultSlope
        let corrected = valid.map { $0.bpm + slope * (reference - $0.speed) }
        return SubmaxScore(heartRate: corrected.reduce(0, +) / Double(corrected.count), slope: slope, lessPrecise: true,
                           stages: valid.count)
    }
}

/// The test's result as one number: heart rate at 11 km/h on the test's own heart-rate–speed line.
/// The line removes the pace error a ±0.7 km/h band leaves (docs/research/algorithms/FITNESS.md 2.1 A).
public struct SubmaxScore: Sendable, Equatable {
    /// The middle stage: the least extrapolation from the three speeds.
    public static let referenceKmh = 11.0
    /// bpm per km/h; a fitted slope outside this range is a pacing or sensor problem [Inferred].
    public static let plausibleSlope = 2.0...12.0
    /// Until two earlier tests give the player's own slope [Inferred].
    public static let defaultSlope = 5.0

    /// bpm at `referenceKmh`.
    public var heartRate: Double
    /// bpm per km/h used for the correction.
    public var slope: Double
    /// From one stage, or a line outside the plausible range, with a slope from earlier tests.
    public var lessPrecise: Bool
    /// Stages on pace with a steady heart rate.
    public var stages: Int
}

public enum FitnessTestScorer {
    /// |GPS speed − target| allowed for a stage to count; wider than the live band because 1 Hz
    /// GPS over a curve or near buildings reads a little low.
    public static let paceToleranceKmh = 0.7
    /// The watch sensor gives about one value every 5 s, 12 in the stage minute; fewer is a gap.
    public static let minHeartSamples = 6
    /// bpm; a wider spread over the stage minute leaves the stage out [Inferred, FITNESS.md 2.1].
    public static let maxHeartRateSpread = 8.0
    /// Seconds of the stage-capture minute that must be tracked by GPS.
    public static let minTrackedSeconds = 30.0
    /// Heart rate at the end of a stage and after recovery: mean over this many seconds.
    public static let pointWindow = 10.0

    public static func outcome(_ record: SessionRecord, filter: TrackFilter = TrackFilter()) -> FitnessTestOutcome? {
        guard let test = record.fitnessTest else { return nil }
        let temperature = record.details.effectiveTemperatureC
        let humidity = record.details.relativeHumidityPercent
        switch test.kind {
        case .ift3015:
            let stage = test.completedStages >= 1 ? min(test.completedStages, IFT3015.maxStage) : nil
            return FitnessTestOutcome(kind: .ift3015, viftKmh: stage.flatMap { IFT3015.vift(lastCompletedStage: $0) },
                                      lastCompletedStage: stage, complete: stage != nil, temperatureC: temperature,
                                      heartRateSource: test.heartRateSource, humidityPercent: humidity)
        case .submax:
            let plan = test.submax ?? .standard
            let heartRates = HeartRateProfile.valid(record.heartRates).sorted { $0.time < $1.time }
            let segments = MovementAnalyzer.segments(record.locations, filter: filter)
            let done = min(test.completedStages, plan.speedsKmh.count)
            let stages = (0..<done).map { index -> SubmaxStageResult in
                let end = test.start + plan.stageEnd(index)
                let from = end - plan.captureSeconds
                let values = heartRates.filter { $0.time >= from && $0.time < end }.map(\.bpm)
                let stats = values.count >= minHeartSamples ? Stats(values) : nil
                return SubmaxStageResult(
                    targetKmh: plan.speedsKmh[index],
                    heartRate: stats?.mean,
                    speedKmh: speedKmh(segments, from: from, to: end),
                    heartRateSpread: stats?.sd
                )
            }
            var drop: Double?
            if done == plan.speedsKmh.count, done > 0 {
                let end = test.start + plan.stageEnd(done - 1)
                let after = end + plan.recoverySeconds
                if let atEnd = meanHeartRate(heartRates, from: end - pointWindow, to: end, minSamples: 1, includingEnd: false),
                   let later = meanHeartRate(heartRates, from: after - pointWindow / 2, to: after + pointWindow / 2, minSamples: 1) {
                    drop = atEnd - later
                }
            }
            return FitnessTestOutcome(kind: .submax, stages: stages, recoveryDrop: drop,
                                      complete: done == plan.speedsKmh.count && done > 0, temperatureC: temperature,
                                      heartRateSource: test.heartRateSource, humidityPercent: humidity)
        }
    }

    /// A stage window leaves its last instant out: the sample there may already belong to the break.
    static func meanHeartRate(_ samples: [HeartRateSample], from: Double, to: Double, minSamples: Int,
                              includingEnd: Bool = true) -> Double? {
        let values = samples.filter { $0.time >= from && (includingEnd ? $0.time <= to : $0.time < to) }.map(\.bpm)
        guard values.count >= minSamples, !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    static func speedKmh(_ segments: [TrackSegment], from: Double, to: Double) -> Double? {
        var meters = 0.0, seconds = 0.0
        for segment in segments where segment.end > from && segment.start < to && segment.duration > 0 {
            let overlap = min(segment.end, to) - max(segment.start, from)
            meters += segment.meters * overlap / segment.duration
            seconds += overlap
        }
        guard seconds >= minTrackedSeconds else { return nil }
        return meters / seconds * 3.6
    }
}

// MARK: Trend

public enum FitnessTrendVerdict: Sendable, Equatable {
    /// Heart rate at the same speed lower by at least 4.5 %.
    case fitter
    /// Lower by 3–4.5 %: beyond one test's typical error, short of the threshold for a true change.
    case probablyFitter
    case noClearChange
    case probablyLessFit
    case lessFit
}

public struct FitnessTestComparison: Sendable, Equatable {
    public var speedKmh: Double
    /// Pace-corrected heart rate at the start and the end of the compared period (on the trend line with 3+ tests).
    public var earlierBpm: Double
    public var laterBpm: Double
    public var days: Int
    public var verdict: FitnessTrendVerdict
    /// Temperature, humidity or time of day differ enough to move the heart rate on their own.
    public var conditionsDiffer: Bool
    /// Tests in the comparison, all measured with `source`.
    public var tests: Int
    /// A robust line through 3 or more tests rather than the difference of two.
    public var robustLine: Bool
    public var source: FitnessHeartRateSource
    /// Submax tests left out because they used the other heart-rate sensor.
    public var otherSourceTests: Int
    /// At least one compared value came from a single stage or a borrowed slope.
    public var lessPrecise: Bool

    public var changePercent: Double { (laterBpm - earlierBpm) / earlierBpm * 100 }
}

public struct DatedFitnessTest: Sendable, Equatable {
    public var date: Date
    public var outcome: FitnessTestOutcome

    public init(date: Date, outcome: FitnessTestOutcome) {
        self.date = date
        self.outcome = outcome
    }
}

public struct ScoredFitnessTest: Sendable, Equatable {
    public var test: DatedFitnessTest
    public var score: SubmaxScore

    public var date: Date { test.date }
    public var source: FitnessHeartRateSource { test.outcome.effectiveHeartRateSource }
}

/// The submax trend over every comparable test (docs/research/algorithms/FITNESS.md 2.1 B).
/// HRex varies about 3 % between single tests (Buchheit 2014, typical error); in 225 test
/// comparisons in professional players 4.5 % was the best threshold for a true change in
/// fitness (Altmann et al. 2021, IJSPP). Chest strap and watch sensor are never compared.
public enum FitnessTestTrend {
    public static let changePercent = 4.5
    public static let probablePercent = 3.0
    public static let minDays = 14
    /// A line needs 3 tests over 4 weeks; fewer gives the plain difference.
    public static let lineMinTests = 3
    public static let lineMinDays = 28
    /// Tests older than this before the latest one are left out while newer ones span `minDays`.
    public static let windowDays = 84
    public static let maxTemperatureDifference = 8.0
    /// Percentage points of relative humidity; our choice, like the 8 °C.
    public static let maxHumidityDifference = 20.0
    public static let maxHourDifference = 4

    public static func verdict(changePercent change: Double) -> FitnessTrendVerdict {
        if change <= -Self.changePercent { return .fitter }
        if change <= -probablePercent { return .probablyFitter }
        if change >= Self.changePercent { return .lessFit }
        if change >= probablePercent { return .probablyLessFit }
        return .noClearChange
    }

    /// Every submax test with a score, oldest first. A test with one usable stage borrows the
    /// median slope of the player's earlier tests once there are two of them.
    public static func scored(_ tests: [DatedFitnessTest]) -> [ScoredFitnessTest] {
        var slopes: [Double] = []
        var result: [ScoredFitnessTest] = []
        for test in tests.filter({ $0.outcome.kind == .submax }).sorted(by: { $0.date < $1.date }) {
            let historical = slopes.count >= 2 ? Stats.median(slopes) : nil
            guard let score = test.outcome.score(historicalSlope: historical) else { continue }
            if !score.lessPrecise { slopes.append(score.slope) }
            result.append(ScoredFitnessTest(test: test, score: score))
        }
        return result
    }

    /// The tests the trend compares: the latest test's sensor only, the last 12 weeks, at least 14 days apart.
    public static func comparable(_ tests: [DatedFitnessTest], calendar: Calendar = Calendar(identifier: .gregorian)) -> [ScoredFitnessTest] {
        let all = scored(tests)
        guard let latest = all.last else { return [] }
        let same = all.filter { $0.source == latest.source }
        let recent = same.filter { days(from: $0.date, to: latest.date, calendar: calendar) <= windowDays }
        if let first = recent.first, days(from: first.date, to: latest.date, calendar: calendar) >= minDays {
            return recent
        }
        guard let base = same.last(where: { days(from: $0.date, to: latest.date, calendar: calendar) >= minDays }) else { return [latest] }
        return [base, latest]
    }

    public static func trend(_ tests: [DatedFitnessTest], calendar: Calendar = Calendar(identifier: .gregorian)) -> FitnessTestComparison? {
        let used = comparable(tests, calendar: calendar)
        guard used.count >= 2, let first = used.first, let latest = used.last else { return nil }
        let span = days(from: first.date, to: latest.date, calendar: calendar)
        guard span >= minDays else { return nil }
        var before = first.score.heartRate
        var after = latest.score.heartRate
        let points = used.map { (x: Double(days(from: first.date, to: $0.date, calendar: calendar)), y: $0.score.heartRate) }
        let line = used.count >= lineMinTests && span >= lineMinDays ? LineFit.theilSen(points) : nil
        if let line {
            before = line.value(at: 0)
            after = line.value(at: Double(span))
        }
        return FitnessTestComparison(
            speedKmh: SubmaxScore.referenceKmh, earlierBpm: before, laterBpm: after, days: span,
            verdict: verdict(changePercent: (after - before) / before * 100),
            conditionsDiffer: used.dropLast().contains { conditionsDiffer($0.test, latest.test, calendar: calendar) },
            tests: used.count, robustLine: line != nil, source: latest.source,
            otherSourceTests: scored(tests).filter { $0.source != latest.source }.count,
            lessPrecise: used.contains { $0.score.lessPrecise }
        )
    }

    public static func conditionsDiffer(_ a: DatedFitnessTest, _ b: DatedFitnessTest, calendar: Calendar) -> Bool {
        if let ta = a.outcome.temperatureC, let tb = b.outcome.temperatureC, abs(ta - tb) >= maxTemperatureDifference {
            return true
        }
        if let ra = a.outcome.humidityPercent, let rb = b.outcome.humidityPercent, abs(ra - rb) >= maxHumidityDifference {
            return true
        }
        let ha = calendar.component(.hour, from: a.date), hb = calendar.component(.hour, from: b.date)
        let hours = abs(ha - hb)
        return min(hours, 24 - hours) >= maxHourDifference
    }

    static func days(from: Date, to: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day ?? 0
    }
}

// MARK: 30-15 IFT trend

/// The latest VIFT against the previous one, as a change in stages read in steps (research note 06, Buchheit 2021 and
/// Thomas 2016, both pro or semi-pro, no amateur value found): one stage (0.5 km/h) is the typical error, 2 stages
/// (1 km/h) a probable change, 3 stages (1.5 km/h) a clear one. The first IFT test is a trial run that judges nothing,
/// so the comparison with it has no grade.
public enum IFTGrade: Sendable, Equatable {
    case withinError, likely, clear

    public static let likelyStages = 2
    public static let clearStages = 3
}

public struct IFTComparison: Sendable, Equatable {
    public var latestKmh: Double
    public var previousKmh: Double
    /// Positive: faster.
    public var stageChange: Int
    public var days: Int
    public var tests: Int

    public var kmhChange: Double { Double(stageChange) * IFT3015.stepKmh }

    /// `nil` while the earlier test is the player's first (the trial run): nothing is judged against it.
    public var grade: IFTGrade? {
        guard tests >= 3 else { return nil }
        switch abs(stageChange) {
        case ..<IFTGrade.likelyStages: return .withinError
        case ..<IFTGrade.clearStages: return .likely
        default: return .clear
        }
    }
}

public enum IFTTrend {
    public static func latest(_ tests: [DatedFitnessTest], calendar: Calendar = Calendar(identifier: .gregorian)) -> IFTComparison? {
        let ift = tests.filter { $0.outcome.kind == .ift3015 && $0.outcome.lastCompletedStage != nil }.sorted { $0.date < $1.date }
        guard ift.count >= 2, let latest = ift.last, let previous = ift.dropLast().last,
              let now = latest.outcome.lastCompletedStage, let before = previous.outcome.lastCompletedStage,
              let latestKmh = latest.outcome.viftKmh, let previousKmh = previous.outcome.viftKmh else { return nil }
        return IFTComparison(latestKmh: latestKmh, previousKmh: previousKmh, stageChange: now - before,
                             days: FitnessTestTrend.days(from: previous.date, to: latest.date, calendar: calendar), tests: ift.count)
    }
}
