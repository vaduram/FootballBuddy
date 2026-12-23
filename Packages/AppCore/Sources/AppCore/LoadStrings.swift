import Foundation

extension L10n {
    /// Text for the load channels, hard days and leftover fatigue in the current language.
    public static var load: LoadStrings { load(.current) }

    public static func load(_ language: AppLanguage) -> LoadStrings {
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

/// Every text the load channels (LoadChannels.swift), leftover fatigue and hard days write; a separate
/// table so this work stays in its own files. Adding a field forces every language to fill it in.
public struct LoadStrings: Sendable {
    // Day suggestion: rest-day rule
    /// Hard days in a row, the days ("Sat match, Sun, Mon").
    public let reasonStreakLight: @Sendable (Int, String) -> String
    public let reasonStreakRecovery: @Sendable (Int, String) -> String
    /// Leftover fatigue in % of the morning after a typical match.
    public let reasonFatigueLight: @Sendable (Int) -> String
    public let reasonFatigueRecovery: @Sendable (Int) -> String
    /// Same, when high-speed running and accelerations are the larger part.
    public let reasonLegsLight: @Sendable (Int) -> String
    public let reasonLegsRecovery: @Sendable (Int) -> String
    public let reasonCoping: String
    public let reasonSignOff: String
    public let reasonMatchAfterStreak: @Sendable (Int) -> String

    // Day suggestion: schedule base
    /// Minutes played in yesterday's match.
    public let reasonTopUp: @Sendable (Int) -> String
    public let reasonTeamAfterMatch: String
    public let reasonTeamHardDay: String
    public let reasonTeamNormalDay: String
    public let reasonFreeDay: String
    public let reasonNoPlanKnown: String
    public let reasonUsualHardWeekday: String
    /// Days to the match, " (vs FK Dubina)" or empty.
    public let reasonMatchInDaysPlain: @Sendable (Int, String) -> String
    /// Lowest and highest effort for the player at today's team training.
    public let reasonTeamOwnEffort: @Sendable (Int, Int) -> String
    public let reasonTeamRecovery: String
    /// Short weekday names, Sunday first.
    public let weekdays: [String]
    public let dayWithMatch: @Sendable (String) -> String

    // Target load
    public let hardMinutesRange: @Sendable (Int, Int) -> String
    public let hardMinutesMax: @Sendable (Int) -> String
    public let hardMinutesBursts: @Sendable (Int) -> String
    public let hardMinutesNone: String
    /// Match equivalents as text ("0.3", "0,3").
    public let highSpeedRange: @Sendable (String, String) -> String
    public let highSpeedMax: @Sendable (String) -> String
    /// Projected week, the usual week.
    public let budgetLowered: @Sendable (Int, Int) -> String
    public let fatigueLowered: String

    // Two ledgers
    public let hardDaysTitle: String
    public let hardDaysWeek: @Sendable (Int) -> String
    /// The usual count as text ("2", "2.5").
    public let hardDaysUsual: @Sendable (String) -> String
    public let hardDaysStreak: @Sendable (Int) -> String
    public let ledgerNote: String
    public let noHardDays: String
    /// This week's hard days, the usual as text; the load of the last 7 days is not well above usual.
    public let manyHardDays: @Sendable (Int, String) -> String
    /// Same, with the load of the last 7 days well above usual too.
    public let manyHardDaysLoadHigh: @Sendable (Int, String) -> String
    /// Same, without a usual load week to compare with.
    public let manyHardDaysPlain: @Sendable (Int, String) -> String
    public let freshnessLine: @Sendable (Int) -> String
    public let freshnessLow: String
    public let freshnessTypical: String
    public let freshnessPersonal: @Sendable (Int) -> String

    // One session
    /// Load, effort, minutes.
    public let sessionRated: @Sendable (Int, Int, Int) -> String
    public let sessionFromHeartRate: @Sendable (Int) -> String
    /// Same, for a recording made with the wrist sensor: the load is called approximate.
    public let sessionFromHeartRateApprox: @Sendable (Int) -> String
    public let sessionFromDuration: @Sendable (Int) -> String
    /// Hard minutes, their share of the heart-rate load in %.
    public let sessionHardMinutes: @Sendable (Int, Int) -> String
    public let sessionNoHardMinutes: String
    /// Match equivalents as text.
    public let sessionHighSpeed: @Sendable (String) -> String
    public let sessionHighSpeedTypical: @Sendable (String) -> String
    /// The heart-rate load of a wrist recording is approximate.
    public let sensorOptical: String
    /// Why: an error in heart rate grows in the load (Parak 2021), and the effort rating stays the main channel.
    public let sensorOpticalWhy: String
    public let restingAssumed: String

    // Metric explanations added by this work, with the player's hard-day limits
    public let metrics: @Sendable (StreakLimits) -> [MetricExplanation]
    /// Appended to the day suggestion's "how it works": the light and the recovery limit of hard days in a row.
    public let dayAdviceAddendum: @Sendable (Int, Int) -> String

    // Extras in the week plan
    public let extrasRestDay: String
    public let extrasNoHard: String
}

/// Formatting shared by the load texts.
enum LoadText {
    static func decimal(_ value: Double, digits: Int = 1, language: AppLanguage) -> String {
        Format.number(value, digits: digits, language: language)
    }

    /// "Sat match, Sun, Mon" for the days of a streak.
    static func days(_ days: [HardDay], calendar: Calendar, language: AppLanguage) -> String {
        let l = L10n.load(language)
        return days.map { day in
            let name = l.weekdays[(calendar.component(.weekday, from: day.day) + 6) % 7]
            return day.reason == .match ? l.dayWithMatch(name) : name
        }.joined(separator: ", ")
    }

    /// Hours for the share left to halve after a session of that time constant.
    static func halfLifeHours(_ tau: Double) -> Int {
        Int((tau * log(2) * 24).rounded())
    }
}

extension SessionLoad {
    /// What the session detail shows under the load: how the load was found, the hard minutes and
    /// the high-speed running against the typical match.
    public func lines(calibration: LoadCalibration, language: AppLanguage = .current) -> [String] {
        let l = L10n.load(language)
        var lines: [String] = []
        switch source {
        case .rated, .estimatedEffort:
            if let effort { lines.append(l.sessionRated(Int(load.rounded()), effort, Int(activeMinutes.rounded()))) }
        case .heartRate:
            let rounded = Int((load / 10).rounded()) * 10
            lines.append(heartRate?.sensor == .optical ? l.sessionFromHeartRateApprox(rounded) : l.sessionFromHeartRate(rounded))
        case .duration:
            lines.append(l.sessionFromDuration(Int((load / 10).rounded()) * 10))
        }
        if let heartRate {
            let hard = Int(heartRate.hardMinutes.rounded())
            lines.append(hard > 0 ? l.sessionHardMinutes(hard, Int((heartRate.hardShare * 100).rounded())) : l.sessionNoHardMinutes)
            if heartRate.sensor == .optical {
                lines.append(l.sensorOptical)
                lines.append(HeartRateTrustStrings.strings(language).whyTitle + " " + l.sensorOpticalWhy)
            }
            if calibration.restingIsDefault { lines.append(l.restingAssumed) }
        }
        if let share = highSpeedShare {
            let text = LoadText.decimal(share, language: language)
            lines.append(calibration.match.highSpeedMatches >= MatchReference.minimumMatches
                ? l.sessionHighSpeed(text) : l.sessionHighSpeedTypical(text))
        }
        return lines
    }
}

extension TrainingMemory {
    /// The intensity ledger next to the weekly load: hard days, the streak, leftover fatigue. `load` is the load card's
    /// trend, so the many-hard-days line says what the load does instead of assuming it looks normal.
    public func ledgerLines(load: LoadTrend? = nil, language: AppLanguage = .current) -> [String] {
        let l = L10n.load(language)
        let count = l.hardDaysWeek(hardDays.lastSevenDays)
        var lines = [hardDays.usualPerWeek == nil ? count : count + " · " + l.hardDaysUsual(usualText(language))]
        if hardDays.streak >= 2 { lines.append(l.hardDaysStreak(hardDays.streak)) }
        if let usual = hardDays.usualPerWeek, Double(hardDays.lastSevenDays) >= usual + 2 {
            let text = load?.isWellAbove == true ? l.manyHardDaysLoadHigh : load?.ratio == nil ? l.manyHardDaysPlain : l.manyHardDays
            lines.append(text(hardDays.lastSevenDays, usualText(language)))
        } else if hardDays.lastSevenDays == 0 && !loads.isEmpty {
            lines.append(l.noHardDays)
        }
        lines.append(fatigue.level == .none && fatigue.index < 0.5 ? l.freshnessLow : l.freshnessLine(fatigue.percent))
        return lines
    }

    /// Where the fatigue parameters come from.
    public func fatigueBasis(language: AppLanguage = .current) -> String {
        let l = L10n.load(language)
        if case .personal(let checkIns) = fatigue.parameters.basis { return l.freshnessPersonal(checkIns) }
        return l.freshnessTypical
    }

    func usualText(_ language: AppLanguage) -> String {
        guard let usual = hardDays.usualPerWeek else { return "" }
        return usual == usual.rounded() ? "\(Int(usual))" : LoadText.decimal(usual, language: language)
    }
}
