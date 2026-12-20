import Foundation

extension L10n {
    /// Text for the fitness tests and literature context in the current language.
    public static var fitness: FitnessStrings { fitness(.current) }

    public static func fitness(_ language: AppLanguage) -> FitnessStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

/// Every text of the fitness tests (watch and phone) and the literature context; a separate
/// table so this work stays in its own files. Adding a field forces every language to fill it in.
public struct FitnessStrings: Sendable {
    // Names
    public let title: String
    public let submaxName: String
    public let submaxSubtitle: String
    public let iftName: String
    public let iftSubtitle: String

    // Before the start
    public let submaxSteps: [String]
    public let iftSteps: [String]
    public let iftSafety: String
    public let start: String
    public let stop: String
    public let done: String
    public let endQuestion: String
    public let endAndSave: String
    public let discard: String

    // Live: submaximal run
    public let stageOf: @Sendable (Int, Int) -> String
    /// A formatted speed such as "11 km/h".
    public let target: @Sendable (String) -> String
    public let paceSlow: String
    public let paceFast: String
    public let paceOK: String
    public let paceNoGPS: String
    public let measuring: String
    public let restStill: String
    public let next: @Sendable (String) -> String
    public let recoveryStill: String

    // Live: 30-15 IFT
    /// Stage number, formatted speed.
    public let iftStage: @Sendable (Int, String) -> String
    public let iftRun: String
    public let iftWalk: String
    public let iftEnterStage: String

    // 30-15 IFT course and automatic end
    public let courseTitle: String
    public let coursePenaltyArea: String
    public let courseTape: String
    public let courseZones: String
    public let autoEndRule: String
    public let courseCheck: String
    public let courseAtFirst: String
    public let courseAtFar: String
    public let courseHere: String
    /// Metres measured, ± metres.
    public let courseMeasured: @Sendable (Int, Int) -> String
    public let courseOK: String
    public let courseTooShort: String
    public let courseTooLong: String
    public let courseWeakGPS: String
    /// Stage number, formatted speed.
    public let autoEndQuestion: @Sendable (Int, String) -> String
    public let autoEndReason: String
    public let save: String
    public let change: String
    /// Z14: takes an automatic end of the IFT back.
    public let stillRunning: String
    public let doubleTapHint: String

    // Heart-rate source
    public let sourceStrap: String
    public let sourceWatch: String
    public let trendSources: String

    // Result
    public let heartRateAt: @Sendable (String) -> String
    /// The speed actually run.
    public let offPace: @Sendable (String) -> String
    public let noHeartRate: String
    public let recoveryDrop: @Sendable (Int) -> String
    public let recoveryInfo: String
    public let partial: String
    public let vift: @Sendable (String) -> String
    public let viftNote: String
    public let sentToPhone: String
    /// A formatted speed such as "11 km/h".
    public let correctedAt: @Sendable (String) -> String
    public let lessPreciseShort: String

    // Trend
    /// Speed, earlier bpm, later bpm, the period between.
    public let trendLine: @Sendable (String, Int, Int, String) -> String
    /// The size of the change, such as "4.6 %".
    public let trendFitter: @Sendable (String) -> String
    public let trendProbablyFitter: @Sendable (String) -> String
    public let trendWithin: @Sendable (String) -> String
    public let trendProbablyLessFit: @Sendable (String) -> String
    public let trendLessFit: @Sendable (String) -> String
    /// Tests compared.
    public let trendBasisStrap: @Sendable (Int) -> String
    public let trendBasisWatch: @Sendable (Int) -> String
    public let trendLessPrecise: String
    public let trendConditions: String
    public let trendNeedsMore: String
    /// Days between two tests: "10 days", "6 weeks".
    public let period: @Sendable (Int) -> String

    // 30-15 IFT as the capacity, with its own trend
    public let capacityTitle: String
    /// Stages, formatted speed difference, the period since the previous test.
    public let viftFaster: @Sendable (Int, String, String) -> String
    public let viftSlower: @Sendable (Int, String, String) -> String
    public let viftSame: @Sendable (String) -> String
    public let viftNeedsMore: String
    public let viftEmpty: String
    public let viftChangeNote: String
    /// The staged reading of the change (see `IFTGrade`); the first test is a trial run and judges nothing.
    public let viftWithinError: String
    public let viftLikelyChange: String
    public let viftClearChange: String
    public let viftFamiliarisation: String
    public let viftFirstTest: String

    // Heart rate at speed from steady runs in ordinary sessions
    public let steadyTitle: String
    public let steadyExplain: String
    public let steadyNeedsMore: String
    /// Speed, recent bpm, earlier bpm, runs counted.
    public let steadyTrend: @Sendable (String, Int, Int, Int) -> String
    public let steadyLower: String
    public let steadyHigher: String
    /// The change that would count, bpm.
    public let steadySame: @Sendable (Int) -> String
    public let steadyWatchSensor: String

    // Conditions and explanations
    public let morning: String
    public let afternoon: String
    public let evening: String
    public let temperature: String
    public let notNoted: String
    public let conditionsHint: String
    public let explanation: String
    public let sources: String
    public let empty: String
    public let latest: String
    public let history: String

    // Literature context
    public let benchmarkTitle: String
    public let positionPlural: @Sendable (PlayingPosition) -> String
    /// The player's m/min, position, published low and high.
    public let benchmarkMatchLine: @Sendable (Int, String, Int, Int) -> String
    /// The player's m/min, matches counted, position, published low and high.
    public let benchmarkSeasonLine: @Sendable (Int, Int, String, Int, Int) -> String
    /// Citation, sample.
    public let benchmarkSource: @Sendable (String, String) -> String
}

extension FitnessStrings {
    /// "10 km/h", "10.5 km/h" (decimal comma where the language writes one).
    public static func kmh(_ value: Double, language: AppLanguage = .current) -> String {
        let rounded = (value * 10).rounded() / 10
        let digits = rounded == rounded.rounded() ? 0 : 1
        return Format.number(rounded, digits: digits, language: language) + " km/h"
    }

    public func timeOfDay(hour: Int) -> String {
        switch hour {
        case 4..<12: morning
        case 12..<17: afternoon
        default: evening
        }
    }

    /// "4.6 %", "4,6 %".
    public static func percent(_ value: Double, language: AppLanguage = .current) -> String {
        Format.number(abs(value), digits: 1, language: language) + " %"
    }

    public func trendVerdict(_ verdict: FitnessTrendVerdict, percent: String) -> String {
        switch verdict {
        case .fitter: trendFitter(percent)
        case .probablyFitter: trendProbablyFitter(percent)
        case .noClearChange: trendWithin(percent)
        case .probablyLessFit: trendProbablyLessFit(percent)
        case .lessFit: trendLessFit(percent)
        }
    }

    /// "Heart rate at 11 km/h: 158 → 151 bpm in 6 weeks." plus what it means.
    public func trend(_ comparison: FitnessTestComparison, language: AppLanguage) -> String {
        let shown = Self.shownChange(comparison.changePercent, verdict: comparison.verdict)
        return trendLine(Self.kmh(comparison.speedKmh, language: language), Int(comparison.earlierBpm.rounded()),
                         Int(comparison.laterBpm.rounded()), period(comparison.days))
            + " " + trendVerdict(comparison.verdict, percent: Self.percent(shown, language: language))
    }

    /// The size of the change to one decimal, kept on the verdict's side of its thresholds: the
    /// explanation says a change counts from 4.5 % and 3–4.5 % is probable, so a change of 4.46 %
    /// reads "4.4 %" beside "probably", not "4.5 %".
    static func shownChange(_ change: Double, verdict: FitnessTrendVerdict) -> Double {
        let shown = (abs(change) * 10).rounded() / 10
        switch verdict {
        case .fitter, .lessFit: return max(shown, FitnessTestTrend.changePercent)
        case .probablyFitter, .probablyLessFit:
            return min(max(shown, FitnessTestTrend.probablePercent), FitnessTestTrend.changePercent - 0.1)
        case .noClearChange: return min(shown, FitnessTestTrend.probablePercent - 0.1)
        }
    }

    /// What the trend rests on and what to read with care.
    public func trendNotes(_ comparison: FitnessTestComparison) -> [String] {
        var notes = [comparison.source == .strap ? trendBasisStrap(comparison.tests) : trendBasisWatch(comparison.tests)]
        if comparison.lessPrecise { notes.append(trendLessPrecise) }
        if comparison.conditionsDiffer { notes.append(trendConditions) }
        if comparison.otherSourceTests > 0 { notes.append(trendSources) }
        return notes
    }

    /// "1 stage higher than the previous test 6 weeks earlier: 0.5 km/h faster."
    public func viftChange(_ comparison: IFTComparison, language: AppLanguage) -> String {
        let stages = abs(comparison.stageChange)
        let speed = Self.kmh(abs(comparison.kmhChange), language: language)
        if comparison.stageChange > 0 { return viftFaster(stages, speed, period(comparison.days)) }
        if comparison.stageChange < 0 { return viftSlower(stages, speed, period(comparison.days)) }
        return viftSame(period(comparison.days))
    }

    /// The change in stages read against the test's typical error; the trial-run sentence while the earlier test is the first.
    public func viftVerdict(_ comparison: IFTComparison) -> String {
        switch comparison.grade {
        case .withinError: viftWithinError
        case .likely: viftLikelyChange
        case .clear: viftClearChange
        case nil: viftFamiliarisation
        }
    }

    /// The steady-run trend in words: the values, then whether the change is beyond the player's own noise.
    public func steadyTrendText(_ trend: HeartRateAtSpeed, language: AppLanguage) -> String? {
        guard let direction = trend.direction, let recent = trend.recentMean, let previous = trend.previousMean else { return nil }
        let line = steadyTrend(Self.kmh(trend.referenceKmh, language: language), Int(recent.rounded()), Int(previous.rounded()),
                               trend.recentCount + trend.previousCount)
        switch direction {
        case .falling: return line + " " + steadyLower
        case .rising: return line + " " + steadyHigher
        // Rounded up, so the two rounded means it sits beside never differ by more than it.
        case .steady: return line + " " + steadySame(Int((trend.thresholdBpm ?? 0).rounded(.up)))
        }
    }
}
