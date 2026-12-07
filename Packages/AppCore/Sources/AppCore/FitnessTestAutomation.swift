import Foundation

/// Where a fitness test's heart rate came from. Tests recorded before this was stored have
/// none; they all used the watch's optical sensor.
public enum FitnessHeartRateSource: String, Codable, Sendable, CaseIterable {
    case watch
    case strap
}

/// Which sensor measured a fitness test's scored heart rate (FITNESS_TESTS.md §4; decision Z13, 4 Dec 2026).
public enum FitnessHeartRateSourceRule {
    /// A sample stands for the time to the next one, at most this long (as in `HeartRateProfile`).
    public static let holdSeconds = HeartRateProfile.holdSeconds

    /// Session seconds whose heart rate the result uses: submax, the capture minute of each completed stage and, after
    /// all stages, the two recovery points (`FitnessTestScorer`); 30-15 IFT, from the first stage to the end of the last
    /// completed run (its heart rate goes into the load and the maximum heart rate).
    public static func scoredWindows(_ test: FitnessTestRecord) -> [ClosedRange<Double>] {
        switch test.kind {
        case .submax:
            let plan = test.submax ?? .standard
            let done = min(test.completedStages, plan.speedsKmh.count)
            var windows = (0..<done).map { index -> ClosedRange<Double> in
                let end = test.start + plan.stageEnd(index)
                return (end - plan.captureSeconds)...end
            }
            if done == plan.speedsKmh.count, done > 0 {
                let end = test.start + plan.stageEnd(done - 1)
                let after = end + plan.recoverySeconds
                windows.append((end - FitnessTestScorer.pointWindow)...end)
                windows.append((after - FitnessTestScorer.pointWindow / 2)...(after + FitnessTestScorer.pointWindow / 2))
            }
            return windows
        case .ift3015:
            let stage = min(test.completedStages, IFT3015.maxStage)
            guard stage >= 1 else { return [] }
            return [test.start...(test.start + IFT3015.stageStart(stage) + IFT3015.runSeconds)]
        }
    }

    /// The sensor that covered more time inside `windows`; with no sample there, the one that covered more of the whole
    /// recording; `nil` without heart rate. A tie goes to the watch.
    public static func source(_ samples: [(time: Double, sensor: FitnessHeartRateSource)],
                              windows: [ClosedRange<Double>]) -> FitnessHeartRateSource? {
        let sorted = samples.filter { $0.time.isFinite }.sorted { $0.time < $1.time }
        guard !sorted.isEmpty else { return nil }
        let spans = sorted.indices.map { i -> (range: ClosedRange<Double>, sensor: FitnessHeartRateSource) in
            let t = sorted[i].time
            let next = i + 1 < sorted.count ? sorted[i + 1].time : .infinity
            return (t...max(t, min(next, t + holdSeconds)), sorted[i].sensor)
        }
        func seconds(_ sensor: FitnessHeartRateSource, inside ranges: [ClosedRange<Double>]?) -> Double {
            spans.filter { $0.sensor == sensor }.reduce(0) { sum, span in
                guard let ranges else { return sum + span.range.upperBound - span.range.lowerBound }
                return sum + ranges.reduce(0) {
                    $0 + max(0, min($1.upperBound, span.range.upperBound) - max($1.lowerBound, span.range.lowerBound))
                }
            }
        }
        var strap = seconds(.strap, inside: windows), watch = seconds(.watch, inside: windows)
        if strap + watch == 0 {
            strap = seconds(.strap, inside: nil)
            watch = seconds(.watch, inside: nil)
        }
        guard strap + watch > 0 else { return nil }
        return strap > watch ? .strap : .watch
    }
}

/// Ends a 30-15 IFT when the player stops running. The official rule also ends the test after
/// three missed 3 m zones in a row; watch GPS is off by a few metres, as much as the zone itself
/// (docs/research/FITNESS_TESTS.md), so that call stays with the player or a partner.
public enum IFTAutoEnd {
    /// Steps per second. Running at the test's slowest speed (8 km/h) is about 2.5–2.8 steps/s;
    /// a brisk walk stays near or below 2.2.
    public static let runningCadence = 2.3
    /// Without cadence: GPS speed below this share of the stage speed counts as not running.
    /// Shuttles read low on GPS around every turn, so the share is generous.
    public static let gpsShareOfStageSpeed = 0.5
    /// The first seconds of each run are for getting going after the walk.
    public static let settleSeconds = 5.0
    /// Not running this long in a run phase ends the test; a 180° turn takes about a second.
    public static let stoppedSeconds = 8.0
    /// The newest sample must be at most this old, so a gap in the data never ends a test.
    public static let freshSeconds = 4.0

    /// One reading on the test clock (seconds since the first stage started).
    public struct Sample: Sendable, Equatable {
        public var time: Double
        /// Steps per second from the wrist pedometer.
        public var cadence: Double?
        public var speedKmh: Double?

        public init(time: Double, cadence: Double? = nil, speedKmh: Double? = nil) {
            self.time = time
            self.cadence = cadence
            self.speedKmh = speedKmh
        }
    }

    enum Motion: Equatable { case running, stopped }

    /// Cadence decides when the watch has it; GPS speed is the fallback.
    static func motion(_ sample: Sample, stageKmh: Double) -> Motion? {
        if let cadence = sample.cadence { return cadence >= runningCadence ? .running : .stopped }
        if let speed = sample.speedKmh { return speed >= stageKmh * gpsShareOfStageSpeed ? .running : .stopped }
        return nil
    }

    /// Readings from the running part of each run phase; walking in the 15 s breaks is expected
    /// and says nothing.
    static func runReadings(_ samples: [Sample], upTo now: Double) -> [(time: Double, motion: Motion)] {
        samples.compactMap { sample -> (time: Double, motion: Motion)? in
            guard sample.time <= now, case .run(let stage, let inStage, _) = IFT3015.phase(at: sample.time),
                  inStage >= settleSeconds, let motion = motion(sample, stageKmh: IFT3015.speedKmh(stage: stage)) else { return nil }
            return (sample.time, motion)
        }
        .sorted { $0.time < $1.time }
    }

    /// When the player stopped running, once they have not run for `stoppedSeconds` of the
    /// current run phase; `nil` while running, during a walk, or without fresh data. A stop late
    /// in one run is confirmed in the next one and still dated to the first.
    public static func stopMoment(_ samples: [Sample], now: Double) -> Double? {
        guard now > 0, case .run(let stage, let inStage, _) = IFT3015.phase(at: now),
              inStage >= settleSeconds + stoppedSeconds else { return nil }
        let readings = runReadings(samples, upTo: now)
        guard let last = readings.last, last.motion == .stopped, now - last.time <= freshSeconds else { return nil }
        let lastRunning = readings.last { $0.motion == .running }?.time
        guard let firstStopped = readings.first(where: { $0.time > (lastRunning ?? -.infinity) })?.time else { return nil }
        let phaseFrom = IFT3015.stageStart(stage) + settleSeconds
        let stoppedInPhase = readings.filter { $0.time >= phaseFrom && $0.motion == .stopped }
        guard stoppedInPhase.count >= 2, now - max(phaseFrom, firstStopped) >= stoppedSeconds else { return nil }
        return firstStopped
    }

    /// The last stage completed for a stop that began at `moment`: the stage is done when the
    /// player reached its last line (within the 3 m zone), otherwise the one before counts.
    public static func lastCompletedStage(stoppedAt moment: Double) -> Int {
        guard moment > 0 else { return 0 }
        switch IFT3015.phase(at: moment) {
        case .run(let stage, let inStage, _):
            let lastLine = IFT3015.lineTimes(stage: stage).last ?? IFT3015.runSeconds
            let zoneSeconds = IFT3015.zoneMeters / (IFT3015.speedKmh(stage: stage) / 3.6)
            return min(inStage >= lastLine - zoneSeconds ? stage : stage - 1, IFT3015.maxStage)
        case .recover(let next, _):
            return min(next - 1, IFT3015.maxStage)
        }
    }

    /// The stage the test clock is in: its 30-s run and the 15-s walk after it.
    static func stage(at elapsed: Double) -> Int {
        Int(max(0, elapsed) / IFT3015.stageSeconds) + 1
    }

    /// "Still running" after an automatic end at `endedAt` (decision Z14, 4 Dec 2026) takes the test back until the stage it
    /// ended in is over (FITNESS_TESTS.md §4); later, the beeps the player missed make a resumed test meaningless.
    public static func resumeDeadline(endedAt: Double) -> Double {
        IFT3015.stageStart(stage(at: endedAt) + 1)
    }

    public static func canResume(endedAt: Double, now: Double) -> Bool {
        now >= endedAt && now < resumeDeadline(endedAt: endedAt)
    }
}

/// The 40 m course of the 30-15 IFT. The penalty area's long line is 7.32 + 2 × 16.5 = 40.32 m
/// (IFAB Law 1), close enough to 40 m on any full-size pitch. GPS only sanity-checks the cones:
/// it never sets the course.
public enum IFTCourse {
    public static let penaltyAreaWidthMeters = 40.32
    public static let tooShortMeters = 30.0
    public static let tooLongMeters = 50.0
    /// Combined uncertainty of the two cone positions above which no verdict is given.
    public static let maxUncertaintyMeters = 12.0
    /// Fixes less accurate than this are left out.
    public static let maxFixAccuracyMeters = 25.0

    public enum Verdict: Sendable, Equatable {
        case plausible, tooShort, tooLong, gpsTooWeak
    }

    public struct Check: Sendable, Equatable {
        public var meters: Double
        /// About one standard error of the distance, from both cones' reported accuracy.
        public var uncertaintyMeters: Double
        public var verdict: Verdict

        public init(meters: Double, uncertaintyMeters: Double, verdict: Verdict) {
            self.meters = meters
            self.uncertaintyMeters = uncertaintyMeters
            self.verdict = verdict
        }
    }

    /// `first` and `second`: the fixes recorded while the player stood at each cone.
    public static func check(first: [LocationSample], second: [LocationSample]) -> Check? {
        let a = usable(first), b = usable(second)
        guard let pointA = BreakDetector.medianCoordinate(a.map(\.coordinate)),
              let pointB = BreakDetector.medianCoordinate(b.map(\.coordinate)) else { return nil }
        let meters = Geo.distanceMeters(pointA, pointB)
        let uncertainty = (pow(median(a.compactMap(\.horizontalAccuracy)), 2) + pow(median(b.compactMap(\.horizontalAccuracy)), 2)).squareRoot()
        let verdict: Verdict
        if uncertainty > maxUncertaintyMeters {
            verdict = .gpsTooWeak
        } else if meters < tooShortMeters {
            verdict = .tooShort
        } else if meters > tooLongMeters {
            verdict = .tooLong
        } else {
            verdict = .plausible
        }
        return Check(meters: meters, uncertaintyMeters: uncertainty, verdict: verdict)
    }

    static func usable(_ fixes: [LocationSample]) -> [LocationSample] {
        fixes.filter { fix in
            guard fix.coordinate.isValid, let accuracy = fix.horizontalAccuracy else { return false }
            return accuracy >= 0 && accuracy <= maxFixAccuracyMeters
        }
    }

    static func median(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return .infinity }
        let sorted = values.sorted()
        return sorted[sorted.count / 2]
    }
}
