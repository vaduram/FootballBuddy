@testable import AppCore
import Foundation
import Testing

// Scenario sweeps for the Recovery charts and the personal insights: what a caption or a headline says
// about the latest day must be true of the numbers it rests on (READINESS.md 3.6 and 3.8).

private typealias R = ReadinessCalculator
private typealias S = ReadinessSweep

private enum Mornings {
    /// The same random mornings as the light's sweep, as the insights read them: matches become fixtures
    /// that are over.
    static func insightInput(_ input: ReadinessInput) -> PersonalInsightInput {
        let fixtures = input.matches.map { AppCore.Fixture(kickoff: $0.kickoff, opponent: "FK Test", isHome: nil) }
        return PersonalInsightInput(today: input.now, wellness: input.wellness, sleep: input.sleep, restingHeartRate: input.restingHeartRate,
                                    morningHRV: input.morningHRV, fixtures: fixtures, morningHeartRate: input.morningHeartRate)
    }

    /// The same morning with the matches the insights see (fixtures over by `now`).
    static func readinessInput(_ insight: PersonalInsightInput) -> ReadinessInput {
        ReadinessInput(now: insight.today, wellness: insight.wellness, sleep: insight.sleep, restingHeartRate: insight.restingHeartRate,
                       morningHeartRate: insight.morningHeartRate, morningHRV: insight.morningHRV,
                       matches: PlayedMatch.from(sessions: [], fixtures: insight.fixtures, now: insight.today, calendar: S.utc))
    }
}

// MARK: - Recovery charts

struct RecoveryChartSweepTests {
    /// The caption's first part describes the latest day; each wording must be true of that day.
    @Test func everyCaptionTellsTheTruthAboutTheLatestDay() {
        var random = ReadinessSweepRandom(seed: 201)
        let s = L10n.strings(.en), r = L10n.readiness(.en)
        var seen: Set<String> = []
        for run in 0..<12 {
            let input = ReadinessLightSweepTests.morning(&random)
            let context = input.context(calendar: S.utc)
            for series in RecoveryTrends.all(input, calendar: S.utc) {
                guard let latest = series.points.last, let band = latest.usual else { continue }
                let state = series.caption.components(separatedBy: " · ")[0]
                seen.insert(state)
                let sign = R.component(series.id, input: input, at: S.utc.isDate(latest.day, inSameDayAs: input.now)
                                       ? input.now : S.utc.clockTime(24 * 60 - 1, on: latest.day)!, context: context, calendar: S.utc)
                let findings = sign?.findings ?? []
                let todayStatus = sign?.status ?? .insufficientData
                #expect(todayStatus == latest.status, "run \(run) \(series.id): the chart and Today agree")
                let label = "run \(run) \(series.id): \(series.caption) for \(latest.value) in \(band), \(latest.status), \(findings)"
                switch state {
                case s.recoveryCheckInOff, s.recoveryHRVOff:
                    #expect(latest.status == .deviation && latest.value <= band.lowerBound + 1e-9, "\(label)")
                case s.recoveryRestingOff:
                    #expect(latest.status == .deviation && latest.value > band.upperBound, "\(label)")
                case s.recoveryCheckInNormal, s.recoveryRestingNormal, s.recoveryHRVNormal, s.recoverySleepNormal:
                    #expect(latest.status != .deviation && band.contains(latest.value), "\(label)")
                case s.recoverySleepOff:
                    #expect(latest.status == .deviation && (findings.contains(.shortNight) || findings.contains(.belowUsual)), "\(label)")
                case r.recoveryCheckInAbove, r.recoveryHRVAbove, r.recoverySleepLonger:
                    #expect(latest.status != .deviation && latest.value > band.upperBound, "\(label)")
                case r.recoveryRestingBelow:
                    #expect(latest.status != .deviation && latest.value < band.lowerBound, "\(label)")
                case r.recoveryCheckInFocal:
                    #expect(latest.status == .deviation && findings == [.focalItem], "\(label)")
                case r.recoverySleepDebt:
                    #expect(latest.status == .deviation && findings == [.sleepDebt], "\(label)")
                case r.recoverySleepExpected:
                    #expect(latest.status == .expected, "\(label)")
                case r.recoveryHRVSharpDrop:
                    #expect(latest.status == .deviation && findings.contains(.sharpDrop) && !findings.contains(.belowUsual), "\(label)")
                case _ where state.hasPrefix("Above your usual on"):
                    let days = Int(S.numbers(state).first ?? 0)
                    let detail = sign?.detail ?? ""
                    #expect(findings.contains(.acuteRise) && detail.contains("on \(days) of the last 3 days"), "\(label)")
                default:
                    Issue.record("unknown caption: \(label)")
                }
            }
        }
        #expect(seen.count >= 8, "captions seen: \(seen)")
    }

    /// The sleep band is the decision band: a night inside it is never off for being short, a night below
    /// it always is (READINESS.md 3.6).
    @Test func theSleepBandIsTheDecisionBand() {
        var random = ReadinessSweepRandom(seed: 202)
        for run in 0..<10 {
            let usual = random.double(6...9)
            let nights = (0..<30).map { SleepNight(day: S.day(-$0), asleepSeconds: (usual + random.double(-1.6...1.4)) * 3600) }
            let series = RecoveryTrends.sleep(ReadinessInput(now: S.now, sleep: nights), calendar: S.utc)
            for point in series.points {
                guard let band = point.usual else { continue }
                let sign = R.sleep(today: point.day, nights: nights, wellness: [], context: .none, calendar: S.utc)
                let short = sign.findings.contains(.shortNight) || sign.findings.contains(.belowUsual)
                #expect(short == (point.value < band.lowerBound || S.minutes(point.value) <= 360),
                        "run \(run): \(point.value) h in \(band): \(sign.findings)")
            }
        }
    }
}

// MARK: - Personal insights

struct PersonalInsightSweepTests {
    @Test func everyHeadlineAgreesWithItsNumbers() {
        var random = ReadinessSweepRandom(seed: 203)
        let t = L10n.insights(.en), r = L10n.readiness(.en)
        var headlines: Set<String> = []
        for run in 0..<10 {
            let input = Mornings.insightInput(ReadinessLightSweepTests.morning(&random))
            let light = R.evaluate(Mornings.readinessInput(input), calendar: S.utc, language: .en)
            let insights = Dictionary(uniqueKeysWithValues: PersonalInsights.all(input, calendar: S.utc, language: .en).map { ($0.id, $0) })

            // The light: one sign off names it, several name them all, green means none is off.
            let readiness = insights["readiness"]!
            headlines.insert(String(readiness.headline.prefix(12)))
            let off = light.components.filter { $0.status == .deviation }.map(\.title)
            switch light.level {
            case _ where light.ill: #expect(readiness.headline == r.illRest, "run \(run)")
            case .green: #expect(readiness.headline == t.rdGreen && off.isEmpty, "run \(run)")
            case .orange: #expect(readiness.headline == t.rdOneOff(off[0]), "run \(run)")
            case .red: #expect(readiness.headline == t.rdSeveralOff(off.count, off.joined(separator: ", ")) && off.count >= 2, "run \(run)")
            case .unknown: #expect(readiness.headline == t.rdLearning(light.judged, light.components.count), "run \(run)")
            }

            // Check-in: "Below your usual: 14/25 (usually 18)" only when the total is below.
            let checkIn = insights["checkIn"]!
            if checkIn.headline.hasPrefix("Below your usual") {
                let q = S.numbers(checkIn.headline)
                #expect(q[0] < q[2], "run \(run): \(checkIn.headline)")
            }

            // Sleep: short only on a short night, below only below.
            let sleep = insights["sleep"]!
            let sign = light.components.first { $0.id == "sleep" }
            let short = sign?.findings.contains(.shortNight) ?? false
            if sleep.headline.hasPrefix("Short night") { #expect(short, "run \(run)") }
            if sleep.headline.hasPrefix("Below your usual night") {
                let q = S.numbers(sleep.headline)
                #expect(q[0] * 60 + q[1] < q[2] * 60 + q[3], "run \(run): \(sleep.headline)")
            }
            let status = sign?.status ?? .insufficientData
            if sleep.headline.hasPrefix("Good night") { #expect(status == .normal, "run \(run)") }

            // Resting heart rate and HRV: higher, lower, or at the usual level, as the numbers say.
            let resting = insights["restingHeartRate"]!
            Self.checkLevel(resting, unit: "bpm", run: run)
            if let hrv = insights["hrv"], !hrv.numbers.isEmpty { Self.checkLevel(hrv, unit: "ms", run: run) }

            // Row hints under Today.
            if let hint = PersonalInsights.rowHint(component: "sleep", input, calendar: S.utc, language: .en), hint.hasPrefix("Your average") {
                let q = S.numbers(hint)   // Your average over the last N nights is h h m min. … 7 hours …
                #expect(q[1] * 60 + q[2] < 7 * 60, "run \(run): \(hint)")
            }
        }
        #expect(headlines.count >= 3, "\(headlines)")
    }

    /// "Higher than usual: 57 bpm (usually 54)", "At your usual level: 55 bpm" or "Below your usual range: …":
    /// each must hold against the usual and the usual-range tile next to it.
    static func checkLevel(_ insight: PersonalInsight, unit: String, run: Int) {
        guard let range = insight.numbers.first(where: { $0.id == "range" }) else { return }
        let bounds = S.numbers(range.value)
        let q = S.numbers(insight.headline)
        guard let value = q.first, bounds.count == 2 else { return }
        let label = "run \(run): \(insight.headline) with \(range.value)"
        if insight.headline.hasPrefix("Higher than usual") || insight.headline.hasPrefix("Above your usual range") {
            #expect(value > q[1] && value > bounds[1], "\(label)")
        } else if insight.headline.hasPrefix("Below your usual range") {
            #expect(value < q[1] && value < bounds[0], "\(label)")
        } else if insight.headline.hasPrefix("At your usual level") || insight.headline.hasPrefix("In your usual range") {
            #expect(value >= bounds[0] && value <= bounds[1], "\(label)")
        }
    }

    /// A check-in that is off for one very low answer says so, not that the total is below the usual.
    @Test func aFocalAnswerIsNotCalledALowTotal() {
        let history = (1...20).map { S.entry(-$0, [4, 4, 4, 4, 4]) }
        let input = PersonalInsightInput(today: S.now, wellness: history + [S.entry(0, [5, 5, 1, 5, 5])])
        let insight = PersonalInsights.insight("checkIn", input, calendar: S.utc, language: .en)!
        #expect(insight.tone == .caution)
        #expect(!insight.headline.hasPrefix("Below your usual: 21/25"), "\(insight.headline)")
        #expect(insight.headline == "Muscle soreness 1/5, usually 4.")
    }

    /// A week with high HRV is shown as above the range, and the light's headline does not claim every
    /// sign is in its usual range.
    @Test func aHighWeekIsAboveTheRangeNotInIt() throws {
        let usual = (8...40).map { DailyValue(day: S.day(-$0), value: log(60 + Double($0 % 5))) }
        let high = (0..<5).map { DailyValue(day: S.day(-$0), value: log(75)) }
        let wellness = (0...20).map { S.entry(-$0, [4, 4, 4, 4, 4]) }
        let input = PersonalInsightInput(today: S.now, wellness: wellness, morningHRV: usual + high)
        let hrv = try #require(PersonalInsights.insight("hrv", input, calendar: S.utc, language: .en))
        #expect(hrv.headline == "Above your usual range: 75 ms (usually 62)")
        let readiness = try #require(PersonalInsights.insight("readiness", input, calendar: S.utc, language: .en))
        #expect(readiness.tone == .good)
        #expect(!readiness.headline.contains("usual range"), "\(readiness.headline)")
    }

    /// A resting heart rate below the usual range is not "at your usual level".
    @Test func aLowRestingHeartRateIsBelowTheRange() throws {
        let usual = (8...37).map { DailyValue(day: S.day(-$0), value: 55 + Double($0 % 3)) }
        let low = (0...6).map { DailyValue(day: S.day(-$0), value: 47) }
        let input = PersonalInsightInput(today: S.day(0, hour: 15), restingHeartRate: usual + low)
        let insight = try #require(PersonalInsights.insight("restingHeartRate", input, calendar: S.utc, language: .en))
        #expect(insight.headline == "Below your usual range: 47 bpm (usually 56)")
        #expect(insight.tone == .good)
        #expect(!insight.meaning.contains(L10n.insights(.en).rhMeaningOK))
    }

    /// Two very high days lift the resting heart rate sign before the week does: the headline quotes the
    /// high days, not a 7-day average that is still at or under the usual.
    @Test func anAcuteRiseQuotesTheHighDays() throws {
        let usual = (8...37).map { DailyValue(day: S.day(-$0), value: 55 + Double($0 % 3)) }
        let week = (2...6).map { DailyValue(day: S.day(-$0), value: 49) } + [0, 1].map { DailyValue(day: S.day(-$0), value: 65) }
        let input = PersonalInsightInput(today: S.day(0, hour: 15), restingHeartRate: usual + week)
        let insight = try #require(PersonalInsights.insight("restingHeartRate", input, calendar: S.utc, language: .en))
        #expect(insight.headline == "Higher than usual: 65 bpm (usually 56)")
    }

    /// HRV off for a sharp two-day drop, with the week still in range: the headline quotes today's value.
    @Test func aSharpDropQuotesToday() throws {
        let usual = (8...40).map { DailyValue(day: S.day(-$0), value: log(60 + Double($0 % 5))) }
        let week = (2...6).map { DailyValue(day: S.day(-$0), value: log(70)) } + [0, 1].map { DailyValue(day: S.day(-$0), value: log(48)) }
        let input = PersonalInsightInput(today: S.now, morningHRV: usual + week)
        let insight = try #require(PersonalInsights.insight("hrv", input, calendar: S.utc, language: .en))
        #expect(insight.headline == "Below your usual range: 48 ms (usually 62)")
    }

    /// Every language quotes the same numbers in the insight headlines and numbers.
    @Test func everyLanguageQuotesTheSameNumbers() {
        var random = ReadinessSweepRandom(seed: 204)
        for run in 0..<2 {
            let input = Mornings.insightInput(ReadinessLightSweepTests.morning(&random))
            let english = PersonalInsights.all(input, calendar: S.utc, language: .en)
            for language in AppLanguage.allCases where language != .en {
                let other = PersonalInsights.all(input, calendar: S.utc, language: language)
                for (a, b) in zip(english, other) where ["readiness", "checkIn", "sleep", "restingHeartRate", "hrv"].contains(a.id) {
                    #expect(S.numbers(a.headline).sorted() == S.numbers(b.headline).sorted(), "run \(run) \(language): \(a.headline) | \(b.headline)")
                    #expect(a.numbers.map { S.numbers($0.value) } == b.numbers.map { S.numbers($0.value) }, "run \(run) \(language) \(a.id)")
                }
            }
        }
    }
}

// MARK: - Habits diary

struct HabitSweepTests {
    /// The alcohol and caffeine lines quote the two groups' typical sleep with their counts, "no clear
    /// difference" appears exactly when the gap is under 20 minutes, and a gap called clear points the same
    /// way as the numbers shown (READINESS.md 3.9).
    @Test func everyHabitLineAgreesWithItsNumbers() {
        var random = ReadinessSweepRandom(seed: 205)
        var compared = 0
        for run in 0..<20 {
            let effect = random.pick([0.0, -0.2, -0.5, -0.9, 0.3])
            let skew = random.chance(0.3)
            var wellness: [WellnessEntry] = []
            var nights: [SleepNight] = []
            for k in 0..<80 {
                let drink: AlcoholAmount? = random.chance(0.8) ? random.pick([.zero, .zero, .oneOrTwo, .threeOrMore]) : nil
                let coffee: Bool? = random.chance(0.7) ? random.chance(0.3) : nil
                wellness.append(WellnessEntry(day: S.day(-k), fatigue: 3, sleepQuality: random.int(2...5), soreness: 3, stress: 3, mood: 3,
                                              alcohol: drink, lateCaffeine: coffee))
                var hours = 7.4 + random.double(-0.8...0.8)
                if let drink, drink != .zero { hours += effect }
                // A few very short nights pull a mean but not a median.
                if skew, drink == .zero || drink == nil, random.chance(0.1) { hours -= 3 }
                nights.append(SleepNight(day: S.day(-k), asleepSeconds: hours * 3600))
            }
            let patterns = HabitPatterns.all(wellness: wellness, nights: nights, today: S.now, calendar: S.utc, language: .en)
            for pattern in patterns where pattern.metric == .sleepHours {
                guard let with = pattern.valueWith, let without = pattern.valueWithout else { continue }
                compared += 1
                let label = "run \(run) \(pattern.kind): \(pattern.text)"
                let q = S.numbers(pattern.text)   // Sleep: after alcohol h m (N nights), without h m (M nights).
                #expect(q == [Double(R.minutes(with) / 60), Double(R.minutes(with) % 60), Double(pattern.nightsWith),
                              Double(R.minutes(without) / 60), Double(R.minutes(without) % 60), Double(pattern.nightsWithout)], "\(label)")
                let same = pattern.text.contains("No clear difference")
                #expect(same == (abs(with - without) < ReadinessCalculator.sleepSWCHours - 1e-9), "\(label)")
                if !same && !pattern.text.contains("A hint") {
                    let means = ReadinessSweep.mean(Self.hours(pattern.kind, true, wellness, nights))
                        - ReadinessSweep.mean(Self.hours(pattern.kind, false, wellness, nights))
                    #expect((means > 0) == (with > without), "\(label): the means go the other way (\(means * 60) min)")
                }
            }
        }
        #expect(compared > 15)
    }

    static func hours(_ kind: HabitPattern.Kind, _ with: Bool, _ wellness: [WellnessEntry], _ nights: [SleepNight]) -> [Double] {
        wellness.filter { $0.day > S.day(-90) && HabitPatterns.group(kind, $0) == with }
            .compactMap { e in nights.first { $0.day == e.day }?.hours }
    }
}

private extension ReadinessCalculator {
    static func minutes(_ hours: Double) -> Int { Int((hours * 60).rounded()) }
}
