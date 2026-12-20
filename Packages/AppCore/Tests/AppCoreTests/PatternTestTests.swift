import Foundation
import Testing
@testable import AppCore

@Suite("PatternTest")
struct PatternTestTests {
    private func group(_ n: Int, mean: Double, wobble: Double = 0.2) -> [Double] {
        (0..<n).map { mean + (($0 % 2 == 0) ? wobble : -wobble) * Double($0 % 3 + 1) / 3 }
    }

    // MARK: Rules

    @Test func sevenInAGroupIsNotTestedEightIs() {
        let low = group(8, mean: 1), high = group(8, mean: 3)

        #expect(PatternTest.compare(.sleepBeforeMatch, Array(low.prefix(7)), high, swc: 1) == nil)
        #expect(PatternTest.compare(.sleepBeforeMatch, low, Array(high.prefix(7)), swc: 1) == nil)
        #expect(PatternTest.compare(.sleepBeforeMatch, low, high, swc: 1) != nil)
        #expect(PatternTest.shift(.restingAfterMatch, Array(low.prefix(7)), swc: 0.5) == nil)
        #expect(PatternTest.shift(.restingAfterMatch, low, swc: 0.5) != nil)
        #expect(PatternTest.minimumPerGroup == 8)
    }

    @Test func aDifferenceBelowTheSmallestWorthwhileChangeIsNotShown() {
        let a = group(10, mean: 1), b = group(10, mean: 1.2)

        #expect(PatternTest.compare(.sleepBeforeMatch, a, b, swc: 1) == nil)
    }

    @Test func theIntervalIs90PercentNot80() {
        #expect(abs(PatternTest.t90(10) - 1.812) < 1e-9)
        #expect(PatternTest.t90(1000) == 1.645)
        // Equal groups of 10 whose means differ by 1.5 standard errors: clear at 80 % (t = 1.33), not at 90 % (t = 1.73).
        let a = (0..<10).map { Double($0) }, sd = Stats(a)?.sd ?? 0
        let se = (2 * sd * sd / 10).squareRoot()
        let result = PatternTest.compare(.sleepBeforeMatch, a.map { $0 + 1.5 * se }, a, swc: 0)
        #expect(result?.clear == false)
        let enough = PatternTest.compare(.sleepBeforeMatch, a.map { $0 + 1.9 * se }, a, swc: 0)
        #expect(enough?.clear == true)
    }

    @Test func aClearPatternMustHoldInBothHalves() throws {
        // Whole data: clear. First half: groups equal; second half: a big gap.
        let a = [5, 5, 5, 5, 5.1, 4.9, 5, 5, 8, 8.1, 7.9, 8, 8, 8.1, 7.9, 8].map { Double($0) }
        let b = [5, 5, 5.1, 4.9, 5, 5, 5, 5, 5.1, 4.9, 5, 5, 5, 5, 5.1, 4.9]
        let split = try #require(PatternTest.compare(.sleepBeforeMatch, a, b, swc: 0))
        #expect(!split.clear)

        let steady = try #require(PatternTest.compare(.sleepBeforeMatch, group(16, mean: 3), group(16, mean: 1), swc: 0))
        #expect(steady.clear)
    }

    @Test func halvesMustAgreeInDirection() throws {
        let a = group(16, mean: 3), b = group(16, mean: 1)
        let flipped = Array(a.prefix(8)) + group(8, mean: -3)
        let result = try #require(PatternTest.compare(.sleepBeforeMatch, flipped, b, swc: 0))
        #expect(!result.clear)
    }

    @Test func aShiftIsConfirmedInBothHalves() throws {
        let steady = try #require(PatternTest.shift(.restingAfterMatch, group(12, mean: 4), swc: 1))
        #expect(steady.clear)
        let late = [-1.0, 1, -1, 1, -1, 1] + group(6, mean: 9)
        let result = try #require(PatternTest.shift(.restingAfterMatch, late, swc: 1))
        #expect(!result.clear)
    }

    @Test func theListOfPatternsIsFixed() {
        #expect(PatternTest.Pattern.allCases.count == 13)
    }

    // MARK: Simulation (fixed seed; the research's numbers are its own simulation, these are ours)

    struct Generator: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
        mutating func normal() -> Double {
            let u = Double.random(in: 1e-12..<1, using: &self), v = Double.random(in: 0..<1, using: &self)
            return (-2 * log(u)).squareRoot() * cos(2 * Double.pi * v)
        }
    }

    /// The rule before this change: 5 per group, 80 % Welch interval, no halves.
    func oldClear(_ a: [Double], _ b: [Double], swc: Double) -> Bool {
        guard a.count >= 5, b.count >= 5, let sa = Stats(a), let sb = Stats(b), abs(sa.mean - sb.mean) >= swc else { return false }
        let va = sa.sd * sa.sd / Double(a.count), vb = sb.sd * sb.sd / Double(b.count)
        let df = (va + vb) * (va + vb) / (va * va / Double(a.count - 1) + vb * vb / Double(b.count - 1))
        let table: [(Double, Double)] = [(1, 3.078), (2, 1.886), (3, 1.638), (4, 1.533), (5, 1.476), (6, 1.440), (7, 1.415),
                                         (8, 1.397), (9, 1.383), (10, 1.372), (12, 1.356), (15, 1.341), (20, 1.325), (30, 1.310),
                                         (60, 1.296), (120, 1.289)]
        var t = 1.282
        for (lower, upper) in zip(table, table.dropFirst()) where df <= upper.0 {
            t = lower.1 + (upper.1 - lower.1) * (df - lower.0) / (upper.0 - lower.0)
            break
        }
        return abs(sa.mean - sb.mean) > t * (va + vb).squareRoot()
    }

    /// One 90-day diary: habit flags per day and outcome series (SD 1) with an optional true effect on the habit days.
    struct Diary {
        var flags: [[Bool]]
        var outcomes: [[Double]]
    }

    /// Habits as in the research's set: alcohol 25 % of days, late caffeine 20 %, stress 15 % high / 50 % low.
    static let probabilities: [(Double)] = [0.25, 0.20, 0.15]

    func diary(_ days: Int, effect: Double = 0, rng: inout Generator) -> Diary {
        let flags = Self.probabilities.map { p in (0..<days).map { _ in Double.random(in: 0..<1, using: &rng) < p } }
        let outcomes = (0..<4).map { _ in (0..<days).map { _ in rng.normal() } }
        return Diary(flags: flags, outcomes: outcomes)
    }

    /// The set: (habit, outcome, SWC in SD) for 8 tests, as in note 29.
    static let set: [(habit: Int, outcome: Int, swc: Double, pattern: PatternTest.Pattern)] = [
        (0, 0, 0.33, .habitSleep), (0, 1, 0.5, .habitNextHRV), (0, 2, 1.0, .habitNextHeartRate),
        (1, 0, 0.33, .habitSleep), (1, 1, 0.5, .habitNextHRV), (1, 2, 1.0, .habitNextHeartRate),
        (2, 3, 0.5, .habitCheckIn), (2, 1, 0.5, .habitNextHRV),
    ]

    func split(_ d: Diary, habit: Int, outcome: Int) -> (with: [Double], without: [Double]) {
        var with: [Double] = [], without: [Double] = []
        for (day, value) in d.outcomes[outcome].enumerated() {
            if d.flags[habit][day] { with.append(value) } else { without.append(value) }
        }
        return (with, without)
    }

    @Test func chanceIsRarelyClearUnderTheNewRule() {
        var rng = Generator(state: 20_261_219)
        let singleRuns = 4000, players = 1500
        var oldSingle = 0, newSingle = 0, newSingleNoHalves = 0
        func welch90(_ a: [Double], _ b: [Double]) -> Bool {
            guard let sa = Stats(a), let sb = Stats(b) else { return false }
            let va = sa.sd * sa.sd / Double(a.count), vb = sb.sd * sb.sd / Double(b.count)
            let df = (va + vb) * (va + vb) / (va * va / Double(a.count - 1) + vb * vb / Double(b.count - 1))
            return abs(sa.mean - sb.mean) >= 0.5 && abs(sa.mean - sb.mean) > PatternTest.t90(df) * (va + vb).squareRoot()
        }
        for _ in 0..<singleRuns {
            let five = (0..<5).map { _ in rng.normal() }, fiveB = (0..<5).map { _ in rng.normal() }
            if oldClear(five, fiveB, swc: 0.5) { oldSingle += 1 }
            let a = (0..<8).map { _ in rng.normal() }, b = (0..<8).map { _ in rng.normal() }
            if PatternTest.compare(.sleepBeforeMatch, a, b, swc: 0.5)?.clear == true { newSingle += 1 }
            if welch90(a, b) { newSingleNoHalves += 1 }
        }
        var oldSet = 0, newSet = 0, oldCount = 0, newCount = 0
        for _ in 0..<players {
            let d = diary(90, rng: &rng)
            var oldAny = false, newAny = false
            for test in Self.set {
                let (with, without) = split(d, habit: test.habit, outcome: test.outcome)
                if oldClear(with, without, swc: test.swc) { oldAny = true; oldCount += 1 }
                if PatternTest.compare(test.pattern, with, without, swc: test.swc)?.clear == true { newAny = true; newCount += 1 }
            }
            if oldAny { oldSet += 1 }
            if newAny { newSet += 1 }
        }
        let share = { (n: Int, of: Int) in Double(n) / Double(of) }
        print("SIM single old(5/5,80%)=\(share(oldSingle, singleRuns)) new(8/8,90%,halves)=\(share(newSingle, singleRuns)) new without halves=\(share(newSingleNoHalves, singleRuns))")
        print("SIM set90 old=\(share(oldSet, players)) new=\(share(newSet, players)) falsePerPlayer old=\(share(oldCount, players)) new=\(share(newCount, players))")
        #expect(share(oldSingle, singleRuns) > 0.14)
        #expect(share(newSingle, singleRuns) < share(oldSingle, singleRuns) / 4)
        #expect(share(oldSet, players) > 0.35)
        #expect(share(newSet, players) < share(oldSet, players) / 4)
    }

    /// The alcohol pattern is one test now (next-morning heart rate; sleep length only where there are too few heart-rate
    /// mornings; HRV and the dose split are numbers without a verdict), so the set of a player is the one above without
    /// the alcohol sleep and HRV tests. Same data, same rule: it can only be rarer.
    @Test func theAlcoholPatternAddsNoTestToTheSet() {
        var rng = Generator(state: 20_261_220)
        let players = 1500
        var oldSet = 0, newSet = 0
        let alcoholSleepAndHRV: Set<PatternTest.Pattern> = [.habitSleep, .habitNextHRV]
        for _ in 0..<players {
            let d = diary(90, rng: &rng)
            var oldAny = false, newAny = false
            for test in Self.set {
                let (with, without) = split(d, habit: test.habit, outcome: test.outcome)
                let clear = PatternTest.compare(test.pattern, with, without, swc: test.swc)?.clear == true
                if clear { oldAny = true }
                if clear && !(test.habit == 0 && alcoholSleepAndHRV.contains(test.pattern)) { newAny = true }
            }
            if oldAny { oldSet += 1 }
            if newAny { newSet += 1 }
        }
        print("SIM alcohol as one test: set90 before=\(Double(oldSet) / Double(players)) after=\(Double(newSet) / Double(players))")
        #expect(newSet <= oldSet)
        #expect(Double(newSet) / Double(players) < 0.15)
    }

    @Test func aRealLargeDifferenceIsStillFound() {
        var rng = Generator(state: 77)
        let players = 400
        var foundDay: [Int] = []
        var oldDay: [Int] = []
        for _ in 0..<players {
            // Alcohol on 25 % of days lowers sleep by 1 SD.
            let days = 120
            var flags: [Bool] = [], values: [Double] = []
            for _ in 0..<days {
                let flag = Double.random(in: 0..<1, using: &rng) < 0.25
                flags.append(flag)
                values.append(rng.normal() - (flag ? 1 : 0))
            }
            var newFirst: Int?, oldFirst: Int?
            for d in 10...days {
                var with: [Double] = [], without: [Double] = []
                for i in 0..<d { if flags[i] { with.append(values[i]) } else { without.append(values[i]) } }
                if newFirst == nil, PatternTest.compare(.habitSleep, with, without, swc: 0.33)?.clear == true { newFirst = d }
                if oldFirst == nil, oldClear(with, without, swc: 0.33) { oldFirst = d }
            }
            if let newFirst { foundDay.append(newFirst) }
            if let oldFirst { oldDay.append(oldFirst) }
        }
        let median = { (v: [Int]) in v.sorted()[v.count / 2] }
        print("SIM real 1SD, 25% days: new found \(foundDay.count)/\(players) median day \(median(foundDay)) p25 \(foundDay.sorted()[foundDay.count / 4]) p75 \(foundDay.sorted()[foundDay.count * 3 / 4]); old found \(oldDay.count) median day \(median(oldDay))")
        #expect(foundDay.count >= players * 9 / 10)
        #expect(median(foundDay) <= 90)
    }
}
