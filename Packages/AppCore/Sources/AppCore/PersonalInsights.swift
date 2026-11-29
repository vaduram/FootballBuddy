import Foundation

// Personal reading of each metric from the player's own history: what today's numbers mean for
// them, what to watch, what to improve and which patterns their data shows. Same baselines as
// ReadinessCalculator; describes, never predicts injuries (docs/research/SPORTS_SCIENCE.md 3.4, 9.1).

public enum InsightTone: String, Sendable, Hashable {
    case good, neutral, caution, learning
}

public struct InsightNumber: Sendable, Hashable, Identifiable {
    public var id: String
    public var label: String
    public var value: String
    public var usual: String?
    public var tone: InsightTone

    public init(id: String, label: String, value: String, usual: String? = nil, tone: InsightTone = .neutral) {
        self.id = id
        self.label = label
        self.value = value
        self.usual = usual
        self.tone = tone
    }
}

public struct InsightPattern: Sendable, Hashable {
    public var text: String
    public var sampleSize: Int

    public init(text: String, sampleSize: Int) {
        self.text = text
        self.sampleSize = sampleSize
    }
}

public struct PersonalInsight: Sendable, Hashable, Identifiable {
    /// Matches `MetricExplanation.id`.
    public var id: String
    public var headline: String
    public var tone: InsightTone
    public var numbers: [InsightNumber]
    public var meaning: [String]
    public var watchOut: [String]
    public var improve: [String]
    public var patterns: [InsightPattern]

    public init(id: String, headline: String, tone: InsightTone, numbers: [InsightNumber] = [], meaning: [String] = [],
                watchOut: [String] = [], improve: [String] = [], patterns: [InsightPattern] = []) {
        self.id = id
        self.headline = headline
        self.tone = tone
        self.numbers = numbers
        self.meaning = meaning
        self.watchOut = watchOut
        self.improve = improve
        self.patterns = patterns
    }
}

public struct PersonalInsightInput: Sendable {
    public var today: Date
    public var wellness: [WellnessEntry]
    public var sleep: [SleepNight]
    public var restingHeartRate: [DailyValue]
    public var morningHRV: [DailyValue]
    public var sessions: [SessionSummary]
    public var fixtures: [Fixture]
    public var warmUps: [Date]
    public var warmUpReminder: Bool
    /// The day suggestion the app shows; computed from the other inputs when `nil`.
    public var advice: TrainingAdvice?
    /// Hard days and leftover fatigue (HardDays.swift), for the load card's second ledger.
    public var memory: TrainingMemory?

    public init(today: Date, wellness: [WellnessEntry] = [], sleep: [SleepNight] = [], restingHeartRate: [DailyValue] = [],
                morningHRV: [DailyValue] = [], sessions: [SessionSummary] = [], fixtures: [Fixture] = [],
                warmUps: [Date] = [], warmUpReminder: Bool = false, advice: TrainingAdvice? = nil,
                memory: TrainingMemory? = nil) {
        self.today = today
        self.wellness = wellness
        self.sleep = sleep
        self.restingHeartRate = restingHeartRate
        self.morningHRV = morningHRV
        self.sessions = sessions
        self.fixtures = fixtures
        self.warmUps = warmUps
        self.warmUpReminder = warmUpReminder
        self.advice = advice
        self.memory = memory
    }
}

public enum PersonalInsights {
    /// Patterns need at least this many matches (or nights) on each side.
    public static let minimumPatternSample = 3
    public static let minimumSleepPatternNights = 4
    static let patternLookbackDays = 90

    public static let ids = ["readiness", "checkIn", "sleep", "restingHeartRate", "hrv", "load", "dayAdvice", "warmUp"]

    public static func all(_ input: PersonalInsightInput, calendar: Calendar, language: AppLanguage = .current) -> [PersonalInsight] {
        let engine = Engine(input: input, calendar: calendar, language: language)
        return ids.map { engine.insight($0) }
    }

    public static func insight(_ id: String, _ input: PersonalInsightInput, calendar: Calendar,
                               language: AppLanguage = .current) -> PersonalInsight? {
        guard ids.contains(id) else { return nil }
        return Engine(input: input, calendar: calendar, language: language).insight(id)
    }

    /// The `PersonalInsight.id` for a `ReadinessComponent.id`.
    public static func insightID(forComponent id: String) -> String? {
        switch id {
        case "wellness": "checkIn"
        case "sleep": "sleep"
        case "restingHR": "restingHeartRate"
        case "hrv": "hrv"
        default: nil
        }
    }

    /// One personal line under a readiness row on Today, when there is something worth saying.
    public static func rowHint(component id: String, _ input: PersonalInsightInput, calendar: Calendar,
                               language: AppLanguage = .current) -> String? {
        Engine(input: input, calendar: calendar, language: language).rowHint(id)
    }
}

// MARK: - Engine

struct Engine {
    let input: PersonalInsightInput
    let calendar: Calendar
    let language: AppLanguage
    let s: Strings
    let t: InsightStrings
    let day: Date

    init(input: PersonalInsightInput, calendar: Calendar, language: AppLanguage) {
        self.input = input
        self.calendar = calendar
        self.language = language
        s = L10n.strings(language)
        t = L10n.insights(language)
        day = calendar.startOfDay(for: input.today)
    }

    func insight(_ id: String) -> PersonalInsight {
        switch id {
        case "checkIn": checkIn()
        case "sleep": sleep()
        case "restingHeartRate": restingHeartRate()
        case "hrv": hrv() ?? PersonalInsight(id: "hrv", headline: t.hvNone, tone: .learning, improve: [t.hvTipNone])
        case "load": load()
        case "dayAdvice": dayAdvice()
        case "warmUp": warmUp()
        default: readiness()
        }
    }

    func rowHint(_ componentID: String) -> String? {
        switch componentID {
        case "wellness":
            guard let entry = todayEntry, let usual = itemUsual() else { return nil }
            let items = wellnessItems(entry)
            let gaps = items.indices.map { usual[$0] - Double(items[$0].value) }
            guard let worst = gaps.indices.max(by: { gaps[$0] < gaps[$1] }), gaps[worst] >= 1 else { return nil }
            return t.ciItemLine(capitalized(items[worst].name), items[worst].value, Int(usual[worst].rounded()))
        case "sleep":
            let week = lastNights(7)
            let short = week.filter { $0.hours < ReadinessCalculator.shortNightHours }.count
            return week.count >= 4 && short >= 3 ? t.slHintShortNights(short, week.count) : nil
        case "restingHR":
            guard let change = restingChange(), change >= 3 else { return nil }
            return t.rhRising(change)
        case "hrv":
            guard let streak = hrvLowStreak(), streak >= 3 else { return nil }
            return t.hvStreak(streak)
        default:
            return nil
        }
    }

    // MARK: Shared context

    private func daysBetween(_ from: Date, _ to: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day ?? 0
    }

    private func dayOffset(_ value: Int, from date: Date) -> Date {
        calendar.date(byAdding: .day, value: value, to: calendar.startOfDay(for: date)) ?? date
    }

    /// Match days up to today: recorded match sessions and fixtures that are over.
    var matchDays: [Date] {
        let recorded = input.sessions.filter { $0.kind == .match && $0.startDate <= input.today }.map(\.startDate)
        let played = MatchSchedule.past(input.fixtures, now: input.today).map(\.kickoff)
        let days = Set((recorded + played).map { calendar.startOfDay(for: $0) })
        return days.sorted(by: >)
    }

    var lastMatchSession: SessionSummary? {
        input.sessions.filter { $0.kind == .match && $0.startDate <= input.today }.max { $0.startDate < $1.startDate }
    }

    var lastSession: SessionSummary? {
        input.sessions.filter { $0.startDate <= input.today }.max { $0.startDate < $1.startDate }
    }

    var daysSinceLastMatch: Int? {
        matchDays.first.map { daysBetween($0, day) }
    }

    private func opponent(on matchDay: Date) -> String? {
        input.fixtures.first { calendar.isDate($0.kickoff, inSameDayAs: matchDay) }?.opponent
    }

    var nextFixture: Fixture? { MatchSchedule.nextFixture(input.fixtures, now: input.today) }

    var daysToNextMatch: Int? { nextFixture.map { daysBetween(day, $0.kickoff) } }

    /// The gap between two matches when they are at most `DayPlanner.congestedMatchDays` apart around today.
    var congestedGap: Int? {
        let recent = matchDays.prefix(2)
        if recent.count == 2, let a = recent.first, let b = recent.last, daysBetween(a, day) <= 7 {
            let gap = daysBetween(b, a)
            if gap <= DayPlanner.congestedMatchDays { return gap }
        }
        if let since = daysSinceLastMatch, let next = daysToNextMatch, since >= 1, next >= 1,
           since + next <= DayPlanner.congestedMatchDays {
            return since + next
        }
        return nil
    }

    /// "Your last match was yesterday vs FK Dubina: 9.84 km, 23 sprints." for the last two days.
    var recentMatchLine: String? {
        guard let since = daysSinceLastMatch, since <= 2, let matchDay = matchDays.first else { return nil }
        let session = lastMatchSession.flatMap { calendar.isDate($0.startDate, inSameDayAs: matchDay) ? $0 : nil }
        return t.lastMatchLine(t.ago(since), opponent(on: matchDay),
                               session.map { Format.kilometers($0.meters, language: language) }, session?.sprints)
    }

    var lastNightHours: Double? {
        input.sleep.first { calendar.isDate($0.day, inSameDayAs: day) }?.hours
    }

    private func hoursText(_ hours: Double) -> String {
        ReadinessCalculator.hoursText(hours, language: language)
    }

    private func signed(_ value: Int) -> String {
        value > 0 ? "+\(value)" : value < 0 ? "\u{2212}\(-value)" : "0"
    }

    private func capitalized(_ text: String) -> String {
        text.prefix(1).uppercased() + text.dropFirst()
    }

    // MARK: Readiness

    var components: (wellness: ReadinessComponent, sleep: ReadinessComponent, resting: ReadinessComponent, hrv: ReadinessComponent?) {
        (ReadinessCalculator.wellness(today: input.today, entries: input.wellness, calendar: calendar),
         ReadinessCalculator.sleep(today: input.today, nights: input.sleep, calendar: calendar),
         ReadinessCalculator.restingHeartRate(today: input.today, days: input.restingHeartRate, calendar: calendar),
         ReadinessCalculator.hrv(today: input.today, values: input.morningHRV, calendar: calendar))
    }

    func readiness() -> PersonalInsight {
        let c = components
        let parts: [(ReadinessComponent, String, PersonalInsight)] = [
            (c.wellness, s.signCheckIn, checkIn()),
            (c.sleep, s.signSleep, sleep()),
            (c.resting, s.signRestingHeartRate, restingHeartRate()),
        ] + (c.hrv.map { [($0, s.signHRV, hrv()!)] } ?? [])
        let level = ReadinessCalculator.readiness(parts.map(\.0)).level
        let off = parts.filter { $0.0.status == .deviation }.map(\.1)
        let headline: String
        let tone: InsightTone
        switch level {
        case .green: headline = t.rdGreen; tone = .good
        case .orange: headline = t.rdOneOff(off.first ?? ""); tone = .caution
        case .red: headline = t.rdSeveralOff(off.count, off.joined(separator: ", ")); tone = .caution
        case .unknown: headline = t.rdLearning; tone = .learning
        }
        let numbers = parts.map { component, name, insight -> InsightNumber in
            let first = insight.numbers.first
            let tone: InsightTone = switch component.status {
            case .deviation: .caution
            case .normal: .good
            case .insufficientData: .learning
            }
            return InsightNumber(id: component.id, label: name, value: first?.value ?? "–", usual: first?.usual, tone: tone)
        }
        var meaning: [String] = []
        switch level {
        case .green: meaning.append(t.rdMeaningGreen)
        case .orange: meaning.append(t.rdMeaningOff)
        case .red: meaning.append(t.rdMeaningRed)
        case .unknown: break
        }
        if let line = recentMatchLine { meaning.append(line) }
        let insights = parts.map(\.2) + [load()]
        return PersonalInsight(
            id: "readiness", headline: headline, tone: tone, numbers: numbers, meaning: meaning,
            watchOut: Array(insights.compactMap(\.watchOut.first).prefix(3)),
            improve: Array(insights.compactMap(\.improve.first).prefix(3)),
            patterns: Array(insights.compactMap(\.patterns.first).prefix(2))
        )
    }

    // MARK: Check-in

    var todayEntry: WellnessEntry? {
        input.wellness.first { calendar.isDate($0.day, inSameDayAs: day) }
    }

    private func wellnessItems(_ e: WellnessEntry) -> [(name: String, value: Int)] {
        [(s.itemFatigue, e.fatigue), (s.itemSleepQuality, e.sleepQuality), (s.itemSoreness, e.soreness),
         (s.itemStress, e.stress), (s.itemMood, e.mood)]
    }

    /// Mean and spread of the totals in the 28 days before `date`, once there are enough check-ins.
    private func wellnessStats(before date: Date) -> Stats? {
        let baseline = ReadinessCalculator.wellnessBaseline(day: calendar.startOfDay(for: date), entries: input.wellness, calendar: calendar)
        guard baseline.count >= ReadinessCalculator.wellnessMinEntries else { return nil }
        return Stats(baseline)
    }

    /// The usual answer per item over the same window as the total.
    private func itemUsual() -> [Double]? {
        let entries = ReadinessCalculator.wellnessBaselineEntries(day: day, entries: input.wellness, calendar: calendar)
        guard entries.count >= ReadinessCalculator.wellnessMinEntries else { return nil }
        return (0..<5).map { index in
            entries.map { Double(wellnessItems($0)[index].value) }.reduce(0, +) / Double(entries.count)
        }
    }

    private func entry(on date: Date) -> WellnessEntry? {
        input.wellness.first { calendar.isDate($0.day, inSameDayAs: date) }
    }

    /// The readiness check-in sign's own rule, so the insight and the sign never disagree.
    private func isLow(_ entry: WellnessEntry) -> Bool {
        let baseline = ReadinessCalculator.wellnessBaselineEntries(day: calendar.startOfDay(for: entry.day),
                                                                    entries: input.wellness, calendar: calendar)
        guard baseline.count >= ReadinessCalculator.wellnessMinEntries else { return false }
        return ReadinessCalculator.wellnessDeviation(entry, baseline: baseline) != nil
    }

    func checkIn() -> PersonalInsight {
        let tips = [t.ciTipFatigue, t.ciTipSleep, t.ciTipSoreness, t.ciTipStress, t.ciTipMood]
        let lastWeek = (0..<7).map { dayOffset(-$0, from: day) }
        let skipped = lastWeek.filter { entry(on: $0) == nil }.count
        var improve: [String] = []
        guard let today = todayEntry else {
            improve.append(t.ciFillDaily)
            if skipped >= 3 { improve.append(t.ciSkipped(skipped)) }
            return PersonalInsight(id: "checkIn", headline: t.ciMissing, tone: .learning, improve: improve,
                                   patterns: checkInPatterns())
        }
        let baselineCount = ReadinessCalculator.wellnessBaseline(day: day, entries: input.wellness, calendar: calendar).count
        guard let stats = wellnessStats(before: day), let usual = itemUsual() else {
            let missing = ReadinessCalculator.wellnessMinEntries - baselineCount
            return PersonalInsight(id: "checkIn", headline: t.ciLearning(missing), tone: .learning,
                                   numbers: [InsightNumber(id: "total", label: t.labelToday, value: "\(today.total)/25", tone: .learning)])
        }
        let usualTotal = Int(stats.mean.rounded())
        let low = isLow(today)
        var numbers = [InsightNumber(id: "total", label: t.labelTotal, value: "\(today.total)/25",
                                     usual: t.usually("\(usualTotal)"), tone: low ? .caution : .good)]
        let items = wellnessItems(today)
        for (index, item) in items.enumerated() {
            let itemLow = Double(item.value) <= usual[index] - 1
            numbers.append(InsightNumber(id: "item\(index)", label: capitalized(item.name), value: "\(item.value)/5",
                                         usual: t.usually(Format.number(usual[index], digits: 1, language: language)),
                                         tone: itemLow ? .caution : .neutral))
        }

        var meaning: [String] = []
        if low {
            if let line = recentMatchLine {
                meaning += [line, t.ciAfterMatch]
            } else if let hours = lastNightHours, hours < ReadinessCalculator.shortNightHours {
                meaning.append(t.ciShortNight(hoursText(hours)))
            } else {
                meaning.append(t.ciNoReason)
            }
        } else {
            meaning.append(t.ciInRange)
            if let line = recentMatchLine { meaning.append(line) }
        }

        var watchOut: [String] = []
        var streak = 0
        for offset in 0..<14 {
            guard let e = entry(on: dayOffset(-offset, from: day)), isLow(e) else { break }
            streak += 1
        }
        if streak >= 2 { watchOut.append(t.ciStreak(streak)) }
        let recentEntries = lastWeek.compactMap { entry(on: $0) }
        var lowestCounts = [Int](repeating: 0, count: 5)
        for e in recentEntries {
            let values = wellnessItems(e).map(\.value)
            if let minValue = values.min(), values.filter({ $0 == minValue }).count == 1, let index = values.firstIndex(of: minValue) {
                lowestCounts[index] += 1
            }
        }
        let recurring = lowestCounts.indices.max { lowestCounts[$0] < lowestCounts[$1] }
        if let recurring, lowestCounts[recurring] >= 4 {
            watchOut.append(t.ciRecurring(capitalized(items[recurring].name), lowestCounts[recurring], recentEntries.count))
            improve.append(tips[recurring])
        } else if low {
            let gaps = items.indices.map { usual[$0] - Double(items[$0].value) }
            if let worst = gaps.indices.max(by: { gaps[$0] < gaps[$1] }) { improve.append(tips[worst]) }
        }
        if skipped >= 3 { improve.append(t.ciSkipped(skipped)) }

        return PersonalInsight(
            id: "checkIn", headline: low ? t.ciLow(today.total, usualTotal) : t.ciOK(today.total), tone: low ? .caution : .good,
            numbers: numbers, meaning: meaning, watchOut: watchOut, improve: improve, patterns: checkInPatterns()
        )
    }

    private func checkInPatterns() -> [InsightPattern] {
        var patterns: [InsightPattern] = []
        let lookback = dayOffset(-PersonalInsights.patternLookbackDays, from: day)
        var dips: [Double] = []
        var returns: [Int] = []
        for matchDay in matchDays where matchDay >= lookback && matchDay < day {
            guard let stats = wellnessStats(before: matchDay), let after = entry(on: dayOffset(1, from: matchDay)) else { continue }
            dips.append(stats.mean - Double(after.total))
            let target = stats.mean - stats.sd / 2
            for d in 1...6 {
                let date = dayOffset(d, from: matchDay)
                guard date <= day else { break }
                if let e = entry(on: date), Double(e.total) >= target {
                    returns.append(d)
                    break
                }
            }
        }
        if returns.count >= PersonalInsights.minimumPatternSample {
            let average = Double(returns.reduce(0, +)) / Double(returns.count)
            patterns.append(InsightPattern(text: t.ciPatternReturn(Format.number(average, digits: 1, language: language), returns.count),
                                           sampleSize: returns.count))
        }
        if dips.count >= PersonalInsights.minimumPatternSample {
            let average = dips.reduce(0, +) / Double(dips.count)
            if average >= 1 {
                patterns.append(InsightPattern(text: t.ciPatternDip(Format.number(average, digits: 1, language: language), dips.count),
                                               sampleSize: dips.count))
            }
        }
        let windowStart = dayOffset(-27, from: day)
        let lowDays = input.wellness.filter { $0.day >= windowStart && $0.day <= input.today && isLow($0) }.map(\.day)
        if lowDays.count >= PersonalInsights.minimumPatternSample {
            let afterMatch = lowDays.filter { low in
                matchDays.contains { let d = daysBetween($0, low); return d >= 0 && d <= 2 }
            }.count
            if Double(afterMatch) / Double(lowDays.count) >= 0.6 {
                patterns.append(InsightPattern(text: t.ciPatternLowAfterMatch(afterMatch, lowDays.count), sampleSize: lowDays.count))
            }
        }
        return patterns
    }

    // MARK: Sleep

    private func lastNights(_ count: Int) -> [SleepNight] {
        let start = dayOffset(-(count - 1), from: day)
        return input.sleep.filter { $0.day >= start && $0.day <= input.today }
    }

    func sleep() -> PersonalInsight {
        let short = ReadinessCalculator.shortNightHours
        let median = ReadinessCalculator.sleepMedian(day: day, nights: input.sleep, calendar: calendar)
        let week = lastNights(7)
        let shortCount = week.filter { $0.hours < short }.count
        let average = week.isEmpty ? nil : week.map(\.hours).reduce(0, +) / Double(week.count)
        var numbers: [InsightNumber] = []
        var meaning: [String] = []
        var watchOut: [String] = []
        var improve: [String] = []
        let headline: String
        let tone: InsightTone
        if let last = lastNightHours {
            let isShort = last < short
            let below = median.map { last < $0 - ReadinessCalculator.personalSleepMarginHours } ?? false
            if isShort {
                headline = t.slShort(hoursText(last)); tone = .caution
            } else if below, let median {
                headline = t.slBelow(hoursText(last), hoursText(median)); tone = .caution
            } else if median == nil {
                let nights = input.sleep.filter { $0.day < day && $0.day >= dayOffset(-ReadinessCalculator.sleepWindowNights, from: day) }.count
                headline = t.slLearning(ReadinessCalculator.sleepMinNights - nights); tone = .learning
            } else {
                headline = t.slOK(hoursText(last)); tone = .good
            }
            numbers.append(InsightNumber(id: "last", label: t.labelLastNight, value: hoursText(last),
                                         usual: median.map { t.usually(hoursText($0)) }, tone: isShort || below ? .caution : .good))
            meaning.append(isShort || below ? t.slMeaningShort : t.slMeaningOK)
        } else {
            headline = t.slMissing; tone = .learning
            improve.append(t.slTipWear)
        }
        if let average {
            numbers.append(InsightNumber(id: "average", label: t.labelAverage7, value: hoursText(average),
                                         tone: median.map { average < $0 - 0.5 ? .caution : .neutral } ?? .neutral))
        }
        if !week.isEmpty {
            numbers.append(InsightNumber(id: "short", label: t.labelShortNights, value: t.ofValue(shortCount, week.count),
                                         tone: shortCount >= 3 ? .caution : .neutral))
        }
        if let next = daysToNextMatch, next <= 2 { meaning.append(t.slMatchSoon(t.inDays(next))) }

        var streak = 0
        for offset in 0..<14 {
            guard let night = input.sleep.first(where: { calendar.isDate($0.day, inSameDayAs: dayOffset(-offset, from: day)) }),
                  night.hours < short || (median.map { night.hours < $0 - ReadinessCalculator.personalSleepMarginHours } ?? false) else { break }
            streak += 1
        }
        if streak >= 2 { watchOut.append(t.slStreak(streak)) }
        if let average, let median, week.count >= 4, average < median - 0.5 {
            watchOut.append(t.slWeekBelow(hoursText(average), hoursText(median)))
        }
        if shortCount >= 3 { improve.insert(t.slTipEarlier, at: 0) }

        var patterns: [InsightPattern] = []
        let lookback = dayOffset(-PersonalInsights.patternLookbackDays, from: day)
        let matchSet = Set(matchDays)
        let recent = input.sleep.filter { $0.day >= lookback && $0.day <= input.today }
        let before = recent.filter { matchSet.contains(calendar.startOfDay(for: $0.day)) }
        let others = recent.filter { !matchSet.contains(calendar.startOfDay(for: $0.day)) }
        if before.count >= PersonalInsights.minimumSleepPatternNights, others.count >= PersonalInsights.minimumSleepPatternNights {
            let a = before.map(\.hours).reduce(0, +) / Double(before.count)
            let b = others.map(\.hours).reduce(0, +) / Double(others.count)
            let text = abs(a - b) >= 20.0 / 60 ? t.slPatternBeforeMatch(hoursText(a), hoursText(b), before.count) : t.slPatternSame(before.count)
            patterns.append(InsightPattern(text: text, sampleSize: before.count))
        }
        return PersonalInsight(id: "sleep", headline: headline, tone: tone, numbers: numbers, meaning: meaning,
                               watchOut: watchOut, improve: improve, patterns: patterns)
    }

    // MARK: Resting heart rate

    /// Mean of the last three values minus mean of the first three in the 7-day window.
    func restingChange() -> Int? {
        let start = dayOffset(-6, from: day)
        let values = input.restingHeartRate.filter { $0.day >= start && $0.day <= input.today }.sorted { $0.day < $1.day }.map(\.value)
        guard values.count >= 6 else { return nil }
        let first = values.prefix(3).reduce(0, +) / 3
        let last = values.suffix(3).reduce(0, +) / 3
        return Int((last - first).rounded())
    }

    func restingHeartRate() -> PersonalInsight {
        let windows = ReadinessCalculator.restingWindows(day: day, days: input.restingHeartRate, calendar: calendar)
        guard windows.recent.count >= ReadinessCalculator.restingRecentMin, windows.baseline.count >= ReadinessCalculator.restingBaselineMin,
              let now = Stats(windows.recent), let usual = Stats(windows.baseline) else {
            return PersonalInsight(id: "restingHeartRate", headline: t.rhLearning, tone: .learning)
        }
        let elevated = now.mean > usual.mean + ReadinessCalculator.restingBandSD * usual.sd
        let nowValue = Int(now.mean.rounded()), usualValue = Int(usual.mean.rounded())
        var numbers = [InsightNumber(id: "average", label: t.labelAverage7, value: "\(nowValue) \(t.bpm)",
                                     usual: t.usually("\(usualValue) \(t.bpm)"), tone: elevated ? .caution : .good)]
        let change = restingChange()
        if let change {
            numbers.append(InsightNumber(id: "change", label: t.labelChange7, value: "\(signed(change)) \(t.bpm)",
                                         tone: change >= 3 ? .caution : .neutral))
        }
        var meaning: [String] = []
        if elevated {
            meaning.append(t.rhMeaningHigh)
            let lowCheckIn = todayEntry.map(isLow) ?? false
            let shortNight = (lastNightHours ?? 24) < ReadinessCalculator.shortNightHours
            if lowCheckIn || shortNight { meaning.append(t.rhMeaningTogether) }
        } else {
            meaning.append(t.rhMeaningOK)
        }
        let monthAgoStart = dayOffset(-37, from: day), monthAgoEnd = dayOffset(-30, from: day)
        let monthAgo = input.restingHeartRate.filter { $0.day >= monthAgoStart && $0.day <= monthAgoEnd }.map(\.value)
        if monthAgo.count >= 4, let past = Stats(monthAgo) {
            let drop = Int((past.mean - now.mean).rounded())
            if drop >= 2 { meaning.append(t.rhFalling(drop)) }
        }
        var watchOut: [String] = []
        if let change, change >= 3 { watchOut.append(t.rhRising(change)) }
        let improve = elevated ? [t.rhTipHigh] : []

        var patterns: [InsightPattern] = []
        let lookback = dayOffset(-PersonalInsights.patternLookbackDays, from: day)
        let deltas = matchDays.filter { $0 >= lookback && $0 < day }.compactMap { matchDay -> Double? in
            let next = dayOffset(1, from: matchDay)
            return input.restingHeartRate.first { calendar.isDate($0.day, inSameDayAs: next) }.map { $0.value - usual.mean }
        }
        if deltas.count >= PersonalInsights.minimumPatternSample {
            let average = Int((deltas.reduce(0, +) / Double(deltas.count)).rounded())
            if average >= 1 { patterns.append(InsightPattern(text: t.rhPatternAfterMatch(average, deltas.count), sampleSize: deltas.count)) }
        }
        return PersonalInsight(id: "restingHeartRate", headline: elevated ? t.rhHigh(nowValue, usualValue) : t.rhOK(nowValue),
                               tone: elevated ? .caution : .good, numbers: numbers, meaning: meaning,
                               watchOut: watchOut, improve: improve, patterns: patterns)
    }

    // MARK: HRV

    /// Consecutive latest measurements below the usual band.
    func hrvLowStreak() -> Int? {
        let windows = ReadinessCalculator.hrvWindows(day: day, values: input.morningHRV, calendar: calendar)
        guard windows.baseline.count >= ReadinessCalculator.hrvBaselineMin, let usual = Stats(windows.baseline) else { return nil }
        let lower = usual.mean - ReadinessCalculator.hrvBandSD * usual.sd
        var streak = 0
        for value in input.morningHRV.filter({ $0.day <= input.today }).sorted(by: { $0.day > $1.day }) {
            guard value.value < lower else { break }
            streak += 1
        }
        return streak
    }

    func hrv() -> PersonalInsight? {
        guard !input.morningHRV.isEmpty else { return nil }
        let windows = ReadinessCalculator.hrvWindows(day: day, values: input.morningHRV, calendar: calendar)
        let ms = { (ln: Double) in Int(exp(ln).rounded()) }
        guard windows.recent.count >= ReadinessCalculator.hrvRecentMin, windows.baseline.count >= ReadinessCalculator.hrvBaselineMin,
              let now = Stats(windows.recent), let usual = Stats(windows.baseline) else {
            let missing = max(0, ReadinessCalculator.hrvRecentMin - windows.recent.count)
                + max(0, ReadinessCalculator.hrvBaselineMin - windows.baseline.count)
            return PersonalInsight(id: "hrv", headline: t.hvLearning(missing), tone: .learning,
                                   improve: windows.recent.count < ReadinessCalculator.hrvRecentMin ? [t.hvTipRegular(windows.recent.count)] : [])
        }
        let band = ReadinessCalculator.hrvBandSD * usual.sd
        let low = now.mean < usual.mean - band
        let numbers = [
            InsightNumber(id: "average", label: t.labelAverage7, value: "\(ms(now.mean)) ms", usual: t.usually("\(ms(usual.mean)) ms"),
                          tone: low ? .caution : .good),
            InsightNumber(id: "range", label: t.labelUsualRange, value: "\(ms(usual.mean - band))–\(ms(usual.mean + band)) ms"),
            InsightNumber(id: "count", label: t.labelMeasurementsWeek, value: "\(windows.recent.count)",
                          tone: windows.recent.count < 5 ? .neutral : .good),
        ]
        var watchOut: [String] = []
        if let streak = hrvLowStreak(), streak >= 3 { watchOut.append(t.hvStreak(streak)) }
        var improve: [String] = []
        if windows.recent.count < 5 { improve.append(t.hvTipRegular(windows.recent.count)) }

        var patterns: [InsightPattern] = []
        let lookback = dayOffset(-PersonalInsights.patternLookbackDays, from: day)
        let deltas = matchDays.filter { $0 >= lookback && $0 < day }.compactMap { matchDay -> Double? in
            let next = dayOffset(1, from: matchDay)
            return input.morningHRV.first { calendar.isDate($0.day, inSameDayAs: next) }.map { exp($0.value) - exp(usual.mean) }
        }
        if deltas.count >= PersonalInsights.minimumPatternSample {
            let average = Int((deltas.reduce(0, +) / Double(deltas.count)).rounded())
            if average <= -2 { patterns.append(InsightPattern(text: t.hvPatternAfterMatch(-average, deltas.count), sampleSize: deltas.count)) }
        }
        return PersonalInsight(id: "hrv", headline: low ? t.hvLow(ms(now.mean), ms(usual.mean)) : t.hvOK(ms(now.mean)),
                               tone: low ? .caution : .good, numbers: numbers, meaning: [low ? t.hvMeaningLow : t.hvMeaningOK],
                               watchOut: watchOut, improve: improve, patterns: patterns)
    }

    // MARK: Load

    var loadTrend: LoadTrend { ReadinessCalculator.loadTrend(input.sessions, now: input.today, calendar: calendar) }

    func load() -> PersonalInsight {
        let trend = loadTrend
        let lastSevenDays = input.sessions.filter {
            $0.startDate >= dayOffset(-(ReadinessCalculator.loadRecentDays - 1), from: day) && $0.startDate <= input.today
        }
        let lastMonth = input.sessions.filter { $0.startDate >= dayOffset(-27, from: day) && $0.startDate <= input.today }
        let noEffort = lastMonth.filter { $0.load == nil }.count
        var numbers = [InsightNumber(id: "week", label: t.labelLast7Days, value: "\(Int(trend.lastSevenDays.rounded()))",
                                     usual: trend.usual.map { t.usually("\(Int($0.rounded()))") },
                                     tone: trend.isWellAbove ? .caution : .neutral),
                       InsightNumber(id: "sessions", label: t.labelSessions7Days, value: "\(lastSevenDays.count)")]
        if !lastMonth.isEmpty {
            numbers.append(InsightNumber(id: "noEffort", label: t.labelNoEffort, value: t.ofValue(noEffort, lastMonth.count),
                                         tone: noEffort > 0 ? .caution : .good))
        }
        var meaning: [String] = []
        var watchOut: [String] = []
        var improve: [String] = []
        if let memory = input.memory {
            let l = L10n.load(language)
            numbers.append(InsightNumber(id: "hardDays", label: l.hardDaysTitle, value: "\(memory.hardDays.lastSevenDays)",
                                         usual: memory.hardDays.usualPerWeek.map { _ in t.usually(memory.usualText(language)) },
                                         tone: memory.hardDays.streak >= memory.limits.light ? .caution : .neutral))
            meaning.append(l.ledgerNote)
        }
        let headline: String
        let tone: InsightTone
        if let ratio = trend.ratio {
            let percent = Int((ratio * 100).rounded())
            if trend.isWellAbove {
                headline = t.ldAbove(percent); tone = .caution; meaning.append(t.ldMeaningAbove)
            } else if ratio < 0.7 {
                headline = t.ldBelow(percent); tone = .neutral; meaning.append(t.ldMeaningBelow)
            } else {
                headline = t.ldUsual(percent); tone = .good; meaning.append(t.ldMeaningUsual)
            }
        } else {
            headline = t.ldLearning; tone = .learning
            let first = input.sessions.filter { $0.load != nil }.map(\.startDate).min()
            let weeksSoFar = first.map { max(0, daysBetween($0, day) / 7) } ?? 0
            improve.append(t.ldTipLearning(max(1, 4 - weeksSoFar)))
        }
        if trend.unrated > 0 { meaning.append(t.ldUnrated(trend.unrated)) }
        if let gap = congestedGap { watchOut.append(t.ldCongested(gap)) }
        if noEffort > 0 { improve.insert(t.ldTipEffort(noEffort, lastMonth.count), at: 0) }

        var patterns: [InsightPattern] = []
        let total = lastMonth.compactMap(\.load).reduce(0, +)
        let matches = lastMonth.filter { $0.kind == .match }
        if total > 0, matches.count >= 2 {
            let share = Int((matches.compactMap(\.load).reduce(0, +) / total * 100).rounded())
            patterns.append(InsightPattern(text: t.ldPatternMatchShare(share), sampleSize: lastMonth.count))
        }
        return PersonalInsight(id: "load", headline: headline, tone: tone, numbers: numbers, meaning: meaning,
                               watchOut: watchOut, improve: improve, patterns: patterns)
    }

    // MARK: Day suggestion

    func dayAdvice() -> PersonalInsight {
        let c = components
        let readiness = ReadinessCalculator.readiness([c.wellness, c.sleep, c.resting] + (c.hrv.map { [$0] } ?? []))
        let advice = input.advice ?? DayPlanner.advise(DayContext(
            today: input.today, fixtures: input.fixtures,
            recordedMatches: input.sessions.filter { $0.kind == .match }.map(\.startDate), manualNextMatch: nil,
            readiness: readiness, lastNightHours: lastNightHours, load: loadTrend, calendar: calendar
        ).with(memory: input.memory), calendar: calendar)
        var numbers: [InsightNumber] = []
        if let since = daysSinceLastMatch, let matchDay = matchDays.first {
            numbers.append(InsightNumber(id: "since", label: t.labelSinceMatch,
                                         value: [t.ago(since), opponent(on: matchDay)].compactMap { $0 }.joined(separator: " · ")))
        }
        if let next = daysToNextMatch, let fixture = nextFixture {
            numbers.append(InsightNumber(id: "next", label: t.labelNextMatch, value: "\(t.inDays(next)) · \(fixture.opponent)"))
        }
        if let ratio = loadTrend.ratio {
            numbers.append(InsightNumber(id: "load", label: t.labelLoad, value: "\(Int((ratio * 100).rounded())) %",
                                         tone: loadTrend.isWellAbove ? .caution : .neutral))
        }
        var meaning = advice.reasons
        if let line = recentMatchLine { meaning.append(line) }
        var watchOut: [String] = []
        if let gap = congestedGap { watchOut.append(t.ldCongested(gap)) }
        let done = FIFA11Plus.completionsThisWeek(input.warmUps, now: input.today, calendar: Trends.weekCalendar(timeZone: calendar.timeZone))
        let improve = done < FIFA11Plus.sessionsPerWeek && advice.type != .recovery
            ? [t.daTipWarmUp(done, FIFA11Plus.sessionsPerWeek)] : []
        return PersonalInsight(id: "dayAdvice", headline: t.daHeadline(advice.type.title(in: language)),
                               tone: advice.type == .recovery ? .caution : .neutral, numbers: numbers, meaning: meaning,
                               watchOut: watchOut, improve: improve)
    }

    // MARK: FIFA 11+

    func warmUp() -> PersonalInsight {
        let weekCalendar = Trends.weekCalendar(timeZone: calendar.timeZone)
        let target = FIFA11Plus.sessionsPerWeek
        let done = FIFA11Plus.completionsThisWeek(input.warmUps, now: input.today, calendar: weekCalendar)
        let previousWeeks = (1...4).compactMap { weeks -> Int? in
            guard let date = weekCalendar.date(byAdding: .weekOfYear, value: -weeks, to: input.today) else { return nil }
            return FIFA11Plus.completionsThisWeek(input.warmUps, now: date, calendar: weekCalendar)
        }
        let onTarget = previousWeeks.filter { $0 >= target }.count
        let numbers = [
            InsightNumber(id: "week", label: t.labelThisWeek, value: "\(done)/\(target)", tone: done >= target ? .good : .neutral),
            InsightNumber(id: "month", label: t.labelLast4Weeks, value: "\(previousWeeks.reduce(0, +))"),
            InsightNumber(id: "weeks", label: t.labelWeeksOnTarget, value: t.ofValue(onTarget, previousWeeks.count),
                          tone: onTarget >= 3 ? .good : onTarget == 0 ? .caution : .neutral),
        ]
        var meaning: [String] = []
        if !input.warmUps.isEmpty { meaning.append(onTarget >= 3 ? t.wuGood : t.wuMeaning(onTarget)) }
        var improve: [String] = []
        if done < target { improve.append(t.wuTipNext) }
        if !input.warmUpReminder, onTarget < 2 { improve.append(t.wuTipReminder) }
        return PersonalInsight(id: "warmUp", headline: t.wuHeadline(done, target), tone: done >= target ? .good : .neutral,
                               numbers: numbers, meaning: meaning, improve: improve)
    }
}
