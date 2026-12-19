import Foundation

/// When a personal pattern is worth showing: at least 8 cases per group, a difference of at least
/// the signal's smallest worthwhile change, and "clear" only when the 90 % interval of the difference
/// excludes zero on all the data and again in each half of it (same direction). Only the patterns in
/// `Pattern` are tested; no pattern is formed from the data. docs/research/algorithms/READINESS.md,
/// sections 2.6 and 3.8; the statistics are standard, the thresholds and the halves rule our choice.
enum PatternTest {
    static let minimumPerGroup = 8

    /// The fixed list of patterns the app tests. Every call site names one.
    enum Pattern: CaseIterable {
        case habitSleep, habitCheckIn, habitNextHRV, habitNextHeartRate
        case checkInDipAfterMatch, loadToNextMorning, sleepBeforeMatch, restingAfterMatch, hrvAfterMatch
        case stagesAlcoholREM, stagesMatchDeep, stagesMatchREM, stagesCaffeineDeep

        /// The smallest worthwhile change where it is a constant; `nil` where the caller works it out.
        var swc: Double? {
            switch self {
            case .sleepBeforeMatch: PatternTest.sleepSWCHours
            case .checkInDipAfterMatch, .loadToNextMorning: PatternTest.checkInSWC
            case .restingAfterMatch: PatternTest.restingSWC
            default: nil
            }
        }
    }

    // Smallest worthwhile changes (READINESS.md 2.6).
    static let restingSWC = 2.0
    static let checkInSWC = 2.0
    static let sleepSWCHours = ReadinessCalculator.sleepSWCHours
    /// HRV: 0.5 × the baseline SD of daily lnRMSSD, at least 0.03 ln units (about 3 %).
    static func hrvSWC(baselineSD: Double?) -> Double {
        max(0.5 * (baselineSD ?? 0), ReadinessCalculator.hrvBandFloor)
    }

    struct Result: Equatable {
        /// Mean of `a` minus mean of `b`, or the mean shift of one group.
        var difference: Double
        var clear: Bool
    }

    /// Two groups, each oldest first: the mean difference a − b with a Welch 90 % interval. `nil` below
    /// the minimum group size or when the difference is smaller than `swc`. `clear` also needs the same
    /// direction and an interval that excludes zero in the older and in the newer half of each group.
    static func compare(_ pattern: Pattern, _ a: [Double], _ b: [Double], swc: Double? = nil,
                        minimum: Int = minimumPerGroup) -> Result? {
        guard a.count >= minimum, b.count >= minimum, let whole = welch(a, b) else { return nil }
        guard abs(whole.difference) >= (swc ?? pattern.swc ?? 0) - 1e-9 else { return nil }
        let (a1, a2) = halves(a), (b1, b2) = halves(b)
        let confirmed = [welch(a1, b1), welch(a2, b2)].allSatisfy {
            guard let half = $0 else { return false }
            return half.clear && (half.difference > 0) == (whole.difference > 0)
        }
        return Result(difference: whole.difference, clear: whole.clear && confirmed)
    }

    /// One group of differences from the usual, oldest first: the mean shift with a 90 % interval,
    /// confirmed in both halves as in `compare`.
    static func shift(_ pattern: Pattern, _ deltas: [Double], swc: Double? = nil, minimum: Int = minimumPerGroup) -> Result? {
        guard deltas.count >= minimum, let whole = against(deltas),
              abs(whole.difference) >= (swc ?? pattern.swc ?? 0) - 1e-9 else { return nil }
        let (first, second) = halves(deltas)
        let confirmed = [against(first), against(second)].allSatisfy {
            guard let half = $0 else { return false }
            return half.clear && (half.difference > 0) == (whole.difference > 0)
        }
        return Result(difference: whole.difference, clear: whole.clear && confirmed)
    }

    private static func halves(_ values: [Double]) -> ([Double], [Double]) {
        let cut = values.count / 2
        return (Array(values[..<cut]), Array(values[cut...]))
    }

    private static func welch(_ a: [Double], _ b: [Double]) -> Result? {
        guard a.count >= 2, b.count >= 2, let sa = Stats(a), let sb = Stats(b) else { return nil }
        let difference = sa.mean - sb.mean
        let va = sa.sd * sa.sd / Double(a.count), vb = sb.sd * sb.sd / Double(b.count)
        let se = (va + vb).squareRoot()
        guard se > 0 else { return Result(difference: difference, clear: difference != 0) }
        let df = (va + vb) * (va + vb) / (va * va / Double(a.count - 1) + vb * vb / Double(b.count - 1))
        return Result(difference: difference, clear: abs(difference) > t90(df) * se)
    }

    private static func against(_ deltas: [Double]) -> Result? {
        guard deltas.count >= 2, let stats = Stats(deltas) else { return nil }
        let se = stats.sd / Double(deltas.count).squareRoot()
        guard se > 0 else { return Result(difference: stats.mean, clear: stats.mean != 0) }
        return Result(difference: stats.mean, clear: abs(stats.mean) > t90(Double(deltas.count - 1)) * se)
    }

    /// The 0.95 quantile of Student's t: a 90 % two-sided interval.
    static func t90(_ df: Double) -> Double {
        let table: [(Double, Double)] = [(1, 6.314), (2, 2.920), (3, 2.353), (4, 2.132), (5, 2.015), (6, 1.943), (7, 1.895),
                                         (8, 1.860), (9, 1.833), (10, 1.812), (12, 1.782), (15, 1.753), (20, 1.725), (30, 1.697),
                                         (60, 1.671), (120, 1.658)]
        guard df > 1 else { return table[0].1 }
        for (lower, upper) in zip(table, table.dropFirst()) where df <= upper.0 {
            return lower.1 + (upper.1 - lower.1) * (df - lower.0) / (upper.0 - lower.0)
        }
        return 1.645
    }

    static func label(_ result: Result, language: AppLanguage) -> String {
        let r = L10n.readiness(language)
        return result.clear ? r.patternClear : r.patternHint
    }
}
