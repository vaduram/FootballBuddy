@testable import AppCore
import Foundation
import Testing

/// Load channels, leftover fatigue and hard days (docs/research/algorithms/LOAD.md 3.1, 3.6;
/// PLANNING.md B2, R1–R4). The worked examples are the reports' own numbers.
struct LoadChannelTests {
    /// 1 Hz samples holding each bpm for the given minutes.
    func strap(_ blocks: [(minutes: Double, bpm: Double)]) -> [HeartRateSample] {
        var samples: [HeartRateSample] = []
        var t = 0.0
        for block in blocks {
            for _ in 0..<Int(block.minutes * 60) {
                samples.append(HeartRateSample(time: t, bpm: block.bpm))
                t += 1
            }
        }
        return samples
    }

    func profile(_ samples: [HeartRateSample]) throws -> HeartRateProfile {
        let end = samples.last?.time ?? 0
        return try #require(HeartRateProfile.build(samples: samples, intervals: [ActiveInterval(period: 0, start: 0, end: end + 1)]))
    }

    @Test func perMinuteWeightsFollowBanister() {
        // LOAD.md 2.1 table: 0.84 at 50 % of reserve, 3.24 at 90 %.
        let half = (BanisterTRIMP.perMinute(reserve: 0.5) * 100).rounded() / 100
        let ninety = (BanisterTRIMP.perMinute(reserve: 0.9) * 100).rounded() / 100
        #expect(half == 0.84)
        #expect(ninety == 3.24)
    }

    /// LOAD.md 3.1: 30 min tactics at 110, 20 min conditioning at 175, 40 min game at 160 (60/190 bpm).
    @Test func conditioningMinutesWeighMoreThanTactics() throws {
        let p = try profile(strap([(30, 110), (20, 175), (40, 160)]))
        #expect(p.sensor == .strap)
        let load = try #require(BanisterTRIMP.load(p, restingHeartRate: 60, maxHeartRate: 190))
        #expect(abs(load.trimp - 163.6) < 1.5)
        #expect(abs(load.hardMinutes - 20) < 0.2)
        #expect(abs(load.hardShare - 0.38) < 0.01)
        #expect(abs(load.easyMinutes - 30) < 0.2)
        let conditioningMinute = BanisterTRIMP.perMinute(reserve: 115.0 / 130)
        let tacticsMinute = BanisterTRIMP.perMinute(reserve: 50.0 / 130)
        #expect(conditioningMinute / tacticsMinute > 5.5)
    }

    @Test func opticalSamplesAreJoinedNotHeld() throws {
        // Every 5 s, rising 100 → 150 bpm over 50 s: a straight line, so 125 bpm sits in the middle.
        let samples = (0...10).map { HeartRateSample(time: Double($0 * 5), bpm: 100 + Double($0 * 5)) }
        let p = try #require(HeartRateProfile.build(samples: samples, intervals: [ActiveInterval(period: 0, start: 0, end: 50)]))
        #expect(p.sensor == .optical)
        #expect(p.gapSeconds == 0)
        #expect(p.coveredSeconds == 50)
        // Each second is read at its middle (100.5, 101.5 ...), so one second per bpm from 101 to 150.
        #expect(p.firstBpm == 101)
        #expect(p.seconds.count == 50)
        #expect(p.seconds.allSatisfy { $0 == 1 })
    }

    @Test func aLongGapCountsOnlyFiveSecondsOnEachSide() throws {
        let samples = [HeartRateSample(time: 0, bpm: 120), HeartRateSample(time: 60, bpm: 180)]
        let p = try #require(HeartRateProfile.build(samples: samples, intervals: [ActiveInterval(period: 0, start: 0, end: 60)]))
        #expect(p.coveredSeconds == 10)
        #expect(p.gapSeconds == 50)
        // Too many gaps: no heart-rate load at all.
        #expect(BanisterTRIMP.load(p, restingHeartRate: 60, maxHeartRate: 190) == nil)
    }

    @Test func spikesAboveMaximumFailTheGate() throws {
        let p = try profile(strap([(20, 150), (1, 220)]))
        #expect(BanisterTRIMP.load(p, restingHeartRate: 60, maxHeartRate: 190) == nil)
        let clean = try profile(strap([(60, 150), (1, 196)]))
        let load = BanisterTRIMP.load(clean, restingHeartRate: 60, maxHeartRate: 190)
        #expect(load != nil)
    }

    // MARK: Session channels

    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.locale = Locale(identifier: "en_US")
        return c
    }()
    /// Saturday 2026-11-28, 10:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_860_000)

    func day(_ offset: Int, hour: Int = 0) -> Date {
        calendar.date(byAdding: .hour, value: hour, to: calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!)!
    }

    func summary(_ offset: Int, kind: SessionKind = .training, effort: Int? = 6, minutes: Double = 75, hour: Int = 18,
                 heartRate: [(minutes: Double, bpm: Double)]? = nil, highSpeed: Double = 0, meters: Double = 0,
                 accelerations: Int? = nil) -> SessionSummary {
        var record = SessionRecord(kind: kind, startDate: day(offset, hour: hour))
        record.details.effort = effort
        record.intervals = [ActiveInterval(period: 0, start: 0, end: minutes * 60)]
        if let heartRate { record.heartRates = strap(heartRate) }
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                        context: AnalysisContext(currentYear: 2026)))
        s.highSpeedMeters = highSpeed
        s.standardHighSpeedMeters = highSpeed
        s.meters = meters
        s.accelerations = accelerations
        s.decelerations = accelerations.map { _ in 0 }
        return s
    }

    @Test func unratedSessionsAreEstimatedFromHeartRateAndFlagged() throws {
        let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190)
        let session = summary(-1, effort: nil, minutes: 90, heartRate: [(30, 110), (20, 175), (40, 160)])
        let load = calibration.load(session)
        #expect(load.source == .heartRate)
        #expect(load.isEstimated)
        // Default ratio 3.0 × 163.6 TRIMP ≈ 490, close to effort 5.5 × 90 min.
        #expect(abs(load.load - 491) < 5)
        #expect(load.intensity == .hard)

        let lines = load.lines(calibration: calibration, language: .en)
        #expect(lines.first == "Load about 490, estimated from heart rate: rate the effort for accuracy.")
        #expect(lines.contains("20 hard minutes made up 38 % of the heart-rate load."))
    }

    @Test func thePersonalRatioNeedsThreeRatedSessionsWithHeartRate() {
        let hr: [(minutes: Double, bpm: Double)] = [(60, 150)]
        let two = [summary(-3, effort: 5, minutes: 60, heartRate: hr), summary(-5, effort: 5, minutes: 60, heartRate: hr)]
        let early = LoadCalibration.learn(sessions: two, restingHeartRates: [], maxHeartRate: 190, weighting: .men, now: now, calendar: calendar)
        #expect(early.ratio == LoadCalibration.defaultRatio)
        #expect(early.restingIsDefault)

        let three = two + [summary(-7, effort: 5, minutes: 60, heartRate: hr)]
        let learned = LoadCalibration.learn(sessions: three, restingHeartRates: [], maxHeartRate: 190, weighting: .men, now: now, calendar: calendar)
        #expect(learned.ratioSessions == 3)
        let trimp = BanisterTRIMP.perMinute(reserve: 90.0 / 130) * 60
        #expect(abs(learned.ratio - 300 / trimp) < 0.05)
    }

    @Test func restingHeartRateComesFromTwoWeeksOfHealth() {
        let days = (0..<14).map { DailyValue(day: day(-$0), value: Double(50 + $0 % 3)) }
        let resting = LoadCalibration.restingHeartRate(days, now: now)
        #expect(resting == 51)
        let short = LoadCalibration.restingHeartRate(Array(days.prefix(13)), now: now)
        #expect(short == nil)
    }

    @Test func withoutHeartRateTheDurationEstimates() {
        let calibration = LoadCalibration()
        let load = calibration.load(summary(-1, effort: nil, minutes: 60))
        #expect(load.source == .duration)
        #expect(load.load == 360)
        #expect(load.intensity == .moderate)
    }

    @Test func mechanicalLoadIsAShareOfTheTypicalMatch() {
        var calibration = LoadCalibration()
        let fast = summary(-1, highSpeed: 200, meters: 6000)
        #expect(calibration.load(fast).mechanical == 0.4)
        calibration.match.accelerations = 40
        let mixed = calibration.load(summary(-1, highSpeed: 250, meters: 6000, accelerations: 20))
        // 0.6 × 250/500 + 0.4 × 20/40
        #expect(abs((mixed.mechanical ?? 0) - 0.5) < 1e-9)
        calibration.mechanicalEnabled = false
        #expect(calibration.load(fast).mechanical == nil)
    }

    /// 1 Hz GPS cannot measure decelerations (ACCELERATIONS.md), so they stay out of M and out of its reference.
    @Test func decelerationsDoNotChangeTheMechanicalLoad() {
        var calibration = LoadCalibration()
        calibration.match.accelerations = 40
        var few = summary(-1, highSpeed: 250, meters: 6000, accelerations: 20)
        var many = few
        few.decelerations = 0
        many.decelerations = 60
        #expect(calibration.load(few).mechanical == calibration.load(many).mechanical)
        // 0.6 × 250/500 + 0.4 × 20/40
        #expect(abs((calibration.load(many).mechanical ?? 0) - 0.5) < 1e-9)

        let matches = [-2, -9, -16].map { offset -> SessionSummary in
            var s = summary(offset, kind: .match, effort: 7, minutes: 90, highSpeed: 500, meters: 9000, accelerations: 30)
            s.decelerations = 100
            return s
        }
        #expect(MatchReference.learn(matches, now: now).accelerations == 30)
        var noDecelerations = matches
        for index in noDecelerations.indices { noDecelerations[index].decelerations = nil }
        #expect(MatchReference.learn(noDecelerations, now: now).accelerations == 30)
    }

    /// LOAD.md 3.1c: high-speed running for the mechanical load is the standard band (19.8 km/h and faster),
    /// whatever zones the player shows; personal zones from a 30-15 test start lower.
    @Test func mechanicalLoadUsesTheStandardHighSpeedBand() {
        var personal = summary(-1, highSpeed: 900, meters: 6000)
        personal.standardHighSpeedMeters = 300
        #expect(abs((LoadCalibration().load(personal).mechanical ?? 0) - 0.6) < 1e-9)

        let matches = [-2, -9, -16].map { offset -> SessionSummary in
            var s = summary(offset, kind: .match, effort: 7, minutes: 90, highSpeed: 900, meters: 9000)
            s.standardHighSpeedMeters = 450
            return s
        }
        #expect(MatchReference.learn(matches, now: now).highSpeedMeters == 450)
    }

    @Test func matchReferenceNeedsThreeLongMatches() {
        let matches = [summary(-2, kind: .match, effort: 8, minutes: 90, highSpeed: 400, meters: 9000),
                       summary(-9, kind: .match, effort: 7, minutes: 90, highSpeed: 600, meters: 9000),
                       summary(-16, kind: .match, effort: 6, minutes: 30, highSpeed: 100, meters: 3000)]
        let early = MatchReference.learn(matches, now: now)
        #expect(early.load == 720)
        let full = MatchReference.learn(matches + [summary(-23, kind: .match, effort: 9, minutes: 90, highSpeed: 500, meters: 9000)], now: now)
        #expect(full.loadMatches == 3)
        #expect(full.load == 720)
        #expect(full.highSpeedMeters == 500)
    }

    @Test func intensityClasses() {
        func hr(_ hard: Double, perMinute: Double) -> HeartRateLoad {
            HeartRateLoad(trimp: perMinute * 60, minutes: 60, easyMinutes: 0, moderateMinutes: 60 - hard, hardMinutes: hard,
                          hardShare: 0, sensor: .strap)
        }
        #expect(LoadCalibration.intensity(effort: 7, heartRate: nil, kind: .training, minutes: 60) == .hard)
        #expect(LoadCalibration.intensity(effort: 5, heartRate: hr(16, perMinute: 1), kind: .training, minutes: 60) == .hard)
        #expect(LoadCalibration.intensity(effort: 4, heartRate: nil, kind: .training, minutes: 60) == .easy)
        #expect(LoadCalibration.intensity(effort: nil, heartRate: hr(0, perMinute: 0.6), kind: .training, minutes: 60) == .easy)
        // A rating wins over a low wrist reading; a very long easy session is moderate.
        #expect(LoadCalibration.intensity(effort: 5, heartRate: hr(0, perMinute: 0.6), kind: .training, minutes: 60) == .moderate)
        #expect(LoadCalibration.intensity(effort: 3, heartRate: nil, kind: .training, minutes: 150) == .moderate)
        #expect(LoadCalibration.intensity(effort: nil, heartRate: nil, kind: .match, minutes: 90) == .hard)
    }

    @Test func oldIndexesWithoutAProfileStillDecode() throws {
        let session = summary(-1, heartRate: [(10, 140)])
        #expect(session.heartRateProfile != nil)
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(session)) as! [String: Any]
        json["heartRateProfile"] = nil
        let old = try JSONDecoder().decode(SessionSummary.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.heartRateProfile == nil)
        #expect(old.needsHeartRateProfile)
        let roundTrip = try JSONDecoder().decode(SessionSummary.self, from: JSONEncoder().encode(session))
        #expect(roundTrip.heartRateProfile == session.heartRateProfile)
    }
}

struct ResidualFatigueTests {
    /// The check is at "0"; sessions end 15 h (0.625 d) before each morning.
    let check = Date(timeIntervalSince1970: 1_000_000_000)

    func session(daysBefore: Double, load: Double, intensity: IntensityClass, mechanical: Double? = nil) -> SessionLoad {
        let end = check.addingTimeInterval(-(ResidualFatigue.morningAfterDays + daysBefore) * 86_400)
        return SessionLoad(id: UUID(), kind: .training, start: end.addingTimeInterval(-3600), end: end, activeMinutes: 60,
                           load: load, source: .rated, effort: nil, heartRate: nil, mechanical: mechanical,
                           highSpeedShare: mechanical, intensity: intensity)
    }

    func state(_ loads: [SessionLoad], parameters: FatigueParameters = .typical) -> FatigueState {
        ResidualFatigue.state(loads, at: check, parameters: parameters, matchLoad: 720)
    }

    /// LOAD.md 3.6 worked examples (hard = 455, light = 225, typical match = 720).
    @Test func workedExamplesFromTheReport() {
        let hard = { (d: Double) in session(daysBefore: d, load: 455, intensity: .hard) }
        let light = { (d: Double) in session(daysBefore: d, load: 225, intensity: .easy) }
        let one = state([hard(0)])
        let two = state([hard(0), hard(1)])
        let three = state([hard(0), hard(1), hard(2)])
        let fourLight = state([light(0), light(1), light(2), light(3)])
        let monThu = state([hard(0), hard(3)])
        #expect(Int(one.internalResidual.rounded()) == 333)
        #expect(Int(two.internalResidual.rounded()) == 535)
        #expect(Int(three.internalResidual.rounded()) == 657)
        #expect(Int(fourLight.internalResidual.rounded()) == 187)
        #expect(Int(monThu.internalResidual.rounded()) == 407)
        #expect(Int(one.internalReference.rounded()) == 527)
        #expect(one.level == .none)
        #expect(two.level == .light)
        #expect(three.level == .recovery)
        #expect(fourLight.level == .none)
        #expect(monThu.level == .none)
        #expect(three.percent == 125)
    }

    @Test func threeFastTrainingsLoadTheLegs() {
        let legs = state((0..<3).map { session(daysBefore: Double($0), load: 300, intensity: .moderate, mechanical: 0.4) })
        #expect(abs(legs.mechanicalResidual / legs.mechanicalReference - 0.85) < 0.01)
        #expect(legs.isMechanical)
        #expect(legs.level == .none)
    }

    /// PLANNING.md R4: four light sessions add up to the load of two hard ones, not to their fatigue.
    @Test func fourLightAreNotTwoHard() {
        let fourLight = (0..<4).map { session(daysBefore: Double($0), load: 225, intensity: .easy) }
        let twoHard = (0..<2).map { session(daysBefore: Double($0), load: 455, intensity: .hard) }
        #expect(fourLight.reduce(0) { $0 + $1.load } == 900)
        #expect(twoHard.reduce(0) { $0 + $1.load } == 910)
        let ratio = state(twoHard).internalResidual / state(fourLight).internalResidual
        #expect(abs(ratio - 2.9) < 0.1)
    }

    @Test func sessionsAfterTheCheckDoNotCount() {
        let later = session(daysBefore: -1, load: 455, intensity: .hard)
        #expect(state([later]).index == 0)
    }

    @Test func streakLimitsEmergeFromTheModel() {
        #expect(HardDays.limits(.typical) == StreakLimits.typical)
        let fast = FatigueParameters(hardTau: 1.0, recoveryThreshold: 1.2, basis: .personal(checkIns: 40))
        #expect(HardDays.limits(fast) == StreakLimits(light: 3, recovery: 4))
        let slow = FatigueParameters(hardTau: 3.0, recoveryThreshold: 0.9, basis: .personal(checkIns: 40))
        // A slow recoverer: a rest day already after two hard days.
        #expect(HardDays.limits(slow) == StreakLimits(light: 2, recovery: 2))
    }

    // MARK: Personal calibration

    @Test func rankCorrelationAndLineFit() {
        let rho = FatigueCalibration.spearman([1, 2, 3, 4, 5], [10, 8, 8, 4, 1])
        #expect((rho ?? 0) < -0.95)
        let constant = FatigueCalibration.spearman([1, 2, 3], [5, 5, 5])
        #expect(constant == nil)
        let line = FatigueCalibration.linearFit([0, 1, 2], [1, 3, 5])
        #expect(line?.slope == 2)
        #expect(line?.intercept == 1)
        #expect(FatigueCalibration.ranks([3, 1, 3, 2]) == [3.5, 1, 3.5, 2])
    }

    /// Decision Z5 (4 Dec 2026): a check-in is measured in units of the check-in sign's line, max(1 SD, 2 points).
    @Test func theCalibrationUsesTheCheckInSignsLine() throws {
        let narrow: [Double] = [18, 18, 18, 18, 18, 19, 19, 19, 19, 19]   // SD 0.53: the 2-point floor sets the line
        let below = try #require(FatigueCalibration.signDeviation(total: 16, baseline: narrow))
        #expect(isClose(below, -1.25))
        let onTheLine = try #require(FatigueCalibration.signDeviation(total: 16.5, baseline: narrow))
        #expect(isClose(onTheLine, -1))
        let wide: [Double] = [12, 20, 12, 20, 12, 20, 12, 20, 12, 20]      // SD 4.22: one SD sets the line
        let wideBelow = try #require(FatigueCalibration.signDeviation(total: 12, baseline: wide))
        #expect(isClose(wideBelow, -4 / (160.0 / 9).squareRoot()))
        let flat = [Double](repeating: 20, count: 10)                       // SD 0: still a line, 2 points down
        let flatBelow = try #require(FatigueCalibration.signDeviation(total: 18, baseline: flat))
        #expect(isClose(flatBelow, -1))
        let none = FatigueCalibration.signDeviation(total: 18, baseline: [])
        let missing: Double? = nil
        #expect(none == missing)
    }

    @Test func theThresholdIsWhereTheLineReachesTheSignsLine() {
        let x = (0..<30).map { 0.5 + Double($0) * 0.05 }
        let falling = FatigueCalibration.recoveryThreshold(fatigue: x, deviation: x.map { 0.5 - 1.25 * $0 })
        #expect(isClose(falling ?? 0, 1.2))
        let steep = FatigueCalibration.recoveryThreshold(fatigue: x, deviation: x.map { 1.0 - 2.5 * $0 })
        let low: Double? = 0.9
        #expect(steep == low)
        let shallow = FatigueCalibration.recoveryThreshold(fatigue: x, deviation: x.map { 0.1 - 0.5 * $0 })
        let high: Double? = 1.6
        #expect(shallow == high)
        let none: Double? = nil
        let rising = FatigueCalibration.recoveryThreshold(fatigue: x, deviation: x.map { -1 + 0.5 * $0 })
        #expect(rising == none)
        let few = FatigueCalibration.recoveryThreshold(fatigue: Array(x.prefix(29)), deviation: Array(x.prefix(29)).map { 0.5 - 1.25 * $0 })
        #expect(few == none)
    }

    /// Mornings whose check-in follows the residual of a quick recoverer (τ = 1 d): the fit finds it.
    @Test func fitFindsAFastRecoverer() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let start = calendar.startOfDay(for: check)
        var loads: [SessionLoad] = []
        var wellness: [WellnessEntry] = []
        var generator = SplitMix(seed: 7)
        let truth = FatigueParameters(hardTau: 1.0, recoveryThreshold: 1.2, basis: .typical)
        for d in 0..<70 {
            let dayStart = calendar.date(byAdding: .day, value: d, to: start)!
            // Training most evenings, of varying load and intensity.
            if generator.next() < 0.7 {
                let load = 200 + generator.next() * 500
                let end = dayStart.addingTimeInterval(20 * 3600)
                loads.append(SessionLoad(id: UUID(), kind: .training, start: end.addingTimeInterval(-5400), end: end, activeMinutes: 90,
                                         load: load, source: .rated, effort: nil, heartRate: nil, mechanical: nil, highSpeedShare: nil,
                                         intensity: load > 450 ? .hard : .moderate))
            }
            let morning = ResidualFatigue.morning(of: dayStart, calendar: calendar)
            let fi = ResidualFatigue.state(loads, at: morning, parameters: truth, matchLoad: 720).index
            let score = max(1, min(5, Int((5 - 3 * fi).rounded())))
            wellness.append(WellnessEntry(day: dayStart, fatigue: score, sleepQuality: 4, soreness: score, stress: 4, mood: 4))
        }
        let now = calendar.date(byAdding: .day, value: 70, to: start)!
        let fitted = FatigueCalibration.fit(loads: loads, wellness: wellness, matchLoad: 720, now: now, calendar: calendar)
        #expect(fitted.hardTau == 1.0)
        let personal: Bool = if case .personal = fitted.basis { true } else { false }
        #expect(personal)
        #expect(FatigueCalibration.thresholdRange.contains(fitted.recoveryThreshold))

        let few = FatigueCalibration.fit(loads: loads, wellness: Array(wellness.prefix(20)), matchLoad: 720, now: now, calendar: calendar)
        #expect(few == .typical)
    }

    /// The two mornings after a match stay out of the check-in baseline, as in the check-in sign (decision Z5).
    @Test func fitLeavesPostMatchMorningsOutOfTheBaseline() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let start = calendar.startOfDay(for: check)
        var loads: [SessionLoad] = []
        var wellness: [WellnessEntry] = []
        var matches: [PlayedMatch] = []
        var generator = SplitMix(seed: 5)
        let truth = FatigueParameters(hardTau: 1.0, recoveryThreshold: 1.2, basis: .typical)
        for d in 0..<84 {
            let dayStart = calendar.date(byAdding: .day, value: d, to: start)!
            let isMatch = d % 7 == 5
            if isMatch || generator.next() < 0.5 {
                let end = dayStart.addingTimeInterval(isMatch ? 17 * 3600 : 20 * 3600)
                let load = isMatch ? 720.0 : 200 + generator.next() * 300
                loads.append(SessionLoad(id: UUID(), kind: isMatch ? .match : .training, start: end.addingTimeInterval(-5400), end: end,
                                         activeMinutes: 90, load: load, source: .rated, effort: nil, heartRate: nil, mechanical: nil,
                                         highSpeedShare: nil, intensity: isMatch ? .hard : .moderate))
                if isMatch { matches.append(PlayedMatch(kickoff: end.addingTimeInterval(-5400))) }
            }
            let morning = ResidualFatigue.morning(of: dayStart, calendar: calendar)
            let fi = ResidualFatigue.state(loads, at: morning, parameters: truth, matchLoad: 720).index
            let score = max(1, min(5, Int((5 - 3 * fi).rounded())))
            wellness.append(WellnessEntry(day: dayStart, fatigue: score, sleepQuality: 4, soreness: score, stress: 4, mood: 4))
        }
        let now = calendar.date(byAdding: .day, value: 84, to: start)!
        let without = FatigueCalibration.fit(loads: loads, wellness: wellness, matchLoad: 720, now: now, calendar: calendar)
        let with = FatigueCalibration.fit(loads: loads, wellness: wellness, matchLoad: 720, now: now, calendar: calendar,
                                          context: ReadinessContext(matches: matches, wellness: wellness, calendar: calendar))
        #expect(with.recoveryThreshold != without.recoveryThreshold)
    }

    @Test func noisyCheckInsKeepTheDefaults() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let start = calendar.startOfDay(for: check)
        var generator = SplitMix(seed: 11)
        var loads: [SessionLoad] = []
        var wellness: [WellnessEntry] = []
        for d in 0..<60 {
            let dayStart = calendar.date(byAdding: .day, value: d, to: start)!
            let end = dayStart.addingTimeInterval(19 * 3600)
            loads.append(SessionLoad(id: UUID(), kind: .training, start: end.addingTimeInterval(-3600), end: end, activeMinutes: 60,
                                     load: 300 + generator.next() * 300, source: .rated, effort: nil, heartRate: nil, mechanical: nil,
                                     highSpeedShare: nil, intensity: .moderate))
            let score = 1 + Int(generator.next() * 5) % 5
            wellness.append(WellnessEntry(day: dayStart, fatigue: score, sleepQuality: 3, soreness: 1 + (score + 2) % 5, stress: 3, mood: 3))
        }
        let fitted = FatigueCalibration.fit(loads: loads, wellness: wellness, matchLoad: 720,
                                            now: calendar.date(byAdding: .day, value: 60, to: start)!, calendar: calendar)
        #expect(fitted.hardTau == FatigueParameters.defaultHardTau)
    }
}

/// Deterministic numbers for the synthetic histories.
struct SplitMix {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> Double {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return Double((z ^ (z >> 31)) >> 11) / Double(1 << 53)
    }
}
