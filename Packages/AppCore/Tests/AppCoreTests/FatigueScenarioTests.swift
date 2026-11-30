@testable import AppCore
import Foundation
import Testing

/// Leftover fatigue (LOAD.md 3.6, IMPLEMENTED_LOAD.md 3) across many histories: more load never makes the
/// player fresher, fatigue only fades without new sessions, 100 % is the morning after a typical match,
/// and the level always agrees with the percent the player reads.
struct FatigueScenarioTests {
    let check = Date(timeIntervalSince1970: 1_000_000_000)

    func randomHistory(_ r: inout LoadScenarioRandom) -> [SessionLoad] {
        (0..<r.int(0...10)).map { _ in
            LoadScenario.load(end: check.addingTimeInterval(-r.double(0...10) * 86_400), load: r.double(0...1000),
                              intensity: r.pick(IntensityClass.allCases), mechanical: r.chance(0.5) ? r.double(0...1.5) : nil)
        }
    }

    func state(_ loads: [SessionLoad], at time: Date? = nil, parameters: FatigueParameters = .typical, matchLoad: Double = 720) -> FatigueState {
        ResidualFatigue.state(loads, at: time ?? check, parameters: parameters, matchLoad: matchLoad)
    }

    func randomParameters(_ r: inout LoadScenarioRandom) -> FatigueParameters {
        r.chance(0.5) ? .typical : FatigueParameters(hardTau: r.pick(FatigueCalibration.tauGrid), recoveryThreshold: r.double(0.9...1.6),
                                                      basis: .personal(checkIns: 40))
    }

    // MARK: Monotonicity

    @Test func anotherSessionNeverMakesThePlayerFresher() {
        var r = LoadScenarioRandom(1001)
        for _ in 0..<400 {
            let history = randomHistory(&r)
            let parameters = randomParameters(&r)
            let before = state(history, parameters: parameters)
            let extra = LoadScenario.load(end: check.addingTimeInterval(-r.double(0...7) * 86_400), load: r.double(0...900),
                                          intensity: r.pick(IntensityClass.allCases), mechanical: r.chance(0.5) ? r.double(0...1.2) : nil)
            let after = state(history + [extra], parameters: parameters)
            #expect(after.internalResidual >= before.internalResidual)
            #expect(after.mechanicalResidual >= before.mechanicalResidual)
            #expect(after.index >= before.index)
            #expect(after.level >= before.level)
        }
    }

    @Test func moreLoadOrAHarderSessionNeverLowersTheIndex() {
        var r = LoadScenarioRandom(1002)
        for _ in 0..<400 {
            var history = randomHistory(&r)
            guard !history.isEmpty else { continue }
            let parameters = randomParameters(&r)
            let before = state(history, parameters: parameters)
            let i = r.int(0...(history.count - 1))
            switch r.int(0...2) {
            case 0: history[i].load += r.double(1...300)
            case 1: history[i].mechanical = (history[i].mechanical ?? 0) + r.double(0.01...0.5)
            default:
                history[i].intensity = switch history[i].intensity {
                case .easy: .moderate
                case .moderate, .hard: .hard
                }
            }
            let after = state(history, parameters: parameters)
            #expect(after.index >= before.index - 1e-12)
            #expect(after.level >= before.level)
        }
    }

    @Test func withoutNewSessionsFatigueOnlyFades() {
        var r = LoadScenarioRandom(1003)
        for _ in 0..<200 {
            let history = randomHistory(&r)
            let parameters = randomParameters(&r)
            var previous = Double.infinity
            for hour in stride(from: 0, through: 24 * 30, by: 6) {
                let index = state(history, at: check.addingTimeInterval(Double(hour) * 3600), parameters: parameters).index
                #expect(index <= previous + 1e-12)
                previous = index
            }
            #expect(previous < 0.01)
        }
    }

    /// Twice the load leaves twice the internal fatigue: the model is linear in load (LOAD.md 2.3).
    @Test func internalFatigueIsLinearInLoad() {
        var r = LoadScenarioRandom(1004)
        for _ in 0..<200 {
            let history = randomHistory(&r)
            let factor = r.double(0...5)
            let scaled = history.map { load -> SessionLoad in
                var copy = load
                copy.load *= factor
                return copy
            }
            let base = state(history).internalResidual
            #expect(abs(state(scaled).internalResidual - factor * base) <= 1e-9 * max(1, factor * base))
        }
    }

    // MARK: The reference and the guide's numbers

    /// "100 % means about as tired as after a match": one typical match, read 15 h after it, is exactly 100 %
    /// for any match load and recovery time, internally and in the legs.
    @Test func theMorningAfterATypicalMatchIsOneHundredPercent() {
        var r = LoadScenarioRandom(1005)
        for _ in 0..<200 {
            let matchLoad = r.double(200...1500)
            let parameters = FatigueParameters(hardTau: r.pick(FatigueCalibration.tauGrid), recoveryThreshold: 1.2, basis: .typical)
            let end = check.addingTimeInterval(-ResidualFatigue.morningAfterDays * 86_400)
            let match = LoadScenario.load(end: end, load: matchLoad, intensity: .hard, minutes: 90, kind: .match, mechanical: 1.0)
            let s = state([match], parameters: parameters, matchLoad: matchLoad)
            #expect(abs(s.internalResidual / s.internalReference - 1) < 1e-9)
            #expect(abs(s.mechanicalResidual / s.mechanicalReference - 1) < 1e-9)
            #expect(s.percent == 100)
        }
    }

    /// The guide says what is left halves in 17, 25 and 33 hours (easy, moderate, hard) and 42 hours for fast
    /// running; the model leaves half at those hours, and every language quotes the same hours and thresholds.
    @Test func theGuidesHalfLivesAreTheModels() {
        for intensity in IntensityClass.allCases {
            let hours = Double(LoadGuideNumbers.halfLife(intensity))
            let end = check.addingTimeInterval(-hours * 3600)
            let left = state([LoadScenario.load(end: end, load: 100, intensity: intensity)]).internalResidual / 100
            #expect(abs(left - 0.5) < 0.01, "\(intensity): \(left) left after \(hours) h")
        }
        let hours = Double(LoadGuideNumbers.mechanicalHalfLife)
        let legs = state([LoadScenario.load(end: check.addingTimeInterval(-hours * 3600), load: 0, intensity: .easy, mechanical: 1)])
        #expect(abs(legs.mechanicalResidual - 0.5) < 0.01)
        let quoted: [Int] = [LoadGuideNumbers.halfLife(.easy), LoadGuideNumbers.halfLife(.moderate), LoadGuideNumbers.halfLife(.hard),
                             LoadGuideNumbers.mechanicalHalfLife]
        let expectedHours: [Int] = [17, 25, 33, 42]
        #expect(quoted == expectedHours)
        LoadScenario.sameNumbers({ language in
            MetricGuide.all(in: language).first { $0.id == "freshness" }?.howItWorks ?? ""
        }, "freshness guide")
        LoadScenario.sameNumbers({ language in
            MetricGuide.all(in: language).first { $0.id == "hardDays" }.map { $0.what + " " + $0.howItWorks } ?? ""
        }, "hard-days guide")
        LoadScenario.sameNumbers({ language in
            MetricGuide.all(in: language).first { $0.id == "heartRateLoad" }.map { $0.what + " " + $0.howItWorks } ?? ""
        }, "heart-rate load guide")
    }

    // MARK: Advice vs data: the level and the quoted percent

    /// The player reads "about 120 %" and the guide says a recovery day starts at 120 %: the level must
    /// follow the whole percent shown, for the default and for fitted thresholds.
    @Test func theLevelAgreesWithThePercentShown() {
        var r = LoadScenarioRandom(1006)
        var thresholds = [FatigueParameters.defaultRecoveryThreshold]
        for _ in 0..<20 { thresholds.append(r.double(FatigueCalibration.thresholdRange)) }
        for threshold in thresholds {
            let parameters = FatigueParameters(hardTau: 2, recoveryThreshold: threshold, basis: .personal(checkIns: 40))
            let recoveryPercent = Int((threshold * 100).rounded())
            let lightPercent = Int((parameters.lightThreshold * 100).rounded())
            for step in 0...2000 {
                let index = Double(step) / 1000
                let s = FatigueState(at: check, internalResidual: index * 500, internalReference: 500, mechanicalResidual: 0,
                                     mechanicalReference: 0.78, parameters: parameters, typicalMatch: false)
                let expected: FatigueLevel = s.percent >= recoveryPercent ? .recovery : s.percent >= lightPercent ? .light : .none
                #expect(s.level == expected, "index \(index) reads \(s.percent) % with thresholds \(lightPercent)/\(recoveryPercent)")
            }
        }
    }

    /// The legs-light reason quotes the same index as the recovery one, so it must name the same reference:
    /// the morning after a typical match, not the match itself.
    @Test func theLegsReasonNamesTheMorningAfterAMatch() {
        let end = check.addingTimeInterval(-ResidualFatigue.morningAfterDays * 86_400)
        // 0.8 match equivalents of fast running, read 15 h later: 80 % of the morning after a match.
        let legs = state([LoadScenario.load(end: end, load: 100, intensity: .easy, mechanical: 0.8)])
        #expect(legs.isMechanical)
        #expect(legs.percent == 80)
        let english = L10n.load(.en).reasonLegsLight(legs.percent)
        #expect(english.contains("morning after a typical match"))
        #expect(!english.contains("of a typical match's"))
        for language in AppLanguage.allCases {
            let light = L10n.load(language).reasonLegsLight(80)
            let morning: String = switch language {
            case .en: "morning"
            case .cs: "rán"
            case .de: "Morgen"
            case .fr: "lendemain"
            case .es: "mañana"
            case .pl: "ran"
            }
            #expect(light.contains(morning), "\(language): \(light)")
            #expect(L10n.load(language).reasonLegsRecovery(120).contains(morning))
        }
    }

    // MARK: Edge values

    @Test func edgeValues() {
        let empty = state([])
        #expect(empty.index == 0)
        #expect(empty.level == .none)
        #expect(empty.percent == 0)
        let zero = state([LoadScenario.load(end: check.addingTimeInterval(-3600), load: 0, intensity: .hard, mechanical: 0)])
        #expect(zero.index == 0)
        // A session ending exactly at the reading counts in full; one ending a second later not at all.
        let atReading = state([LoadScenario.load(end: check, load: 527, intensity: .hard)])
        let later = state([LoadScenario.load(end: check.addingTimeInterval(1), load: 527, intensity: .hard)])
        #expect(atReading.internalResidual == 527)
        #expect(later.internalResidual == 0)
        // Huge loads stay finite and read as a recovery day.
        let huge = state([LoadScenario.load(end: check.addingTimeInterval(-3600), load: 1e7, intensity: .hard, mechanical: 1e4)])
        #expect(huge.index.isFinite)
        #expect(huge.level == .recovery)
        #expect(huge.percent > 100_000)
        // A broken match reference (0 or negative) never divides by zero.
        for matchLoad in [0.0, -50, 0.5] {
            let s = state([LoadScenario.load(end: check.addingTimeInterval(-3600), load: 10, intensity: .easy)], matchLoad: matchLoad)
            #expect(s.internalReference > 0)
            #expect(s.index.isFinite)
        }
        // Without a mechanical reference the legs side is ignored.
        var noLegs = state([LoadScenario.load(end: check.addingTimeInterval(-3600), load: 100, intensity: .easy, mechanical: 2)])
        noLegs.mechanicalReference = 0
        #expect(!noLegs.isMechanical)
        #expect(noLegs.index.isFinite)
    }

    // MARK: Daylight saving time in Europe/Prague

    @Test func theMorningReadingAcrossDaylightSavingDays() throws {
        let prague = LoadScenario.calendar("Europe/Prague")
        func local(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
            prague.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
        }
        // Spring forward (29 Mar 2026) and fall back (25 Oct 2026): the evening session ends at 19:30 the
        // day before; the clock night is 1 h shorter or longer, and the model uses the real time between.
        for (day, hoursBetween) in [((2026, 3, 29), 10.5), ((2026, 10, 25), 12.5), ((2026, 11, 29), 11.5)] {
            let morning = ResidualFatigue.morning(of: local(day.0, day.1, day.2, 15), calendar: prague)
            #expect(prague.component(.hour, from: morning) == ResidualFatigue.morningHour)
            #expect(prague.isDate(morning, inSameDayAs: local(day.0, day.1, day.2, 12)))
            let end = try #require(prague.date(byAdding: .day, value: -1, to: local(day.0, day.1, day.2, 19, 30)))
            #expect(abs(morning.timeIntervalSince(end) / 3600 - hoursBetween) < 1e-9)
            let s = ResidualFatigue.state([LoadScenario.load(end: end, load: 455, intensity: .hard)], at: morning, parameters: .typical,
                                          matchLoad: 720)
            #expect(abs(s.internalResidual - 455 * exp(-hoursBetween / 48)) < 1e-6)

            let session = LoadScenario.summary(start: end.addingTimeInterval(-65 * 60), effort: 7, minutes: 65)
            let memory = TrainingMemory.build(sessions: [session], calibration: LoadCalibration(), now: morning.addingTimeInterval(3600),
                                              calendar: prague)
            #expect(abs(memory.fatigue.index - s.index) < 1e-9)
        }
    }

    // MARK: Streak limits from the model (PLANNING.md R3)

    /// For every recovery time and threshold: the light limit never exceeds the recovery limit, each moves at
    /// most one day from 2 and 3, slower recovery or a lower threshold never allows a longer streak, and an
    /// unclamped limit is exactly where the model crosses its threshold.
    @Test func streakLimitsSweep() {
        let taus = stride(from: 0.5, through: 4.0, by: 0.25).map { $0 }
        let thresholds = stride(from: 0.9, through: 1.6, by: 0.05).map { $0 }
        func index(after n: Int, _ p: FatigueParameters) -> Double {
            let loads = (0..<n).map { i in
                LoadScenario.load(end: check.addingTimeInterval(-(ResidualFatigue.morningAfterDays + Double(i)) * 86_400), load: 455,
                                  intensity: .hard, minutes: 65)
            }
            return state(loads, parameters: p).index
        }
        var byTau: [Double: StreakLimits] = [:]
        for threshold in thresholds {
            var previous: StreakLimits?
            for tau in taus {
                let p = FatigueParameters(hardTau: tau, recoveryThreshold: threshold, basis: .personal(checkIns: 40))
                let limits = HardDays.limits(p)
                #expect(limits.light <= limits.recovery)
                #expect((1...3).contains(limits.light))
                #expect((2...4).contains(limits.recovery))
                if let previous {
                    #expect(limits.light <= previous.light, "tau \(tau) allows a longer streak")
                    #expect(limits.recovery <= previous.recovery)
                }
                if let lower = byTau[tau] {
                    #expect(limits.light >= lower.light, "threshold \(threshold) allows a shorter streak")
                    #expect(limits.recovery >= lower.recovery)
                }
                if limits.light > 1 && limits.light < 3 {
                    #expect(index(after: limits.light, p) >= p.lightThreshold)
                    #expect(index(after: limits.light - 1, p) < p.lightThreshold)
                }
                previous = limits
                byTau[tau] = limits
            }
        }
        #expect(HardDays.limits(.typical) == StreakLimits.typical)
    }

    // MARK: Personal fit

    func mornings(seed: UInt64, days: Int, score: (Double, inout LoadScenarioRandom) -> Int) -> (loads: [SessionLoad], wellness: [WellnessEntry], now: Date) {
        let calendar = LoadScenario.calendar()
        var r = LoadScenarioRandom(seed)
        let start = calendar.startOfDay(for: check)
        var loads: [SessionLoad] = []
        var wellness: [WellnessEntry] = []
        for d in 0..<days {
            let dayStart = calendar.date(byAdding: .day, value: d, to: start)!
            if r.chance(0.7) {
                let load = r.double(150...750)
                loads.append(LoadScenario.load(end: dayStart.addingTimeInterval(20 * 3600), load: load,
                                               intensity: load > 450 ? .hard : .moderate, minutes: 90))
            }
            let fi = ResidualFatigue.state(loads, at: ResidualFatigue.morning(of: dayStart, calendar: calendar), parameters: .typical,
                                           matchLoad: 720).index
            let s = max(1, min(5, score(fi, &r)))
            wellness.append(WellnessEntry(day: dayStart, fatigue: s, sleepQuality: 4, soreness: s, stress: 4, mood: 4))
        }
        return (loads, wellness, calendar.date(byAdding: .day, value: days, to: start)!)
    }

    /// Whatever the check-ins say, the fit picks a grid value and a threshold inside 0.9–1.6, needs 30
    /// check-ins and is deterministic; a player who feels better after more load keeps the defaults.
    @Test func personalFitStaysInsideItsBounds() {
        let calendar = LoadScenario.calendar()
        for seed in UInt64(1)...3 {
            let noisy = mornings(seed: seed, days: 56) { _, r in r.int(1...5) }
            let fit = FatigueCalibration.fit(loads: noisy.loads, wellness: noisy.wellness, matchLoad: 720, now: noisy.now, calendar: calendar)
            #expect(FatigueCalibration.tauGrid.contains(fit.hardTau))
            #expect(FatigueCalibration.thresholdRange.contains(fit.recoveryThreshold))
            let again = FatigueCalibration.fit(loads: noisy.loads, wellness: noisy.wellness, matchLoad: 720, now: noisy.now, calendar: calendar)
            #expect(again == fit)

            let fewer = FatigueCalibration.fit(loads: noisy.loads, wellness: Array(noisy.wellness.prefix(25)), matchLoad: 720,
                                               now: noisy.now, calendar: calendar)
            #expect(fewer == .typical)

            let backwards = mornings(seed: seed, days: 56) { fi, r in Int((1 + 3 * fi).rounded()) + (r.chance(0.2) ? 1 : 0) }
            let inverted = FatigueCalibration.fit(loads: backwards.loads, wellness: backwards.wellness, matchLoad: 720,
                                                  now: backwards.now, calendar: calendar)
            #expect(inverted.hardTau == FatigueParameters.defaultHardTau)
            #expect(inverted.recoveryThreshold == FatigueParameters.defaultRecoveryThreshold)
        }
    }
}
