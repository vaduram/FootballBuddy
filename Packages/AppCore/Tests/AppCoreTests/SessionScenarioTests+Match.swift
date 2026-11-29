@testable import AppCore
import Foundation
import Testing

/// Whole simulated sessions through `SessionAnalysis`, `SessionSummary` and `SessionLibrary`.
struct SessionMatchScenarioTests {
    typealias Sim = SessionSim
    static let start = Date(timeIntervalSince1970: 1_795_000_000)

    /// A 2 × 45 min match on a 105 × 68 m pitch; the watch kept recording through a 15-min break.
    static func match(seed: UInt64, noise: Double = 1) -> (record: SessionRecord, path: Sim.Path, halves: [ClosedRange<Double>]) {
        var random = Sim.Random(seed: seed)
        var mover = Sim.Mover(seed: seed, bounds: (48, 30))
        while mover.path.duration < 2700 { Sim.play(Sim.footballBout(&random), on: &mover) }
        let firstEnd = 2700.0
        while mover.path.duration < firstEnd + 900 {
            mover.move(seconds: 20, speed: random.uniform(0...1.2), turn: random.uniform(-0.5...0.5))
        }
        let secondStart = firstEnd + 900
        while mover.path.duration < secondStart + 2700 { Sim.play(Sim.footballBout(&random), on: &mover) }
        var record = SessionRecord(kind: .match, startDate: start, plannedPeriods: 2, plannedPeriodMinutes: 45)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: firstEnd),
                            ActiveInterval(period: 1, start: secondStart, end: secondStart + 2700)]
        record.locations = Sim.Watch(noise: noise).record(mover.path, seed: seed &+ 1)
        record.heartRates = Sim.heartRates(mover.path, every: 5, seed: seed &+ 2)
        record.details.pitchOverride = Sim.pitch()
        return (record, mover.path, [0...firstEnd, secondStart...(secondStart + 2700)])
    }

    @Test(arguments: [UInt64(1), 2, 3])
    func aSimulatedMatchMatchesItsTruth(seed: UInt64) throws {
        let (record, path, halves) = Self.match(seed: seed)
        let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        let summary = SessionSummary(record: record, analysis: analysis)
        let movement = analysis.report.movement

        // Only the halves count: 90 minutes, and their distance within 5 % with watch noise.
        #expect(analysis.report.duration == 5400)
        let truth = halves.reduce(0) { $0 + path.distance(from: $1.lowerBound, to: $1.upperBound) }
        #expect(abs(movement.meters / truth - 1) < 0.05, "\(movement.meters) of \(truth)")
        #expect(isClose(analysis.periods.reduce(0) { $0 + $1.movement.meters }, movement.meters, tolerance: 1e-6))
        #expect(analysis.periods.map(\.activeSeconds) == [2700, 2700])

        // Every sprint is a real fast run, in the half and minute it happened.
        for sprint in analysis.sprints {
            #expect(path.maxSpeed(from: sprint.start - 1, to: sprint.start + 3) >= 6.5, "sprint at \(sprint.start)")
            let period = try #require(sprint.period)
            #expect(period == 0 ? (1...45).contains(sprint.minute) : (46...90).contains(sprint.minute))
        }
        let real = halves.flatMap { half in path.runs(atLeast: 7, for: 3).filter { half.contains($0.lowerBound) && half.contains($0.upperBound) } }
        #expect(Double(analysis.standardSprints) >= 0.7 * Double(real.count), "\(analysis.standardSprints) of \(real.count)")
        let trueTop = halves.map { path.maxSpeed(from: $0.lowerBound, to: $0.upperBound) }.max() ?? 0
        #expect(movement.sustainedTopSpeed <= trueTop + 0.6)
        #expect(movement.sustainedTopSpeed >= trueTop - 0.8)

        // The summary carries the analysis' own numbers; standard bands nest.
        #expect(summary.sprints == movement.sprints.count)
        #expect(summary.longestSprintMeters == (movement.sprints.map(\.meters).max() ?? 0))
        #expect(isClose(summary.robustTopSpeed, movement.sustainedTopSpeed))
        #expect(isClose(summary.highSpeedMeters, analysis.standardHighSpeedMeters))
        #expect(analysis.standardSprintMeters <= analysis.standardHighSpeedMeters)
        #expect(summary.standardSprints == analysis.standardSprints)

        // Heart rate: only the halves, held at most 30 s per reading.
        let heart = try #require(analysis.report.heartRate)
        let zoneSeconds = heart.zones.reduce(0) { $0 + $1.seconds }
        #expect(zoneSeconds <= 5400)
        #expect(heart.average >= 70 && heart.average <= heart.maximum)
        #expect((heart.sustainedMaximum ?? 0) <= heart.maximum)
        let above85 = try #require(analysis.secondsAbove85), above90 = try #require(analysis.secondsAbove90)
        #expect(above90 <= above85 && above85 <= zoneSeconds + 1e-6)

        // Per 90 minutes, a full match is its own total; the context line divides by the same 90.
        let per90 = try #require(SeasonCalculator.per90([summary]))
        #expect(isClose(per90.kilometres, movement.meters / 1000, tolerance: 1e-9))
        #expect(isClose(per90.sprints, Double(analysis.standardSprints), tolerance: 1e-9))
        let line = try #require(LiteratureBenchmarks.matchContext(position: .midfielder, meters: movement.meters,
                                                                    activeSeconds: summary.activeSeconds, language: .en))
        #expect(line.contains("\(Int((movement.meters / 90).rounded())) m/min"))
    }

    /// A 60-minute appearance: per 90 scales up by 1.5; under 30 minutes nothing is shown.
    @Test func perNinetyFollowsThePlayedMinutes() throws {
        let (full, _, _) = Self.match(seed: 4)
        var record = full
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 2700), ActiveInterval(period: 1, start: 3600, end: 4500)]
        let summary = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                               context: AnalysisContext(currentYear: 2026)))
        #expect(summary.activeSeconds == 3600)
        let per90 = try #require(SeasonCalculator.per90([summary, summary]))
        #expect(isClose(per90.kilometres, summary.meters / 1000 * 1.5, tolerance: 1e-9))
        #expect(isClose(per90.minutes, 120))
        // Two identical appearances: no spread between them.
        #expect(isClose(per90.margin?.kilometres ?? -1, 0, tolerance: 1e-9))

        var short = summary
        short.activeSeconds = 29 * 60
        #expect(SeasonCalculator.qualifyingMatches([short]).isEmpty)
        #expect(LiteratureBenchmarks.matchContext(position: .forward, meters: short.meters, activeSeconds: short.activeSeconds) == nil)
    }

    // MARK: Library

    /// A short training: walking, then a sprint held at `top` and, optionally, three efforts at `efforts`.
    static func training(day: Int, top: Double, efforts: Double? = nil, seed: UInt64) -> SessionRecord {
        var mover = Sim.Mover(seed: seed)
        mover.move(seconds: 40, speed: 1.5)
        mover.move(seconds: 8, speed: top, acceleration: 4)
        mover.move(seconds: 40, speed: 1.5)
        if let efforts {
            for _ in 0..<3 {
                mover.move(seconds: 7, speed: efforts, acceleration: 3)
                mover.move(seconds: 40, speed: 1.5)
            }
        }
        var record = SessionRecord(kind: .training, startDate: start.addingTimeInterval(Double(day) * 86_400))
        record.intervals = [ActiveInterval(period: 0, start: 0, end: mover.path.duration)]
        record.locations = Sim.Watch().record(mover.path, seed: seed)
        return record
    }

    /// The session's own top speed must not move its own thresholds: ingesting it, opening it, entering
    /// the effort and reindexing all give the same sprints, accelerations and zones.
    @Test(arguments: [SpeedZoneMode.fixed, .personal])
    func aSessionGetsTheSameNumbersWhereverItIsAnalysed(mode: SpeedZoneMode) throws {
        var settings = AppSettings()
        settings.speedZoneMode = mode
        let now = Self.start.addingTimeInterval(30 * 86_400)
        let library = SessionLibrary(store: InMemorySessionStore())
        for (i, top) in [7.3, 7.4, 7.5, 7.6, 8.0].enumerated() {
            try library.save(Self.training(day: i, top: top, seed: UInt64(i + 1)), settings: settings, now: now)
        }
        // Without its own 31 km/h the MSS is 27.4 km/h, with it 28.8: efforts at 22.5 km/h are sprints only
        // under the first (80 % = 21.9 vs 23.0 km/h), speed-ups to 4.7 m/s accelerations only under the
        // first (60 % = 4.56 vs 4.8 m/s).
        let new = Self.training(day: 10, top: 8.6, efforts: 6.25, seed: 99)
        var extra = Self.training(day: 10, top: 8.6, efforts: 4.7, seed: 98)
        extra.id = new.id
        for record in [new, extra] {
            let saved = try library.save(record, settings: settings, now: now)
            let opened = try library.open(record.id, settings: settings, now: now).1
            #expect(opened.report.movement.sprints.count == saved.sprints)
            #expect(opened.report.movement.accelerations.count == saved.accelerations)
            #expect(opened.thresholds == saved.speedThresholds)
            let edited = try library.updateDetails(record.id, details: SessionDetails(name: "Training", effort: 6),
                                                   settings: settings, now: now)
            #expect(edited.sprints == saved.sprints && edited.accelerations == saved.accelerations)
            try library.reindex(settings: settings, now: now)
            let all = try library.summaries()
            let reindexed = try #require(all.first { $0.id == record.id })
            #expect(reindexed.sprints == saved.sprints && reindexed.accelerations == saved.accelerations)
            try library.delete(record.id)
        }
    }

    /// Summaries from an older analysis are recomputed once, and only then join the usual count.
    @Test func olderAnalysesAreRecomputedOnce() throws {
        let settings = AppSettings()
        let now = Self.start.addingTimeInterval(60 * 86_400)
        let store = InMemorySessionStore()
        let library = SessionLibrary(store: store)
        var records: [SessionRecord] = []
        for day in 0..<6 {
            let record = Self.training(day: day * 7, top: 7.5, efforts: 6, seed: UInt64(day + 20))
            records.append(record)
            var old = try library.save(record, settings: settings, now: now)
            old.analysisVersion = SessionSummary.currentAnalysisVersion - 1
            old.accelerations = 99
            try store.save(record, summary: old)
        }
        let stale = try library.summaries()
        let latest = try #require(stale.first)
        let staleUsual = AccelerationHistory.usual(before: latest, in: stale)
        #expect(staleUsual == nil)

        #expect(try library.reindexIfOutdated(settings: settings, now: now))
        let fresh = try library.summaries()
        #expect(fresh.allSatisfy { $0.analysisVersion == SessionSummary.currentAnalysisVersion && $0.accelerations != 99 })
        let again = try library.reindexIfOutdated(settings: settings, now: now)
        #expect(!again)
        let newest = try #require(fresh.first)
        let usual = try #require(AccelerationHistory.usual(before: newest, in: fresh))
        let earlier = fresh.dropFirst().compactMap(\.accelerations).map(Double.init)
        #expect(usual == Stats.median(earlier))
    }

    // MARK: Steady runs

    /// One steady stretch gives one run when it lasts 3+ minutes at 7–13 km/h, whatever the noise.
    @Test func steadyRunsAppearOnlyForSteadyRunningInRange() {
        for kmh in [6.0, 7.6, 9.0, 11.0, 12.4, 14.0] {
            for seconds in [150.0, 210.0, 600.0] {
                for noise in [0.0, 0.5] {
                    var mover = Sim.Mover(seed: 7)
                    mover.move(seconds: 30, speed: 1.2)
                    mover.move(seconds: seconds, speed: kmh / 3.6, acceleration: 1, turn: 0.02)
                    mover.move(seconds: 60, speed: 1.2)
                    var record = SessionRecord(kind: .training, startDate: Self.start)
                    record.intervals = [ActiveInterval(period: 0, start: 0, end: mover.path.duration)]
                    record.locations = Sim.Watch(noise: noise).record(mover.path, seed: 3)
                    record.heartRates = Sim.heartRates(mover.path, every: 1, seed: 4)
                    let runs = SteadyRunDetector.runs(record)
                    let label = "\(kmh) km/h for \(seconds) s, noise \(noise)"
                    let expected = (7...13).contains(kmh) && seconds >= 200 ? 1 : 0
                    #expect(runs.count == expected, "\(label): \(runs.count) runs")
                    for run in runs {
                        #expect(abs(run.speedKmh - kmh) < 0.5, "\(label): \(run.speedKmh)")
                        #expect(run.seconds >= SteadyRunDetector.minSeconds && run.seconds <= SteadyRunDetector.maxSeconds)
                        #expect(run.source == .strap)
                    }
                }
            }
        }
    }

    // MARK: Pitch zones

    /// Shares are fractions that add up; the sentence names the busiest third with its own rounded share.
    @Test func pitchZonesAddUpAndFollowTheAttackingDirection() throws {
        for seed in UInt64(1)...12 {
            var random = Sim.Random(seed: seed)
            var mover = Sim.Mover(seed: seed, bounds: (random.uniform(10...50), random.uniform(10...32)))
            while mover.path.duration < 600 { Sim.play(Sim.footballBout(&random), on: &mover) }
            var record = SessionRecord(kind: .training, startDate: Self.start)
            record.intervals = [ActiveInterval(period: 0, start: 0, end: 600)]
            record.locations = Sim.Watch(noise: 1).record(mover.path, seed: seed)
            let projector = try #require(PitchProjector(calibration: Sim.pitch()))
            let zones = PitchZones.build(record: record, projector: projector, estimatedPitch: false)
            let flipped = PitchZones.build(record: record, projector: projector, estimatedPitch: false, flipped: true)
            let total = zones.total
            for metric in [PitchZoneTotals.Metric.time, .distance] {
                let thirds = PitchZoneTotals.Third.allCases.map { total.share(third: $0, metric) }
                let channels = PitchZoneTotals.Channel.allCases.map { total.share(channel: $0, metric) }
                #expect(isClose(thirds.reduce(0, +), 1, tolerance: 1e-9) && isClose(channels.reduce(0, +), 1, tolerance: 1e-9))
                #expect((thirds + channels).allSatisfy { (0...1).contains($0) })
                // Turned round, defence and attack swap, and so do left and right.
                #expect(isClose(flipped.total.share(third: .attacking, metric), thirds[0], tolerance: 1e-9))
                #expect(isClose(flipped.total.share(channel: .left, metric), channels[2], tolerance: 1e-9))
            }
            #expect(total.total(.time) + total.outsideSeconds <= 600 + 1)
            #expect(total.total(.time) + total.outsideSeconds >= 600 - 1)
        }
    }

    /// In a match the ends swap at half-time: a defender who stays in front of their own goal is in the
    /// defensive third in both halves, though the second half is at the other end of the ground.
    @Test func aDefenderStaysDefensiveAfterTheEndsSwap() throws {
        var record = SessionRecord(kind: .match, startDate: Self.start, plannedPeriods: 2, plannedPeriodMinutes: 45)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 600), ActiveInterval(period: 1, start: 700, end: 1300)]
        var random = Sim.Random(seed: 5)
        record.locations = (0...1300).map { second in
            let end = second < 650 ? -1.0 : 1.0
            return LocationSample(time: Double(second),
                                  coordinate: Sim.coordinate(end * random.uniform(30...45), random.uniform(-20...20)),
                                  horizontalAccuracy: 5)
        }
        let projector = try #require(PitchProjector(calibration: Sim.pitch()))
        let zones = PitchZones.build(record: record, projector: projector, estimatedPitch: false)
        let defensive = zones.periods.map { $0.share(third: .defensive, .time) }
        let attacking = zones.periods.map { $0.share(third: .attacking, .time) }
        // Which physical end is "own" depends on the outline's corner order; both halves must agree.
        #expect(isClose(defensive[0], defensive[1], tolerance: 0.02) && isClose(attacking[0], attacking[1], tolerance: 0.02))
        #expect(max(defensive[0], attacking[0]) > 0.95)
    }

    // MARK: Heart rate

    /// Strap and optical heart rate with gaps: each reading holds at most 30 s, so a gap never adds zone time.
    @Test func heartRateGapsNeverStretchTheZones() throws {
        for seed in UInt64(1)...20 {
            var random = Sim.Random(seed: seed)
            var mover = Sim.Mover(seed: seed, bounds: (50, 32))
            while mover.path.duration < 900 { Sim.play(Sim.footballBout(&random), on: &mover) }
            let gapStart = random.uniform(0...700)
            let gaps = [gapStart...(gapStart + random.uniform(5...200))]
            let interval = random.chance(0.5) ? 1.0 : 5.0
            let samples = Sim.heartRates(mover.path, every: interval, gaps: gaps, seed: seed)
            let maxHeartRate = random.uniform(170...205)
            let summary = try #require(HeartRateAnalyzer.summarize(samples, zones: .heartRate(maxHeartRate: maxHeartRate)))
            let zoneSeconds = summary.zones.reduce(0) { $0 + $1.seconds }
            let covered = zip(samples, samples.dropFirst()).reduce(0) { $0 + min($1.1.time - $1.0.time, 30) }
            #expect(isClose(zoneSeconds, covered, tolerance: 1e-6), "seed \(seed)")
            #expect(zoneSeconds <= mover.path.duration - (gaps[0].upperBound - gaps[0].lowerBound) + 30 + interval)
            let values = samples.map(\.bpm)
            #expect(summary.average >= (values.min() ?? 0) && summary.average <= summary.maximum)
            #expect((summary.sustainedMaximum ?? 0) <= summary.maximum)
            let above85 = HeartRateAnalyzer.secondsAtOrAbove(samples, bpm: 0.85 * maxHeartRate)
            let above90 = HeartRateAnalyzer.secondsAtOrAbove(samples, bpm: 0.9 * maxHeartRate)
            #expect(above90 <= above85 && above85 <= zoneSeconds + 1e-6)
        }
    }

    /// The last reading before half-time holds to the whistle, not 30 s into the break: zone time and
    /// time above 85 % never exceed the minutes played.
    @Test func heartRateZonesStopAtTheEndOfEachHalf() throws {
        var record = SessionRecord(kind: .match, startDate: Self.start, plannedPeriods: 2, plannedPeriodMinutes: 45)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: 2700), ActiveInterval(period: 1, start: 3600, end: 6300)]
        // Readings every 7 s at 180 bpm in both halves (the last one of the first half at 2695 s), 100 bpm in the break.
        record.heartRates = stride(from: 0.0, through: 6300, by: 7).map { HeartRateSample(time: $0, bpm: $0 > 2700 && $0 < 3600 ? 100 : 180) }
        var settings = AppSettings()
        settings.maxHeartRateSource = .custom(190)
        let analysis = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
        let heart = try #require(analysis.report.heartRate)
        #expect(heart.zones.reduce(0) { $0 + $1.seconds } <= 5400)
        #expect(try #require(analysis.secondsAbove85) <= 5400)
        #expect(analysis.periods.compactMap(\.heartRate).allSatisfy { $0.zones.reduce(0) { $0 + $1.seconds } <= 2700 })
        // Without intervals a reading still holds up to 30 s.
        let loose = try #require(HeartRateAnalyzer.summarize(record.heartRates, zones: .heartRate(maxHeartRate: 190)))
        #expect(isClose(loose.zones.reduce(0) { $0 + $1.seconds }, 6300 - 6300.truncatingRemainder(dividingBy: 7)))
    }

    // MARK: Kick candidates

    /// Spikes in a noisy 100 Hz stream: each one at least `refractory` after the last trigger lands in
    /// exactly one window of two seconds; quantisation stays within half a step, and ±16 g clamps.
    @Test func everySpikeLandsInOneWindow() throws {
        for seed in UInt64(1)...6 {
            var random = Sim.Random(seed: seed)
            var detector = KickCandidateDetector(sampleRate: 100)
            var spikes: [Double] = []
            var t = random.uniform(1.5...3)
            while t < 28 {
                spikes.append((t * 100).rounded() / 100)
                t += random.uniform(0.4...4)
            }
            var windows: [MotionWindow] = []
            var raw: [(x: Double, y: Double, z: Double)] = []
            for i in 0..<3000 {
                let time = Double(i) / 100
                let spike = spikes.contains { abs($0 - time) < 0.005 }
                let a = (x: random.normal() * 0.3, y: random.normal() * 0.3, z: (spike ? 4 + random.uniform(0...20) : 1) + random.normal() * 0.2)
                raw.append(a)
                if let window = detector.add(time: time, x: a.x, y: a.y, z: a.z) { windows.append(window) }
            }
            var lastTrigger = -Double.infinity
            var expected: [Double] = []
            for spike in spikes where spike - lastTrigger >= 1 && spike + 1 <= 29.99 {
                expected.append(spike)
                lastTrigger = spike
            }
            #expect(windows.count == expected.count, "seed \(seed): \(windows.count) windows for \(expected.count) spikes")
            for (window, spike) in zip(windows, expected) {
                #expect(window.count == 200)
                #expect(window.start <= spike && spike < window.start + 2, "seed \(seed): spike \(spike) window \(window.start)")
                let decoded = try window.accelerations()
                let first = Int((window.start * 100).rounded())
                for (k, value) in decoded.enumerated() {
                    let original = raw[first + k]
                    let clamped = min(max(original.z, -16), 16)
                    #expect(abs(value.z - clamped) <= MotionWindow.scale / 2 + 1e-12)
                }
            }
        }
    }
}
