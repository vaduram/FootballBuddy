@testable import AppCore
import Foundation
import Testing

// Scenario and property sweeps for the readiness signs, the Today light and the readiness-driven
// adjustment (docs/research/algorithms/READINESS.md, IMPLEMENTED_READINESS.md). Each sweep recomputes
// the rule independently from the spec and checks the verdict and the numbers its sentence quotes.
// Fixed seeds: a failure always reproduces, and the message names the case.

/// SplitMix64: small, deterministic and the same on every platform.
struct ReadinessSweepRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func unit() -> Double { Double(next() >> 11) / Double(UInt64(1) << 53) }
    mutating func int(_ range: ClosedRange<Int>) -> Int { range.lowerBound + Int(next() % UInt64(range.count)) }
    mutating func double(_ range: ClosedRange<Double>) -> Double { range.lowerBound + unit() * (range.upperBound - range.lowerBound) }
    mutating func chance(_ p: Double) -> Bool { unit() < p }
    mutating func pick<T>(_ values: [T]) -> T { values[int(0...(values.count - 1))] }
}

enum ReadinessSweep {
    static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    static let prague: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Prague")!
        return c
    }()

    /// Wednesday 2026-11-25 12:00 UTC.
    static let now = Date(timeIntervalSince1970: 1_795_608_000)

    static func day(_ offset: Int, hour: Double = 0) -> Date {
        utc.date(byAdding: .day, value: offset, to: utc.startOfDay(for: now))!.addingTimeInterval(hour * 3600)
    }

    /// The numbers a sentence quotes, in order: "7-day average 57 bpm, usual 51–57." gives [7, 57, 51, 57].
    /// A decimal point or comma between digits stays inside the number.
    static func numbers(_ text: String) -> [Double] {
        var result: [Double] = []
        var current = ""
        let chars = Array(text)
        for (i, ch) in chars.enumerated() {
            if ch.isASCII && ch.isNumber {
                current.append(ch)
            } else if (ch == "." || ch == ","), !current.isEmpty, i + 1 < chars.count, chars[i + 1].isASCII, chars[i + 1].isNumber,
                      !current.contains(".") {
                current.append(".")
            } else if !current.isEmpty {
                result.append(Double(current)!)
                current = ""
            }
        }
        if !current.isEmpty { result.append(Double(current)!) }
        return result
    }

    /// Five answers 1–5 adding up to `total` (5–25), spread at random.
    static func items(total: Int, _ random: inout ReadinessSweepRandom) -> [Int] {
        var items = [1, 1, 1, 1, 1]
        var left = min(25, max(5, total)) - 5
        while left > 0 {
            let i = random.int(0...4)
            if items[i] < 5 {
                items[i] += 1
                left -= 1
            }
        }
        return items
    }

    static func entry(_ offset: Int, _ items: [Int], ill: Bool? = nil, alcohol: AlcoholAmount? = nil) -> WellnessEntry {
        WellnessEntry(day: day(offset), fatigue: items[0], sleepQuality: items[1], soreness: items[2], stress: items[3], mood: items[4],
                      alcohol: alcohol, ill: ill)
    }

    static func mean(_ values: [Double]) -> Double { values.reduce(0, +) / Double(values.count) }

    static func sd(_ values: [Double]) -> Double {
        guard values.count > 1 else { return 0 }
        let m = mean(values)
        return (values.reduce(0) { $0 + ($1 - m) * ($1 - m) } / Double(values.count - 1)).squareRoot()
    }

    static func median(_ values: [Double]) -> Double {
        let s = values.sorted()
        return s.count % 2 == 0 ? (s[s.count / 2 - 1] + s[s.count / 2]) / 2 : s[s.count / 2]
    }

    static func severity(_ status: ComponentStatus) -> Int {
        switch status {
        case .deviation: 2
        case .expected: 1
        case .normal: 0
        case .insufficientData: -1
        }
    }

    static func minutes(_ hours: Double) -> Int { Int((hours * 60).rounded()) }
}

private typealias R = ReadinessCalculator
private typealias S = ReadinessSweep

// MARK: - Check-in

struct CheckInSweepTests {
    /// Normal days only (no matches, nobody ill): the total rule, the focal rule and the numbers quoted.
    @Test func everyCheckInFollowsTheRuleAndQuotesItsNumbers() {
        var random = ReadinessSweepRandom(seed: 1)
        var judged = 0, off = 0
        for run in 0..<120 {
            let typical = random.int(9...23), wobble = random.int(0...3)
            var entries: [WellnessEntry] = []
            for k in 1...random.int(8...32) where !random.chance(0.2) {
                entries.append(S.entry(-k, S.items(total: typical + random.int(-wobble...wobble), &random)))
            }
            let todayItems = S.items(total: random.int(5...25), &random)
            entries.append(S.entry(0, todayItems))
            let c = R.wellness(today: S.now, entries: entries, context: .none, calendar: S.utc, language: .en)
            let total = todayItems.reduce(0, +)
            #expect(c.detail.hasPrefix("Today \(total)/25") || c.findings == [.focalItem], "run \(run): \(c.detail)")

            let baseline = entries.filter { $0.day >= S.day(-28) && $0.day < S.day(0) }
            let span = baseline.isEmpty ? 0 : (S.utc.dateComponents([.day], from: baseline.map(\.day).min()!, to: baseline.map(\.day).max()!).day! + 1)
            guard baseline.count >= 10, span >= 14 else {
                #expect(c.status == .insufficientData, "run \(run): \(baseline.count) entries over \(span) days")
                continue
            }
            judged += 1
            let totals = baseline.map { Double($0.total) }
            let mean = S.mean(totals)
            let below = Double(total) - mean <= -max(S.sd(totals), 2)
            let focal = (0..<5).contains { i in
                todayItems[i] <= 2 && S.median(baseline.map { Double($0.items[i]) }) - Double(todayItems[i]) >= 2
            }
            #expect(c.status == (below || focal ? .deviation : .normal), "run \(run): total \(total), usual \(mean): \(c.detail)")
            if c.status == .deviation { off += 1 }
            if below {
                #expect(c.findings == [.belowUsual])
                let quoted = S.numbers(c.detail)
                #expect(quoted.count >= 3 && quoted[2] == mean.rounded() && quoted[2] - quoted[0] >= 2, "run \(run): \(c.detail)")
            } else if focal {
                // "Muscle soreness 1/5, usually 4.": an answer of 1–2, at least 2 under its usual.
                let quoted = S.numbers(c.detail)
                #expect(c.findings == [.focalItem] && quoted.count == 3 && quoted[0] <= 2 && quoted[2] - quoted[0] >= 2, "run \(run): \(c.detail)")
            } else {
                #expect(c.detail == "Today \(total)/25, usually \(Int(mean.rounded())).", "run \(run)")
            }
        }
        #expect(judged > 60 && off > 15, "the sweep must reach both verdicts: \(judged) judged, \(off) off")
    }

    /// With three or more earlier matches the day after is judged against the player's own post-match
    /// mornings; the range in the sentence must agree with the verdict (READINESS.md 3.4).
    @Test func thePostMatchRangeInTheSentenceAgreesWithTheVerdict() {
        var random = ReadinessSweepRandom(seed: 2)
        var expected = 0, below = 0
        for run in 0..<100 {
            let offset = random.int(1...2)
            let matchDays = stride(from: -35 + random.int(0...4), through: -offset - 1, by: 7).map { $0 } + [-offset]
            let postTypical = random.int(8...18), normalTypical = random.int(16...23)
            var entries: [WellnessEntry] = []
            for k in 1...35 {
                let isPost = matchDays.contains(-k - offset) || matchDays.contains(-k - (3 - offset))
                let total = isPost ? postTypical + random.int(-2...2) : normalTypical + random.int(-2...2)
                entries.append(S.entry(-k, S.items(total: total, &random)))
            }
            let todayItems = S.items(total: random.int(5...22), &random)
            entries.append(S.entry(0, todayItems))
            let context = ReadinessContext(matches: matchDays.map { PlayedMatch(kickoff: S.day($0, hour: 15)) }, wellness: entries, calendar: S.utc)
            let c = R.wellness(today: S.now, entries: entries, context: context, calendar: S.utc, language: .en)
            let total = Double(todayItems.reduce(0, +))
            let history = matchDays.filter { $0 + offset < 0 }.compactMap { m in entries.first { $0.day == S.day(m + offset) } }.map { Double($0.total) }
            guard history.count >= 3 else { continue }
            let margin = max(S.sd(history), 2)
            if c.findings == [.expectedAfterMatch] {
                expected += 1
                let quoted = S.numbers(c.detail)   // Today T/25. … is L–H: as expected.
                #expect(total >= S.mean(history) - margin - 1e-9, "run \(run)")
                #expect(quoted[0] >= quoted[2] && quoted[2] <= quoted[3], "run \(run): \(c.detail)")
            } else if c.findings == [.belowPostMatch] {
                below += 1
                let quoted = S.numbers(c.detail)   // Today T/25, lower than … (L–H).
                #expect(total < S.mean(history) - margin, "run \(run)")
                #expect(quoted[0] < quoted[2], "run \(run): \(c.detail)")
            }
        }
        #expect(expected > 10 && below > 10, "both post-match verdicts must occur: \(expected) expected, \(below) below")
    }

    /// A better answer never makes the check-in sign worse, with or without a match before it.
    @Test func aBetterAnswerNeverMakesTheCheckInWorse() {
        var random = ReadinessSweepRandom(seed: 3)
        for run in 0..<60 {
            let matchDays = random.chance(0.5) ? stride(from: -29, through: -1, by: 7).map { $0 } : []
            var entries = (1...30).map { S.entry(-$0, S.items(total: random.int(12...22), &random)) }
            let todayItems = S.items(total: random.int(5...24), &random)
            entries.append(S.entry(0, todayItems))
            let context = ReadinessContext(matches: matchDays.map { PlayedMatch(kickoff: S.day($0, hour: 15)) }, wellness: entries, calendar: S.utc)
            let before = R.wellness(today: S.now, entries: entries, context: context, calendar: S.utc).status
            for i in 0..<5 where todayItems[i] < 5 {
                var better = todayItems
                better[i] += 1
                let after = R.wellness(today: S.now, entries: Array(entries.dropLast()) + [S.entry(0, better)], context: context,
                                       calendar: S.utc).status
                #expect(S.severity(after) <= S.severity(before), "run \(run): \(todayItems) → \(better): \(before) → \(after)")
            }
        }
    }

    /// Ill mornings stay out of the usual: adding them, however low, never changes today's verdict.
    @Test func illMorningsNeverMoveTheUsual() {
        var random = ReadinessSweepRandom(seed: 4)
        for run in 0..<60 {
            var entries = (1...28).filter { _ in !random.chance(0.3) }.map { S.entry(-$0, S.items(total: random.int(14...22), &random)) }
            entries.append(S.entry(0, S.items(total: random.int(8...22), &random)))
            let free = (1...28).filter { k in !entries.contains { $0.day == S.day(-k) } }
            let ill = free.filter { _ in random.chance(0.5) }.map { S.entry(-$0, S.items(total: random.int(5...10), &random), ill: true) }
            let plain = R.wellness(today: S.now, entries: entries, calendar: S.utc)
            let withIll = R.wellness(today: S.now, entries: entries + ill, calendar: S.utc)
            #expect(plain == withIll, "run \(run): \(plain.detail) vs \(withIll.detail)")
        }
    }
}

// MARK: - Sleep

struct SleepSignSweepTests {
    /// Hours of a night drawn the way real data looks: mostly ordinary, some short, a few odd ones,
    /// and the exact edges of the rules (6 h, 7 h and a few seconds either side).
    static func hours(_ random: inout ReadinessSweepRandom, usual: Double) -> Double {
        switch random.int(0...9) {
        case 0: return random.double(3...6.2)
        case 1:
            let edges: [Double] = [6, 7]
            let seconds: [Double] = [0, 20, -20]
            return random.pick(edges) + random.pick(seconds) / 3600
        case 2: return random.double(0.2...2.5)
        case 3: return random.double(9...12)
        default: return usual + random.double(-1.2...1.0)
        }
    }

    @Test func everyNightIsJudgedByTheRuleItQuotes() {
        var random = ReadinessSweepRandom(seed: 5)
        var counts: [SignFinding: Int] = [:]
        for run in 0..<120 {
            let usual = random.double(5.8...9.0)
            var nights: [SleepNight] = []
            for k in 0...random.int(6...40) where k == 0 || !random.chance(0.15) {
                nights.append(SleepNight(day: S.day(-k), asleepSeconds: Self.hours(&random, usual: usual) * 3600))
            }
            let c = R.sleep(today: S.now, nights: nights, wellness: [], context: .none, calendar: S.utc, language: .en)
            let last = nights[0].hours
            let lastText = R.hoursText(last, language: .en)
            // Under 3 hours is a nap or a fragment, not a night: the sign has no night to judge (READINESS.md 3.3).
            guard last >= 3 else {
                #expect(c.status == .insufficientData && c.detail == L10n.strings(.en).sleepMissing, "run \(run): \(lastText): \(c.detail)")
                continue
            }
            #expect(c.detail.hasPrefix("Last night \(lastText)"), "run \(run): \(c.detail)")

            let counted = nights.filter { $0.hours >= 3 }
            let previous = counted.filter { $0.day < S.day(0) && $0.day >= S.day(-28) }.map(\.hours)
            let median = previous.count >= 14 ? S.median(previous) : nil
            let need = SleepPlanner.need(nights: nights, wellness: [], today: S.now, calendar: S.utc).hours
            let debt = counted.filter { $0.day > S.day(-3) }.reduce(0.0) { $0 + max(0, need - $1.hours) }
            // The 6-hour rule is judged on the minutes the sentence shows (READINESS.md 3.3).
            let short = S.minutes(last) <= 360
            let below = median.map { S.minutes(last) < 420 && S.minutes(last) < S.minutes($0) - 60 } ?? false
            let inDebt = debt >= 3 - 1e-9
            #expect(c.status == (short || below || inDebt ? .deviation : .normal), "run \(run): \(lastText), usual \(median ?? 0): \(c.detail)")
            #expect(c.findings.contains(.shortNight) == short, "run \(run): \(lastText): \(c.findings)")
            for finding in c.findings { counts[finding, default: 0] += 1 }

            if short {
                #expect(c.detail.contains("6 hours or less"), "run \(run)")
            } else if below, let median {
                #expect(c.detail == "Last night \(lastText), usually \(R.hoursText(median, language: .en)).", "run \(run)")
            } else if inDebt {
                let quoted = S.numbers(c.detail)   // Last night h m. The last 3 nights were h m short of your need of about h m.
                #expect(quoted.count == 7 && quoted[3] * 60 + quoted[4] >= 180, "run \(run): \(c.detail)")
                #expect(c.detail.hasSuffix("your need of about \(R.hoursText(need, language: .en)).") , "run \(run): \(c.detail)")
            }
        }
        #expect((counts[.shortNight] ?? 0) > 20 && (counts[.belowUsual] ?? 0) > 3 && (counts[.sleepDebt] ?? 0) > 20, "\(counts)")
    }

    @Test func aNightShownAsSixHoursIsAShortNight() {
        let usual = (1...20).map { SleepNight(day: S.day(-$0), asleepSeconds: 7.5 * 3600) }
        let edges: [Double] = [6 * 3600 - 20, 6 * 3600, 6 * 3600 + 20, 6 * 3600 + 29]
        for seconds in edges {
            let c = R.sleep(today: S.now, nights: usual + [SleepNight(day: S.day(0), asleepSeconds: seconds)], wellness: [], context: .none,
                            calendar: S.utc, language: .en)
            #expect(c.detail.hasPrefix("Last night 6 h 0 min"))
            #expect(c.findings.contains(.shortNight), "\(seconds) s is shown as 6 h 0 min, so it is 6 hours or less")
        }
        let longer = R.sleep(today: S.now, nights: usual + [SleepNight(day: S.day(0), asleepSeconds: 6 * 3600 + 31)], calendar: S.utc)
        #expect(!longer.findings.contains(.shortNight))
    }

    /// A longer night never makes the sleep sign worse, evening matches included.
    @Test func aLongerNightNeverMakesSleepWorse() {
        var random = ReadinessSweepRandom(seed: 6)
        for run in 0..<60 {
            let usual = random.double(6.0...8.5)
            let evenings = random.chance(0.5) ? stride(from: -29, through: -1, by: 7).map { $0 } : []
            let history = (1...30).map { k in
                SleepNight(day: S.day(-k), asleepSeconds: (evenings.contains(-k - 1) ? usual - random.double(0.5...2.5) : Self.hours(&random, usual: usual)) * 3600)
            }
            let context = ReadinessContext(matches: evenings.map { PlayedMatch(kickoff: S.day($0, hour: 19.5)) }, calendar: S.utc)
            let last = random.double(3...9)
            let before = R.sleep(today: S.now, nights: history + [SleepNight(day: S.day(0), asleepSeconds: last * 3600)], wellness: [],
                                 context: context, calendar: S.utc)
            let after = R.sleep(today: S.now, nights: history + [SleepNight(day: S.day(0), asleepSeconds: (last + random.double(0.05...2)) * 3600)],
                                wellness: [], context: context, calendar: S.utc)
            #expect(S.severity(after.status) <= S.severity(before.status), "run \(run): \(before.detail) → \(after.detail)")
        }
    }

    /// After three or more evening matches a shorter night within the player's own range is expected,
    /// and the range quoted reaches down to last night (READINESS.md 3.3).
    @Test func theEveningMatchRangeAgreesWithTheVerdict() {
        var random = ReadinessSweepRandom(seed: 7)
        var expected = 0
        for run in 0..<50 {
            let usual = random.double(7...8.5)
            let evenings = stride(from: -29, through: -1, by: 7).map { $0 }
            let afterEvening = (1...30).filter { evenings.contains(-$0 - 1) }
            var nights = (1...30).map { k in
                SleepNight(day: S.day(-k), asleepSeconds: (afterEvening.contains(k) ? random.double(5...6.5) : usual + random.double(-0.5...0.5)) * 3600)
            }
            nights.append(SleepNight(day: S.day(0), asleepSeconds: random.double(3.5...7) * 3600))
            let context = ReadinessContext(matches: evenings.map { PlayedMatch(kickoff: S.day($0, hour: 20)) }, calendar: S.utc)
            let c = R.sleep(today: S.now, nights: nights, wellness: [], context: context, calendar: S.utc, language: .en)
            guard c.findings.contains(.expectedAfterMatch) else { continue }
            expected += 1
            let quoted = S.numbers(c.detail)   // Last night h m: … usually h m–h m, so this is as expected.
            let last = quoted[0] * 60 + quoted[1], low = quoted[2] * 60 + quoted[3]
            #expect(last >= low, "run \(run): \(c.detail)")
        }
        #expect(expected > 10)
    }
}

// MARK: - Resting heart rate

struct RestingHeartRateSweepTests {
    /// 30 baseline days and the last 7, whole beats like Apple's daily value or the strap's decimals,
    /// sometimes a rise over the last days or a lower week.
    static func series(_ random: inout ReadinessSweepRandom, decimals: Bool) -> [DailyValue] {
        let base = random.double(42...70), wobble = random.double(0.5...5)
        func value(_ shift: Double) -> Double {
            let v = base + shift + random.double(-wobble...wobble)
            return decimals ? (v * 10).rounded() / 10 : v.rounded()
        }
        var values = (8...37).filter { _ in !random.chance(0.15) }.map { DailyValue(day: S.day(-$0), value: value(0)) }
        let rise = random.pick([0.0, 0, 3, 5, 7, 10, -4])
        let riseDays = random.pick([1, 2, 3, 7, 7])
        values += (0...6).filter { $0 == 0 || !random.chance(0.15) }.map { DailyValue(day: S.day(-$0), value: value($0 < riseDays ? rise : 0)) }
        return values
    }

    @Test func everyVerdictFollowsTheRulesAndItsSentenceAgrees() {
        var random = ReadinessSweepRandom(seed: 8)
        var acute = 0, sustained = 0
        for run in 0..<140 {
            let values = Self.series(&random, decimals: run % 3 == 0)
            let c = R.restingHeartRate(today: S.day(0, hour: 15), days: values, calendar: S.utc)
            let recent = values.filter { $0.day >= S.day(-6) }
            let baseline = values.filter { $0.day <= S.day(-8) }.map(\.value)
            guard recent.count >= 3, baseline.count >= 14 else {
                #expect(c.status == .insufficientData, "run \(run)")
                continue
            }
            let median = S.median(baseline)
            let spread = 1.4826 * S.median(baseline.map { abs($0 - median) })
            let upper = median + max(spread, 3), line = median + max(2 * spread, 3)
            let latest = recent.map(\.day).max()!
            let hits = recent.filter { $0.day > latest.addingTimeInterval(-3 * 86_400) && $0.value > line }
            let mean = S.mean(recent.map(\.value))
            let isAcute = hits.count >= 2, isSustained = mean > upper
            #expect(c.status == (isAcute || isSustained ? .deviation : .normal), "run \(run): \(c.detail)")
            #expect(c.findings.contains(.acuteRise) == isAcute && c.findings.contains(.sustainedRise) == isSustained, "run \(run)")

            let quoted = S.numbers(c.detail)
            if isAcute {
                acute += 1
                // "P bpm, above your usual L–H on N of the last 3 days."
                let peak = hits.map(\.value).max()!
                #expect(abs(quoted[0] - peak) <= 0.5 && quoted[3] == Double(hits.count), "run \(run): \(c.detail)")
                #expect(quoted[0] > quoted[2], "run \(run): the peak must read above the usual range: \(c.detail)")
            } else {
                // "7-day average X bpm, (above your) usual L–H."
                #expect(abs(quoted[1] - mean) <= 0.5 && abs(quoted[3] - upper) <= 0.5, "run \(run): \(c.detail)")
                if isSustained {
                    sustained += 1
                    #expect(quoted[1] > quoted[3], "run \(run): the average must read above the usual range: \(c.detail)")
                } else {
                    #expect(quoted[1] <= quoted[3], "run \(run): a normal average must not read above the range: \(c.detail)")
                }
            }
        }
        #expect(acute > 15 && sustained > 5, "\(acute) acute, \(sustained) sustained")
    }

    /// Lower values never make the sign worse; a low resting heart rate is never off (READINESS.md 3.2).
    @Test func aLowerHeartRateNeverMakesTheSignWorse() {
        var random = ReadinessSweepRandom(seed: 9)
        for run in 0..<60 {
            let values = Self.series(&random, decimals: false)
            let index = values.indices.filter { values[$0].day >= S.day(-6) }.randomElement(using: &random)
            guard let index else { continue }
            var lower = values
            lower[index].value -= random.double(1...25)
            let before = R.restingHeartRate(today: S.day(0, hour: 15), days: values, calendar: S.utc)
            let after = R.restingHeartRate(today: S.day(0, hour: 15), days: lower, calendar: S.utc)
            #expect(S.severity(after.status) <= S.severity(before.status), "run \(run): \(before.detail) → \(after.detail)")
        }
        let usual = (8...37).map { DailyValue(day: S.day(-$0), value: 55 + Double($0 % 3)) }
        let low = (0...6).map { DailyValue(day: S.day(-$0), value: 44) }
        #expect(R.restingHeartRate(today: S.day(0, hour: 15), days: usual + low, calendar: S.utc).status == .normal)
    }

    /// Apple's value for today counts only from 14:00; before that the verdict is the one without it.
    @Test func applesTodayValueWaitsForTheAfternoon() {
        var random = ReadinessSweepRandom(seed: 10)
        for run in 0..<30 {
            let values = Self.series(&random, decimals: false)
            let withoutToday = values.filter { $0.day != S.day(0) }
            let morning = R.restingHeartRate(today: S.day(0, hour: 9), days: values, calendar: S.utc)
            let reference = R.restingHeartRate(today: S.day(0, hour: 9), days: withoutToday, calendar: S.utc)
            #expect(morning == reference, "run \(run)")
        }
    }

    /// The strap's morning heart rate and Apple's daily value never share a baseline: with a strap verdict
    /// Apple's numbers change nothing, and the sentence names the strap.
    @Test func strapAndAppleNeverMix() {
        var random = ReadinessSweepRandom(seed: 11)
        for run in 0..<30 {
            let strap = Self.series(&random, decimals: true)
            let apple1 = Self.series(&random, decimals: false), apple2 = Self.series(&random, decimals: false)
            let a = R.restingHeartRate(today: S.day(0, hour: 15), apple: apple1, strap: strap, context: .none, calendar: S.utc, language: .en)
            let b = R.restingHeartRate(today: S.day(0, hour: 15), apple: apple2, strap: strap, context: .none, calendar: S.utc, language: .en)
            guard R.restingVerdict(day: S.day(0), values: strap, context: .none, calendar: S.utc) != nil else { continue }
            #expect(a == b, "run \(run)")
            #expect(a.detail.hasSuffix("From your morning strap measurement."), "run \(run)")
        }
    }
}

// MARK: - HRV

struct HRVSignSweepTests {
    static func series(_ random: inout ReadinessSweepRandom) -> [DailyValue] {
        let base = random.double(2.6...4.8), sd = random.double(0.01...0.35)
        var values = (8...60).filter { _ in !random.chance(0.3) }.map { DailyValue(day: S.day(-$0), value: base + sd * random.double(-1.7...1.7)) }
        let shift = random.pick([0.0, 0, -0.05, -0.15, -0.3, 0.1, 0.25])
        let drop = random.chance(0.3) ? random.double(0.2...0.8) : 0
        values += (0...6).filter { $0 < 2 || !random.chance(0.25) }.map {
            DailyValue(day: S.day(-$0), value: base + shift + sd * random.double(-1.2...1.2) - ($0 < 2 ? drop : 0))
        }
        return values
    }

    @Test func everyVerdictFollowsTheRulesAndItsSentenceAgrees() {
        var random = ReadinessSweepRandom(seed: 12)
        var low = 0, sharp = 0, high = 0
        for run in 0..<150 {
            let values = Self.series(&random)
            guard let c = R.hrv(today: S.now, values: values, context: .none, calendar: S.utc, language: .en) else {
                Issue.record("run \(run): a player who measures always gets the sign")
                continue
            }
            let recent = values.filter { $0.day >= S.day(-6) }
            let baseline = values.filter { $0.day <= S.day(-8) }
            let span = baseline.isEmpty ? 0 : S.utc.dateComponents([.day], from: baseline.map(\.day).min()!, to: baseline.map(\.day).max()!).day! + 1
            guard recent.count >= 3, baseline.count >= 14, span >= 21 else {
                #expect(c.status == .insufficientData, "run \(run)")
                continue
            }
            let mean = S.mean(baseline.map(\.value)), sd = S.sd(baseline.map(\.value))
            let half = max(0.5 * sd, 0.03), line = mean - max(sd, 0.06)
            let week = S.mean(recent.map(\.value))
            let today = recent.first { $0.day == S.day(0) }?.value, yesterday = recent.first { $0.day == S.day(-1) }?.value
            let isLow = week < mean - half, isHigh = week > mean + half
            let isSharp = today.map { $0 < line } == true && yesterday.map { $0 < line } == true
            #expect(c.status == (isLow || isSharp ? .deviation : .normal), "run \(run): \(c.detail)")
            #expect(c.findings.contains(.belowUsual) == isLow && c.findings.contains(.sharpDrop) == isSharp
                    && c.findings.contains(.aboveUsual) == isHigh, "run \(run): \(c.findings)")

            let quoted = S.numbers(c.detail)
            if isSharp && !isLow {
                sharp += 1
                // "Today T ms and yesterday Y ms, both well below your usual L–H ms."
                #expect(quoted[0] < quoted[2] && quoted[1] < quoted[2], "run \(run): \(c.detail)")
            } else {
                // "7-day average X ms, … L–H ms."
                #expect(abs(quoted[1] - exp(week)) <= 0.5, "run \(run): \(c.detail)")
                if isLow {
                    low += 1
                    #expect(quoted[1] < quoted[2], "run \(run): a low average must read below the range: \(c.detail)")
                } else if isHigh {
                    high += 1
                    #expect(quoted[1] > quoted[3], "run \(run): a high average must read above the range: \(c.detail)")
                } else {
                    #expect(quoted[1] >= quoted[2] && quoted[1] <= quoted[3], "run \(run): \(c.detail)")
                }
            }
        }
        #expect(low > 20 && sharp >= 2 && high > 10, "\(low) low, \(sharp) sharp, \(high) high")
    }

    /// A lower HRV today never makes the sign better.
    @Test func aLowerMorningNeverMakesTheSignBetter() {
        var random = ReadinessSweepRandom(seed: 13)
        for run in 0..<60 {
            var values = Self.series(&random)
            values.removeAll { $0.day == S.day(0) }
            let today = random.double(2.5...5)
            let before = R.hrv(today: S.now, values: values + [DailyValue(day: S.day(0), value: today)], calendar: S.utc)
            let after = R.hrv(today: S.now, values: values + [DailyValue(day: S.day(0), value: today - random.double(0.01...0.8))], calendar: S.utc)
            #expect(S.severity(after?.status ?? .insufficientData) >= S.severity(before?.status ?? .insufficientData)
                    || before?.status == .insufficientData, "run \(run): \(before?.detail ?? "") → \(after?.detail ?? "")")
        }
    }
}

// MARK: - The light

struct ReadinessLightSweepTests {
    @Test func theLightIsTheCountOfSignsOff() {
        var random = ReadinessSweepRandom(seed: 14)
        let statuses: [ComponentStatus] = [.normal, .expected, .deviation, .insufficientData]
        for _ in 0..<300 {
            let components = ["wellness", "sleep", "restingHR", "hrv"].prefix(random.int(3...4)).map {
                ReadinessComponent(id: $0, title: $0, status: random.pick(statuses), detail: "")
            }
            let level = R.readiness(components).level
            let off = components.filter { $0.status == .deviation }.count
            let judged = components.filter { $0.status != .insufficientData }.count
            let want: ReadinessLevel = judged == 0 ? .unknown : off == 0 ? .green : off == 1 ? .orange : .red
            #expect(level == want, "\(components.map(\.status))")
        }
    }

    /// Whole mornings: the colour, the ill rule, the provisional flag and every note agree with the signs.
    @Test func everyMorningsNotesAgreeWithItsSigns() {
        var random = ReadinessSweepRandom(seed: 15)
        let r = L10n.readiness(.en)
        var levels: [ReadinessLevel: Int] = [:]
        for run in 0..<40 {
            let input = Self.morning(&random)
            let result = R.evaluate(input, calendar: S.utc, language: .en)
            levels[result.level, default: 0] += 1
            let entry = input.wellness.first { $0.day == S.day(0) }
            let off = result.components.filter { $0.status == .deviation }
            #expect(result.provisional == (entry == nil), "run \(run)")
            #expect(result.ill == (entry?.ill == true), "run \(run)")
            if result.ill {
                #expect(result.level == .red && result.notes.first == r.illRest, "run \(run)")
            } else {
                #expect(result.level == R.readiness(result.components).level, "run \(run)")
                #expect(!result.notes.contains(r.illRest), "run \(run)")
            }
            let causes = result.notes.filter { $0.contains("most likely for one shared reason") }
            #expect(causes.count <= 1 && (causes.isEmpty || off.count >= 2), "run \(run): \(result.notes)")
            for note in result.notes where note.contains("in a row") {
                #expect(off.contains { note.lowercased().hasPrefix((r.signNames[$0.id] ?? "").lowercased()) }, "run \(run): \(note)")
            }
            if result.level != .unknown {
                #expect(result.notes.last == r.basedOn(result.judged, result.components.count), "run \(run): \(result.notes)")
                #expect(result.notes.contains(r.provisional) == result.provisional, "run \(run)")
            }
        }
        #expect((levels[.green] ?? 0) > 5 && (levels[.orange] ?? 0) > 5 && (levels[.red] ?? 0) > 5, "\(levels)")
    }

    /// Every language quotes the same numbers as English in the signs and the notes under the light.
    @Test func everyLanguageQuotesTheSameNumbers() {
        var random = ReadinessSweepRandom(seed: 16)
        for run in 0..<6 {
            let input = Self.morning(&random)
            let english = R.evaluate(input, calendar: S.utc, language: .en)
            for language in AppLanguage.allCases where language != .en {
                let other = R.evaluate(input, calendar: S.utc, language: language)
                #expect(other.level == english.level, "run \(run) \(language)")
                for (a, b) in zip(english.components, other.components) {
                    #expect(S.numbers(a.detail).sorted() == S.numbers(b.detail).sorted(), "run \(run) \(language): \(a.detail) | \(b.detail)")
                }
                #expect(english.notes.map { S.numbers($0).sorted() } == other.notes.map { S.numbers($0).sorted() },
                        "run \(run) \(language): \(english.notes) | \(other.notes)")
            }
        }
    }

    /// A random morning with every input the app has: check-ins (some ill, some with drinks), nights,
    /// Apple resting heart rate, sometimes a strap, matches (some in the evening).
    static func morning(_ random: inout ReadinessSweepRandom) -> ReadinessInput {
        let matchDays = (1...40).filter { _ in random.chance(0.12) }.map { -$0 } + (random.chance(0.3) ? [-1] : [])
        let matches = matchDays.map { PlayedMatch(kickoff: S.day($0, hour: random.pick([11.0, 15.5, 19.0, 20.5]))) }
        let typical = random.int(13...21)
        let checkInRate = random.double(0.5...1)
        var wellness: [WellnessEntry] = []
        for k in 0...40 where random.chance(checkInRate) {
            let ill = random.chance(k == 0 ? 0.1 : 0.04) ? true : nil
            let alcohol: AlcoholAmount? = random.chance(0.2) ? random.pick([.zero, .oneOrTwo, .threeOrMore]) : nil
            let total = k == 0 ? random.int(6...24) : typical + random.int(-3...3)
            wellness.append(S.entry(-k, S.items(total: total, &random), ill: ill, alcohol: alcohol))
        }
        let usualSleep = random.double(6.2...8.5)
        let sleep = (0...40).filter { _ in random.chance(0.85) }.map {
            SleepNight(day: S.day(-$0), asleepSeconds: ($0 == 0 ? random.double(4...9) : usualSleep + random.double(-1...1)) * 3600)
        }
        let rhr = RestingHeartRateSweepTests.series(&random, decimals: false)
        let strap = random.chance(0.4)
        return ReadinessInput(now: S.day(0, hour: random.pick([7.5, 9, 15, 21])), wellness: wellness, sleep: sleep,
                              restingHeartRate: rhr, morningHeartRate: strap ? RestingHeartRateSweepTests.series(&random, decimals: true) : [],
                              morningHRV: strap ? HRVSignSweepTests.series(&random) : [], matches: matches)
    }
}

// MARK: - Non-finite and extreme values

struct ReadinessExtremeValueTests {
    /// A value that is not a number (a broken import, a writer app's bug) is left out instead of crashing
    /// the Today screen; the verdict is the one without it.
    @Test func valuesThatAreNotNumbersAreLeftOut() {
        var random = ReadinessSweepRandom(seed: 17)
        for run in 0..<10 {
            let clean = ReadinessLightSweepTests.morning(&random)
            var broken = clean
            broken.restingHeartRate += [DailyValue(day: S.day(-2), value: .nan), DailyValue(day: S.day(-20), value: .infinity)]
            broken.morningHRV += [DailyValue(day: S.day(-1), value: .nan)]
            broken.morningHeartRate += [DailyValue(day: S.day(-3), value: -.infinity)]
            broken.sleep += [SleepNight(day: S.day(-45), asleepSeconds: .nan)]
            let input = ReadinessInput(now: broken.now, wellness: broken.wellness, sleep: broken.sleep,
                                       restingHeartRate: broken.restingHeartRate, morningHeartRate: broken.morningHeartRate,
                                       morningHRV: broken.morningHRV, matches: broken.matches)
            let a = R.evaluate(input, calendar: S.utc, language: .en)
            let b = R.evaluate(clean, calendar: S.utc, language: .en)
            #expect(a.level == b.level, "run \(run)")
            #expect(!a.components.contains { $0.detail.lowercased().contains("nan") || $0.detail.contains("inf") }, "run \(run)")
        }
        let nanSamples = [HealthValueSample(source: HealthSource(id: "w", name: "Watch", isAppleWatch: true), date: S.day(-1, hour: 9), value: .nan),
                          HealthValueSample(source: HealthSource(id: "o", name: "Oura", isAppleWatch: false), date: S.day(-1, hour: 9), value: 52)]
        let picked = HealthSourceSelector.restingHeartRate(nanSamples, choice: .automatic, calendar: S.utc)
        #expect(picked.map(\.value) == [52])
    }

    /// Impossible but finite values (a 30-hour night, 250 bpm, 20 000 ms) give a verdict and a sentence,
    /// never a crash, and the sentence quotes them.
    @Test func extremeButFiniteValuesStillReadCorrectly() {
        let usualSleep = (1...20).map { SleepNight(day: S.day(-$0), asleepSeconds: 7.5 * 3600) }
        let long = R.sleep(today: S.now, nights: usualSleep + [SleepNight(day: S.day(0), asleepSeconds: 30 * 3600)], calendar: S.utc)
        #expect(long.status == .normal && long.detail.hasPrefix("Last night 30 h 0 min"))
        let zero = R.sleep(today: S.now, nights: usualSleep + [SleepNight(day: S.day(0), asleepSeconds: 0)], calendar: S.utc)
        #expect(zero.status == .insufficientData && zero.findings.isEmpty, "a 0-hour night is no night (under 3 h)")

        let usualHR = (8...37).map { DailyValue(day: S.day(-$0), value: 55) }
        let spike = R.restingHeartRate(today: S.day(0, hour: 15), days: usualHR + (0...2).map { DailyValue(day: S.day(-$0), value: 250) },
                                       calendar: S.utc)
        #expect(spike.status == .deviation && spike.detail.hasPrefix("250 bpm"))

        let usualHRV = (8...40).map { DailyValue(day: S.day(-$0), value: log(60)) }
        let huge = R.hrv(today: S.now, values: usualHRV + (0...4).map { DailyValue(day: S.day(-$0), value: log(20_000)) }, calendar: S.utc)
        let hugeFindings = huge?.findings ?? []
        #expect(hugeFindings == [.aboveUsual])
    }

    /// One value only, or nothing at all: every sign says it is still learning and the light is unknown.
    @Test func almostNoDataMeansLearningNotAVerdict() {
        let one = ReadinessInput(now: S.now, wellness: [S.entry(0, [4, 4, 4, 4, 4])], sleep: [SleepNight(day: S.day(0), asleepSeconds: 7 * 3600)],
                                 restingHeartRate: [DailyValue(day: S.day(0), value: 55)], morningHRV: [DailyValue(day: S.day(0), value: log(60))])
        let result = R.evaluate(one, calendar: S.utc, language: .en)
        #expect(result.components.map(\.status) == [.insufficientData, .normal, .insufficientData, .insufficientData])
        #expect(result.level == .green && result.notes == ["Based on 1 of 4 signs."])
        let empty = R.evaluate(ReadinessInput(now: S.now), calendar: S.utc, language: .en)
        #expect(empty.level == .unknown && empty.notes.isEmpty && empty.components.count == 3)
    }
}

// MARK: - From the light to the advice

struct ReadinessAdviceSweepTests {
    /// A worse morning never gives a harder step, and work comes back only on a quiet green day (PLANNING.md R13).
    @Test func aWorseMorningNeverGivesAHarderStep() {
        var random = ReadinessSweepRandom(seed: 18)
        let order: [ReadinessLevel] = [.green, .orange, .red]
        for run in 0..<300 {
            let mornings = (0..<5).map { _ in random.pick([ReadinessLevel.green, .orange, .red, .unknown]) }
            let trend = ReadinessTrend(mornings: mornings)
            let load = random.chance(0.3), under = random.chance(0.4)
            let steps = order.map { TrainingAdjustment.decide(readiness: $0, trend: trend, loadWellAbove: load, underLoaded: under) }
            #expect(steps[0].step <= steps[1].step && steps[1].step <= steps[2].step, "run \(run): \(mornings)")
            for (level, adjustment) in zip(order, steps) where adjustment.addBack {
                #expect(level == .green && adjustment.step == .none && !mornings.suffix(3).contains(.red), "run \(run)")
            }
            // A worse earlier morning never eases the step.
            if let i = mornings.indices.filter({ mornings[$0] != .red }).first {
                var worse = mornings
                worse[i] = mornings[i] == .orange ? .red : .orange
                let a = TrainingAdjustment.decide(readiness: mornings[4], trend: trend, loadWellAbove: load)
                let b = TrainingAdjustment.decide(readiness: worse[4], trend: ReadinessTrend(mornings: worse), loadWellAbove: load)
                #expect(b.step >= a.step, "run \(run): \(mornings) → \(worse)")
            }
        }
    }

    /// A bigger step never brings an extra back.
    @Test func aBiggerStepNeverAddsExtras() {
        let target = PlanWeekTarget(strength: 2, conditioning: 2, upperCore: 2, mobility: 2, intervals: true)
        let steps: [TrainingAdjustment.Step] = [.none, .noIntervals, .fewer, .minimal]
        let results = steps.map { TrainingAdjustment(step: $0, causes: [], addBack: false).apply(target) }
        for (a, b) in zip(results, results.dropFirst()) {
            #expect(b.conditioning <= a.conditioning && b.strength <= a.strength && b.minutesScale <= a.minutesScale)
            #expect(!b.intervals || a.intervals)
        }
    }

    /// The light the trend and the plan gate read for today is the Today light itself.
    @Test func theDailyLevelsAgreeWithTheTodayLight() {
        var random = ReadinessSweepRandom(seed: 19)
        for run in 0..<8 {
            let input = ReadinessLightSweepTests.morning(&random)
            let levels = R.levels(input, from: S.day(-4), calendar: S.utc)
            let today = levels[S.day(0)] ?? .unknown, light = R.evaluate(input, calendar: S.utc).level
            #expect(today == light, "run \(run)")
            #expect(levels.count == 5)
        }
    }

    /// The widget shows what Today shows: the same colour and the same signs off.
    @Test func theWidgetSnapshotAgreesWithTheLight() {
        var random = ReadinessSweepRandom(seed: 20)
        for run in 0..<12 {
            let input = ReadinessLightSweepTests.morning(&random)
            let result = R.evaluate(input, calendar: S.utc)
            let advice = TrainingAdvice(type: .light, reasons: [], tip: "")
            let snapshot = ReadinessSnapshot(readiness: result, advice: advice, nextMatch: nil, load: LoadTrend(lastSevenDays: 0, usual: nil),
                                             checkInDone: !result.provisional, now: input.now)
            #expect(snapshot.level.rawValue == result.level.rawValue, "run \(run)")
            #expect(snapshot.signsOff == result.deviations && snapshot.signsCounted == result.judged, "run \(run)")
        }
    }
}
