import Foundation

// Optional habit diary: neutral "in your data" comparisons with sample sizes, never advice or judgement.
// The answers stay on the device and in the player's own backups. docs/research/DAY_PLANNING.md section 4.

public enum AlcoholAmount: String, Codable, Sendable, CaseIterable {
    case zero
    case oneOrTwo
    case threeOrMore
}

public struct HabitPattern: Sendable, Equatable, Identifiable {
    public enum Kind: String, Sendable, CaseIterable {
        case alcohol, lateCaffeine, outsideStress
    }

    public enum Metric: Sendable, Equatable {
        /// Typical hours asleep from the watch.
        case sleepHours
        /// Average check-in sleep quality (1...5), when the watch has too few nights.
        case sleepQuality
    }

    public var id: String { kind.rawValue }
    public var kind: Kind
    public var title: String
    public var metric: Metric
    /// Nights with and without the habit, counted for the chosen metric.
    public var nightsWith: Int
    public var nightsWithout: Int
    /// `nil` until both groups have enough nights.
    public var valueWith: Double?
    public var valueWithout: Double?
    public var text: String

    public var hasEnoughData: Bool { valueWith != nil && valueWithout != nil }
}

public enum HabitPatterns {
    public static let minimumNights = 4
    public static let windowDays = 90
    /// Differences smaller than these read as "no clear difference".
    static let sameSleepHours = 0.25
    static let sameQuality = 0.3

    public static func all(wellness: [WellnessEntry], nights: [SleepNight], today: Date, calendar: Calendar,
                           language: AppLanguage = .current) -> [HabitPattern] {
        let day = calendar.startOfDay(for: today)
        let start = calendar.date(byAdding: .day, value: -windowDays, to: day) ?? day
        let entries = wellness.filter { $0.day > start && $0.day <= today }
        return HabitPattern.Kind.allCases.map { pattern($0, entries: entries, nights: nights, calendar: calendar, language: language) }
    }

    /// `true` with the habit, `false` without, `nil` when the morning has no answer (or a middle stress score).
    static func group(_ kind: HabitPattern.Kind, _ entry: WellnessEntry) -> Bool? {
        switch kind {
        case .alcohol: entry.alcohol.map { $0 != .zero }
        case .lateCaffeine: entry.lateCaffeine
        case .outsideStress: entry.outsideStress.flatMap { $0 <= 2 ? true : $0 >= 4 ? false : nil }
        }
    }

    static func pattern(_ kind: HabitPattern.Kind, entries: [WellnessEntry], nights: [SleepNight], calendar: Calendar,
                        language: AppLanguage) -> HabitPattern {
        let s = L10n.plan(language)
        let (title, condWith, condWithout) = switch kind {
        case .alcohol: (s.habitTitleAlcohol, s.condAlcohol, s.condNoAlcohol)
        case .lateCaffeine: (s.habitTitleCaffeine, s.condCaffeine, s.condNoCaffeine)
        case .outsideStress: (s.habitTitleStress, s.condStressHigh, s.condStressLow)
        }
        let answered = entries.compactMap { entry in group(kind, entry).map { (entry, $0) } }
        // The night that ended on the morning of the check-in follows the evening the question asks about.
        let sleepByDay = Dictionary(nights.map { (calendar.startOfDay(for: $0.day), $0.hours) }, uniquingKeysWith: max)
        let hoursWith = answered.filter { $0.1 }.compactMap { sleepByDay[calendar.startOfDay(for: $0.0.day)] }
        let hoursWithout = answered.filter { !$0.1 }.compactMap { sleepByDay[calendar.startOfDay(for: $0.0.day)] }
        let qualityWith = answered.filter { $0.1 }.map { Double($0.0.sleepQuality) }
        let qualityWithout = answered.filter { !$0.1 }.map { Double($0.0.sleepQuality) }

        let useHours = hoursWith.count >= minimumNights && hoursWithout.count >= minimumNights
        let metric: HabitPattern.Metric = useHours ? .sleepHours : .sleepQuality
        let with = useHours ? hoursWith : qualityWith
        let without = useHours ? hoursWithout : qualityWithout
        guard with.count >= minimumNights, without.count >= minimumNights,
              let valueWith = useHours ? Stats.median(with) : Stats(with)?.mean,
              let valueWithout = useHours ? Stats.median(without) : Stats(without)?.mean else {
            return HabitPattern(kind: kind, title: title, metric: metric, nightsWith: with.count, nightsWithout: without.count,
                                valueWith: nil, valueWithout: nil, text: s.habitNeedMore(with.count, without.count))
        }

        func format(_ value: Double) -> String {
            useHours ? ReadinessCalculator.hoursText(value, language: language)
                : s.ofFive(Format.number(value, digits: 1, language: language))
        }
        var text = s.habitLine(useHours ? s.metricSleep : s.metricSleepQuality,
                               s.habitGroup(condWith, format(valueWith), with.count),
                               s.habitGroup(condWithout, format(valueWithout), without.count))
        if abs(valueWith - valueWithout) < (useHours ? sameSleepHours : sameQuality) {
            text += " " + s.habitSame
        }
        return HabitPattern(kind: kind, title: title, metric: metric, nightsWith: with.count, nightsWithout: without.count,
                            valueWith: valueWith, valueWithout: valueWithout, text: text)
    }
}
