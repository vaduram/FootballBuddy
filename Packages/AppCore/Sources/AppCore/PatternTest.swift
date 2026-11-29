import Foundation

/// When a personal pattern is worth showing: at least 5 cases per group, a difference of at least
/// the signal's smallest worthwhile change, and "clear" only when the 80 % interval of the difference
/// excludes zero. docs/research/algorithms/READINESS.md, sections 2.6 and 3.8; the statistics are
/// standard, the thresholds our choice.
enum PatternTest {
    static let minimumPerGroup = 5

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

    /// Two groups: the mean difference a − b with a Welch 80 % interval. `nil` below the minimum
    /// group size or when the difference is smaller than `swc`.
    static func compare(_ a: [Double], _ b: [Double], swc: Double, minimum: Int = minimumPerGroup) -> Result? {
        guard a.count >= minimum, b.count >= minimum, let sa = Stats(a), let sb = Stats(b) else { return nil }
        let difference = sa.mean - sb.mean
        guard abs(difference) >= swc - 1e-9 else { return nil }
        let va = sa.sd * sa.sd / Double(a.count), vb = sb.sd * sb.sd / Double(b.count)
        let se = (va + vb).squareRoot()
        guard se > 0 else { return Result(difference: difference, clear: true) }
        let df = (va + vb) * (va + vb) / (va * va / Double(a.count - 1) + vb * vb / Double(b.count - 1))
        return Result(difference: difference, clear: abs(difference) > t80(df) * se)
    }

    /// One group of differences from the usual: the mean shift with an 80 % interval.
    static func shift(_ deltas: [Double], swc: Double, minimum: Int = minimumPerGroup) -> Result? {
        guard deltas.count >= minimum, let stats = Stats(deltas), abs(stats.mean) >= swc - 1e-9 else { return nil }
        let se = stats.sd / Double(deltas.count).squareRoot()
        guard se > 0 else { return Result(difference: stats.mean, clear: true) }
        return Result(difference: stats.mean, clear: abs(stats.mean) > t80(Double(deltas.count - 1)) * se)
    }

    /// The 0.90 quantile of Student's t: an 80 % two-sided interval.
    static func t80(_ df: Double) -> Double {
        let table: [(Double, Double)] = [(1, 3.078), (2, 1.886), (3, 1.638), (4, 1.533), (5, 1.476), (6, 1.440), (7, 1.415),
                                         (8, 1.397), (9, 1.383), (10, 1.372), (12, 1.356), (15, 1.341), (20, 1.325), (30, 1.310),
                                         (60, 1.296), (120, 1.289)]
        guard df > 1 else { return table[0].1 }
        for (lower, upper) in zip(table, table.dropFirst()) where df <= upper.0 {
            return lower.1 + (upper.1 - lower.1) * (df - lower.0) / (upper.0 - lower.0)
        }
        return 1.282
    }

    static func label(_ result: Result, language: AppLanguage) -> String {
        let r = L10n.readiness(language)
        return result.clear ? r.patternClear : r.patternHint
    }
}
