import Foundation

// Personal reading of each metric from the player's own history: what today's numbers mean for
// them, what to watch, what to improve and which patterns their data shows. Same baselines as
// ReadinessCalculator; describes, never predicts injuries (docs/research/SPORTS_SCIENCE.md 3.4, 9.1).
// Patterns need 5 cases per group and a difference of at least the signal's smallest worthwhile
// change (docs/research/algorithms/READINESS.md 3.8).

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
    /// Mean heart rate of the strap's morning HRV recording.
    public var morningHeartRate: [DailyValue]
    public var morningHRV: [DailyValue]
    public var sessions: [SessionSummary]
    public var fixtures: [Fixture]
    public var warmUps: [Date]
    public var warmUpReminder: Bool
    /// The day suggestion the app shows; computed from the other inputs when `nil`.
    public var advice: TrainingAdvice?
    /// Hard days and leftover fatigue (HardDays.swift), for the load card's second ledger.
    public var memory: TrainingMemory?
    /// The load card's trend (`ReadinessCalculator.loadTrend(loads:…)`), so the insight quotes the card's numbers; built from
    /// the sessions with the typical calibration when `nil`.
    public var load: LoadTrend?
    /// The player's own words about their sleep and whether a match is today (`ReadinessInput`).
    public var sleepProfile: SleepProfile
    public var matchToday: Bool

    public init(today: Date, wellness: [WellnessEntry] = [], sleep: [SleepNight] = [], restingHeartRate: [DailyValue] = [],
                morningHRV: [DailyValue] = [], sessions: [SessionSummary] = [], fixtures: [Fixture] = [],
                warmUps: [Date] = [], warmUpReminder: Bool = false, advice: TrainingAdvice? = nil,
                morningHeartRate: [DailyValue] = [],
                memory: TrainingMemory? = nil, load: LoadTrend? = nil, sleepProfile: SleepProfile = SleepProfile(),
                matchToday: Bool = false) {
        self.today = today
        self.wellness = wellness
        self.sleep = sleep.filter(\.isUsable)
        self.restingHeartRate = restingHeartRate.filter(\.isUsable)
        self.morningHeartRate = morningHeartRate.filter(\.isUsable)
        self.morningHRV = morningHRV.filter(\.isUsable)
        self.sessions = sessions
        self.fixtures = fixtures
        self.warmUps = warmUps
        self.warmUpReminder = warmUpReminder
        self.advice = advice
        self.memory = memory
        self.load = load
        self.sleepProfile = sleepProfile
        self.matchToday = matchToday
    }
}

public enum PersonalInsights {
    /// Patterns need at least this many matches (or nights) on each side.
    public static let minimumPatternSample = 5
    public static let minimumSleepPatternNights = PatternTest.minimumPerGroup
    static let patternLookbackDays = 90
    /// Days after a match on the personal recovery curve.
    static let curveDays = 4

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
    let r: ReadinessStrings
    let day: Date
    let readinessInput: ReadinessInput
    let context: ReadinessContext

    init(input: PersonalInsightInput, calendar: Calendar, language: AppLanguage) {
        self.input = input
        self.calendar = calendar
        self.language = language
        s = L10n.strings(language)
        t = L10n.insights(language)
        r = L10n.readiness(language)
        day = calendar.startOfDay(for: input.today)
        readinessInput = ReadinessInput(
            now: input.today, wellness: input.wellness, sleep: input.sleep, restingHeartRate: input.restingHeartRate,
            morningHeartRate: input.morningHeartRate, morningHRV: input.morningHRV,
            matches: PlayedMatch.from(sessions: input.sessions, fixtures: input.fixtures, now: input.today, calendar: calendar),
            sleepProfile: input.sleepProfile, matchToday: input.matchToday
        )
        context = readinessInput.context(calendar: calendar)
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
            if let habitual = habitualShortSleep { return habitual }
            let week = lastNights(7)
            let short = week.filter { $0.hours < ReadinessCalculator.shortNightHours }.count
            return week.count >= 4 && short >= 3 ? t.slHintShortNights(short, week.count) : nil
        case "restingHR":
            guard let change = restingChange(), change >= 3 else { return nil }
            return t.rhRising(change)
        case "hrv":
            let days = streak("hrv")
            return days >= 3 ? t.hvStreak(days) : nil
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
        context.matchDays.sorted(by: >)
    }

    var lastMatchSession: SessionSummary? {
        input.sessions.filter { $0.kind == .match && $0.startDate <= input.today }.max { $0.startDate < $1.startDate }
    }

    var daysSinceLastMatch: Int? {
        matchDays.first.map { daysBetween($0, day) }
    }

    private func opponent(on matchDay: Date) -> String? {
        input.fixtures.first { calendar.isDate($0.kickoff(in: calendar), inSameDayAs: matchDay) }?.opponent
    }

    var nextFixture: Fixture? { MatchSchedule.nextFixture(input.fixtures, now: input.today, calendar: calendar) }

    var daysToNextMatch: Int? { nextFixture.map { daysBetween(day, $0.kickoff(in: calendar)) } }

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
        ReadinessCalculator.lastNightHours(input.sleep, on: day, calendar: calendar)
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

    private func labelled(_ text: String, _ result: PatternTest.Result) -> String {
        text + " " + PatternTest.label(result, language: language)
    }

    // MARK: Readiness

    func component(_ id: String, on date: Date? = nil) -> ReadinessComponent? {
        let moment: Date
        if let date, !calendar.isDate(date, inSameDayAs: input.today) {
            moment = calendar.clockTime(24 * 60 - 1, on: calendar.startOfDay(for: date)) ?? date
        } else {
            moment = input.today
        }
        return ReadinessCalculator.component(id, input: readinessInput, at: moment, context: context, calendar: calendar,
                                             language: language)
    }

    /// The sign as the Today card shows it on a morning marked as affected (EveningContext.swift): `component` gives the
    /// sign's own verdict and does not know the mark. `nil` on any other morning.
    func affectedSign(_ id: String) -> ReadinessComponent? {
        ReadinessCalculator.components(readinessInput, at: input.today, context: context, calendar: calendar, language: language)
            .first { $0.id == id && $0.affected }
    }

    /// Consecutive days, today included, on which the sign was off.
    func streak(_ id: String) -> Int {
        ReadinessCalculator.deviationStreak(id, input: readinessInput, context: context, calendar: calendar)
    }

    var evaluated: Readiness {
        ReadinessCalculator.evaluate(readinessInput, calendar: calendar, language: language)
    }

    func readiness() -> PersonalInsight {
        let result = evaluated
        let insights: [ReadinessSign: PersonalInsight] = [.wellness: checkIn(), .sleep: sleep(), .restingHR: restingHeartRate(),
                                                          .hrv: hrv() ?? PersonalInsight(id: "hrv", headline: "", tone: .learning)]
        let names: [ReadinessSign: String] = [.wellness: s.signCheckIn, .sleep: s.signSleep, .restingHR: s.signRestingHeartRate, .hrv: s.signHRV]
        let parts = result.components
        let off = parts.filter { $0.status == .deviation }.compactMap { ReadinessSign(rawValue: $0.id).flatMap { names[$0] } }
        let headline: String
        let tone: InsightTone
        if result.ill {
            headline = r.illRest; tone = .caution
        } else {
            switch result.level {
            case .green: headline = t.rdGreen; tone = .good
            case .orange: headline = t.rdOneOff(off.first ?? ""); tone = .caution
            case .red: headline = t.rdSeveralOff(off.count, off.joined(separator: ", ")); tone = .caution
            case .unknown: headline = t.rdLearning(result.judged, parts.count); tone = .learning
            }
        }
        let numbers = parts.map { component -> InsightNumber in
            let sign = ReadinessSign(rawValue: component.id)
            let first = sign.flatMap { insights[$0] }?.numbers.first
            let tone: InsightTone = switch component.status {
            case _ where component.affected: .neutral
            case .deviation: .caution
            case .normal: .good
            case .expected: .neutral
            case .insufficientData: .learning
            }
            return InsightNumber(id: component.id, label: sign.flatMap { names[$0] } ?? component.title, value: first?.value ?? "–",
                                 usual: first?.usual, tone: tone)
        }
        var meaning: [String] = []
        if !result.ill {
            switch result.level {
            case .green: meaning.append(t.rdMeaningGreen)
            case .orange: meaning.append(t.rdMeaningOff)
            case .red: meaning.append(t.rdMeaningRed)
            case .unknown: break
            }
        }
        meaning += result.notes.filter { $0 != r.illRest }
        if let line = recentMatchLine { meaning.append(line) }
        let all = parts.compactMap { ReadinessSign(rawValue: $0.id).flatMap { insights[$0] } } + [load()]
        return PersonalInsight(
            id: "readiness", headline: headline, tone: tone, numbers: numbers, meaning: meaning,
            watchOut: Array(all.compactMap(\.watchOut.first).prefix(3)),
            improve: Array(all.compactMap(\.improve.first).prefix(3)),
            patterns: Array(all.compactMap(\.patterns.first).prefix(2))
        )
    }

    // MARK: Check-in

    var todayEntry: WellnessEntry? {
        input.wellness.first { calendar.isStoredDay($0.day, sameDayAs: day) }
    }

    private func wellnessItems(_ e: WellnessEntry) -> [(name: String, value: Int)] {
        [(s.itemFatigue, e.fatigue), (s.itemSleepQuality, e.sleepQuality), (s.itemSoreness, e.soreness),
         (s.itemStress, e.stress), (s.itemMood, e.mood)]
    }

    private func wellnessBaseline(before date: Date) -> [WellnessEntry] {
        ReadinessCalculator.wellnessBaselineEntries(day: calendar.startOfDay(for: date), entries: input.wellness, context: context,
                                                    calendar: calendar)
    }

    /// Mean and spread of the normal-day totals before `date`, once there are enough check-ins.
    private func wellnessStats(before date: Date) -> Stats? {
        let baseline = wellnessBaseline(before: date)
        guard baseline.count >= ReadinessCalculator.wellnessMinEntries else { return nil }
        return Stats(baseline.map { Double($0.total) })
    }

    /// The usual answer per item over the same window as the total.
    private func itemUsual() -> [Double]? {
        let entries = wellnessBaseline(before: day)
        guard entries.count >= ReadinessCalculator.wellnessMinEntries else { return nil }
        return (0..<5).map { index in
            entries.map { Double(wellnessItems($0)[index].value) }.reduce(0, +) / Double(entries.count)
        }
    }

    private func entry(on date: Date) -> WellnessEntry? {
        input.wellness.first { calendar.isStoredDay($0.day, sameDayAs: date) }
    }

    /// The readiness check-in sign's own rule, so the insight and the sign never disagree.
    private func isLow(_ entry: WellnessEntry) -> Bool {
        component("wellness", on: Days.noon(entry.day))?.status == .deviation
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
        let verdict = component("wellness")
        let baselineCount = wellnessBaseline(before: day).count
        guard verdict?.hasVerdict == true, let stats = wellnessStats(before: day), let usual = itemUsual() else {
            let missing = max(1, ReadinessCalculator.wellnessMinEntries - baselineCount)
            return PersonalInsight(id: "checkIn", headline: t.ciLearning(missing), tone: .learning,
                                   numbers: [InsightNumber(id: "total", label: t.labelToday, value: "\(today.total)/25", tone: .learning)])
        }
        let usualTotal = Int(stats.mean.rounded())
        let low = verdict?.status == .deviation
        let expected = verdict?.status == .expected
        var numbers = [InsightNumber(id: "total", label: t.labelTotal, value: "\(today.total)/25",
                                     usual: t.usually("\(usualTotal)"), tone: low ? .caution : expected ? .neutral : .good)]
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
            } else if let hours = lastNightHours, ReadinessCalculator.isShortNight(hours) {
                meaning.append(t.ciShortNight(hoursText(hours)))
            } else {
                meaning.append(t.ciNoReason)
            }
        } else if expected {
            meaning.append(t.ciAfterMatch)
            if let line = recentMatchLine { meaning.append(line) }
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

        // Off for one very low answer: the sign's own sentence names it, the total itself is not below.
        let focal = verdict?.findings == [.focalItem]
        let headline = focal ? (verdict?.detail ?? t.ciLow(today.total, usualTotal))
            : low ? t.ciLow(today.total, usualTotal) : expected ? (verdict?.detail ?? t.ciOK(today.total, usualTotal)) : t.ciOK(today.total, usualTotal)
        return PersonalInsight(
            id: "checkIn", headline: headline, tone: low ? .caution : expected ? .neutral : .good,
            numbers: numbers, meaning: meaning, watchOut: watchOut, improve: improve, patterns: checkInPatterns()
        )
    }

    private func checkInPatterns() -> [InsightPattern] {
        var patterns: [InsightPattern] = []
        let lookback = dayOffset(-PersonalInsights.patternLookbackDays, from: day)
        var dips: [Double] = []
        var returns: [Int] = []
        for matchDay in matchDays where matchDay >= lookback && matchDay < day {
            guard let stats = wellnessStats(before: matchDay) else { continue }
            if let after = entry(on: dayOffset(1, from: matchDay)), after.ill != true {
                dips.append(stats.mean - Double(after.total))
            }
            let target = stats.mean - ReadinessCalculator.wellnessDropMargin(stats.sd) / 2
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
        if let dip = PatternTest.shift(.checkInDipAfterMatch, dips), dip.difference > 0 {
            patterns.append(InsightPattern(text: labelled(t.ciPatternDip(Format.number(dip.difference, digits: 1, language: language),
                                                                         dips.count), dip),
                                           sampleSize: dips.count))
        }
        let windowStart = dayOffset(-27, from: day)
        let lowDays = input.wellness.filter { Days.noon($0.day) >= windowStart && calendar.storedDay($0.day) <= input.today && isLow($0) }.map { calendar.storedDay($0.day) }
        if lowDays.count >= PersonalInsights.minimumPatternSample {
            let afterMatch = lowDays.filter { low in
                matchDays.contains { let d = daysBetween($0, low); return d >= 0 && d <= 2 }
            }.count
            if Double(afterMatch) / Double(lowDays.count) >= 0.6 {
                patterns.append(InsightPattern(text: t.ciPatternLowAfterMatch(afterMatch, lowDays.count), sampleSize: lowDays.count))
            }
        }
        if let line = loadToNextMorning() { patterns.append(line) }
        return patterns
    }

    /// The previous day's load against the next morning's check-in: hardest third of days against the easiest third.
    func loadToNextMorning() -> InsightPattern? {
        let lookback = dayOffset(-PersonalInsights.patternLookbackDays, from: day)
        var loadByDay: [Date: Double] = [:]
        for session in input.sessions where session.startDate >= lookback && session.startDate <= input.today {
            guard let load = session.load else { continue }
            loadByDay[calendar.startOfDay(for: session.startDate), default: 0] += load
        }
        let pairs = loadByDay.compactMap { loadDay, load -> (day: Date, load: Double, total: Double)? in
            guard let morning = entry(on: dayOffset(1, from: loadDay)), morning.ill != true else { return nil }
            return (loadDay, load, Double(morning.total))
        }.sorted { $0.load < $1.load }
        let third = pairs.count / 3
        guard third >= PatternTest.minimumPerGroup else { return nil }
        let easy = pairs.prefix(third).sorted { $0.day < $1.day }.map(\.total)
        let hard = pairs.suffix(third).sorted { $0.day < $1.day }.map(\.total)
        guard let result = PatternTest.compare(.loadToNextMorning, easy, hard), result.difference > 0 else { return nil }
        return InsightPattern(text: labelled(r.loadNextMorning(Format.number(result.difference, digits: 1, language: language),
                                                               hard.count, easy.count), result),
                              sampleSize: pairs.count)
    }

    // MARK: Recovery curve

    /// Change from the usual on each of the days after the player's matches; `measure` gives the
    /// value of a day and the usual before the match.
    func recoveryCurve(_ measure: (_ date: Date, _ matchDay: Date) -> Double?) -> (deltas: [Int: [Double]], matches: Int) {
        let lookback = dayOffset(-PersonalInsights.patternLookbackDays, from: day)
        var deltas: [Int: [Double]] = [:]
        var matches = 0
        for matchDay in matchDays where matchDay >= lookback && matchDay < day {
            var counted = false
            for offset in 1...PersonalInsights.curveDays {
                let date = dayOffset(offset, from: matchDay)
                // The next match starts its own curve.
                guard date <= day, !context.isMatchDay(date, calendar: calendar), !context.isIll(date, calendar: calendar) else { break }
                if let delta = measure(date, matchDay) {
                    deltas[offset, default: []].append(delta)
                    if offset == 1 { counted = true }
                }
            }
            if counted { matches += 1 }
        }
        return (deltas, matches)
    }

    /// The first day after a match whose average change is smaller than `swc`; 5 when not within 4 days.
    func backOnDay(_ deltas: [Int: [Double]], swc: Double, sign: Double) -> Int {
        for offset in 1...PersonalInsights.curveDays {
            guard let values = deltas[offset], let mean = Stats(values)?.mean else { continue }
            if mean * sign < swc { return offset }
        }
        return PersonalInsights.curveDays + 1
    }

    // MARK: Sleep

    private func lastNights(_ count: Int) -> [SleepNight] {
        let start = dayOffset(-(count - 1), from: day)
        return input.sleep.filter {
            $0.countsAsNight && Days.noon($0.day) >= start && calendar.storedDay($0.day) <= input.today
                && !context.isUnusualNight($0.day, calendar: calendar)
        }
    }

    /// The trend message that replaced the daily flag for habitual sleep under 7 hours.
    var habitualShortSleep: String? {
        let nights = lastNights(ReadinessCalculator.habitualNights)
        guard nights.count >= ReadinessCalculator.habitualMinNights,
              let average = Stats(nights.map(\.hours))?.mean, average < ReadinessCalculator.shortNightHours else { return nil }
        return r.habitualShortSleep(hoursText(average), nights.count).singleFullStops
    }

    func sleep() -> PersonalInsight {
        let short = ReadinessCalculator.shortNightHours
        let median = ReadinessCalculator.sleepMedian(day: day, nights: input.sleep, context: context, calendar: calendar)
        let week = lastNights(7)
        let shortCount = week.filter { $0.hours < short }.count
        let average = week.isEmpty ? nil : week.map(\.hours).reduce(0, +) / Double(week.count)
        let verdict = component("sleep")
        var numbers: [InsightNumber] = []
        var meaning: [String] = []
        var watchOut: [String] = []
        var improve: [String] = []
        let headline: String
        let tone: InsightTone
        if let last = lastNightHours, let verdict {
            let off = verdict.status == .deviation
            if verdict.findings.contains(.shortNight) && off {
                headline = t.slShort(hoursText(last)); tone = .caution
            } else if verdict.findings.contains(.belowUsual) && off, let median {
                headline = t.slBelow(hoursText(last), hoursText(median)); tone = .caution
            } else if off || verdict.status == .expected {
                headline = verdict.detail; tone = off ? .caution : .neutral
            } else if median == nil {
                let nights = input.sleep.filter { Days.noon($0.day) < day && Days.noon($0.day) >= dayOffset(-ReadinessCalculator.sleepWindowNights, from: day) }.count
                headline = t.slLearning(max(1, ReadinessCalculator.sleepMinNights - nights)); tone = .learning
            } else {
                headline = t.slOK(hoursText(last)); tone = .good
            }
            numbers.append(InsightNumber(id: "last", label: t.labelLastNight, value: hoursText(last),
                                         usual: median.map { t.usually(hoursText($0)) }, tone: off ? .caution : .good))
            meaning.append(off ? t.slMeaningShort : t.slMeaningOK)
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

        let offDays = streak("sleep")
        if offDays >= 2 { watchOut.append(t.slStreak(offDays)) }
        if let average, let median, week.count >= 4, average < median - 0.5 {
            watchOut.append(t.slWeekBelow(hoursText(average), hoursText(median)).singleFullStops)
        }
        if let habitual = habitualShortSleep { watchOut.append(habitual) }
        if shortCount >= 3 { improve.insert(t.slTipEarlier, at: 0) }

        var patterns: [InsightPattern] = []
        let lookback = dayOffset(-PersonalInsights.patternLookbackDays, from: day)
        let matchSet = context.matchDays
        let recent = input.sleep.filter { $0.countsAsNight && Days.noon($0.day) >= lookback && calendar.storedDay($0.day) <= input.today
            && !context.isIll(Days.noon($0.day), calendar: calendar) && !context.isUnusualNight($0.day, calendar: calendar) }
            .sorted { calendar.storedDay($0.day) < calendar.storedDay($1.day) }
        let before = recent.filter { matchSet.contains(calendar.storedDay($0.day)) }.map(\.hours)
        let others = recent.filter { !matchSet.contains(calendar.storedDay($0.day)) }.map(\.hours)
        if before.count >= PersonalInsights.minimumSleepPatternNights, others.count >= PersonalInsights.minimumSleepPatternNights,
           let a = Stats(before)?.mean, let b = Stats(others)?.mean {
            if let result = PatternTest.compare(.sleepBeforeMatch, before, others) {
                patterns.append(InsightPattern(text: labelled(t.slPatternBeforeMatch(hoursText(a), hoursText(b), before.count), result),
                                               sampleSize: before.count))
            } else {
                patterns.append(InsightPattern(text: t.slPatternSame(before.count), sampleSize: before.count))
            }
        }
        return PersonalInsight(id: "sleep", headline: headline, tone: tone, numbers: numbers, meaning: meaning,
                               watchOut: watchOut, improve: improve, patterns: patterns)
    }

    // MARK: Resting heart rate

    /// The series today's verdict uses: the strap's morning heart rate or Apple's daily value up to yesterday.
    var restingSeries: ReadinessCalculator.RestingSource {
        ReadinessCalculator.restingSource(today: input.today, apple: input.restingHeartRate, strap: input.morningHeartRate,
                                          context: context, calendar: calendar)
    }

    /// Mean of the last three values minus mean of the first three in the 7-day window.
    func restingChange() -> Int? {
        let start = dayOffset(-6, from: day)
        let values = restingSeries.values.filter { Days.noon($0.day) >= start && calendar.storedDay($0.day) <= input.today }.sorted { $0.day < $1.day }.map(\.value)
        guard values.count >= 6 else { return nil }
        let first = values.prefix(3).reduce(0, +) / 3
        let last = values.suffix(3).reduce(0, +) / 3
        return Int((last - first).rounded())
    }

    func restingHeartRate() -> PersonalInsight {
        let series = restingSeries
        guard let verdict = ReadinessCalculator.restingVerdict(day: day, values: series.values, context: context, calendar: calendar) else {
            return PersonalInsight(id: "restingHeartRate", headline: t.rhLearning, tone: .learning)
        }
        let elevated = !verdict.findings.isEmpty
        // A morning shown as affected (EveningContext.swift): the numbers stay, the verdict and the advice do not.
        let shown = affectedSign("restingHR")
        let plain = shown != nil
        let below = !elevated && verdict.mean < verdict.band.lowerBound
        let nowValue = Int(verdict.mean.rounded()), usualValue = Int(verdict.median.rounded())
        // The headline quotes the 7-day average, or the high days when only the acute rule lifted the sign (the
        // average can still be at or under the usual then), in numbers that agree with the usual range next to it.
        let acuteOnly = verdict.findings.contains(.acuteRise) && !verdict.findings.contains(.sustainedRise)
        let quoted = ReadinessCalculator.quote([acuteOnly ? verdict.acutePeak ?? verdict.latest : verdict.mean],
                                               against: verdict.band, language: language)
        var numbers = [InsightNumber(id: "average", label: t.labelAverage7, value: "\(nowValue) \(t.bpm)",
                                     usual: t.usually("\(usualValue) \(t.bpm)"),
                                     tone: plain ? .neutral : elevated ? .caution : .good),
                       InsightNumber(id: "range", label: t.labelUsualRange, value: "\(quoted.low)–\(quoted.high) \(t.bpm)")]
        let change = restingChange()
        if let change {
            numbers.append(InsightNumber(id: "change", label: t.labelChange7, value: "\(signed(change)) \(t.bpm)",
                                         tone: change >= 3 ? .caution : .neutral))
        }
        var meaning: [String] = []
        if plain, let detail = shown?.detail {
            meaning.append(detail)
        } else if elevated {
            meaning.append(t.rhMeaningHigh)
            let lowCheckIn = component("wellness")?.status == .deviation
            let shortNight = component("sleep")?.status == .deviation
            if lowCheckIn || shortNight { meaning.append(t.rhMeaningTogether) }
        } else {
            meaning.append(below ? t.rhMeaningLow : t.rhMeaningOK)
        }
        let monthAgoStart = dayOffset(-37, from: day), monthAgoEnd = dayOffset(-30, from: day)
        let monthAgo = series.values.filter { Days.noon($0.day) >= monthAgoStart && calendar.storedDay($0.day) <= monthAgoEnd }.map(\.value)
        if monthAgo.count >= 4, let past = Stats(monthAgo) {
            let drop = Int((past.mean - verdict.mean).rounded())
            if drop >= Int(PatternTest.restingSWC) { meaning.append(t.rhFalling(drop)) }
        }
        var watchOut: [String] = []
        if let change, change >= 3 { watchOut.append(t.rhRising(change)) }
        let improve = elevated && !plain ? [t.rhTipHigh] : []

        var patterns: [InsightPattern] = []
        let curve = recoveryCurve { date, matchDay in
            guard let value = series.values.first(where: { calendar.isStoredDay($0.day, sameDayAs: date) })?.value,
                  let median = Stats.median(ReadinessCalculator.restingWindows(day: matchDay, days: series.values, context: context,
                                                                               calendar: calendar).baseline) else { return nil }
            return value - median
        }
        if let shift = PatternTest.shift(.restingAfterMatch, curve.deltas[1] ?? []), shift.difference > 0 {
            let back = backOnDay(curve.deltas, swc: PatternTest.restingSWC, sign: 1)
            patterns.append(InsightPattern(text: labelled(r.restingAfterMatch(Int(shift.difference.rounded()), back, curve.matches), shift),
                                           sampleSize: curve.matches))
        }
        let headline = elevated ? t.rhHigh(quoted.values[0], usualValue) : below ? t.rhLow(quoted.values[0], usualValue) : t.rhOK(quoted.values[0])
        return PersonalInsight(id: "restingHeartRate", headline: headline,
                               tone: plain ? .neutral : elevated ? .caution : .good, numbers: numbers, meaning: meaning,
                               watchOut: watchOut, improve: improve, patterns: patterns)
    }

    // MARK: HRV

    func hrv() -> PersonalInsight? {
        guard !input.morningHRV.isEmpty else { return nil }
        let windows = ReadinessCalculator.hrvWindows(day: day, values: input.morningHRV, context: context, calendar: calendar)
        let ms = { (ln: Double) in Int(exp(ln).rounded()) }
        guard windows.recent.count >= ReadinessCalculator.hrvRecentMin,
              let usual = ReadinessCalculator.hrvBaseline(windows.baseline, calendar: calendar),
              let now = Stats(windows.recent.map(\.value)) else {
            let missing = max(0, ReadinessCalculator.hrvRecentMin - windows.recent.count)
                + max(0, ReadinessCalculator.hrvBaselineMin - windows.baseline.count)
            return PersonalInsight(id: "hrv", headline: t.hvLearning(max(1, missing)), tone: .learning,
                                   improve: windows.recent.count < ReadinessCalculator.hrvRecentMin ? [t.hvTipRegular(windows.recent.count)] : [])
        }
        let verdict = component("hrv")
        let low = verdict?.status == .deviation
        let findings = verdict?.findings ?? []
        // A morning shown as affected (EveningContext.swift): the headline and the numbers stay, the verdict does not.
        let shown = affectedSign("hrv")
        let plain = shown != nil
        let high = !low && findings.contains(.aboveUsual)
        // Off for two very low mornings while the week is in range: the headline quotes this morning.
        let today = input.morningHRV.first { calendar.isStoredDay($0.day, sameDayAs: day) }?.value
        let sharpOnly = findings.contains(.sharpDrop) && !findings.contains(.belowUsual)
        let quoted = ReadinessCalculator.quote([exp(sharpOnly ? today ?? now.mean : now.mean)],
                                               against: exp(usual.band.lowerBound)...exp(usual.band.upperBound), language: language)
        let numbers = [
            InsightNumber(id: "average", label: t.labelAverage7, value: "\(ms(now.mean)) ms", usual: t.usually("\(ms(usual.mean)) ms"),
                          tone: plain ? .neutral : low ? .caution : .good),
            InsightNumber(id: "range", label: t.labelUsualRange, value: "\(quoted.low)–\(quoted.high) ms"),
            InsightNumber(id: "count", label: t.labelMeasurementsWeek, value: "\(windows.recent.count)",
                          tone: windows.recent.count < ReadinessCalculator.hrvReliableMin ? .neutral : .good),
        ]
        var watchOut: [String] = []
        let offDays = streak("hrv")
        if offDays >= 3 { watchOut.append(t.hvStreak(offDays)) }
        var improve: [String] = []
        if windows.recent.count < ReadinessCalculator.hrvReliableMin { improve.append(t.hvTipRegular(windows.recent.count)) }

        var patterns: [InsightPattern] = []
        let swc = PatternTest.hrvSWC(baselineSD: usual.sd) * 100
        let curve = recoveryCurve { date, matchDay in
            guard let value = input.morningHRV.first(where: { calendar.isStoredDay($0.day, sameDayAs: date) })?.value,
                  let before = ReadinessCalculator.hrvBaseline(
                    ReadinessCalculator.hrvWindows(day: matchDay, values: input.morningHRV, context: context, calendar: calendar).baseline,
                    calendar: calendar) else { return nil }
            return (value - before.mean) * 100
        }
        if let shift = PatternTest.shift(.hrvAfterMatch, curve.deltas[1] ?? [], swc: swc), shift.difference < 0 {
            let back = backOnDay(curve.deltas, swc: swc, sign: -1)
            patterns.append(InsightPattern(text: labelled(r.hrvAfterMatch(Int((-shift.difference).rounded()), back, curve.matches), shift),
                                           sampleSize: curve.matches))
        }
        let headline = low ? t.hvLow(quoted.values[0], ms(usual.mean))
            : high ? t.hvHigh(quoted.values[0], ms(usual.mean)) : t.hvOK(quoted.values[0])
        return PersonalInsight(id: "hrv", headline: headline,
                               tone: plain ? .neutral : low ? .caution : .good, numbers: numbers,
                               meaning: (plain ? [] : [low ? t.hvMeaningLow : t.hvMeaningOK])
                                   + ((shown ?? verdict).map { [$0.detail] } ?? []),
                               watchOut: watchOut, improve: improve, patterns: patterns)
    }

    // MARK: Load

    var loadTrend: LoadTrend { input.load ?? ReadinessCalculator.loadTrend(input.sessions, now: input.today, calendar: calendar) }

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
        if trend.pause != nil {
            headline = t.ldPaused; tone = .neutral
            meaning.append(trend.pauseSentence(language: language) ?? "")
        } else if let percent = trend.percent {
            if trend.isWellAbove {
                headline = t.ldAbove(percent); tone = .caution; meaning.append(t.ldMeaningAbove)
            } else if trend.isWellBelow {
                headline = t.ldBelow(percent); tone = .neutral; meaning.append(t.ldMeaningBelow)
            } else {
                headline = t.ldUsual(percent); tone = .good; meaning.append(t.ldMeaningUsual)
            }
        } else {
            headline = t.ldLearning; tone = .learning
            if let weeks = trend.learningWeeksLeft { improve.append(t.ldTipLearning(weeks)) }
        }
        if trend.includesEstimate { meaning.append(t.ldIncludesEstimate) }
        if let gap = congestedGap { watchOut.append(t.ldCongested(gap)) }
        if noEffort > 0 { improve.insert(t.ldTipEffort(noEffort, lastMonth.count), at: 0) }

        var patterns: [InsightPattern] = []
        // The same loads as the card above (decision Z6): estimated sessions and logged extras count, not only the rated ones.
        let monthStart = dayOffset(-27, from: day)
        let monthLoads: [(kind: SessionKind, load: Double)] = input.memory.map { memory in
            memory.loads.filter { $0.start >= monthStart && $0.start <= input.today }.map { ($0.kind, $0.load) }
        } ?? lastMonth.compactMap { session in session.load.map { (session.kind, $0) } }
        let total = monthLoads.reduce(0) { $0 + $1.load }
        let matchLoads = monthLoads.filter { $0.kind == .match }
        if total > 0, matchLoads.count >= 2 {
            let share = Int((matchLoads.reduce(0) { $0 + $1.load } / total * 100).rounded())
            patterns.append(InsightPattern(text: t.ldPatternMatchShare(share), sampleSize: monthLoads.count))
        }
        if let line = loadToNextMorning() { patterns.append(line) }
        return PersonalInsight(id: "load", headline: headline, tone: tone, numbers: numbers, meaning: meaning,
                               watchOut: watchOut, improve: improve, patterns: patterns)
    }

    // MARK: Day suggestion

    func dayAdvice() -> PersonalInsight {
        let advice = input.advice ?? DayPlanner.advise(DayContext(
            today: input.today, fixtures: input.fixtures,
            recordedMatches: input.sessions.filter { $0.kind == .match }.map(\.startDate), manualNextMatch: nil,
            readiness: evaluated, lastNightHours: lastNightHours, load: loadTrend, calendar: calendar
        ).with(memory: input.memory), calendar: calendar)
        var numbers: [InsightNumber] = []
        if let since = daysSinceLastMatch, let matchDay = matchDays.first {
            numbers.append(InsightNumber(id: "since", label: t.labelSinceMatch,
                                         value: [t.ago(since), opponent(on: matchDay)].compactMap { $0 }.joined(separator: " · ")))
        }
        if let next = daysToNextMatch, let fixture = nextFixture {
            numbers.append(InsightNumber(id: "next", label: t.labelNextMatch, value: "\(t.inDays(next)) · \(fixture.opponent)"))
        }
        if let percent = loadTrend.percent {
            numbers.append(InsightNumber(id: "load", label: t.labelLoad, value: "\(percent) %",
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
