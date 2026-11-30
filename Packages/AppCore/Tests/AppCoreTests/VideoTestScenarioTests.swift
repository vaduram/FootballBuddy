@testable import AppCore
import Foundation
import Testing

/// SplitMix64 with a fixed seed: every sweep below sees the same values on every run.
private struct SeededValues {
    var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func double(_ range: ClosedRange<Double>) -> Double {
        range.lowerBound + Double(next() >> 11) / Double(UInt64(1) << 53) * (range.upperBound - range.lowerBound)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.count))
    }
}

/// The camera jump and sprint tests (docs/VIDEO_TESTS.md) across many values: flight-time height,
/// jump detection, split times, the force–velocity profile, both trends and the technique hint.
struct VideoTestScenarioTests {
    let day0 = Date(timeIntervalSince1970: 1_790_000_000)

    func days(_ n: Double) -> Date { day0.addingTimeInterval(n * 86_400) }

    // MARK: Jump

    @Test func heightFollowsFlightTimeAndOneFrameIsWhatTheTextSays() {
        var values = SeededValues(seed: 71)
        for _ in 0..<500 {
            let fps = [60.0, 120, 240][values.int(0...2)]
            let takeOff = values.int(100...400)
            let frames = values.int(0...300)
            let trial = JumpTrial(takeOffFrame: takeOff, landingFrame: takeOff + frames, fps: fps, source: .automatic)
            let t = Double(frames) / fps
            #expect(isClose(trial.flightTime, t, tolerance: 1e-12))
            #expect(isClose(trial.heightCm, 9.81 * t * t / 8 * 100, tolerance: 1e-9))
            #expect(trial.isPlausible == (t >= 0.2 && t <= 0.9))
            let oneMore = JumpTrial(takeOffFrame: takeOff, landingFrame: takeOff + frames + 1, fps: fps, source: .automatic)
            let step = oneMore.heightCm - trial.heightCm
            // dh = g·t·dt/4 + g·dt²/8: the second term is under 0.03 cm from 60 fps up.
            #expect(abs(step - trial.frameResolutionCm) <= 9.81 / 8 / fps / fps * 100 + 1e-9)
        }
        #expect(Int(JumpMath.heightCm(flightTime: 0.2).rounded()) == 5)
        #expect(Int(JumpMath.heightCm(flightTime: 0.9)) == 99)
        for language in AppLanguage.allCases {
            let text = L10n.video(language).implausible
            #expect(text.contains("5") && text.contains("99"), "\(language): \(text)")
        }
        let backwards = JumpTrial(takeOffFrame: 300, landingFrame: 250, fps: 240, source: .adjusted)
        #expect(backwards.flightTime == 0)
        #expect(!backwards.isPlausible)
        let noRate = JumpTrial(takeOffFrame: 300, landingFrame: 400, fps: 0, source: .adjusted)
        #expect(noRate.heightCm == 0)
    }

    @Test func theBestJumpIsTheHighestPlausibleOne() throws {
        var values = SeededValues(seed: 72)
        for _ in 0..<300 {
            let trials = (0..<values.int(0...3)).map { _ in
                JumpTrial(takeOffFrame: 100, landingFrame: 100 + values.int(10...260), fps: 240, source: .automatic)
            }
            let test = JumpTest(date: day0, trials: trials)
            let plausible = trials.filter(\.isPlausible)
            if let best = plausible.max(by: { $0.flightTime < $1.flightTime }) {
                let found = try #require(test.bestHeightCm)
                #expect(found == best.heightCm)
                #expect(plausible.allSatisfy { $0.heightCm <= found })
            } else {
                #expect(test.best == nil)
            }
        }
    }

    @Test func detectionFindsTheFramesOfManyJumps() throws {
        var values = SeededValues(seed: 73)
        for index in 0..<24 {
            let fps = index % 2 == 0 ? 240.0 : 120.0
            let jump = SyntheticJump(fps: fps, heightMeters: values.double(0.12...0.6), toeOff: values.double(1.2...1.6),
                                     scale: values.double(250...600), seed: UInt64(index + 1))
            let found = try #require(JumpFlightDetector.detect(heights: jump.heights, fps: jump.fps), "\(jump.heightMeters) m at \(fps)")
            #expect(abs(found.takeOffFrame - jump.takeOffFrame) <= 1, "\(jump.heightMeters) m at \(fps)")
            #expect(abs(found.landingFrame - jump.landingFrame) <= 1, "\(jump.heightMeters) m at \(fps)")
            let trial = JumpTrial(takeOffFrame: found.takeOffFrame, landingFrame: found.landingFrame, fps: fps, source: .automatic)
            #expect(abs(trial.heightCm - jump.heightMeters * 100) <= 2 * trial.frameResolutionCm + 0.3, "\(trial.heightCm) vs \(jump.heightMeters * 100)")
        }
    }

    @Test func jumpTrendVerdictIsMonotoneAndQuotesItsNoise() throws {
        func rank(_ verdict: VideoTrendVerdict) -> Int {
            switch verdict {
            case .worse: 0
            case .probablyWorse: 1
            case .noClearChange: 2
            case .probablyBetter: 3
            case .better: 4
            }
        }
        var previous = 0
        for step in -1500...1500 {
            let change = Double(step) / 100
            let verdict = JumpTrend.verdict(changePercent: change)
            #expect(rank(verdict) >= previous)
            previous = rank(verdict)
            switch verdict {
            case .better: #expect(change >= 5.6)
            case .probablyBetter: #expect(change >= 2.8 && change < 5.6)
            case .noClearChange: #expect(abs(change) < 2.8)
            case .probablyWorse: #expect(change <= -2.8 && change > -5.6)
            case .worse: #expect(change <= -5.6)
            }
        }
        #expect(JumpTrend.probablePercent == JumpTrend.typicalErrorPercent)
        for language in AppLanguage.allCases {
            let text = L10n.video(language).jumpNoise
            #expect(text.contains(Format.number(JumpTrend.typicalErrorPercent, digits: 1, language: language)), "\(language): \(text)")
        }

        var values = SeededValues(seed: 74)
        for _ in 0..<200 {
            let count = values.int(1...6)
            let tests = (0..<count).map { index -> JumpTest in
                let frames = values.int(60...170)
                return JumpTest(date: days(Double(index) * values.double(5...40)),
                                trials: [JumpTrial(takeOffFrame: 0, landingFrame: frames, fps: 240, source: .automatic)])
            }
            let comparison = JumpTrend.compare(tests)
            let sorted = tests.sorted { $0.date < $1.date }
            let latest = try #require(sorted.last)
            let earlier = sorted.dropLast().filter { JumpTrend.days(from: $0.date, to: latest.date, calendar: Calendar(identifier: .gregorian)) <= 84 }
                .suffix(JumpTrend.baselineTests)
            guard let c = comparison else {
                #expect(earlier.isEmpty)
                continue
            }
            let baseline = earlier.compactMap(\.bestHeightCm).reduce(0, +) / Double(earlier.count)
            #expect(c.baselineTests == earlier.count)
            #expect(isClose(c.baselineCm, baseline, tolerance: 1e-9))
            #expect(c.verdict == JumpTrend.verdict(changePercent: c.changePercent))
            for language in AppLanguage.allCases where c.baselineTests > 1 {
                #expect(L10n.video(language).baselineNote(c.baselineTests).contains("\(c.baselineTests)"))
            }
        }
    }

    /// The views print "verdict · signedPercent(change)": the same shown number never stands beside
    /// two different verdicts, for the jump (2.8 / 5.6 %), the 30 m time (2 / 4 %) and top speed (2.9 / 5.8 %).
    @Test func theShownChangeAgreesWithTheVerdictBesideIt() throws {
        let rules: [(probable: Double, clear: Double, higherIsBetter: Bool)] = [
            (JumpTrend.probablePercent, JumpTrend.clearPercent, true),
            (SprintTrend.timeTypicalErrorPercent, 2 * SprintTrend.timeTypicalErrorPercent, false),
            (SprintTrend.speedTypicalErrorPercent, 2 * SprintTrend.speedTypicalErrorPercent, true),
        ]
        var values = SeededValues(seed: 79)
        let changes = (-900...900).map { Double($0) / 100 } + (0..<3000).map { _ in values.double(-9...9) }
        for rule in rules {
            var verdictsByShown: [String: VideoTrendVerdict] = [:]
            for change in changes {
                let verdict = JumpTrend.verdict(changePercent: change, higherIsBetter: rule.higherIsBetter,
                                                probable: rule.probable, clear: rule.clear)
                let shown = VideoTestStrings.signedPercent(change, language: .en)
                if let other = verdictsByShown[shown] {
                    #expect(other == verdict, "\(shown): \(other) and \(verdict) (\(change))")
                }
                verdictsByShown[shown] = verdict
                let number = try #require(Double(shown.dropFirst().dropLast(2)))
                #expect(number <= abs(change) + 1e-9 && number > abs(change) - 0.1, "\(change) → \(shown)")
            }
        }
    }

    // MARK: Sprint

    func sprint(vmax: Double, tau: Double, start: Double = 1.0, watch: Bool = false, spacing: Double = 5,
                setup: SprintSetup = .wholeRun, date: Date? = nil, error: (Double) -> Double = { _ in 0 },
                temperature: Double? = nil, mass: Double = 75, height: Double = 1.78) -> SprintTest {
        let gates = SprintTest.markers(setup: setup, spacing: spacing).map { d in
            SprintGateTime(distance: d, time: start + SprintModel.time(at: d, vmax: vmax, tau: tau) + error(d))
        }
        return SprintTest(date: date ?? day0, setup: setup, spacing: spacing, fps: 240, gates: gates,
                          videoStart: watch ? start + 0.05 : start, watchStart: watch ? start : nil, bodyMassKg: mass,
                          heightM: height, temperatureC: temperature)
    }

    @Test func markersFollowTheSetup() {
        #expect(SprintTest.markers(setup: .wholeRun, spacing: 5) == [0, 5, 10, 15, 20, 25, 30])
        #expect(SprintTest.markers(setup: .wholeRun, spacing: 10) == [0, 10, 20, 30])
        #expect(SprintTest.markers(setup: .finishZone, spacing: 5) == [20, 25, 30])
        #expect(SprintTest.markers(setup: .finishZone, spacing: 10) == [20, 30])
        #expect(SprintTest.markers(setup: .wholeRun, spacing: 0) == [0, 5, 10, 15, 20, 25, 30])
    }

    @Test func exactSplitsGiveBackTheModelAndAConsistentProfile() throws {
        var values = SeededValues(seed: 75)
        for _ in 0..<25 {
            let vmax = values.double(6.5...10), tau = values.double(0.6...1.5)
            let mass = values.double(55...95), height = values.double(1.6...1.95)
            let test = sprint(vmax: vmax, tau: tau, watch: values.int(0...1) == 0, mass: mass, height: height)
            let result = try #require(test.result)
            let time30 = try #require(result.time30)
            #expect(isClose(time30, SprintModel.time(at: 30, vmax: vmax, tau: tau), tolerance: 1e-9))
            let top = try #require(result.topSpeed)
            #expect(result.topSpeedFrom == 25 && result.topSpeedTo == 30)
            #expect(top < vmax)
            #expect(zip(result.splits, result.splits.dropFirst()).allSatisfy { ($0.time ?? 0) < ($1.time ?? 0) })
            #expect(zip(result.splits, result.splits.dropFirst()).allSatisfy { $0.segmentSpeed <= $1.segmentSpeed + 1e-9 })
            let profile = try #require(result.profile)
            #expect(abs(profile.vmax - vmax) / vmax < 2e-3, "\(profile.vmax) vs \(vmax)")
            #expect(abs(profile.tau - tau) / tau < 5e-3, "\(profile.tau) vs \(tau)")
            #expect(profile.rmse < 1e-3)
            #expect(isClose(profile.f0, mass * profile.vmax / profile.tau, tolerance: 1e-6))
            // With air resistance the force line reaches zero a little above the measured top speed (shorts: 8.85 vs 8.59 m/s).
            #expect(profile.v0 > profile.vmax && profile.v0 < profile.vmax * 1.1)
            #expect(isClose(profile.pmax, profile.f0 * profile.v0 / 4, tolerance: 1e-6))
            #expect(profile.slopePerKg < 0)
            // V0 is where the horizontal force m·(vmax − v)/τ + k·v² falls to zero.
            let k = SprintModel.airResistance(bodyMassKg: mass, heightM: height, temperatureC: test.airTemperatureC)
            let force = mass * (profile.vmax - profile.v0) / profile.tau + k * profile.v0 * profile.v0
            #expect(abs(force) < 1e-6 * profile.f0)
            #expect(result.profileApproximate == (test.watchStart == nil))
        }
    }

    @Test func timingNoiseKeepsAProfileCloseAndAMissedMarkerDropsIt() throws {
        var values = SeededValues(seed: 76)
        for _ in 0..<15 {
            let vmax = values.double(7...9.5), tau = values.double(0.7...1.3)
            let jitter = (0..<7).map { _ in values.double(-0.01...0.01) }
            let noisy = sprint(vmax: vmax, tau: tau, error: { jitter[Int($0 / 5)] })
            let profile = try #require(noisy.result?.profile)
            #expect(abs(profile.vmax - vmax) / vmax < 0.05)
            #expect(profile.rmse <= SprintModel.maxRMSE)
            let late = sprint(vmax: vmax, tau: tau, error: { $0 == 30 ? 0.3 : 0 })
            let result = late.result
            #expect(result?.profile == nil, "\(String(describing: result?.profile))")
        }
        let tenMetres = try #require(sprint(vmax: 8.5, tau: 1, spacing: 10).result)
        #expect(tenMetres.profile == nil)
        #expect(tenMetres.time30 != nil)
        let finish = try #require(sprint(vmax: 8.5, tau: 1, setup: .finishZone).result)
        #expect(finish.profile == nil)
        #expect(finish.topSpeedFrom == 25)
    }

    @Test func airResistanceGrowsWithSizeAndFallsWithWarmth() {
        var values = SeededValues(seed: 77)
        for _ in 0..<300 {
            let m = values.double(50...100), h = values.double(1.55...2.0), t = values.double(-5...35)
            let k = SprintModel.airResistance(bodyMassKg: m, heightM: h, temperatureC: t)
            #expect(k > 0)
            #expect(SprintModel.airResistance(bodyMassKg: m + 5, heightM: h, temperatureC: t) > k)
            #expect(SprintModel.airResistance(bodyMassKg: m, heightM: h + 0.05, temperatureC: t) > k)
            #expect(SprintModel.airResistance(bodyMassKg: m, heightM: h, temperatureC: t + 5) < k)
            let fit = SprintModel.Fit(vmax: values.double(7...10), tau: values.double(0.6...1.4), rmse: 0)
            let cold = SprintModel.profile(fit, bodyMassKg: m, heightM: h, temperatureC: t)
            let warm = SprintModel.profile(fit, bodyMassKg: m, heightM: h, temperatureC: t + 10)
            #expect(warm.v0 < cold.v0 && warm.v0 > fit.vmax)
            #expect(warm.f0 == cold.f0)
        }
    }

    @Test func sprintTrendComparesLikeWithLikeAndCallsFasterBetter() throws {
        let base = sprint(vmax: 8.5, tau: 1.0, date: days(0))
        let otherSetup = sprint(vmax: 6, tau: 1.0, spacing: 10, date: days(10))
        let watchStart = sprint(vmax: 6, tau: 1.0, watch: true, date: days(12))
        for (factor, time, speed) in [(1.0, VideoTrendVerdict.noClearChange, VideoTrendVerdict.noClearChange),
                                      (1.035, .probablyBetter, .probablyBetter), (1.07, .better, .better),
                                      (0.965, .probablyWorse, .probablyWorse), (0.93, .worse, .worse)] {
            let latest = sprint(vmax: 8.5 * factor, tau: 1.0, date: days(20))
            let c = try #require(SprintTrend.compare([base, otherSetup, watchStart, latest]))
            #expect(c.baselineTests == 1)
            #expect(c.timeVerdict == time, "\(factor): time \(c.timeChangePercent ?? 0)")
            #expect(c.speedVerdict == speed, "\(factor): speed \(c.speedChangePercent ?? 0)")
            let timeChange = try #require(c.timeChangePercent), speedChange = try #require(c.speedChangePercent)
            #expect(c.timeVerdict == JumpTrend.verdict(changePercent: timeChange, higherIsBetter: false, probable: 2, clear: 4))
            #expect(c.speedVerdict == JumpTrend.verdict(changePercent: speedChange, probable: 2.9, clear: 5.8))
        }
        let old = sprint(vmax: 8.5, tau: 1.0, date: days(-100))
        let alone = SprintTrend.compare([old, sprint(vmax: 9, tau: 1.0, date: days(20))])
        #expect(alone == nil)
        for language in AppLanguage.allCases {
            let text = L10n.video(language).sprintNoise
            #expect(text.contains(Format.number(SprintTrend.speedTypicalErrorPercent, digits: 1, language: language)), "\(language): \(text)")
        }
    }

    // MARK: Technique

    func steps(_ shins: [Double]) -> [TechniqueAnalyzer.Step] {
        shins.enumerated().map { index, shin in
            TechniqueAnalyzer.Step(time: Double(index) * 0.25, hip: 21 + Double(index), shin: shin, aheadOfHips: 0.3, trunk: 8)
        }
    }

    @Test func footAheadHintFollowsItsThresholds() throws {
        var values = SeededValues(seed: 78)
        for _ in 0..<1500 {
            let shins = (0..<values.int(3...9)).map { _ in values.double(-10...20) }
            let leg = values.double(100...220), clear = values.double(0.5...1)
            let hint = TechniqueAnalyzer.footAhead(steps(shins), leg: leg, clearShare: clear)
            let median = try #require(Stats.median(shins))
            let flagged = shins.filter { $0 > 5 }.count
            let share = Double(flagged) / Double(shins.count)
            guard let hint else {
                #expect(median <= 5 || share < 0.6)
                continue
            }
            #expect(median > 5 && share >= 0.6)
            #expect(hint.value == median && hint.flagged == flagged && hint.steps == shins.count && hint.threshold == 5)
            let high = shins.count >= 4 && share >= 0.75 && median >= 10 && leg >= 140 && clear >= 0.8
            #expect(hint.confidence == (high ? .high : .medium))
            for language in AppLanguage.allCases {
                let text = L10n.technique(language).summary(hint, language: language)
                #expect(text.contains(Format.number(median, digits: 0, language: language) + "°"), "\(language): \(text)")
                #expect(text.contains("\(flagged)") && text.contains("\(shins.count)"), "\(language): \(text)")
            }
            // Landing further in front on every step never takes the hint away or lowers its confidence.
            let worse = TechniqueAnalyzer.footAhead(steps(shins.map { $0 + 3 }), leg: leg, clearShare: clear)
            let stronger = try #require(worse)
            #expect(hint.confidence == .medium || stronger.confidence == .high)
        }
    }
}
