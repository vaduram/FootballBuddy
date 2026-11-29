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

    /// Seconds into the run at which each 20 m line is reached; a turn at every 40 m end costs 0.7 s.
    public static func lineTimes(stage: Int) -> [Double] {
        let metersPerSecond = speedKmh(stage: stage) / 3.6
        var times: [Double] = []
        var k = 1
        while true {
            let turns = Double((k - 1) / 2)
            let t = Double(k) * lineMeters / metersPerSecond + turns * turnSeconds
            guard t < runSeconds - 0.25 else { break }
            times.append(t)
            k += 1
        }
        return times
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
            .map(\.1)
    }
}

// MARK: Scoring

public struct SubmaxStageResult: Codable, Sendable, Hashable {
    public var targetKmh: Double
    /// Mean over the stage's last minute; `nil` with too few samples.
    public var heartRate: Double?
    /// GPS speed over the same minute.
    public var speedKmh: Double?

    public init(targetKmh: Double, heartRate: Double?, speedKmh: Double?) {
        self.targetKmh = targetKmh
        self.heartRate = heartRate
        self.speedKmh = speedKmh
    }

    /// A stage run off pace says little about fitness and is left out of the trend.
    public var onPace: Bool {
        guard let speedKmh else { return false }
        return abs(speedKmh - targetKmh) <= FitnessTestScorer.paceToleranceKmh
    }

    public var comparable: Bool { onPace && heartRate != nil }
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
    public var temperatureC: Double?
    public var heartRateSource: FitnessHeartRateSource?

    public init(kind: FitnessTestKind, stages: [SubmaxStageResult] = [], recoveryDrop: Double? = nil, viftKmh: Double? = nil,
                lastCompletedStage: Int? = nil, complete: Bool, temperatureC: Double? = nil,
                heartRateSource: FitnessHeartRateSource? = nil) {
        self.kind = kind
        self.stages = stages
        self.recoveryDrop = recoveryDrop
        self.viftKmh = viftKmh
        self.lastCompletedStage = lastCompletedStage
        self.complete = complete
        self.temperatureC = temperatureC
        self.heartRateSource = heartRateSource
    }

    /// Old tests without a stored source all used the watch sensor.
    public var effectiveHeartRateSource: FitnessHeartRateSource { heartRateSource ?? .watch }

    /// The fastest stage that counts: the speed the trend compares.
    public var keyStage: SubmaxStageResult? {
        stages.last { $0.comparable }
    }
}

public enum FitnessTestScorer {
    /// |GPS speed − target| allowed for a stage to count; wider than the live band because 1 Hz
    /// GPS over a curve or near buildings reads a little low.
    public static let paceToleranceKmh = 0.7
    public static let minHeartSamples = 3
    /// Seconds of the stage-capture minute that must be tracked by GPS.
    public static let minTrackedSeconds = 30.0
    /// Heart rate at the end of a stage and after recovery: mean over this many seconds.
    public static let pointWindow = 10.0

    public static func outcome(_ record: SessionRecord, filter: TrackFilter = TrackFilter()) -> FitnessTestOutcome? {
        guard let test = record.fitnessTest else { return nil }
        let temperature = record.details.temperatureC
        switch test.kind {
        case .ift3015:
            let stage = test.completedStages >= 1 ? min(test.completedStages, IFT3015.maxStage) : nil
            return FitnessTestOutcome(kind: .ift3015, viftKmh: stage.flatMap { IFT3015.vift(lastCompletedStage: $0) },
                                      lastCompletedStage: stage, complete: stage != nil, temperatureC: temperature,
                                      heartRateSource: test.heartRateSource)
        case .submax:
            let plan = test.submax ?? .standard
            let heartRates = record.heartRates.sorted { $0.time < $1.time }
            let segments = MovementAnalyzer.segments(record.locations, filter: filter)
            let done = min(test.completedStages, plan.speedsKmh.count)
            let stages = (0..<done).map { index -> SubmaxStageResult in
                let end = test.start + plan.stageEnd(index)
                let from = end - plan.captureSeconds
                return SubmaxStageResult(
                    targetKmh: plan.speedsKmh[index],
                    heartRate: meanHeartRate(heartRates, from: from, to: end, minSamples: minHeartSamples, includingEnd: false),
                    speedKmh: speedKmh(segments, from: from, to: end)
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
                                      heartRateSource: test.heartRateSource)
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
    /// Lower heart rate at the same speed by more than the test's noise.
    case fitter
    case withinNoise
    case lessFit
}

public struct FitnessTestComparison: Sendable, Equatable {
    public var speedKmh: Double
    public var earlierBpm: Double
    public var laterBpm: Double
    public var days: Int
    public var verdict: FitnessTrendVerdict
    /// Temperature or time of day differ enough to move the heart rate on their own.
    public var conditionsDiffer: Bool
    /// One test measured with the chest strap, the other with the watch sensor.
    public var sourcesDiffer: Bool = false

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

/// Heart rate at a fixed submaximal speed varies 1–3.5 % between days (CV, Shushan et al. 2022);
/// a change only counts beyond the top of that range, and never below 3 bpm.
public enum FitnessTestTrend {
    public static let noisePercent = 3.5
    public static let minChangeBpm = 3.0
    public static let maxTemperatureDifference = 8.0
    public static let maxHourDifference = 4

    /// Compares the heart rate at the fastest speed both tests ran on pace.
    public static func compare(_ earlier: DatedFitnessTest, _ later: DatedFitnessTest,
                               calendar: Calendar = Calendar(identifier: .gregorian)) -> FitnessTestComparison? {
        guard earlier.outcome.kind == .submax, later.outcome.kind == .submax else { return nil }
        let speeds = later.outcome.stages.filter(\.comparable).map(\.targetKmh)
            .filter { speed in earlier.outcome.stages.contains { $0.targetKmh == speed && $0.comparable } }
        guard let speed = speeds.max(),
              let before = earlier.outcome.stages.first(where: { $0.targetKmh == speed })?.heartRate,
              let after = later.outcome.stages.first(where: { $0.targetKmh == speed })?.heartRate else { return nil }
        let change = after - before
        let threshold = max(minChangeBpm, before * noisePercent / 100)
        let verdict: FitnessTrendVerdict = change <= -threshold ? .fitter : change >= threshold ? .lessFit : .withinNoise
        let days = calendar.dateComponents([.day], from: earlier.date, to: later.date).day ?? 0
        return FitnessTestComparison(speedKmh: speed, earlierBpm: before, laterBpm: after, days: days, verdict: verdict,
                                     conditionsDiffer: conditionsDiffer(earlier, later, calendar: calendar),
                                     sourcesDiffer: earlier.outcome.effectiveHeartRateSource != later.outcome.effectiveHeartRateSource)
    }

    /// The latest submax test against the first one it can be compared with.
    public static func sinceFirst(_ tests: [DatedFitnessTest], calendar: Calendar = Calendar(identifier: .gregorian)) -> FitnessTestComparison? {
        let submax = tests.filter { $0.outcome.kind == .submax }.sorted { $0.date < $1.date }
        guard let latest = submax.last else { return nil }
        for earlier in submax.dropLast() {
            if let comparison = compare(earlier, latest, calendar: calendar) { return comparison }
        }
        return nil
    }

    public static func conditionsDiffer(_ a: DatedFitnessTest, _ b: DatedFitnessTest, calendar: Calendar) -> Bool {
        if let ta = a.outcome.temperatureC, let tb = b.outcome.temperatureC, abs(ta - tb) >= maxTemperatureDifference {
            return true
        }
        let ha = calendar.component(.hour, from: a.date), hb = calendar.component(.hour, from: b.date)
        let hours = abs(ha - hb)
        return min(hours, 24 - hours) >= maxHourDifference
    }
}
