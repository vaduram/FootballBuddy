import Foundation

// Optional habit diary: neutral "in your data" comparisons with sample sizes, never advice or judgement.
// The answers stay on the device and in the player's own backups. docs/research/DAY_PLANNING.md section 4
// and docs/research/algorithms/READINESS.md section 3.9.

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
        /// The morning check-in total without its stress answer (4...20).
        case checkInWithoutStress
        /// Next-morning heart rate against the usual, in beats per minute (alcohol).
        case morningHeartRate
    }

    public var id: String { kind.rawValue }
    public var kind: Kind
    public var title: String
    public var metric: Metric
    /// Mornings with and without the habit, counted for the chosen metric.
    public var nightsWith: Int
    public var nightsWithout: Int
    /// `nil` until both groups have enough mornings.
    public var valueWith: Double?
    public var valueWithout: Double?
    public var text: String
    /// How sure the difference is, the last sentence of `text`; `nil` when it is clear or there are too few mornings.
    public var verdict: String? = nil
    /// Further outcomes: next-morning HRV and heart rate, the dose split, how the groups were chosen.
    public var lines: [String] = []
    /// The groups are mornings after a match: most of the evenings with alcohol follow one.
    public var afterMatch = false

    public var hasEnoughData: Bool { valueWith != nil && valueWithout != nil }
}

public enum HabitPatterns {
    public static let minimumNights = PatternTest.minimumPerGroup
    public static let windowDays = 90
    /// Check-in sleep quality closer than this reads as "no clear difference" (our choice).
    static let sameQuality = 0.3
    /// With at least this share of "with" mornings on weekends, only weekend mornings are compared.
    static let weekendShare = 0.7

    public static func all(wellness: [WellnessEntry], nights: [SleepNight], today: Date, calendar: Calendar,
                           language: AppLanguage = .current, matches: [PlayedMatch] = [], morningHRV: [DailyValue] = [],
                           restingHeartRate: [DailyValue] = [], morningHeartRate: [DailyValue] = []) -> [HabitPattern] {
        let day = calendar.startOfDay(for: today)
        let start = calendar.date(byAdding: .day, value: -windowDays, to: day) ?? day
        let context = ReadinessContext(matches: matches, wellness: wellness, calendar: calendar).ignoringMarks
        // Post-match mornings and ill days would mix the habit with match fatigue or illness. The alcohol pattern
        // compares the post-match mornings among themselves when most evenings with alcohol follow a match.
        let inWindow = wellness.filter {
            let day = calendar.storedDay($0.day)
            return day > start && day <= today && $0.ill != true
        }.sorted { calendar.storedDay($0.day) < calendar.storedDay($1.day) }
        let entries = inWindow.filter { context.daysAfterMatch(calendar.storedDay($0.day), calendar: calendar) != 1 }
        let afterMatch = inWindow.filter { context.daysAfterMatch(calendar.storedDay($0.day), calendar: calendar) == 1 }
        let outcomes = Outcomes(nights: nights, morningHRV: morningHRV, restingHeartRate: restingHeartRate,
                                morningHeartRate: morningHeartRate, wellness: wellness, context: context, today: today, calendar: calendar)
        return HabitPattern.Kind.allCases.map {
            pattern($0, entries: entries, afterMatch: afterMatch, outcomes: outcomes, calendar: calendar, language: language)
        }
    }

    /// `true` with the habit, `false` without, `nil` when the morning has no answer (or a middle stress score).
    static func group(_ kind: HabitPattern.Kind, _ entry: WellnessEntry) -> Bool? {
        switch kind {
        case .alcohol: entry.alcohol.map { $0 != .zero }
        case .lateCaffeine: entry.lateCaffeine
        case .outsideStress: entry.outsideStress.flatMap { $0 <= 2 ? true : $0 >= 4 ? false : nil }
        }
    }

    /// Next-morning values per day, each against the player's usual on that day.
    struct Outcomes {
        let sleepByDay: [Date: Double]
        let hrvPercent: [Date: Double]
        let heartRateDelta: [Date: Double]
        let hrvSWCPercent: Double

        init(nights: [SleepNight], morningHRV: [DailyValue], restingHeartRate: [DailyValue], morningHeartRate: [DailyValue],
             wellness: [WellnessEntry], context: ReadinessContext, today: Date, calendar: Calendar) {
            let r = ReadinessCalculator.self
            sleepByDay = Dictionary(nights.filter(\.countsAsNight).map { (calendar.storedDay($0.day), $0.hours) }, uniquingKeysWith: max)
            var hrv: [Date: Double] = [:]
            for value in morningHRV {
                let day = calendar.storedDay(value.day)
                if let usual = r.hrvBaseline(r.hrvWindows(day: day, values: morningHRV, context: context, calendar: calendar).baseline,
                                             calendar: calendar) {
                    hrv[day] = (value.value - usual.mean) * 100
                }
            }
            hrvPercent = hrv
            let todayBaseline = r.hrvBaseline(r.hrvWindows(day: calendar.startOfDay(for: today), values: morningHRV, context: context,
                                                           calendar: calendar).baseline, calendar: calendar)
            hrvSWCPercent = PatternTest.hrvSWC(baselineSD: todayBaseline?.sd) * 100
            let heart = morningHeartRate.isEmpty ? restingHeartRate : morningHeartRate
            var deltas: [Date: Double] = [:]
            for value in heart {
                let day = calendar.storedDay(value.day)
                let baseline = r.restingWindows(day: day, days: heart, context: context, calendar: calendar).baseline
                if baseline.count >= r.restingBaselineMin, let median = Stats.median(baseline) {
                    deltas[day] = value.value - median
                }
            }
            heartRateDelta = deltas
        }
    }

    /// More of the evenings with alcohol fall on mornings after a match than on the other mornings.
    static func mostlyAfterMatch(entries: [WellnessEntry], afterMatch: [WellnessEntry]) -> Bool {
        func drinks(_ list: [WellnessEntry]) -> Int { list.filter { group(.alcohol, $0) == true }.count }
        return drinks(afterMatch) > drinks(entries)
    }

    static func pattern(_ kind: HabitPattern.Kind, entries plain: [WellnessEntry], afterMatch matchMornings: [WellnessEntry] = [],
                        outcomes: Outcomes, calendar: Calendar, language: AppLanguage) -> HabitPattern {
        let s = L10n.plan(language)
        let r = L10n.readiness(language)
        // For a player who drinks mostly after matches the post-match mornings replace the other mornings, so the pattern is
        // still one comparison (PatternTest's list stays as it is). They replace them only once both groups are filled: 90
        // days of one match a week do not hold 8 and 8, and until then the other mornings stay the pattern, with a line that
        // says how many post-match mornings there are.
        let drinksAfterMatches = kind == .alcohol && mostlyAfterMatch(entries: plain, afterMatch: matchMornings)
        let matchWith = matchMornings.filter { group(.alcohol, $0) == true }.count
        let matchWithout = matchMornings.filter { group(.alcohol, $0) == false }.count
        let afterMatch = drinksAfterMatches && matchWith >= minimumNights && matchWithout >= minimumNights
        let entries = afterMatch ? matchMornings : plain
        let lead = afterMatch ? [r.habitAfterMatchOnly]
            : drinksAfterMatches ? [r.habitNeedMoreAfterMatch(matchWith, matchWithout, minimumNights)] : []
        let (title, condWith, condWithout) = switch kind {
        case .alcohol: (s.habitTitleAlcohol, afterMatch ? r.condAlcoholAfterMatch : s.condAlcohol,
                        afterMatch ? r.condNoAlcoholAfterMatch : s.condNoAlcohol)
        case .lateCaffeine: (r.caffeineTitle, s.condCaffeine, s.condNoCaffeine)
        case .outsideStress: (s.habitTitleStress, s.condStressHigh, s.condStressLow)
        }
        var answered = entries.compactMap { entry in Self.group(kind, entry).map { (entry: entry, with: $0) } }
        var lines = lead
        let withMornings = answered.filter(\.with)
        let weekendWith = withMornings.filter { calendar.isDateInWeekend(Days.noon($0.entry.day)) }.count
        let weekendWithout = answered.filter { !$0.with && calendar.isDateInWeekend(Days.noon($0.entry.day)) }.count
        if !afterMatch, !withMornings.isEmpty, Double(weekendWith) / Double(withMornings.count) >= weekendShare,
           weekendWithout >= minimumNights {
            answered = answered.filter { calendar.isDateInWeekend(Days.noon($0.entry.day)) }
            lines.append(r.habitWeekendOnly)
        }
        let with = answered.filter(\.with).map(\.entry)
        let without = answered.filter { !$0.with }.map(\.entry)
        func day(_ e: WellnessEntry) -> Date { calendar.storedDay(e.day) }

        let metric: HabitPattern.Metric
        let valuesWith: [Double], valuesWithout: [Double]
        // Alcohol is judged on the next morning's heart rate, the signal it moves most (READINESS.md 3.9); sleep length
        // only where there are too few heart-rate mornings.
        let heartWith = kind == .alcohol ? with.compactMap { outcomes.heartRateDelta[day($0)] } : []
        let heartWithout = kind == .alcohol ? without.compactMap { outcomes.heartRateDelta[day($0)] } : []
        if kind == .outsideStress {
            metric = .checkInWithoutStress
            valuesWith = with.map { Double($0.total - $0.stress) }
            valuesWithout = without.map { Double($0.total - $0.stress) }
        } else if heartWith.count >= minimumNights, heartWithout.count >= minimumNights {
            metric = .morningHeartRate
            valuesWith = heartWith
            valuesWithout = heartWithout
        } else {
            let hoursWith = with.compactMap { outcomes.sleepByDay[day($0)] }
            let hoursWithout = without.compactMap { outcomes.sleepByDay[day($0)] }
            let useHours = hoursWith.count >= minimumNights && hoursWithout.count >= minimumNights
            metric = useHours ? .sleepHours : .sleepQuality
            valuesWith = useHours ? hoursWith : with.map { Double($0.sleepQuality) }
            valuesWithout = useHours ? hoursWithout : without.map { Double($0.sleepQuality) }
        }
        let median = metric == .sleepHours
        guard valuesWith.count >= minimumNights, valuesWithout.count >= minimumNights,
              let valueWith = median ? Stats.median(valuesWith) : Stats(valuesWith)?.mean,
              let valueWithout = median ? Stats.median(valuesWithout) : Stats(valuesWithout)?.mean else {
            let missing = afterMatch ? r.habitNeedMoreAfterMatch : r.habitNeedMore
            return HabitPattern(kind: kind, title: title, metric: metric, nightsWith: valuesWith.count, nightsWithout: valuesWithout.count,
                                valueWith: nil, valueWithout: nil, text: missing(valuesWith.count, valuesWithout.count, minimumNights),
                                lines: lead, afterMatch: afterMatch)
        }

        if metric == .morningHeartRate {
            let higher = valueWith - valueWithout
            let sure = verdict(abs(higher) >= PatternTest.restingSWC - 1e-9
                          ? PatternTest.compare(.habitNextHeartRate, valuesWith, valuesWithout, swc: 0) : nil, language: language)
            let text = r.habitHeartRate(condWith, Int(higher.rounded()), valuesWith.count, valuesWithout.count) + sure
            lines += alcoholLines(condWith, with: with, without: without, outcomes: outcomes, calendar: calendar, language: language,
                                  sleepIsHeadline: false)
            return HabitPattern(kind: kind, title: title, metric: metric, nightsWith: valuesWith.count, nightsWithout: valuesWithout.count,
                                valueWith: valueWith, valueWithout: valueWithout, text: text, verdict: shown(sure), lines: lines,
                                afterMatch: afterMatch)
        }

        // The heart-rate headline returned above; its cases below only keep the switches complete.
        func format(_ value: Double) -> String {
            switch metric {
            case .sleepHours: ReadinessCalculator.hoursText(value, language: language)
            case .sleepQuality: s.ofFive(Format.number(value, digits: 1, language: language))
            case .checkInWithoutStress, .morningHeartRate: Format.number(value, digits: 1, language: language) + "/20"
            }
        }
        let swc = switch metric {
        case .sleepHours: PatternTest.sleepSWCHours
        case .sleepQuality: sameQuality
        case .checkInWithoutStress, .morningHeartRate: PatternTest.checkInSWC
        }
        let label = switch metric {
        case .sleepHours: s.metricSleep
        case .sleepQuality: s.metricSleepQuality
        case .checkInWithoutStress, .morningHeartRate: r.metricCheckInWithoutStress
        }
        let groupText: @Sendable (String, String, Int) -> String = metric == .checkInWithoutStress ? r.habitGroupMornings : s.habitGroup
        let line = s.habitLine(label, groupText(condWith, format(valueWith), valuesWith.count),
                               groupText(condWithout, format(valueWithout), valuesWithout.count))
        let sure = verdict(abs(valueWith - valueWithout) >= swc - 1e-9 ? PatternTest.compare(metric == .checkInWithoutStress ? .habitCheckIn : .habitSleep, valuesWith, valuesWithout, swc: 0) : nil,
                        language: language)

        if kind == .alcohol {
            lines += alcoholLines(condWith, with: with, without: without, outcomes: outcomes, calendar: calendar, language: language,
                                  sleepIsHeadline: metric == .sleepHours)
        } else if kind == .outsideStress {
            lines += heartLines(condWith, with: with, without: without, outcomes: outcomes, calendar: calendar, language: language,
                                heartRate: false)
        }
        return HabitPattern(kind: kind, title: title, metric: metric, nightsWith: valuesWith.count, nightsWithout: valuesWithout.count,
                            valueWith: valueWith, valueWithout: valueWithout, text: line + sure, verdict: shown(sure), lines: lines,
                            afterMatch: afterMatch)
    }

    /// The lines under the alcohol headline: next-morning HRV (and heart rate when sleep is the headline), the dose split and
    /// the context. Numbers only: the headline is the one test of the pattern (PatternTest), so these carry no verdict.
    static func alcoholLines(_ condition: String, with: [WellnessEntry], without: [WellnessEntry], outcomes: Outcomes,
                             calendar: Calendar, language: AppLanguage, sleepIsHeadline: Bool) -> [String] {
        let s = L10n.plan(language)
        let r = L10n.readiness(language)
        func day(_ e: WellnessEntry) -> Date { calendar.storedDay(e.day) }
        var lines = heartLines(condition, with: with, without: without, outcomes: outcomes, calendar: calendar, language: language,
                               heartRate: sleepIsHeadline, verdicts: false)
        let light = with.filter { $0.alcohol == .oneOrTwo }, heavy = with.filter { $0.alcohol == .threeOrMore }
        let lightHours = light.compactMap { outcomes.sleepByDay[day($0)] }, heavyHours = heavy.compactMap { outcomes.sleepByDay[day($0)] }
        if lightHours.count >= minimumNights, heavyHours.count >= minimumNights,
           let a = Stats.median(lightHours), let b = Stats.median(heavyHours) {
            lines.append(s.habitLine(s.metricSleep,
                                     s.habitGroup(r.condOneOrTwo, ReadinessCalculator.hoursText(a, language: language), lightHours.count),
                                     s.habitGroup(r.condThreeOrMore, ReadinessCalculator.hoursText(b, language: language), heavyHours.count)))
            if heavy.count >= minimumNights {
                lines += heartLines(r.condThreeOrMore, with: heavy, without: without, outcomes: outcomes, calendar: calendar,
                                    language: language, verdicts: false)
            }
        }
        if sleepIsHeadline { lines.append(r.habitAlcoholSleepWeak) }
        lines.append(r.habitContextAlcohol)
        return lines
    }

    /// Next-morning HRV (% of the usual) and heart rate (bpm above the usual) with against without.
    static func heartLines(_ condition: String, with: [WellnessEntry], without: [WellnessEntry], outcomes: Outcomes,
                           calendar: Calendar, language: AppLanguage, heartRate: Bool = true, verdicts: Bool = true) -> [String] {
        let r = L10n.readiness(language)
        func values(_ entries: [WellnessEntry], _ table: [Date: Double]) -> [Double] {
            entries.compactMap { table[calendar.storedDay($0.day)] }
        }
        var lines: [String] = []
        let hrvWith = values(with, outcomes.hrvPercent), hrvWithout = values(without, outcomes.hrvPercent)
        if hrvWith.count >= minimumNights, hrvWithout.count >= minimumNights,
           let a = Stats(hrvWith)?.mean, let b = Stats(hrvWithout)?.mean {
            let lower = b - a
            lines.append(r.habitHRV(condition, Int(lower.rounded()), hrvWith.count, hrvWithout.count)
                         + (verdicts ? verdict(abs(lower) >= outcomes.hrvSWCPercent - 1e-9
                                               ? PatternTest.compare(.habitNextHRV, hrvWithout, hrvWith, swc: 0) : nil, language: language) : ""))
        }
        let hrWith = values(with, outcomes.heartRateDelta), hrWithout = values(without, outcomes.heartRateDelta)
        if heartRate, hrWith.count >= minimumNights, hrWithout.count >= minimumNights,
           let a = Stats(hrWith)?.mean, let b = Stats(hrWithout)?.mean {
            let higher = a - b
            lines.append(r.habitHeartRate(condition, Int(higher.rounded()), hrWith.count, hrWithout.count)
                         + (verdicts ? verdict(abs(higher) >= PatternTest.restingSWC - 1e-9
                                               ? PatternTest.compare(.habitNextHeartRate, hrWith, hrWithout, swc: 0) : nil, language: language) : ""))
        }
        return lines
    }

    private static func shown(_ verdict: String) -> String? {
        verdict.isEmpty ? nil : verdict.trimmingCharacters(in: .whitespaces)
    }

    /// Nothing when the difference is clear, "a hint" when it is large enough but uncertain,
    /// "no clear difference" when it is smaller than the signal's smallest worthwhile change.
    private static func verdict(_ result: PatternTest.Result?, language: AppLanguage) -> String {
        guard let result else { return " " + L10n.plan(language).habitSame }
        return result.clear ? "" : " " + L10n.readiness(language).patternHint
    }
}
