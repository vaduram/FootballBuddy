import Foundation

// Plans anchored to the player's own pre-break week and advanced only when the previous week went well
// (docs/research/algorithms/PLANNING.md R8, R10, R11; threshold table in §5). The numbers are app
// defaults: no study sets weekly progression rates for amateur footballers, and a fixed-percentage rule
// did no better than a standard programme in an RCT (Buist 2008), so the gate looks at what the player
// actually did instead.

/// What a plan is anchored to, frozen when it starts (or when an older plan is first opened).
public struct PlanAnchor: Codable, Sendable, Hashable {
    /// B: the median weekly load (effort × minutes, matches and logged extras included) of the last normal
    /// weeks before the break.
    public var baseline: Double
    /// How many normal weeks B comes from; 0 means the typical amateur week.
    public var baselineWeeks: Int
    /// The usual 7 days (U7) when the plan started; pre-season week 1 never asks for less.
    public var usualAtStart: Double?
    /// Pre-season week 1 as a share of B: 0.6, or 0.5 after ten days or more without anything logged.
    public var weekOneShare: Double
    /// Longest run of days without a session or a done extra in the four weeks before the start.
    public var longestGapDays: Int
    /// Median effort of rated trainings before the break by weekday (1 = Sunday), each from ≥ 3 ratings.
    public var effortByWeekday: [Int: Double]
    /// Median effort of all rated trainings before the break (≥ 3), for weekdays without their own.
    public var effortOverall: Double?
    /// Heart rate at the reference running speed when the plan started, and that speed.
    public var fitnessAtStart: Double?
    public var fitnessSpeedKmh: Double?
    /// The team trainings a week a typical baseline was sized for (450 · T + 720); `nil` in plans saved before
    /// levels, which used two.
    public var typicalTeamSessions: Int?

    public init(baseline: Double, baselineWeeks: Int, usualAtStart: Double? = nil, weekOneShare: Double = PlanProgress.weekOneShare,
                longestGapDays: Int = 0, effortByWeekday: [Int: Double] = [:], effortOverall: Double? = nil,
                fitnessAtStart: Double? = nil, fitnessSpeedKmh: Double? = nil, typicalTeamSessions: Int? = nil) {
        self.baseline = baseline
        self.baselineWeeks = baselineWeeks
        self.usualAtStart = usualAtStart
        self.weekOneShare = weekOneShare
        self.longestGapDays = longestGapDays
        self.effortByWeekday = effortByWeekday
        self.effortOverall = effortOverall
        self.fitnessAtStart = fitnessAtStart
        self.fitnessSpeedKmh = fitnessSpeedKmh
        self.typicalTeamSessions = typicalTeamSessions
    }

    public var isTypical: Bool { baselineWeeks == 0 }
}

/// A week's load goal in effort × minutes.
public struct PlanLoadTarget: Sendable, Hashable {
    public var low: Double
    public var high: Double

    public init(low: Double, high: Double) {
        self.low = low
        self.high = high
    }

    func scaled(_ factor: Double) -> PlanLoadTarget { PlanLoadTarget(low: low * factor, high: high * factor) }
}

/// What a running plan needs from the history to judge last week and size this one.
public struct PlanHistory: Sendable {
    /// Sessions in all channels (rated and estimated, matches included), at least the plan's weeks.
    public var loads: [SessionLoad]
    /// Each morning's readiness level, keyed by the start of the day.
    public var readiness: [Date: ReadinessLevel]
    /// Kickoffs and recorded matches, past and future.
    public var matchDays: [Date]
    /// Effort × minutes of the player's typical match, for the hard-day count.
    public var matchLoad: Double
    /// Heart rate at the anchor's reference speed now.
    public var fitnessNow: Double?

    public init(loads: [SessionLoad], readiness: [Date: ReadinessLevel] = [:], matchDays: [Date] = [],
                matchLoad: Double = MatchReference.defaultLoad, fitnessNow: Double? = nil) {
        self.loads = loads
        self.readiness = readiness
        self.matchDays = matchDays
        self.matchLoad = matchLoad
        self.fitnessNow = fitnessNow
    }
}

/// The verdict on one finished plan week (PLANNING.md R8, R11 gate).
public struct PlanGate: Sendable, Hashable {
    public enum Reason: Sendable, Hashable {
        case completed
        /// Less than 70 % of the planned extras and of the week's load.
        case tooLittle
        /// Two or more mornings with several readiness signs off.
        case redDays
        /// Training felt clearly harder than before the break.
        case effort
    }

    /// The judged week, 0-based.
    public var weekIndex: Int
    public var reason: Reason
    public var done: Int
    public var planned: Int
    /// Effort × minutes of the week (sessions and logged extras).
    public var load: Double
    public var target: PlanLoadTarget?
    public var redDays: Int
    /// The median effort of the week's trainings and the player's pre-break median for those days.
    public var effort: Double?
    public var usualEffort: Double?

    public var advances: Bool { reason == .completed }

    /// The larger of extras done ÷ planned and load ÷ the week's upper target.
    public var completedShare: Double {
        let extras = planned > 0 ? Double(done) / Double(planned) : 0
        let loadShare = target.map { $0.high > 0 ? load / $0.high : 0 } ?? 0
        return max(extras, loadShare)
    }
}

public enum PlanProgress {
    /// PLANNING.md R8/R11 gate (app defaults): ≥ 70 % done, ≤ 1 red morning, effort ≤ +1.5 above the pre-break median.
    public static let minimumCompletion = 0.7
    public static let maximumRedDays = 1
    public static let maximumEffortRise = 1.5
    /// R8: pre-season week 1 at ≥ 0.6 × B; 0.5 × B after a drift (R10: ≥ 10 days without anything logged).
    public static let weekOneShare = 0.6
    public static let driftWeekOneShare = 0.5
    public static let driftDays = 10
    /// R8: each week ≤ 1.3 × the average of the previous four (the app's usual "clearly more" line).
    public static let weekOverWeek = 1.3
    /// R8: the pre-season build rises toward 1.0–1.1 × B; the app aims at the middle.
    public static let preseasonPeak = 1.05
    /// R8 final week: volume −30 to −40 % with intensity kept (Fessi 2016 [pro]; Bosquet 2007).
    public static let taperShare = 0.6...0.7
    /// R11 by length: 0.5–0.6 → 0.7–0.8 → 0.9–1.0 × B for three weeks; two weeks start a little higher,
    /// four weeks take a smaller step (app defaults).
    static func comebackShares(_ weeks: Int) -> [ClosedRange<Double>] {
        switch weeks {
        case ...2: [0.6...0.7, 0.9...1.0]
        case 3: [0.5...0.6, 0.7...0.8, 0.9...1.0]
        default: [0.5...0.6, 0.7...0.8, 0.8...0.9, 0.9...1.0]
        }
    }
    /// A comeback stretches by repeated weeks, but by no more than this.
    public static let maximumExtraWeeks = 3
    /// A typical amateur week: two team sessions at effort 6 × 75 min and a match at 8 × 90 (PLANNING.md R8).
    public static let typicalWeek = 2 * TargetLoad.typicalSessionLoad + MatchReference.defaultLoad
    /// B comes from the last four normal weeks (≥ 2 sessions each) in the half year before the start; ≥ 3 needed.
    static let baselineWeeks = 4
    static let minimumBaselineWeeks = 3
    static let normalWeekSessions = 2
    static let lookbackWeeks = 26
    /// Efforts for the RPE check come from up to this many normal weeks.
    static let effortWeeks = 8
    static let minimumEfforts = 3

    // MARK: Logged extras

    /// PLANNING.md B1 kind defaults for logged extras without a rating: mobility 2, easy cardio 3, upper body
    /// and core 4, gym strength 6, intervals 8; shown as estimated.
    static func extraEffort(_ kind: ActivityKind) -> Int {
        if kind == .intervals { return 8 }
        switch kind.slot {
        case .strength: return 6
        case .conditioning: return 3
        case .upperCore: return 4
        case .mobility: return 2
        }
    }

    /// A library extra logged with effort and minutes counts as rated (`WorkoutLoad`); others at the kind defaults.
    static func extraLoad(_ entry: ActivityLogEntry) -> Double {
        guard entry.done else { return 0 }
        if let rated = WorkoutLoad.sessionLoads([entry]).first { return rated.load }
        return Double(extraEffort(entry.kind) * entry.kind.defaultMinutes)
    }

    /// Effort × minutes of the calendar week starting `weekStart`, sessions and done extras. An extra already
    /// among `loads` (`TrainingMemory` adds the rated ones) counts once.
    public static func weekLoad(_ weekStart: Date, loads: [SessionLoad], extras: [ActivityLogEntry], calendar: Calendar) -> Double {
        let end = calendar.date(byAdding: .day, value: 7, to: weekStart) ?? weekStart
        let counted = Set(loads.map(\.id))
        return loads.filter { $0.start >= weekStart && $0.start < end }.reduce(0) { $0 + $1.load }
            + extras.filter { $0.day(in: calendar) >= weekStart && $0.day(in: calendar) < end && !counted.contains(WorkoutLoad.id($0)) }
                .reduce(0) { $0 + extraLoad($1) }
    }

    // MARK: Anchor

    /// B and the rest of the anchor from the history before `start`. Without three normal weeks B is the typical
    /// week of a team that trains `teamPerWeek` times (two when unknown).
    public static func anchor(start: Date, loads: [SessionLoad], extras: [ActivityLogEntry], usualWeek: Double?,
                              fitness: HeartRateAtSpeed? = nil, teamPerWeek: Int? = nil, calendar: Calendar) -> PlanAnchor {
        let startWeek = TrainingPlanner.weekStart(start, calendar)
        var normalWeeks: [Date] = []
        for back in 1...lookbackWeeks {
            guard normalWeeks.count < effortWeeks,
                  let week = calendar.date(byAdding: .day, value: -7 * back, to: startWeek),
                  let end = calendar.date(byAdding: .day, value: 7, to: week) else { continue }
            if loads.filter({ $0.start >= week && $0.start < end }).count >= normalWeekSessions { normalWeeks.append(week) }
        }
        let recent = Array(normalWeeks.prefix(baselineWeeks))
        let weekLoads = recent.map { weekLoad($0, loads: loads, extras: extras, calendar: calendar) }
        let own = recent.count >= minimumBaselineWeeks ? Stats.median(weekLoads) : nil

        var byWeekday: [Int: [Double]] = [:]
        var all: [Double] = []
        for week in normalWeeks {
            let end = calendar.date(byAdding: .day, value: 7, to: week) ?? week
            for load in loads where load.kind == .training && load.source == .rated && load.start >= week && load.start < end {
                guard let effort = load.effort else { continue }
                byWeekday[calendar.component(.weekday, from: load.start), default: []].append(Double(effort))
                all.append(Double(effort))
            }
        }
        let efforts = byWeekday.filter { $0.value.count >= minimumEfforts }.compactMapValues(Stats.median)

        let gap = longestGap(before: start, loads: loads, extras: extras, calendar: calendar)
        let drift = own != nil && gap >= driftDays
        let team = teamPerWeek ?? LevelDefaults.fallbackTeamSessions
        return PlanAnchor(baseline: own ?? LevelDefaults.typicalWeek(teamSessions: team), baselineWeeks: own == nil ? 0 : recent.count,
                          usualAtStart: usualWeek, weekOneShare: drift ? driftWeekOneShare : weekOneShare, longestGapDays: gap,
                          effortByWeekday: efforts, effortOverall: all.count >= minimumEfforts ? Stats.median(all) : nil,
                          fitnessAtStart: fitness?.recentMean, fitnessSpeedKmh: fitness?.recentMean == nil ? nil : fitness?.referenceKmh,
                          typicalTeamSessions: own == nil ? team : nil)
    }

    /// Longest run of empty days in the 28 days before `start`.
    static func longestGap(before start: Date, loads: [SessionLoad], extras: [ActivityLogEntry], calendar: Calendar) -> Int {
        let day0 = calendar.startOfDay(for: start)
        let active = Set(loads.map { calendar.startOfDay(for: $0.start) } + extras.filter(\.done).map { calendar.startOfDay(for: $0.day(in: calendar)) })
        var longest = 0, run = 0
        for back in (1...28).reversed() {
            guard let day = calendar.date(byAdding: .day, value: -back, to: day0) else { continue }
            run = active.contains(day) ? 0 : run + 1
            longest = max(longest, run)
        }
        return longest
    }

    // MARK: Weekly load targets

    /// Pre-season ramp levels 0…n−2 (the last week is the taper): week 1 = max(U7, share × B), rising toward
    /// 1.05 × B, never more than 1.3 × the mean of the previous (up to four) levels.
    static func preseasonLevels(_ anchor: PlanAnchor, weeks n: Int) -> [PlanLoadTarget] {
        let b = anchor.baseline
        let count = max(1, n - 1)
        let first = min(max(anchor.usualAtStart ?? 0, anchor.weekOneShare * b), preseasonPeak * b)
        var highs: [Double] = []
        for k in 0..<count {
            var value = count == 1 ? first : first + (preseasonPeak * b - first) * Double(k) / Double(count - 1)
            if !highs.isEmpty {
                let previous = highs.suffix(4)
                value = min(value, weekOverWeek * previous.reduce(0, +) / Double(previous.count))
            }
            highs.append(max(first, value))
        }
        return highs.map { PlanLoadTarget(low: max(0, $0 - 0.1 * b), high: $0) }
    }

    /// The load goal of week `index` at progression `level`; `nil` for plans without one (in-season, break).
    public static func loadTarget(_ plan: TrainingPlan, anchor: PlanAnchor, index: Int, level: Int) -> PlanLoadTarget? {
        switch plan.kind {
        case .preseason:
            let n = max(plan.weeks ?? TrainingPlanKind.preseason.defaultWeeks ?? 5, 2)
            let levels = preseasonLevels(anchor, weeks: n)
            if index >= n - 1 {
                let top = levels[min(level, levels.count - 1)].high
                return PlanLoadTarget(low: top * taperShare.lowerBound, high: top * taperShare.upperBound)
            }
            return levels[min(level, levels.count - 1)]
        case .comeback:
            let shares = comebackShares(plan.weeks ?? TrainingPlanKind.comeback.defaultWeeks ?? 3)
            let share = shares[min(level, shares.count - 1)]
            return PlanLoadTarget(low: share.lowerBound * anchor.baseline, high: share.upperBound * anchor.baseline)
        case .inSeason, .seasonBreak:
            return nil
        }
    }

    // MARK: Gate

    /// PLANNING.md R8/R11: advance only after ≥ 70 % of the planned extras or of the week's load, at most one
    /// red morning, and the week's median training effort no more than 1.5 points above the pre-break median for
    /// those weekdays. The two medians are the numbers the plan quotes ("felt like a 7 instead of your usual 5").
    public static func judge(weekIndex: Int, weekStart: Date, planned: Int, done: Int, target: PlanLoadTarget?,
                             anchor: PlanAnchor?, history: PlanHistory, extras: [ActivityLogEntry], calendar: Calendar) -> PlanGate {
        let end = calendar.date(byAdding: .day, value: 7, to: weekStart) ?? weekStart
        let load = weekLoad(weekStart, loads: history.loads, extras: extras, calendar: calendar)
        let redDays = history.readiness.filter { $0.key >= weekStart && $0.key < end && $0.value == .red }.count
        var efforts: [Double] = []
        var usuals: [Double] = []
        if let anchor {
            let extraIDs = Set(extras.map(WorkoutLoad.id))
            for session in history.loads where session.kind == .training && session.source == .rated
                && session.start >= weekStart && session.start < end && !extraIDs.contains(session.id) {
                guard let effort = session.effort else { continue }
                let weekday = calendar.component(.weekday, from: session.start)
                guard let usual = anchor.effortByWeekday[weekday] ?? anchor.effortOverall else { continue }
                efforts.append(Double(effort))
                usuals.append(usual)
            }
        }
        var gate = PlanGate(weekIndex: weekIndex, reason: .completed, done: done, planned: planned, load: load, target: target,
                            redDays: redDays, effort: Stats.median(efforts), usualEffort: Stats.median(usuals))
        if gate.completedShare < minimumCompletion {
            gate.reason = .tooLittle
        } else if redDays > maximumRedDays {
            gate.reason = .redDays
        } else if let effort = gate.effort, let usual = gate.usualEffort, effort - usual > maximumEffortRise {
            gate.reason = .effort
        }
        return gate
    }

    // MARK: Hard days per week (R9)

    /// Hard days (PLANNING.md B2) in each of the `weeks` calendar weeks before the one containing `now`, oldest first.
    static func hardDaysPerWeek(_ loads: [SessionLoad], matchLoad: Double, now: Date, weeks: Int, calendar: Calendar) -> [Int] {
        let thisWeek = TrainingPlanner.weekStart(now, calendar)
        let byDay = HardDays.byDay(loads, calendar: calendar)
        return (1...max(1, weeks)).reversed().map { back in
            guard let start = calendar.date(byAdding: .day, value: -7 * back, to: thisWeek) else { return 0 }
            return (0..<7).filter { offset in
                guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { return false }
                return byDay[day].flatMap { HardDays.hardReason($0, matchLoad: matchLoad) } != nil
            }.count
        }
    }
}
