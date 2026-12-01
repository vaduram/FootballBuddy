@testable import AppCore
import Foundation
import Testing

// The readiness number (docs/research/READINESS_SCORE.md, formula A; IMPLEMENTED_READINESS.md 3a): the worked
// examples of the research, the bands against the light over many random days, and the sentences.

struct ReadinessScoreTests {
    typealias Part = ReadinessScoring.Part

    private func parts(_ wellness: Double?, _ sleep: Double?, _ resting: Double?, _ hrv: Double?,
                       off: Set<String> = [], expected: Set<String> = []) -> [Part] {
        [("wellness", wellness), ("sleep", sleep), ("restingHR", resting), ("hrv", hrv)].compactMap { id, position in
            position.map { Part(id: id, position: off.contains(id) ? -1 : min(max($0, -1), 1), off: off.contains(id),
                                expected: expected.contains(id)) }
        }
    }

    private func points(_ result: (value: Int, contributions: [ScoreContribution])) -> [String: Int] {
        Dictionary(uniqueKeysWithValues: result.contributions.map { ($0.id, $0.points) })
    }

    private func score(_ parts: [Part], level: ReadinessLevel, provisional: Bool = false) -> ReadinessScore {
        let result = ReadinessScoring.compose(parts)
        return ReadinessScore(value: result.value, level: level, contributions: ReadinessScoring.ordered(result.contributions),
                              provisional: provisional, judged: parts.count, signs: 4)
    }

    // MARK: The worked examples of READINESS_SCORE.md 2.10

    @Test func martinsExampleIs94AndItsPointsAddUp() {
        let result = ReadinessScoring.compose(parts(1.36, 0.83, -0.83, 0.6))
        #expect(result.value == 94)
        #expect(points(result) == ["wellness": 5, "sleep": 4, "restingHR": -2, "hrv": 2])
    }

    @Test func researchExamplesBToG() {
        let usual = ReadinessScoring.compose(parts(0, -0.25, -0.33, -0.2))
        #expect(usual.value == 82)
        #expect(points(usual) == ["wellness": 0, "sleep": -1, "restingHR": -1, "hrv": -1])

        let hrvOff = ReadinessScoring.compose(parts(0.45, -0.17, 0, -1.4, off: ["hrv"]))
        #expect(hrvOff.value == 54)
        #expect(points(hrvOff) == ["wellness": 2, "sleep": -1, "restingHR": 0, "hrv": -32])

        let afterMatch = ReadinessScoring.compose(parts(-1, 0.17, -0.33, -0.5, expected: ["wellness"]))
        #expect(afterMatch.value == 79)
        #expect(points(afterMatch) == ["wellness": -5, "sleep": 1, "restingHR": -1, "hrv": -1])

        let twoOff = ReadinessScoring.compose(parts(-1, -1, -0.5, -0.6, off: ["wellness", "sleep"]))
        #expect(twoOff.value == 12)
        #expect(points(twoOff) == ["wellness": -35, "sleep": -35, "restingHR": -1, "hrv": -2])

        // No check-in and no strap: sleep and resting HR share the weight half and half.
        let noCheckIn = ReadinessScoring.compose(parts(nil, 0.5, 0.2, nil))
        #expect(noCheckIn.value == 90)
        #expect(points(noCheckIn) == ["sleep": 4, "restingHR": 1])

        // Crossing the line costs 30 points at once, the moment the light turns orange.
        #expect(ReadinessScoring.compose(parts(0, 0, 0, -0.99)).value == 83)
        #expect(ReadinessScoring.compose(parts(0, 0, 0, -1.01, off: ["hrv"])).value == 53)
    }

    @Test func theHeartSharesOneThird() {
        let all = ReadinessScoring.shares(["wellness", "sleep", "restingHR", "hrv"])
        #expect(abs(all["wellness"]! - 1.0 / 3) < 1e-12)
        #expect(abs(all["restingHR"]! - 1.0 / 6) < 1e-12)
        #expect(abs(all["hrv"]! - 1.0 / 6) < 1e-12)
        let noStrap = ReadinessScoring.shares(["wellness", "sleep", "restingHR"])
        #expect(abs(noStrap["restingHR"]! - 1.0 / 3) < 1e-12)
        #expect(abs(noStrap["sleep"]! - 1.0 / 3) < 1e-12)
    }

    @Test func bandsAreTheResearchBands() {
        #expect(ReadinessScoring.band(.green) == 70...100)
        #expect(ReadinessScoring.band(.orange) == 40...65)
        #expect(ReadinessScoring.band(.red) == 10...30)
        #expect(ReadinessScoring.band(.unknown) == nil)
        #expect(ReadinessScoring.colourLines == [70, 40])
    }

    // MARK: Properties of the formula

    /// Every mix of signs, positions and signs off: the number stays in its colour's band, the points add up to
    /// it exactly, and a better position of one sign never lowers it.
    @Test func formulaKeepsTheBandsAddsUpAndIsMonotone() {
        var rng = ReadinessSweepRandom(seed: 284)
        let ids = ["wellness", "sleep", "restingHR", "hrv"]
        var failures = 0
        for _ in 0..<20_000 where failures < 10 {
            let present = ids.filter { _ in rng.chance(0.8) }
            guard present.count >= ReadinessScoring.minimumSigns else { continue }
            let parts = present.map { id -> Part in
                let off = rng.chance(0.25)
                return Part(id: id, position: off ? -1 : rng.double(-1...1), off: off, expected: false)
            }
            let off = parts.filter(\.off).count
            let level: ReadinessLevel = off == 0 ? .green : off == 1 ? .orange : .red
            let result = ReadinessScoring.compose(parts)
            let sum = result.contributions.map(\.points).reduce(0, +)
            let inBand = ReadinessScoring.band(level)!.contains(result.value)
            var better = parts
            let index = rng.int(0...(parts.count - 1))
            if !better[index].off { better[index].position = min(1, better[index].position + rng.double(0...0.5)) }
            let monotone = ReadinessScoring.compose(better).value >= result.value
            if !inBand || sum != result.value - ReadinessScoring.usualDay || !monotone {
                failures += 1
                Issue.record("\(parts): \(result.value) \(level), points \(sum), monotone \(monotone)")
            }
        }
        #expect(failures == 0)
    }

    // MARK: The number against the light on random days

    /// Random players over 80 days: their own usual values, everyday noise, bad spells, matches, missed check-ins,
    /// players with and without a strap, ill days. On every judged day the number lies in the band of the light's
    /// colour, its points add up to it, and no green day is below an orange one or an orange day below a red one.
    @Test func numberMatchesTheLightOnRandomDays() {
        let calendar = ReadinessSweep.utc
        var byLevel: [ReadinessLevel: [Int]] = [:]
        var illDays = 0, fewSigns = 0, mismatches = 0
        for seed in 1...70 {
            let full = ScoreSweep.history(seed: UInt64(seed), now: ReadinessSweep.now)
            for back in 0..<8 {
                let day = ReadinessSweep.day(-back)
                let now = back == 0 ? ReadinessSweep.now : day.addingTimeInterval(9 * 3600)
                let input = ReadinessInput(now: now, wellness: full.wellness, sleep: full.sleep, restingHeartRate: full.restingHeartRate,
                                           morningHeartRate: full.morningHeartRate, morningHRV: full.morningHRV, matches: full.matches)
                let readiness = ReadinessCalculator.evaluate(input, calendar: calendar, language: .en)
                let score = ReadinessScoring.score(readiness, input: input, calendar: calendar)
                if readiness.ill {
                    illDays += 1
                    #expect(score == nil, "seed \(seed) day \(back): a day marked ill has no number")
                    continue
                }
                if readiness.judged < ReadinessScoring.minimumSigns {
                    fewSigns += 1
                    #expect(score == nil, "seed \(seed) day \(back): \(readiness.judged) sign(s) give no number")
                    continue
                }
                guard let score else {
                    Issue.record("seed \(seed) day \(back): no number with \(readiness.judged) signs")
                    continue
                }
                let band = ReadinessScoring.band(readiness.level)
                let sum = score.contributions.map(\.points).reduce(0, +)
                if band?.contains(score.value) != true || sum != score.value - ReadinessScoring.usualDay || score.level != readiness.level
                    || score.signsOff != readiness.deviations {
                    mismatches += 1
                    Issue.record("seed \(seed) day \(back): \(score.value) for \(readiness.level), points \(sum), \(score.contributions)")
                }
                byLevel[readiness.level, default: []].append(score.value)
            }
        }
        #expect(mismatches == 0)
        let green = byLevel[.green] ?? [], orange = byLevel[.orange] ?? [], red = byLevel[.red] ?? []
        // The sweep has to reach every colour, or it proves nothing.
        #expect(green.count >= 100 && orange.count >= 40 && red.count >= 10,
                "green \(green.count), orange \(orange.count), red \(red.count), ill \(illDays), few signs \(fewSigns)")
        #expect((green.min() ?? 100) > (orange.max() ?? 0), "lowest green \(green.min() ?? -1), highest orange \(orange.max() ?? -1)")
        #expect((orange.min() ?? 100) > (red.max() ?? 0), "lowest orange \(orange.min() ?? -1), highest red \(red.max() ?? -1)")
    }

    // MARK: Real signs

    @Test func aDayExactlyAtTheUsualIs85AndAShortNightTurnsIt50() {
        let calendar = ReadinessSweep.utc
        let days = (1...30).map { ReadinessSweep.day(-$0) }
        let wellness = days.map { WellnessEntry(day: $0, fatigue: 4, sleepQuality: 4, soreness: 3, stress: 4, mood: 3) }
        let nights = days.map { SleepNight(day: $0, asleepSeconds: 7.5 * 3600) }
        let resting = days.map { DailyValue(day: $0, value: 52) }
        let today = ReadinessSweep.day(0)
        let usual = ReadinessInput(now: ReadinessSweep.now,
                                   wellness: wellness + [WellnessEntry(day: today, fatigue: 4, sleepQuality: 4, soreness: 3, stress: 4, mood: 3)],
                                   sleep: nights + [SleepNight(day: today, asleepSeconds: 7.5 * 3600)], restingHeartRate: resting)
        let light = ReadinessCalculator.evaluate(usual, calendar: calendar, language: .en)
        let score = ReadinessScoring.score(light, input: usual, calendar: calendar)
        #expect(light.level == .green)
        #expect(score?.value == ReadinessScoring.usualDay)
        #expect(score?.contributions.map(\.points) == [0, 0, 0])

        var short = usual
        short.sleep = nights + [SleepNight(day: today, asleepSeconds: 5.5 * 3600)]
        let orange = ReadinessCalculator.evaluate(short, calendar: calendar, language: .en)
        let lower = ReadinessScoring.score(orange, input: short, calendar: calendar)
        #expect(orange.level == .orange)
        #expect(lower?.value == 50)
        #expect(lower?.contributions.first == ScoreContribution(id: "sleep", points: -35, off: true))

        var ill = usual
        ill.wellness = wellness + [WellnessEntry(day: today, fatigue: 4, sleepQuality: 4, soreness: 3, stress: 4, mood: 3, ill: true)]
        let rest = ReadinessCalculator.evaluate(ill, calendar: calendar, language: .en)
        #expect(ReadinessScoring.score(rest, input: ill, calendar: calendar) == nil)
        #expect(ReadinessScoring.report(rest, input: ill, calendar: calendar, language: .en).lines
                == ["You marked yourself ill: no number today. Rest."])
    }

    @Test func oneSignGivesNoNumber() {
        let calendar = ReadinessSweep.utc
        let input = ReadinessInput(now: ReadinessSweep.now, sleep: [SleepNight(day: ReadinessSweep.day(0), asleepSeconds: 8 * 3600)])
        let light = ReadinessCalculator.evaluate(input, calendar: calendar, language: .en)
        #expect(light.judged == 1)
        let report = ReadinessScoring.report(light, input: input, calendar: calendar, language: .en)
        #expect(report.score == nil)
        #expect(report.lines == ["The number appears once at least 2 signs have a result (now 1 of 3)."])
    }

    // MARK: Sentences

    @Test func sentencesQuoteTheSamePoints() {
        let a = score(parts(1.36, 0.83, -0.83, 0.6), level: .green)
        #expect(ReadinessScoring.sentences(a, yesterday: nil, language: .en) == [
            "Today 94, above your usual day (85).",
            "Adding points: check-in +5, sleep +4, HRV +2.",
            "Taking points: resting heart rate −2.",
        ])
        let b = score(parts(0, -0.25, -0.33, -0.2), level: .green)
        #expect(ReadinessScoring.sentences(b, yesterday: nil, language: .en) == [
            "Today 82, close to your usual day (85).",
            "All signs are close to your usual values.",
        ])
        let c = score(parts(0.45, -0.17, 0, -1.4, off: ["hrv"]), level: .orange)
        #expect(ReadinessScoring.sentences(c, yesterday: nil, language: .en) == [
            "Today 54: HRV (−32) outside your normal, so below 70.",
            "Adding points: check-in +2.",
        ])
        let d = score(parts(-1, 0.17, -0.33, -0.5, expected: ["wellness"]), level: .green)
        #expect(ReadinessScoring.sentences(d, yesterday: nil, language: .en) == [
            "Today 79, below your usual day (85).",
            "As usual for you after a match: check-in −5.",
        ])
        let e = score(parts(-1, -1, -0.5, -0.6, off: ["wellness", "sleep"]), level: .red)
        #expect(ReadinessScoring.sentences(e, yesterday: nil, language: .en) == [
            "Today 12: check-in (−35) and sleep (−35) outside your normal, so below 40.",
            "Taking points: HRV −2.",
        ])
        let f = score(parts(nil, 0.5, 0.2, nil), level: .green, provisional: true)
        #expect(ReadinessScoring.sentences(f, yesterday: c, language: .en) == [
            "Today 90, close to your usual day (85).",
            "Adding points: sleep +4.",
            "36 more than yesterday. Biggest change: sleep.",
            "Provisional: today's check-in is missing and can still change the number a lot.",
        ])
    }

    @Test func aChangeUnderTenPointsIsNotCommented() {
        let b = score(parts(0, -0.25, -0.33, -0.2), level: .green)
        let a = score(parts(1.36, 0.83, -0.83, 0.6), level: .green)
        #expect(ReadinessScoring.change(from: b, to: a)?.points == 12)
        let near = score(parts(0.3, -0.25, -0.33, -0.2), level: .green)
        #expect(abs(near.value - b.value) < ReadinessScoring.changeSentencePoints)
        #expect(ReadinessScoring.change(from: b, to: near) == nil)
    }

    @Test func aChangeComparesOnlySignsMeasuredOnBothDaysAndFollowsTheColour() throws {
        // Yesterday the check-in was off; this morning it is not filled in yet.
        let checkInOff = score(parts(-1, 0, 0, nil, off: ["wellness"]), level: .orange)
        let noCheckIn = score(parts(nil, 0.1, 0, nil), level: .green, provisional: true)
        let flat = score(parts(nil, 0, 0, nil), level: .green, provisional: true)
        let change = try #require(ReadinessScoring.change(from: checkInOff, to: noCheckIn))
        #expect(change.points == 36)
        #expect(change.sign == "sleep")
        #expect(flat.value - checkInOff.value == 35)
        #expect(ReadinessScoring.change(from: checkInOff, to: flat) == nil)

        // Green 73 to orange 65: under 10 points, but the colour changed.
        let green = score(parts(-0.8, -0.8, -0.8, -0.8), level: .green)
        let orange = score(parts(1, 1, 1, -1, off: ["hrv"]), level: .orange)
        let colour = try #require(ReadinessScoring.change(from: green, to: orange))
        #expect(green.value == 73 && orange.value == 65)
        #expect(colour.points == -8)
        #expect(colour.sign == "hrv")
        #expect(ReadinessScoring.sentences(orange, yesterday: green, language: .en).contains("8 less than yesterday. Biggest change: HRV."))
    }

    @Test func sentencesNeverClaimValidationPercentOrInjury() {
        for language in AppLanguage.allCases {
            let t = L10n.score(language)
            let texts = [t.todayAbove(94, 85), t.off("x", 54, 70), t.provisional, t.ill, t.trendNote, t.withLevel(82, "x")]
            for text in texts {
                #expect(!text.contains("%"), "\(language): \(text)")
            }
            let explanation = t.metrics()[0]
            #expect(explanation.id == "readinessScore")
            #expect(explanation.howItWorks.contains("85") && explanation.howItWorks.contains("70"), "\(language)")
        }
        let english = L10n.score(.en).metrics()[0]
        let all = [english.what, english.howItWorks, english.whatToDo, english.limits, english.evidence].joined(separator: " ").lowercased()
        #expect(all.contains("not validated"))
        #expect(!all.contains("injury risk") && !all.contains("predicts"))
    }

    // MARK: Widget snapshot

    @Test func snapshotCarriesTheNumberAndOlderSnapshotsStillDecode() throws {
        let light = Readiness(level: .orange, components: [
            ReadinessComponent(id: "wellness", title: "", status: .normal, detail: ""),
            ReadinessComponent(id: "sleep", title: "", status: .deviation, detail: ""),
        ])
        let number = score(parts(0.4, -1, nil, nil, off: ["sleep"]), level: .orange)
        let snapshot = ReadinessSnapshot(readiness: light, advice: TrainingAdvice(type: .light, reasons: [], tip: ""), nextMatch: nil,
                                         load: LoadTrend(lastSevenDays: 0, usual: nil), checkInDone: true, now: ReadinessSweep.now,
                                         score: number)
        #expect(snapshot.score == number.value)
        // Check-in and sleep only: half each, so sleep takes 15 × ½ + 30 points.
        #expect(snapshot.points(of: "sleep") == -37)
        let decoded = try #require(ReadinessSnapshot.decode(try snapshot.encoded()))
        #expect(decoded == snapshot)
        #expect(L10n.score(.en).headline(decoded, widget: WidgetStrings.strings(.en)) == "\(number.value) · Go easier")

        var old = snapshot
        old.score = nil
        old.points = nil
        let json = String(decoding: try old.encoded(), as: UTF8.self)
        #expect(!json.contains("score"))
        let older = try #require(ReadinessSnapshot.decode(Data(json.utf8)))
        #expect(older.score == nil)
        #expect(L10n.score(.en).headline(older, widget: WidgetStrings.strings(.en)) == "Go easier")
    }
}

/// Random players for the sweep: their own usual values and noise, bad spells that move every sign, matches,
/// missed check-ins, a strap for some, a few ill days.
enum ScoreSweep {
    static func history(seed: UInt64, now: Date) -> ReadinessInput {
        var rng = ReadinessSweepRandom(seed: seed &* 7919)
        func normal() -> Double {
            let u = max(rng.unit(), 1e-12), v = rng.unit()
            return (-2 * log(u)).squareRoot() * cos(2 * Double.pi * v)
        }
        let calendar = ReadinessSweep.utc
        let item = rng.double(2.8...4.2), itemSD = rng.double(0.2...0.9)
        let sleep = rng.double(6.4...8.4), sleepSD = rng.double(0.3...1.1)
        let resting = rng.double(46...64), restingSD = rng.double(1...4)
        let hrv = rng.double(3.4...4.5), hrvSD = rng.double(0.05...0.25)
        let strap = rng.chance(0.6)
        let checkInRate = rng.double(0.6...1)
        var wellness: [WellnessEntry] = [], nights: [SleepNight] = [], apple: [DailyValue] = []
        var morning: [DailyValue] = [], lnRMSSD: [DailyValue] = [], matches: [PlayedMatch] = []
        var spell = 0.0
        for back in stride(from: 80, through: 0, by: -1) {
            let day = calendar.date(byAdding: .day, value: -back, to: calendar.startOfDay(for: now))!
            spell = spell > 0 ? max(0, spell - rng.double(0.1...0.4)) : rng.chance(0.06) ? rng.double(0.5...1) : 0
            if back > 0 && rng.chance(0.14) {
                matches.append(PlayedMatch(kickoff: day.addingTimeInterval(rng.double(10...21) * 3600)))
            }
            if rng.chance(checkInRate) {
                let answers = (0..<5).map { _ in min(5, max(1, Int((item - 1.6 * spell + normal() * itemSD).rounded()))) }
                wellness.append(WellnessEntry(day: day, fatigue: answers[0], sleepQuality: answers[1], soreness: answers[2],
                                              stress: answers[3], mood: answers[4], ill: rng.chance(0.03) ? true : nil))
            }
            if rng.chance(0.9) {
                nights.append(SleepNight(day: day, asleepSeconds: max(0.5, sleep - 1.5 * spell + normal() * sleepSD) * 3600))
            }
            if rng.chance(0.9) { apple.append(DailyValue(day: day, value: resting + 6 * spell + normal() * restingSD)) }
            if strap && rng.chance(0.75) {
                lnRMSSD.append(DailyValue(day: day, value: hrv - 0.35 * spell + normal() * hrvSD))
                morning.append(DailyValue(day: day, value: resting + 4 + 6 * spell + normal() * restingSD))
            }
        }
        return ReadinessInput(now: now, wellness: wellness, sleep: nights, restingHeartRate: apple, morningHeartRate: morning,
                              morningHRV: lnRMSSD, matches: matches)
    }
}
