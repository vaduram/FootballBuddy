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
    public let partial: String
    public let vift: @Sendable (String) -> String
    public let viftNote: String
    public let sentToPhone: String

    // Trend
    /// Speed, earlier bpm, later bpm, the period between.
    public let trendLine: @Sendable (String, Int, Int, String) -> String
    public let trendFitter: String
    public let trendWithin: String
    public let trendLessFit: String
    public let trendConditions: String
    public let trendNeedsMore: String
    /// Days between two tests: "10 days", "6 weeks".
    public let period: @Sendable (Int) -> String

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

    public func trendVerdict(_ verdict: FitnessTrendVerdict) -> String {
        switch verdict {
        case .fitter: trendFitter
        case .withinNoise: trendWithin
        case .lessFit: trendLessFit
        }
    }

    /// "Heart rate at 12 km/h: 168 → 163 bpm in 6 weeks." plus what it means.
    public func trend(_ comparison: FitnessTestComparison, language: AppLanguage) -> String {
        var text = trendLine(Self.kmh(comparison.speedKmh, language: language), Int(comparison.earlierBpm.rounded()),
                             Int(comparison.laterBpm.rounded()), period(comparison.days)) + " " + trendVerdict(comparison.verdict)
        if comparison.conditionsDiffer { text += " " + trendConditions }
        if comparison.sourcesDiffer { text += " " + trendSources }
        return text
    }
}
