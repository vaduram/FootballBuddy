import Foundation

// Leftover fatigue from recent sessions (docs/research/algorithms/LOAD.md 3.6): every session leaves
// load that fades exponentially, faster after easy sessions than after hard ones, and the total is
// compared with "the morning after your typical match". Only the fatigue term of the impulse–response
// model is used; nothing predicts performance or injuries. Time constants and tiers are app defaults
// anchored to recovery time courses, not fitted thresholds.

/// The model's parameters; `basis` says whether the player's own check-ins set them.
public struct FatigueParameters: Sendable, Hashable {
    public enum Basis: Sendable, Hashable {
        case typical
        /// Fitted on this many morning check-ins after a session day.
        case personal(checkIns: Int)
    }

    /// Days for hard sessions; easy and moderate scale with it (1 : 1.5 : 2).
    public var hardTau: Double
    /// Index at which a recovery day is due; a light day from 0.75 × this.
    public var recoveryThreshold: Double
    public var basis: Basis

    /// Easy ≤ 24 h, high intensity ≥ 48 h (Stanley 2013, Seiler 2007).
    public static let defaultHardTau = 2.0
    /// Match markers still impaired at 72 h (Silva 2018); amateur CK still raised at 48 h.
    public static let mechanicalTau = 2.5
    /// App defaults (LOAD.md 3.6): 1.0 is the typical morning after a match.
    public static let defaultRecoveryThreshold = 1.2
    public static let lightShare = 0.75

    public static let typical = FatigueParameters(hardTau: defaultHardTau, recoveryThreshold: defaultRecoveryThreshold,
                                                  basis: .typical)

    public init(hardTau: Double, recoveryThreshold: Double, basis: Basis) {
        self.hardTau = hardTau
        self.recoveryThreshold = recoveryThreshold
        self.basis = basis
    }

    public var lightThreshold: Double { recoveryThreshold * Self.lightShare }

    public func tau(_ intensity: IntensityClass) -> Double {
        switch intensity {
        case .easy: hardTau * 0.5
        case .moderate: hardTau * 0.75
        case .hard: hardTau
        }
    }
}

/// Leftover fatigue at one moment, internal (effort × minutes) and mechanical (match equivalents).
public struct FatigueState: Sendable, Hashable {
    public var at: Date
    public var internalResidual: Double
    public var internalReference: Double
    public var mechanicalResidual: Double
    public var mechanicalReference: Double
    public var parameters: FatigueParameters
    /// The typical match is still the 720 default, not the player's own.
    public var typicalMatch: Bool

    /// 1.0 = like the morning after the player's typical match.
    public var index: Double {
        max(internalResidual / internalReference, mechanicalReference > 0 ? mechanicalResidual / mechanicalReference : 0)
    }

    /// The mechanical side (high-speed running and accelerations) is the larger one.
    public var isMechanical: Bool {
        mechanicalReference > 0 && mechanicalResidual / mechanicalReference > internalResidual / internalReference
    }

    public var percent: Int { Int((index * 100).rounded()) }

    /// Judged on the whole percent the player reads: "about 120 %" is a recovery day, as the guide says,
    /// even when the unrounded index is a hair below 1.2.
    public var level: FatigueLevel {
        let shown = (index * 100).rounded()
        return shown >= (parameters.recoveryThreshold * 100).rounded() ? .recovery
            : shown >= (parameters.lightThreshold * 100).rounded() ? .light : .none
    }
}

/// How much a residual load calls for: nothing, a light day, or a recovery day.
public enum FatigueLevel: Int, Sendable, Hashable, Comparable {
    case none, light, recovery

    public static func < (a: FatigueLevel, b: FatigueLevel) -> Bool { a.rawValue < b.rawValue }

    var ceiling: TrainingType? {
        switch self {
        case .none: nil
        case .light: .light
        case .recovery: .recovery
        }
    }
}

public enum ResidualFatigue {
    /// The typical morning check is about 15 h after a match's final whistle (LOAD.md 3.6).
    public static let morningAfterDays = 0.625
    /// The day's index is read at this hour, after the night and before the day's training.
    public static let morningHour = 7

    public static func morning(of day: Date, calendar: Calendar) -> Date {
        calendar.date(bySettingHour: morningHour, minute: 0, second: 0, of: calendar.startOfDay(for: day)) ?? day
    }

    /// The highest level the morning index reached on any day of `now`'s calendar week up to `now`'s day (weeks as `Trends.weekCalendar`).
    /// Each day is read at its own morning from the sessions that had ended by then, so a later fall of the index does not undo it
    /// (WORKOUTS.md 3.2 B). At most seven evaluations.
    public static func weekPeak(_ loads: [SessionLoad], now: Date, calendar: Calendar, parameters: FatigueParameters,
                                matchLoad: Double) -> FatigueLevel {
        let weeks = Trends.weekCalendar(timeZone: calendar.timeZone)
        let today = calendar.startOfDay(for: now)
        guard let week = weeks.dateInterval(of: .weekOfYear, for: now) else { return .none }
        var peak = FatigueLevel.none
        var day = calendar.startOfDay(for: week.start)
        while day <= today {
            peak = max(peak, state(loads, at: morning(of: day, calendar: calendar), parameters: parameters, matchLoad: matchLoad).level)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return peak
    }

    /// Sessions that ended before `time` count; later ones are ignored.
    public static func state(_ loads: [SessionLoad], at time: Date, parameters: FatigueParameters,
                             matchLoad: Double, typicalMatch: Bool = false) -> FatigueState {
        var internalResidual = 0.0
        var mechanicalResidual = 0.0
        for load in loads where load.end <= time {
            let days = time.timeIntervalSince(load.end) / 86_400
            internalResidual += load.load * exp(-days / parameters.tau(load.intensity))
            if let mechanical = load.mechanical {
                mechanicalResidual += mechanical * exp(-days / FatigueParameters.mechanicalTau)
            }
        }
        return FatigueState(at: time, internalResidual: internalResidual,
                            internalReference: max(1, matchLoad) * exp(-morningAfterDays / parameters.hardTau),
                            mechanicalResidual: mechanicalResidual,
                            mechanicalReference: exp(-morningAfterDays / FatigueParameters.mechanicalTau),
                            parameters: parameters, typicalMatch: typicalMatch)
    }
}

/// One-parameter personal fit (LOAD.md 3.6, personal calibration): the hard-session time constant from
/// a small grid against next-morning fatigue + soreness, then the recovery threshold where the check-in
/// is predicted to cross the check-in sign's line, 1 SD and at least 2 points below the usual. More parameters would be ill-conditioned (Hellard 2006).
public enum FatigueCalibration {
    public static let minimumCheckIns = 30
    /// The fit needs a steadier usual than the sign: 10 check-ins over two weekly cycles.
    static let baselineCheckIns = 10
    static let baselineSpanDays = 14
    public static let tauGrid = [1.0, 1.5, 2.0, 2.5, 3.0]
    /// Adopt a fitted time constant only with at least this negative a correlation …
    public static let minimumCorrelation = -0.3
    /// … and when it beats the default by this much.
    public static let minimumImprovement = 0.05
    public static let thresholdRange = 0.9...1.6
    static let lookbackDays = 180

    /// The check-in sign's line in the units of `signDeviation`: at −1 a check-in is off (READINESS.md 3.4).
    static let signLine = -1.0

    /// One check-in against its baseline in units of the check-in sign's drop margin, max(1 SD, 2 points)
    /// (`ReadinessCalculator.wellnessDropMargin`): −1 is exactly where the sign goes off, so the recovery threshold and the
    /// sign share one rule (decision Z5, 4 Dec 2026). `nil` without a baseline.
    static func signDeviation(total: Double, baseline: [Double]) -> Double? {
        guard let stats = Stats(baseline) else { return nil }
        return (total - stats.mean) / ReadinessCalculator.wellnessDropMargin(stats.sd)
    }

    /// The FI where a least-squares line of `deviation` on `fatigue` reaches `signLine`, clamped to `thresholdRange`;
    /// `nil` with fewer than `minimumCheckIns` pairs or a line that does not fall.
    static func recoveryThreshold(fatigue: [Double], deviation: [Double]) -> Double? {
        guard fatigue.count >= minimumCheckIns, let line = linearFit(fatigue, deviation), line.slope < 0 else { return nil }
        let crossing = (signLine - line.intercept) / line.slope
        return min(thresholdRange.upperBound, max(thresholdRange.lowerBound, crossing))
    }

    /// One morning: the check-in and whether a session ended the day before.
    struct Morning {
        var entry: WellnessEntry
        var time: Date
    }

    /// Check-ins on mornings after a day with a session, the last 180 days.
    static func mornings(loads: [SessionLoad], wellness: [WellnessEntry], now: Date, calendar: Calendar) -> [Morning] {
        let start = now.addingTimeInterval(-Double(lookbackDays) * 86_400)
        return wellness.compactMap { entry in
            let day = calendar.storedDay(entry.day)
            guard day >= start, day <= now, let previous = calendar.date(byAdding: .day, value: -1, to: day),
                  loads.contains(where: { $0.start >= previous && $0.start < day }) else { return nil }
            return Morning(entry: entry, time: ResidualFatigue.morning(of: day, calendar: calendar))
        }
    }

    /// `context` carries the played matches, so the two days after a match stay out of the baseline as in the check-in sign.
    public static func fit(loads: [SessionLoad], wellness: [WellnessEntry], matchLoad: Double, now: Date,
                           calendar: Calendar, context: ReadinessContext? = nil) -> FatigueParameters {
        let mornings = mornings(loads: loads, wellness: wellness, now: now, calendar: calendar).sorted { $0.time < $1.time }
        guard mornings.count >= minimumCheckIns else { return .typical }
        let items = mornings.map { Double($0.entry.fatigue + $0.entry.soreness) }
        func index(_ tau: Double) -> [Double] {
            let parameters = FatigueParameters(hardTau: tau, recoveryThreshold: FatigueParameters.defaultRecoveryThreshold,
                                               basis: .typical)
            return mornings.map { ResidualFatigue.state(loads, at: $0.time, parameters: parameters, matchLoad: matchLoad).index }
        }
        let indexes = tauGrid.map { (tau: $0, index: index($0)) }
        /// The grid value the rule picks on the mornings in `range`; the default when none qualifies.
        func choice(_ range: Range<Int>) -> Double {
            let correlations = indexes.map { (tau: $0.tau, rho: spearman(Array($0.index[range]), Array(items[range]))) }
            let defaultRho = correlations.first { $0.tau == FatigueParameters.defaultHardTau }?.rho ?? 0
            if let best = correlations.compactMap({ c in c.rho.map { (c.tau, $0) } }).min(by: { $0.1 < $1.1 }),
               best.1 <= minimumCorrelation, best.1 <= defaultRho - minimumImprovement {
                return best.0
            }
            return FatigueParameters.defaultHardTau
        }
        var tau = choice(0..<mornings.count)
        // Stability check (research Dec 2026, topic 03, decision C8): the time constants of fatigue are hard to tell apart
        // (they compensate each other), so a personal one is adopted only when the earlier and the later half of the
        // mornings pick the same one. The two-halves rule is the research's suggestion, not a published method.
        let middle = mornings.count / 2
        if tau != FatigueParameters.defaultHardTau, choice(0..<middle) != tau || choice(middle..<mornings.count) != tau {
            tau = FatigueParameters.defaultHardTau
        }

        // Check-ins against the same 28-day baseline as the check-in sign, in units of its own line.
        let fi = indexes.first { $0.tau == tau }?.index ?? index(tau)
        let baselineContext = context ?? ReadinessContext(wellness: wellness, calendar: calendar)
        var x: [Double] = [], deviation: [Double] = []
        for (i, morning) in mornings.enumerated() {
            let entries = ReadinessCalculator.wellnessBaselineEntries(day: calendar.storedDay(morning.entry.day), entries: wellness,
                                                                      context: baselineContext, calendar: calendar)
            let span = ReadinessCalculator.spanDays(entries.map { Days.noon($0.day) }, calendar: calendar)
            let baseline = entries.map { Double($0.total) }
            guard baseline.count >= baselineCheckIns, span >= baselineSpanDays,
                  let d = signDeviation(total: Double(morning.entry.total), baseline: baseline) else { continue }
            x.append(fi[i])
            deviation.append(d)
        }
        let threshold = recoveryThreshold(fatigue: x, deviation: deviation) ?? FatigueParameters.defaultRecoveryThreshold
        return FatigueParameters(hardTau: tau, recoveryThreshold: threshold, basis: .personal(checkIns: mornings.count))
    }

    /// Spearman rank correlation with average ranks for ties; `nil` when either side is constant.
    static func spearman(_ x: [Double], _ y: [Double]) -> Double? {
        guard x.count == y.count, x.count >= 3 else { return nil }
        return pearson(ranks(x), ranks(y))
    }

    static func ranks(_ values: [Double]) -> [Double] {
        let order = values.indices.sorted { values[$0] < values[$1] }
        var ranks = [Double](repeating: 0, count: values.count)
        var i = 0
        while i < order.count {
            var j = i
            while j + 1 < order.count && values[order[j + 1]] == values[order[i]] { j += 1 }
            let rank = Double(i + j) / 2 + 1
            for k in i...j { ranks[order[k]] = rank }
            i = j + 1
        }
        return ranks
    }

    static func pearson(_ x: [Double], _ y: [Double]) -> Double? {
        guard let line = linearFit(x, y), let sx = Stats(x), let sy = Stats(y), sy.sd > 0 else { return nil }
        return line.slope * sx.sd / sy.sd
    }

    /// Least squares y = intercept + slope · x; `nil` when x does not vary.
    static func linearFit(_ x: [Double], _ y: [Double]) -> (slope: Double, intercept: Double)? {
        guard x.count == y.count, x.count >= 2 else { return nil }
        let n = Double(x.count)
        let mx = x.reduce(0, +) / n, my = y.reduce(0, +) / n
        let sxx = x.reduce(0) { $0 + ($1 - mx) * ($1 - mx) }
        guard sxx > 0 else { return nil }
        let sxy = zip(x, y).reduce(0) { $0 + ($1.0 - mx) * ($1.1 - my) }
        let slope = sxy / sxx
        return (slope, my - slope * mx)
    }
}
