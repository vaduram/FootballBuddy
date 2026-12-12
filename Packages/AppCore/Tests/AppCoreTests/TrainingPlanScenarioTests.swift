@testable import AppCore
import Foundation
import Testing

/// Plans (PLANNING.md R8–R13): templates by phase and team week, the graded easing and add-back, the
/// load-anchored targets, the 70 % gate and its sentences, and the plan suggested from the fixtures.
struct TrainingPlanScenarioTests {
    static let calendar = AdviceWorld.calendar
    static let monday = AdviceWorld.day(-2)

    static func load(_ day: Int, _ value: Double, effort: Int? = 6, kind: SessionKind = .training, minutes: Double = 75) -> SessionLoad {
        let start = AdviceWorld.day(day, hour: 18, from: monday)
        return SessionLoad(id: UUID(), kind: kind, start: start, end: start.addingTimeInterval(minutes * 60), activeMinutes: minutes,
                           load: value, source: effort == nil ? .duration : .rated, effort: effort, heartRate: nil, mechanical: nil,
                           highSpeedShare: nil, intensity: .moderate)
    }

    static let kinds: [(TrainingPlanKind, Int?)] = [(.preseason, 3), (.preseason, 4), (.preseason, 5), (.preseason, 6), (.inSeason, nil),
                                                     (.seasonBreak, nil), (.seasonBreak, 2), (.seasonBreak, 5), (.comeback, 2), (.comeback, 3),
                                                     (.comeback, 4)]

    // MARK: Templates

    @Test func templatesStayWithinTheirRules() {
        var failures: [String] = []
        var checkedWeeks = 0
        func fail(_ message: String) { if failures.count < 12 { failures.append(message) } }
        for (kind, total) in Self.kinds {
            for index in 0..<((total ?? 4) + 2) {
                for team in 0...5 {
                    checkedWeeks += 1
                    let week = TrainingPlanner.week(kind, index: index, of: total, teamPerWeek: team)
                    let t = week.target
                    let label = "\(kind) \(index + 1)/\(total.map(String.init) ?? "-") team \(team)"
                    if [t.strength, t.conditioning, t.upperCore, t.mobility, t.hardSessions].contains(where: { $0 < 0 }) { fail("\(label): negative count") }
                    if !(t.minutesScale > 0 && t.minutesScale <= 1) { fail("\(label): minutes × \(t.minutesScale)") }
                    if !t.intervals && t.hardSessions > 0 { fail("\(label): \(t.hardSessions) hard sessions without intervals") }
                    if t.hardSessions > t.conditioning { fail("\(label): \(t.hardSessions) hard sessions in \(t.conditioning) conditioning slots") }
                    if week.focus != .recharge && t.strength < 1 { fail("\(label): no strength outside the recharge week") }
                    if week.focus == .recharge && (t.strength + t.conditioning + t.upperCore > 0 || t.intervals) { fail("\(label): work in a recharge week") }
                    if !t.teamPaused && kind != .inSeason && team >= 3 && t.intervals { fail("\(label): intervals on top of \(team) team sessions") }
                    if kind == .comeback && index == 0 && (t.intervals || t.minutesScale > 0.7) { fail("\(label): comeback week 1 too hard") }
                    if kind == .preseason, let total, index >= total - 1, week.focus != .sharpen || t.minutesScale != 0.7 { fail("\(label): no taper last week") }
                    if kind == .preseason && index <= 1 && (total ?? 5) >= 4 && t.intervals { fail("\(label): intervals in a base week") }
                    if kind == .seasonBreak && !t.teamPaused { fail("\(label): team not paused in a break") }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedWeeks > 307, "the loops reached their check only \(checkedWeeks) times")
    }

    // MARK: Graded easing and add-back (R13)

    static func randomTrend(_ rng: inout AdviceRNG, today: ReadinessLevel) -> ReadinessTrend {
        ReadinessTrend(mornings: (0..<rng.int(0...4)).map { _ in rng.pick([ReadinessLevel.green, .green, .orange, .red, .unknown]) } + [today])
    }

    @Test func adjustmentFollowsItsCauses() {
        var rng = AdviceRNG(seed: 0x13)
        var failures: [String] = []
        var comparedWorse = 0
        func fail(_ message: String) { if failures.count < 12 { failures.append(message) } }
        for _ in 0..<600 {
            let today = rng.pick([ReadinessLevel.green, .orange, .red, .unknown])
            let trend = Self.randomTrend(&rng, today: today)
            let high = rng.bool(), under = rng.bool()
            let a = TrainingAdjustment.decide(readiness: today, trend: trend, loadWellAbove: high, underLoaded: under)
            let label = "\(trend.mornings) high \(high) under \(under)"
            let redTwo = trend.mornings.count >= 2 && trend.mornings.suffix(2).allSatisfy { $0 == .red }
            let off = trend.mornings.suffix(5).filter { $0 == .orange || $0 == .red }.count
            var expected = TrainingAdjustment.Step.none
            if today == .orange { expected = max(expected, .noIntervals) }
            if today == .red || high || off >= 3 { expected = max(expected, .fewer) }
            if redTwo { expected = .minimal }
            if a.step != expected { fail("step \(a.step) instead of \(expected): \(label)") }
            if a.causes.contains(.redTwoMornings) != redTwo { fail("two red mornings cause: \(label)") }
            if a.causes.contains(where: \.isOffMornings) != (off >= 3) { fail("off mornings cause: \(label)") }
            if a.causes.first.map({ $0.step != a.step }) ?? false { fail("strongest cause not first: \(label)") }
            let quiet = !trend.mornings.suffix(3).contains(.red) && today == .green
            if a.addBack != (expected == .none && under && quiet) { fail("add back \(a.addBack): \(label)") }
            if (a.hardExtrasOffDays == 3) != (redTwo || off >= 3) { fail("hard extras off \(a.hardExtrasOffDays): \(label)") }
            if (a.planEase == nil) != (a.causes.isEmpty && !a.addBack) { fail("plan message: \(label)") }
            // A worse morning today never eases less.
            for worse in [ReadinessLevel.orange, .red] where worse != today && today != .unknown {
                let rank: [ReadinessLevel: Int] = [.green: 0, .orange: 1, .red: 2]
                guard rank[worse]! > rank[today]! else { continue }
                comparedWorse += 1
                var mornings = trend.mornings
                mornings[mornings.count - 1] = worse
                let b = TrainingAdjustment.decide(readiness: worse, trend: ReadinessTrend(mornings: mornings), loadWellAbove: high, underLoaded: under)
                if b.step < a.step || (b.addBack && !a.addBack) { fail("\(worse) eases less than \(today): \(label)") }
            }
            // Breaks and illness never bring work back.
            for kind in [TrainingPlanKind.comeback, .seasonBreak] {
                if a.respectingBreaks(running: kind, wellness: [], now: AdviceWorld.now, calendar: Self.calendar).addBack { fail("add back during \(kind)") }
            }
            let ill = WellnessEntry(day: AdviceWorld.day(-rng.int(0...13)), fatigue: 3, sleepQuality: 3, soreness: 3, stress: 3, mood: 3, ill: true)
            if a.respectingBreaks(running: nil, wellness: [ill], now: AdviceWorld.now, calendar: Self.calendar).addBack { fail("add back after illness") }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(comparedWorse > 372, "the loops reached their check only \(comparedWorse) times")
    }

    @Test func easingNeverAddsWorkAndKeepsTheStrengthDose() {
        var failures: [String] = []
        var checkedWeeks = 0
        let steps: [TrainingAdjustment.Step] = [.none, .noIntervals, .fewer, .minimal]
        for (kind, total) in Self.kinds {
            for index in 0..<(total ?? 3) {
                for team in [0, 1, 2, 3, 4] {
                    checkedWeeks += 1
                    let base = TrainingPlanner.week(kind, index: index, of: total, teamPerWeek: team).target
                    let eased = steps.map { TrainingAdjustment(step: $0, causes: [], addBack: false).apply(base) }
                    for (a, b) in zip(eased, eased.dropFirst()) {
                        let more = ActivitySlot.allCases.filter { b.count($0) > a.count($0) }
                        if !more.isEmpty || b.minutesScale > a.minutesScale || (b.intervals && !a.intervals) || b.hardSessions > a.hardSessions {
                            failures.append("\(kind) \(index) team \(team): a later step adds \(more)")
                        }
                    }
                    for (step, t) in zip(steps, eased) {
                        if t.strength < min(1, base.strength) { failures.append("\(kind) \(index) \(step): strength dose lost") }
                        if step >= .noIntervals && (t.intervals || t.hardSessions > 0) { failures.append("\(kind) \(index) \(step): intervals kept") }
                        if step == .minimal && (t.conditioning > 0 || t.upperCore > 0 || t.strength > 1 || abs(t.minutesScale - base.minutesScale * 0.7) > 1e-9) {
                            failures.append("\(kind) \(index): minimal step keeps more than strength and mobility")
                        }
                    }
                    let back = TrainingAdjustment(step: .none, causes: [], addBack: true).apply(base)
                    if back.conditioning != min(2, base.conditioning + 1) || !back.intervals || back.strength != base.strength {
                        failures.append("\(kind) \(index) team \(team): add back changes more than one conditioning session")
                    }
                    let taper = MatchTaper.ease(base)
                    if taper.strength != base.strength || taper.conditioning > base.conditioning || taper.upperCore != 0
                        || abs(taper.minutesScale - base.minutesScale * 0.8) > 1e-9 {
                        failures.append("\(kind) \(index) team \(team): taper easing")
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedWeeks > 160, "the loops reached their check only \(checkedWeeks) times")
    }

    /// Two weeks clearly under the usual load (0.7 × two usual weeks); more load never makes it "under".
    @Test func underLoadIsMonotoneAndNeedsAUsualWeek() {
        var rng = AdviceRNG(seed: 0x14)
        let now = AdviceWorld.now
        for _ in 0..<200 {
            let usual = rng.pick([0, 1, 300, 1300, 2500, 1e7])
            let loads = (0..<rng.int(0...10)).map { _ in Self.load(-rng.int(0...20), rng.double(0...900)) }
            let under = TrainingAdjustment.underLoaded(loads, usualWeek: usual, now: now, calendar: Self.calendar)
            let inWindow = loads.filter { $0.start >= AdviceWorld.day(-13) && $0.start <= now }.reduce(0) { $0 + $1.load }
            #expect(under == (usual > 0 && inWindow < 0.7 * usual * 2))
            let more = TrainingAdjustment.underLoaded(loads + [Self.load(-1, 500)], usualWeek: usual, now: now, calendar: Self.calendar)
            #expect(!more || under)
        }
        #expect(!TrainingAdjustment.underLoaded([], usualWeek: nil, now: now, calendar: Self.calendar))
        #expect(!TrainingAdjustment.underLoaded([], usualWeek: .nan, now: now, calendar: Self.calendar))
    }

    // MARK: Load targets (R8, R11)

    @Test func preseasonTargetsRiseWithinTheirCaps() {
        var failures: [String] = []
        var checkedPlans = 0
        for baseline in [0, 1, 300, 1620, 4000, 1e6] {
            for usual in [nil, 0, 0.3, 0.6, 1.2, 5].map({ $0.map { $0 * baseline } }) as [Double?] {
                for share in [PlanProgress.weekOneShare, PlanProgress.driftWeekOneShare] {
                    let anchor = PlanAnchor(baseline: baseline, baselineWeeks: 4, usualAtStart: usual, weekOneShare: share)
                    for n in 2...6 {
                        checkedPlans += 1
                        let levels = PlanProgress.preseasonLevels(anchor, weeks: n)
                        let highs = levels.map(\.high)
                        let label = "B \(baseline) U7 \(usual.map { String($0) } ?? "-") share \(share) n \(n): \(highs)"
                        if levels.count != max(1, n - 1) { failures.append("\(label): \(levels.count) levels") }
                        if levels.contains(where: { !$0.low.isFinite || !$0.high.isFinite || $0.low < 0 || $0.low > $0.high }) { failures.append("\(label): bad range") }
                        if zip(highs, highs.dropFirst()).contains(where: { $1 < $0 - 1e-9 }) { failures.append("\(label): falls") }
                        if (highs.last ?? 0) > PlanProgress.preseasonPeak * baseline + 1e-6 { failures.append("\(label): above the peak") }
                        let floor = min(max(usual ?? 0, share * baseline), PlanProgress.preseasonPeak * baseline)
                        if abs((highs.first ?? 0) - floor) > 1e-6 { failures.append("\(label): week 1 is not max(U7, share × B)") }
                        for k in highs.indices.dropFirst() {
                            let previous = highs[max(0, k - 4)..<k]
                            let cap = PlanProgress.weekOverWeek * previous.reduce(0, +) / Double(previous.count)
                            if highs[k] > max(cap, floor) + 1e-6 { failures.append("\(label): week \(k + 1) above 1.3 × the previous") }
                        }
                        for level in 0..<n {
                            let plan = TrainingPlan(kind: .preseason, start: Self.monday, weeks: n)
                            let taper = PlanProgress.loadTarget(plan, anchor: anchor, index: n - 1, level: level)!
                            let top = levels[min(level, levels.count - 1)].high
                            if abs(taper.low - 0.6 * top) > 1e-6 || abs(taper.high - 0.7 * top) > 1e-6 { failures.append("\(label): taper week") }
                        }
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedPlans > 288, "the loops reached their check only \(checkedPlans) times")
    }

    @Test func comebackTargetsClimbToTheBaseline() {
        for weeks in 1...6 {
            let shares = PlanProgress.comebackShares(weeks)
            #expect(shares.first!.lowerBound >= 0.5)
            #expect(shares.last! == 0.9...1.0)
            #expect(zip(shares, shares.dropFirst()).allSatisfy { $1.lowerBound > $0.lowerBound && $1.upperBound > $0.upperBound })
            for baseline in [0, 450, 1620, 9000.0] {
                let plan = TrainingPlan(kind: .comeback, start: Self.monday, weeks: weeks)
                let anchor = PlanAnchor(baseline: baseline, baselineWeeks: 4)
                let targets = (0..<(shares.count + 3)).map { PlanProgress.loadTarget(plan, anchor: anchor, index: $0, level: $0)! }
                #expect(zip(targets, targets.dropFirst()).allSatisfy { $1.high >= $0.high && $1.low >= $0.low })
                #expect(targets.last!.high == baseline)
            }
        }
    }

    // MARK: Baseline week and taper (R7, R8)

    /// B is the median of the last four normal weeks (≥ 2 sessions) in the half year before the start, with three
    /// needed; otherwise the typical amateur week. Ten empty days before the start move week 1 to 0.5 × B.
    @Test func baselineWeekComesFromTheLastNormalWeeks() {
        var rng = AdviceRNG(seed: 0xB4)
        var failures: [String] = []
        var checkedHistories = 0
        let start = Self.monday
        for _ in 0..<60 {
            checkedHistories += 1
            var loads: [SessionLoad] = []
            var weekly: [Double] = []
            for back in 1...30 {
                let sessions = rng.pick([0, 1, 2, 2, 3])
                var sum = 0.0
                for k in 0..<sessions {
                    let value = rng.double(100...900)
                    sum += value
                    loads.append(Self.load(-7 * back + k * 2, value, effort: rng.pick([4, 5, 6, 7])))
                }
                weekly.append(sessions >= 2 ? sum : -1)
            }
            if rng.bool() {
                loads.removeAll { $0.start >= AdviceWorld.day(-12, from: start) }
                weekly[0] = -1
                weekly[1] = loads.filter { $0.start >= AdviceWorld.day(-14, from: start) }.count >= 2
                    ? loads.filter { $0.start >= AdviceWorld.day(-14, from: start) }.reduce(0) { $0 + $1.load } : -1
            }
            let anchor = PlanProgress.anchor(start: start, loads: loads, extras: [], usualWeek: 1200, calendar: Self.calendar)
            let normal = Array(weekly.prefix(PlanProgress.lookbackWeeks).filter { $0 >= 0 }.prefix(4))
            let median: Double
            if normal.count >= 3 {
                let sorted = normal.sorted()
                median = sorted.count % 2 == 1 ? sorted[sorted.count / 2] : (sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
            } else {
                median = PlanProgress.typicalWeek
            }
            if abs(anchor.baseline - median) > 1e-6 || anchor.isTypical != (normal.count < 3) {
                failures.append("B \(anchor.baseline) vs \(median) from \(normal.map { Int($0) })")
            }
            let gap = PlanProgress.longestGap(before: start, loads: loads, extras: [], calendar: Self.calendar)
            let expectedShare = !anchor.isTypical && gap >= PlanProgress.driftDays ? PlanProgress.driftWeekOneShare : PlanProgress.weekOneShare
            if anchor.weekOneShare != expectedShare { failures.append("week 1 share \(anchor.weekOneShare) with a \(gap)-day gap") }
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedHistories > 48, "the loops reached their check only \(checkedHistories) times")
    }

    /// The important-match budget: 0.8 × the usual week over the 7 days before the match, the team trainings still
    /// to come counted at the usual session, match days left out; trimmed exactly when the projection is over it.
    @Test func taperBudgetCountsTheWeekBeforeTheMatch() {
        var rng = AdviceRNG(seed: 0x7A9)
        let schedule = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        for _ in 0..<80 {
            let toMatch = rng.int(-1...9)
            let match = AdviceWorld.day(toMatch, hour: 15)
            var loads: [SessionLoad] = []
            for _ in 0..<rng.int(0...6) {
                var load = Self.load(0, rng.double(100...800))
                load.start = AdviceWorld.day(-rng.int(1...9), hour: 18)
                loads.append(load)
            }
            var memory = AdviceWorld.memory(streak: 0, fatigueIndex: 0.3)
            memory.loads = loads
            let usualWeek = rng.pick([0, 900, 1500, 2400.0])
            // TargetLoad passes the start of the match day, as here.
            let matchDay = Self.calendar.startOfDay(for: match)
            let budget = MatchTaper.budget(memory: memory, schedule: schedule, usualWeek: usualWeek, usualLoad: 450, high: 400, match: matchDay,
                                           matchDays: [matchDay], now: AdviceWorld.now, calendar: Self.calendar)
            guard (1...MatchTaper.windowDays).contains(toMatch) else {
                let none = budget == nil
                #expect(none, "\(toMatch) days before the match")
                continue
            }
            guard let budget else {
                Issue.record("no budget \(toMatch) days before")
                continue
            }
            let windowStart = AdviceWorld.day(toMatch - MatchTaper.windowDays)
            let done = loads.filter { $0.start >= windowStart && $0.start < AdviceWorld.day(0) }.reduce(0) { $0 + $1.load }
            let teamDays = (1..<max(1, toMatch)).filter { !schedule.sessions(on: AdviceWorld.day($0), calendar: Self.calendar).isEmpty }.count
            #expect(abs(budget.done - done) < 1e-6)
            #expect(budget.planned == Double(teamDays) * 450)
            #expect(budget.limit == MatchTaper.weekShare * usualWeek)
            #expect(budget.trimmed == (budget.projected > budget.limit))
        }
        for language in AppLanguage.allCases {
            for (to, share) in [(2, MatchTaper.mdMinus2Share), (1, MatchTaper.mdMinus1Share)] {
                let percent = Int((share * 100).rounded())
                let text = L10n.planning(language).reasonTeamCeiling(to, percent)
                #expect(AdviceWorld.numbers(text) == [to, percent], "\(language): \(text)")
            }
            #expect(AdviceWorld.numbers(L10n.planning(language).reasonTaper(5, "")).sorted() == [5, 80], "\(language)")
        }
        let notOnMD3 = MatchTaper.teamCeilingShare(toMatch: 3) == nil
        let notOnMD = MatchTaper.teamCeilingShare(toMatch: 0) == nil
        #expect(notOnMD3 && notOnMD)
    }

    // MARK: The gate and what it says (R8, R11)

    static let gateAnchor = PlanAnchor(baseline: 1500, baselineWeeks: 4, effortByWeekday: [3: 7, 5: 3, 7: 6], effortOverall: 5)

    @Test func gateAdvancesExactlyWhenItsThreeConditionsHold() {
        var rng = AdviceRNG(seed: 0x6A7E)
        var failures: [String] = []
        var checkedGates = 0
        let weekStart = Self.monday
        for _ in 0..<300 {
            checkedGates += 1
            let planned = rng.int(0...8)
            let done = rng.int(0...(planned + 1))
            let target = rng.bool() ? PlanLoadTarget(low: 900, high: rng.pick([0, 800, 1200, 2000])) : nil
            var loads: [SessionLoad] = []
            for day in [1, 3, 5] where rng.int(0...3) > 0 {
                loads.append(Self.load(day, rng.double(0...900), effort: rng.pick([nil, 3, 5, 6, 7, 8, 9, 10])))
            }
            var readiness: [Date: ReadinessLevel] = [:]
            for day in 0..<7 { readiness[AdviceWorld.day(day, from: weekStart)] = rng.pick([.green, .green, .orange, .red]) }
            let history = PlanHistory(loads: loads, readiness: readiness)
            let gate = PlanProgress.judge(weekIndex: 0, weekStart: weekStart, planned: planned, done: done, target: target, anchor: Self.gateAnchor,
                                          history: history, extras: [], calendar: Self.calendar)
            let weekLoad = loads.reduce(0) { $0 + $1.load }
            let share = max(planned > 0 ? Double(done) / Double(planned) : 0, target.map { $0.high > 0 ? weekLoad / $0.high : 0 } ?? 0)
            let reds = readiness.values.filter { $0 == .red }.count
            let label = "planned \(planned) done \(done) load \(Int(weekLoad)) target \(target.map { String(Int($0.high)) } ?? "-") reds \(reds)"
            if abs(gate.completedShare - share) > 1e-9 { failures.append("\(label): share \(gate.completedShare) vs \(share)") }
            if gate.redDays != reds { failures.append("\(label): \(gate.redDays) red days") }
            let effortOK = gate.effort.flatMap { e in gate.usualEffort.map { e - $0 <= PlanProgress.maximumEffortRise } } ?? true
            if gate.advances != (share >= PlanProgress.minimumCompletion && reds <= PlanProgress.maximumRedDays && effortOK) {
                failures.append("\(label): advances \(gate.advances) (\(gate.reason)) effort \(gate.effort ?? -1) usual \(gate.usualEffort ?? -1)")
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedGates > 240, "the loops reached their check only \(checkedGates) times")
    }

    /// The gate's sentence never contradicts the decision: a repeated week never quotes 70 % or more, a week
    /// that moves on never less, and "felt like a 6 instead of your usual 6" cannot happen.
    @Test func gateSentencesMatchTheDecision() {
        var rng = AdviceRNG(seed: 0x6A7F)
        var failures: [String] = []
        var checkedSentences = 0
        let plan = TrainingPlan(kind: .comeback, start: Self.monday, weeks: 3)
        let history = PlanHistory(loads: [])
        for _ in 0..<400 {
            let share = rng.pick([rng.double(0...1.4), 0.695 + rng.double(0...0.0049), 0.7, 0.6999])
            let target = PlanLoadTarget(low: 800, high: 1000)
            let effort = Double(rng.int(2...10)) + (rng.bool() ? 0.5 : 0)
            let usual = rng.double(1...9)
            var gate = PlanGate(weekIndex: 0, reason: .completed, done: 0, planned: 0, load: share * 1000, target: target, redDays: rng.int(0...3),
                                effort: effort, usualEffort: usual)
            if gate.completedShare < PlanProgress.minimumCompletion { gate.reason = .tooLittle }
            else if gate.redDays > PlanProgress.maximumRedDays { gate.reason = .redDays }
            else if effort - usual > PlanProgress.maximumEffortRise { gate.reason = .effort }
            for language in [AppLanguage.en, .cs] {
                checkedSentences += 1
                let notes = TrainingPlanner.planNotes(plan, anchor: Self.gateAnchor, history: history, index: 1, n: 3, load: nil, lastWeekLoad: nil,
                                                      gate: gate, language: language)
                let p = L10n.planning(language)
                switch gate.reason {
                case .tooLittle:
                    let line = notes.first { $0.hasPrefix(p.gateTooLittle(0).prefix(12)) } ?? ""
                    if let quoted = AdviceWorld.numbers(line).first, quoted >= PlanningNumbers.completionPercent {
                        failures.append("\(language): '\(line)' for share \(gate.completedShare)")
                    }
                case .completed:
                    let line = notes.first { $0.hasPrefix(p.gateMovesOn(0).prefix(12)) } ?? ""
                    if let quoted = AdviceWorld.numbers(line).first, quoted < PlanningNumbers.completionPercent {
                        failures.append("\(language): '\(line)' for share \(gate.completedShare)")
                    }
                case .effort:
                    let line = p.gateEffort(Int(effort.rounded()), Int(usual.rounded()))
                    let numbers = AdviceWorld.numbers(line)
                    if !notes.contains(line) || numbers.count < 2 || numbers[0] - numbers[1] < 2 {
                        failures.append("\(language): '\(line)' for effort \(effort) usual \(usual)")
                    }
                case .redDays:
                    if !notes.contains(p.gateRedDays(gate.redDays)) { failures.append("\(language): red days line") }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.prefix(12).joined(separator: "\n"))")
        #expect(checkedSentences > 640, "the loops reached their check only \(checkedSentences) times")
    }

    /// The effort check compares the week's trainings with the pre-break usual for those weekdays: with very
    /// different weekdays (Tue 7, Thu 3, Sat 6) a week of 9, 5 and 6 felt like a 6 against a usual 6.
    @Test func effortGateQuotesWhatItDecidedOn() throws {
        let loads = [Self.load(1, 600, effort: 9), Self.load(3, 400, effort: 5), Self.load(5, 500, effort: 6)]
        let gate = PlanProgress.judge(weekIndex: 0, weekStart: Self.monday, planned: 2, done: 2, target: nil, anchor: Self.gateAnchor,
                                      history: PlanHistory(loads: loads), extras: [], calendar: Self.calendar)
        let effort = try #require(gate.effort), usual = try #require(gate.usualEffort)
        #expect(effort == 6 && usual == 6)
        #expect((gate.reason == .effort) == (effort - usual > PlanProgress.maximumEffortRise))
        #expect(gate.advances)
    }

    // MARK: Snapshots over seeded histories

    @Test func snapshotsStayCoherent() {
        var rng = AdviceRNG(seed: 0x5A5)
        var failures: [String] = []
        var checkedSnapshots = 0
        func fail(_ message: String) { if failures.count < 12 { failures.append(message) } }
        let preBreak: [SessionLoad] = (4...9).flatMap { week in [Self.load(-7 * week + 1, 750, effort: 5), Self.load(-7 * week + 3, 800, effort: 6)] }
        for _ in 0..<40 {
            checkedSnapshots += 1
            let (kind, total) = rng.pick(Self.kinds)
            let start = Self.monday
            let todayOffset = rng.int(0...((total ?? 4) + 4) * 7)
            let today = AdviceWorld.day(todayOffset, hour: 9, from: start)
            var loads = preBreak
            var readiness: [Date: ReadinessLevel] = [:]
            var log: [ActivityLogEntry] = []
            for day in 0..<todayOffset {
                if rng.int(0...2) == 0 { loads.append(Self.load(day, rng.double(100...800), effort: rng.pick([nil, 4, 5, 6, 7, 8]))) }
                if rng.int(0...3) == 0 { log.append(ActivityLogEntry(day: AdviceWorld.day(day, from: start), kind: rng.pick(ActivityKind.allCases), done: rng.int(0...3) > 0)) }
                readiness[AdviceWorld.day(day, from: start)] = rng.pick([.green, .green, .green, .orange, .red])
            }
            let plan = TrainingPlanner.anchored(TrainingPlan(kind: kind, start: start, weeks: total), loads: loads, extras: log, usualWeek: 1400,
                                                calendar: Self.calendar)
            let team = rng.int(0...4)
            let snapshot = TrainingPlanner.snapshot(plan, today: today, teamPerWeek: team, readiness: rng.pick([.green, .orange, .red]),
                                                    loadWellAbove: rng.int(0...4) == 0, log: log, calendar: Self.calendar, language: .en,
                                                    history: PlanHistory(loads: loads, readiness: readiness))
            let label = "\(kind) \(total.map(String.init) ?? "-") day \(todayOffset) team \(team)"
            if snapshot.weekIndex != todayOffset / 7 { fail("\(label): week index \(snapshot.weekIndex)") }
            if let totalWeeks = snapshot.totalWeeks {
                if snapshot.isFinished != (snapshot.weekIndex >= totalWeeks) { fail("\(label): finished flag") }
                if kind == .comeback && (totalWeeks < (total ?? 3) || totalWeeks > (total ?? 3) + PlanProgress.maximumExtraWeeks) {
                    fail("\(label): comeback of \(totalWeeks) weeks")
                }
                if kind == .preseason && totalWeeks != total { fail("\(label): pre-season of \(totalWeeks) weeks") }
            } else if kind != .inSeason && !(kind == .seasonBreak && total == nil) {
                fail("\(label): open-ended")
            }
            let current = snapshot.weeks.filter { $0.state == .current }
            if current.count != (snapshot.isFinished ? 0 : 1) { fail("\(label): \(current.count) current weeks") }
            if snapshot.weeks.contains(where: { $0.done < 0 || $0.skipped < 0 || $0.done > $0.planned || $0.skipped > $0.planned - $0.done }) {
                fail("\(label): counts")
            }
            for week in snapshot.weeks where week.state == .done && week.done < week.planned { fail("\(label): done week \(week.index) short") }
            let t = snapshot.target
            if [t.strength, t.conditioning, t.upperCore, t.mobility].contains(where: { $0 < 0 }) { fail("\(label): negative target") }
            if snapshot.isRepeating != (snapshot.gate.map { !$0.advances } ?? false) { fail("\(label): repeating flag") }
            if let load = snapshot.load, !(load.low >= 0 && load.low <= load.high && load.high.isFinite) { fail("\(label): load goal \(load)") }
            if kind == .preseason, let total, snapshot.weekIndex == total - 1, !snapshot.notes.contains(L10n.planning(.en).taperWeek) {
                fail("\(label): last pre-season week without the taper line")
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedSnapshots > 32, "the loops reached their check only \(checkedSnapshots) times")
    }

    // MARK: Plan suggestion from the fixtures (R8–R11)

    @Test func suggestedPlanFitsTheCalendarAndSaysSo() {
        let s = L10n.plans(.en)
        var failures: [String] = []
        var checkedSuggestions = 0
        func fail(_ message: String) { if failures.count < 12 { failures.append(message) } }
        var cases: [(weekday: Int, toNext: Int)] = (0...120).map { (0, $0) }
        for weekday in 0..<7 { for toNext in [0, 14, 21, 22, 27, 35, 43, 48, 49, 50, 56, 70, 84] { cases.append((weekday, toNext)) } }
        for (weekday, toNext) in cases {
            let sinces: [Int?] = toNext <= TrainingPlanner.breakDays ? [nil, 0, 13, 14, 20, 21, 41, 42, 90] : [nil, 30]
            for sinceFootball in sinces {
                checkedSuggestions += 1
                let today = AdviceWorld.day(weekday, hour: 10, from: Self.monday)
                let fixture = AppCore.Fixture(kickoff: AdviceWorld.day(toNext, hour: 15, from: today), opponent: "FK Test", isHome: true)
                let lastFootball = sinceFootball.map { AdviceWorld.day(-$0, hour: 18, from: today) }
                let label = "weekday \(weekday) to \(toNext) since \(sinceFootball.map(String.init) ?? "-")"
                guard let suggestion = TrainingPlanner.suggest(today: today, fixtures: [fixture], recordedMatches: [], lastFootball: lastFootball,
                                                               current: nil, dismissed: nil, calendar: Self.calendar, language: .en) else {
                    fail("\(label): nothing suggested")
                    continue
                }
                let plan = suggestion.plan
                let quoted = AdviceWorld.numbers(suggestion.reason)
                let weeksToMatch = Double(toNext) / 7
                switch toNext {
                case ...21:
                    if let since = sinceFootball, since >= 14 {
                        let weeks = since < 21 ? 2 : since < 42 ? 3 : 4
                        if plan.kind != .comeback || plan.weeks != weeks || quoted != [since, weeks] { fail("\(label): \(plan.kind) \(quoted)") }
                    } else if plan.kind != .inSeason || suggestion.reason != s.reasonInSeason {
                        fail("\(label): \(plan.kind)")
                    }
                case 22...49:
                    if plan.kind != .preseason || !TrainingPlanKind.preseasonWeeks.contains(plan.weeks ?? 0) { fail("\(label): \(plan.kind) \(plan.weeks ?? -1)") }
                    if let first = quoted.first, abs(Double(first) - weeksToMatch) > 0.5 + 1e-9 {
                        fail("\(label): '\(suggestion.reason)' for a match in \(toNext) days")
                    }
                default:
                    if plan.kind != .seasonBreak || (plan.weeks ?? 0) < 1 { fail("\(label): \(plan.kind)") }
                    if let first = quoted.first, abs(Double(first) - weeksToMatch) > 0.5 + 1e-9 {
                        fail("\(label): '\(suggestion.reason)' for a match in \(toNext) days")
                    }
                }
            }
        }
        // Turned down: the same kind stays quiet for 14 days, and a running plan of that kind is not offered again.
        let today = Self.monday
        let fixture = AppCore.Fixture(kickoff: AdviceWorld.day(30, hour: 15), opponent: "FK Test", isHome: true)
        for daysAgo in 0...20 {
            let dismissed = PlanDismissal(kind: .preseason, day: AdviceWorld.day(-daysAgo, from: today))
            let suggestion = TrainingPlanner.suggest(today: today, fixtures: [fixture], recordedMatches: [], lastFootball: today, current: nil,
                                                     dismissed: dismissed, calendar: Self.calendar)
            let quiet = suggestion == nil
            #expect(quiet == (daysAgo < 14))
        }
        let running = TrainingPlan(kind: .preseason, start: AdviceWorld.day(-7, from: today), weeks: 5)
        let again = TrainingPlanner.suggest(today: today, fixtures: [fixture], recordedMatches: [], lastFootball: today, current: running,
                                            dismissed: nil, calendar: Self.calendar)
        let offered = again != nil
        #expect(!offered)
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedSuggestions > 580, "the loops reached their check only \(checkedSuggestions) times")
    }
}
