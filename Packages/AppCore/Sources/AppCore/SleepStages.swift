import Foundation

// Sleep stages from Apple Health: minutes per stage of the main sleep, the player's own usual range
// per stage and patterns from their own data. docs/research/SLEEP_STAGES.md: consumer stage
// estimates are much less accurate than total sleep and differ between devices, so there are no
// population targets, only nights of one device are compared, a single night is never flagged (only
// a week clearly off the player's own range), and every number is described, never graded.

public enum SleepStage: String, Codable, Sendable, CaseIterable, Identifiable {
    case awake, rem, core, deep

    public var id: String { rawValue }

    /// When two samples of one source cover the same moment, the more specific stage wins.
    var priority: Int {
        switch self {
        case .awake: 1
        case .core: 3
        case .rem: 4
        case .deep: 5
        }
    }
}

/// Time per stage in the main sleep of one night, from the first to the last asleep sample.
public struct SleepStageBreakdown: Codable, Sendable, Hashable {
    public var awakeSeconds: Double
    public var remSeconds: Double
    public var coreSeconds: Double
    public var deepSeconds: Double
    /// Asleep without a stage, usually a sample from another writer of the same app.
    public var unspecifiedSeconds: Double
    /// Deep and REM sleep in the first half of the main sleep; `nil` when not known.
    public var deepFirstHalfSeconds: Double?
    public var remFirstHalfSeconds: Double?

    /// A night needs stages for at least this share of its sleep (our choice).
    public static let minimumStagedShare = 0.8

    public init(awakeSeconds: Double, remSeconds: Double, coreSeconds: Double, deepSeconds: Double,
                unspecifiedSeconds: Double = 0, deepFirstHalfSeconds: Double? = nil, remFirstHalfSeconds: Double? = nil) {
        self.awakeSeconds = awakeSeconds
        self.remSeconds = remSeconds
        self.coreSeconds = coreSeconds
        self.deepSeconds = deepSeconds
        self.unspecifiedSeconds = unspecifiedSeconds
        self.deepFirstHalfSeconds = deepFirstHalfSeconds
        self.remFirstHalfSeconds = remFirstHalfSeconds
    }

    /// One source's samples between the start and the end of its main sleep. Where samples overlap,
    /// deep wins over REM, REM over core, any sleep over awake; "in bed" is ignored. `nil` when less
    /// than `minimumStagedShare` of the sleep has a stage.
    public init?(samples: [HealthSleepSample], from start: Date, to end: Date) {
        let relevant = samples.filter { ($0.isAsleep || $0.stage != nil) && $0.end > start && $0.start < end && $0.end > $0.start }
        guard end > start, !relevant.isEmpty else { return nil }
        let middle = start.addingTimeInterval(end.timeIntervalSince(start) / 2)
        var points = Set([start, end, middle])
        for sample in relevant {
            points.insert(max(sample.start, start))
            points.insert(min(sample.end, end))
        }
        let sorted = points.sorted()
        var seconds: [SleepStage: Double] = [:]
        var unspecified = 0.0, deepEarly = 0.0, remEarly = 0.0
        for (from, to) in zip(sorted, sorted.dropFirst()) {
            let covering = relevant.filter { $0.start <= from && $0.end >= to }
            guard !covering.isEmpty else { continue }
            let duration = to.timeIntervalSince(from)
            let stage = covering.compactMap(\.stage).max { $0.priority < $1.priority }
            if covering.contains(where: \.isAsleep) && (stage == nil || stage == .awake) {
                unspecified += duration
                continue
            }
            guard let stage else { continue }
            seconds[stage, default: 0] += duration
            if to <= middle {
                if stage == .deep { deepEarly += duration }
                if stage == .rem { remEarly += duration }
            }
        }
        self.init(awakeSeconds: seconds[.awake] ?? 0, remSeconds: seconds[.rem] ?? 0, coreSeconds: seconds[.core] ?? 0,
                  deepSeconds: seconds[.deep] ?? 0, unspecifiedSeconds: unspecified, deepFirstHalfSeconds: deepEarly,
                  remFirstHalfSeconds: remEarly)
        guard asleepSeconds > 0, stagedSeconds >= Self.minimumStagedShare * asleepSeconds - 1e-6 else { return nil }
    }

    public func seconds(_ stage: SleepStage) -> Double {
        switch stage {
        case .awake: awakeSeconds
        case .rem: remSeconds
        case .core: coreSeconds
        case .deep: deepSeconds
        }
    }

    public func minutes(_ stage: SleepStage) -> Int {
        Int((seconds(stage) / 60).rounded())
    }

    /// REM, core and deep.
    public var stagedSeconds: Double { remSeconds + coreSeconds + deepSeconds }

    /// All sleep of the main sleep, with or without a stage.
    public var asleepSeconds: Double { stagedSeconds + unspecifiedSeconds }

    /// The stage's share of the staged sleep; `nil` for awake.
    public func share(_ stage: SleepStage) -> Double? {
        guard stage != .awake, stagedSeconds > 0 else { return nil }
        return seconds(stage) / stagedSeconds
    }

    /// How much of the stage fell in the first half of the night; deep and REM only.
    public func firstHalfShare(_ stage: SleepStage) -> Double? {
        let total = seconds(stage)
        guard total > 0 else { return nil }
        switch stage {
        case .deep: return deepFirstHalfSeconds.map { $0 / total }
        case .rem: return remFirstHalfSeconds.map { $0 / total }
        case .awake, .core: return nil
        }
    }
}

/// Where a stage's usual range and last night sit on the stage's own scale, as shares of its length.
public struct SleepStageGauge: Sendable, Hashable {
    public var bandStart: Double
    public var bandEnd: Double
    public var dot: Double

    /// The scale leaves the width of the range free on both sides (at least `narrowest` minutes), never goes under
    /// zero and stretches to hold a night far outside the range.
    init(minutes: Int, usual: ClosedRange<Int>, narrowest: Double) {
        let low = Double(usual.lowerBound), high = Double(usual.upperBound), value = Double(minutes)
        let room = max(high - low, narrowest)
        let start = max(0, min(low - room, value - room / 4))
        let end = max(high + room, value + room / 4)
        bandStart = (low - start) / (end - start)
        bandEnd = (high - start) / (end - start)
        dot = (value - start) / (end - start)
    }
}

/// One stage of last night on the Sleep sheet.
public struct SleepStageRow: Sendable, Hashable, Identifiable {
    public enum Deviation: String, Sendable, Hashable {
        case above, below
    }

    public var stage: SleepStage
    public var id: String { stage.rawValue }
    public var name: String
    public var minutes: Int
    public var value: String
    /// "21 % of sleep"; `nil` for awake.
    public var share: String?
    /// "usually 55–80 min" once there are enough nights.
    public var usual: String?
    public var usualMinutes: ClosedRange<Int>?
    /// The last 7 nights clearly above or below the usual range.
    public var deviation: Deviation?
    public var deviationText: String?
    /// "75 % of it in the first half of the night", deep and REM.
    public var firstHalf: String?

    /// `nil` without a usual range.
    public var gauge: SleepStageGauge? {
        usualMinutes.map { SleepStageGauge(minutes: minutes, usual: $0, narrowest: SleepStages.deviationMinutes(stage)) }
    }
}

public struct SleepStageReport: Sendable, Hashable {
    public enum Status: Sendable, Hashable {
        /// Last night has stages and the usual ranges are known.
        case ready
        /// Last night has stages; too few earlier nights for the usual ranges.
        case learning
        /// Earlier nights have stages, last night has none.
        case noStagesLastNight
        /// No night in the window has stages: an older watch or a device without stages.
        case noStages
        /// No night recorded last night.
        case noNight
    }

    public var status: Status
    public var lastNight: SleepStageBreakdown?
    /// Awake, REM, core, deep: the order of the bar.
    public var rows: [SleepStageRow]
    /// Why there are no stages or no usual range yet.
    public var note: String?
    /// With a week below the usual: the nights were shorter too, which takes mostly REM and core sleep.
    public var context: String?
    public var patterns: [InsightPattern]
    /// Staged nights in the window the usual range comes from.
    public var usualNights: Int
    /// One line when the usual range started again because the watch's operating system got a new major version.
    public var newSeries: String?

    /// SLEEP_STAGES 5.2 point 4 and 6.4: the note that stages are an estimate stays under everything that shows stage
    /// minutes, the last night's bar or the patterns from earlier nights (which remain when last night has no stages).
    public var showsAccuracyNote: Bool { lastNight != nil || !patterns.isEmpty }

    /// The one line under the stages: that they are an estimate and, where rows with a usual range are on the
    /// screen, what the band and the dot mean.
    public func caption(rowsShown: Bool, language: AppLanguage = .current) -> String {
        let t = L10n.sleepStages(language)
        guard rowsShown, rows.contains(where: { $0.usualMinutes != nil }) else { return t.estimateNote }
        return t.estimateNote + " " + t.gaugeNote
    }
}

/// What a stage does, what helps and disrupts it, and how far the watch can be trusted.
public struct SleepStageGuide: Sendable, Hashable, Identifiable {
    public var stage: SleepStage
    public var id: String { stage.rawValue }
    public var title: String
    public var summary: String
    public var what: String
    public var helps: [String]
    public var disrupts: [String]
    public var accuracy: String
    public var evidence: String
}

public enum SleepStages {
    /// Nights before last night the usual range comes from, and how many of them need stages.
    public static let windowNights = 28
    public static let minimumNights = 14
    /// The recent week compared with the usual range, and how many of its nights need stages.
    static let recentNights = 7
    static let recentMinimum = 5
    /// A week is flagged when its median is outside the usual median ± one robust spread and at least
    /// this far from the usual median (our choice, docs/research/SLEEP_STAGES.md 6.3).
    static func deviationMinutes(_ stage: SleepStage) -> Double {
        switch stage {
        case .awake: 10
        case .rem, .deep: 15
        case .core: 30
        }
    }
    /// A flagged week names shorter nights when their median is at least this much under the usual.
    static let shorterNightsMinutes = 30.0
    /// Smallest difference between two groups of nights worth showing as a pattern (our choice).
    static func patternMinutes(_ stage: SleepStage) -> Double {
        stage == .core ? 20 : 10
    }
    /// Minutes are shown as "1 h 40 min" from this many minutes up.
    static let hoursFromMinutes = 120
    /// Nights with less sleep stay out of the statistics (SLEEP_STAGES.md 6.1; Apple writes no stages for them).
    static let minimumStatisticsHours = 3.0

    static func countsInStatistics(_ stages: SleepStageBreakdown) -> Bool {
        stages.asleepSeconds >= minimumStatisticsHours * 3600
    }

    public static func guide(_ stage: SleepStage, language: AppLanguage = .current) -> SleepStageGuide {
        L10n.sleepStages(language).guide(stage)
    }

    public static func report(_ input: PersonalInsightInput, calendar: Calendar, language: AppLanguage = .current) -> SleepStageReport {
        let t = L10n.sleepStages(language)
        let day = calendar.startOfDay(for: input.today)
        let matches = PlayedMatch.from(sessions: input.sessions, fixtures: input.fixtures, now: input.today, calendar: calendar)
        let context = ReadinessContext(matches: matches, wellness: input.wellness, calendar: calendar, sleepProfile: input.sleepProfile)
        let latestStaged = input.sleep.filter { $0.stages != nil && calendar.storedDay($0.day) <= input.today }.max { $0.day < $1.day }
        let source = latestStaged?.stagesFrom?.id
        let major = latestStaged?.stagesOSMajor
        /// Stage numbers of different major versions of the watch's system are not comparable (SLEEP_STAGES.md 6.7).
        func sameSeries(_ night: SleepNight) -> Bool {
            major == nil || night.stagesOSMajor == nil || night.stagesOSMajor == major
        }
        let patterns = Self.patterns(input, source: source, major: major, context: context, calendar: calendar, language: language)
        /// Nights of 3 h or more with stages of the reference device from `first` to `last` days before today, without ill days.
        func staged(from first: Int, to last: Int) -> [SleepNight] {
            let start = calendar.date(byAdding: .day, value: -first, to: day) ?? day
            let end = calendar.date(byAdding: .day, value: -last, to: day) ?? day
            return input.sleep.filter {
                let noon = Days.noon($0.day)
                return noon >= start && calendar.startOfDay(for: noon) <= end && $0.stages.map(countsInStatistics) == true
                    && $0.stagesFrom?.id == source && sameSeries($0) && !context.isIll(noon, calendar: calendar)
                    && !context.isUnusualNight(noon, calendar: calendar)
            }
        }
        let baseline = staged(from: windowNights, to: 1)
        let newSeries = Self.newSeriesLine(input.sleep, source: source, major: major, calendar: calendar, language: language)
        func empty(_ status: SleepStageReport.Status, note: String? = nil) -> SleepStageReport {
            SleepStageReport(status: status, lastNight: nil, rows: [], note: note, context: nil, patterns: patterns,
                             usualNights: baseline.count, newSeries: newSeries)
        }

        guard let night = input.sleep.first(where: { calendar.isSameDay($0.day, day) }) else {
            return empty(.noNight)
        }
        guard let stages = night.stages else {
            if latestStaged == nil { return empty(.noStages, note: night.source.map { t.noStagesSource($0.name) } ?? t.noStages) }
            return empty(.noStagesLastNight, note: t.noStagesLastNight)
        }

        let ready = baseline.count >= minimumNights
        let recent = staged(from: recentNights - 1, to: 0)
        var weekBelow = false
        let rows = SleepStage.allCases.map { stage -> SleepStageRow in
            let minutes = stages.seconds(stage) / 60
            var row = SleepStageRow(stage: stage, name: t.name(stage), minutes: Int(minutes.rounded()), value: "",
                                    share: stages.share(stage).map { t.share(Int(($0 * 100).rounded())) },
                                    firstHalf: stages.firstHalfShare(stage).map { t.firstHalf(Int(($0 * 100).rounded())) })
            let usualValues = baseline.compactMap { $0.stages.map { $0.seconds(stage) / 60 } }
            var largest = minutes
            var weekMedian: Double?
            if ready, let median = Stats.median(usualValues) {
                let spread = Stats.robustSpread(usualValues)
                let low = max(0, Int((median - spread).rounded())), high = Int((median + spread).rounded())
                row.usualMinutes = low...high
                largest = max(largest, Double(high))
                if recent.count >= recentMinimum, let week = Stats.median(recent.compactMap { $0.stages.map { $0.seconds(stage) / 60 } }) {
                    let distance = week - median
                    // Outside the range in the minutes the row shows, so "median 105 min" never sits next to "usually 45–105".
                    let shown = Int(week.rounded())
                    if shown < low || shown > high, abs(distance) >= deviationMinutes(stage) {
                        row.deviation = distance > 0 ? .above : .below
                        weekMedian = week
                        largest = max(largest, week)
                        if distance < 0, stage != .awake { weekBelow = true }
                    }
                }
            }
            let hours = largest >= Double(hoursFromMinutes)
            row.value = duration(Int(minutes.rounded()), hours: hours, language: language)
            if let range = row.usualMinutes {
                row.usual = t.usual(hours ? duration(range.lowerBound, hours: true, language: language) : "\(range.lowerBound)",
                                    duration(range.upperBound, hours: hours, language: language))
            }
            if let weekMedian, let deviation = row.deviation {
                let text = duration(Int(weekMedian.rounded()), hours: hours, language: language)
                row.deviationText = deviation == .above ? t.weekAbove(text) : t.weekBelow(text)
            }
            return row
        }

        var shorter: String?
        if weekBelow, let week = Stats.median(recent.map { $0.asleepSeconds / 60 }),
           let usual = Stats.median(baseline.map { $0.asleepSeconds / 60 }), usual - week >= shorterNightsMinutes {
            let s = L10n.strings(language)
            shorter = t.shorterNights(s.hours(Int(week.rounded())), s.hours(Int(usual.rounded())))
        }

        return SleepStageReport(status: ready ? .ready : .learning, lastNight: stages, rows: rows,
                                note: ready ? nil : t.learning(minimumNights - baseline.count), context: shorter,
                                patterns: patterns, usualNights: baseline.count, newSeries: newSeries)
    }

    /// "Your watch probably got a new sleep algorithm with watchOS 27 (from 12 November) ..." when nights of the same Apple Watch
    /// carry an older major version before the first night of the current one. The date is the first night recorded on it.
    static func newSeriesLine(_ sleep: [SleepNight], source: String?, major: Int?, calendar: Calendar,
                              language: AppLanguage) -> String? {
        guard let major else { return nil }
        let own = sleep.filter { $0.stages != nil && $0.stagesFrom?.id == source && $0.stagesOSMajor != nil }
            .sorted { $0.day < $1.day }
        guard let lastOld = own.last(where: { $0.stagesOSMajor != major }),
              let first = own.first(where: { $0.day > lastOld.day && $0.stagesOSMajor == major }) else { return nil }
        let date = ScheduleFormat.dayMonth(calendar.storedDay(first.day), language: language, timeZone: calendar.timeZone)
        return L10n.sleepProfile(language).stagesNewAlgorithm(String(major), date)
    }

    /// "45 min", or "4 h 5 min" in a row whose numbers reach two hours.
    static func duration(_ minutes: Int, hours: Bool, language: AppLanguage) -> String {
        hours ? L10n.strings(language).hours(minutes) : L10n.sleepStages(language).minutes(minutes)
    }

    // MARK: Patterns

    /// Evening habits and matches against the stages of the night after, each with at least eight
    /// nights per group (PatternTest). Alcohol and caffeine leave out the nights after a match,
    /// as the habit diary does; ill days are left out everywhere.
    static func patterns(_ input: PersonalInsightInput, source: String?, major: Int? = nil, context: ReadinessContext,
                         calendar: Calendar, language: AppLanguage) -> [InsightPattern] {
        let t = L10n.sleepStages(language)
        let day = calendar.startOfDay(for: input.today)
        let lookback = calendar.date(byAdding: .day, value: -PersonalInsights.patternLookbackDays, to: day) ?? day
        var nights: [Date: SleepStageBreakdown] = [:]
        for night in input.sleep {
            let key = calendar.storedDay(night.day)
            guard key >= lookback && key <= input.today else { continue }
            if let stages = night.stages, countsInStatistics(stages), night.stagesFrom?.id == source,
               major == nil || night.stagesOSMajor == nil || night.stagesOSMajor == major,
               !context.isIll(key, calendar: calendar), !context.isUnusualNight(key, calendar: calendar) {
                nights[key] = stages
            }
        }
        guard !nights.isEmpty else { return [] }
        var entries: [Date: WellnessEntry] = [:]
        for entry in input.wellness { entries[calendar.storedDay(entry.day)] = entry }
        let afterMatch = Set(nights.keys.filter { context.daysAfterMatch($0, calendar: calendar) == 1 })

        func compare(_ pattern: PatternTest.Pattern, _ with: Set<Date>, _ without: Set<Date>, _ stage: SleepStage,
                     _ text: @Sendable (String, String, Int, Int) -> String) -> InsightPattern? {
            let a = with.sorted().compactMap { nights[$0].map { $0.seconds(stage) / 60 } }
            let b = without.sorted().compactMap { nights[$0].map { $0.seconds(stage) / 60 } }
            guard let result = PatternTest.compare(pattern, a, b, swc: patternMinutes(stage)) else { return nil }
            let minutes = Int(abs(result.difference).rounded())
            let amount = result.difference < 0 ? t.shorter(minutes) : t.longer(minutes)
            return InsightPattern(text: text(t.inSentence(stage), amount, a.count, b.count) + " " + PatternTest.label(result, language: language),
                                  sampleSize: a.count)
        }

        var patterns: [InsightPattern] = []
        let habitNights = Set(nights.keys).subtracting(afterMatch)
        let heavy = habitNights.filter { entries[$0]?.alcohol == .threeOrMore }
        let anyDrink = habitNights.filter { entries[$0].flatMap(\.alcohol).map { $0 != .zero } ?? false }
        let noDrink = habitNights.filter { entries[$0]?.alcohol == .zero }
        if heavy.count >= PatternTest.minimumPerGroup {
            if let line = compare(.stagesAlcoholREM, heavy, noDrink, .rem, t.patternHeavyDrinks) { patterns.append(line) }
        } else if let line = compare(.stagesAlcoholREM, anyDrink, noDrink, .rem, t.patternDrinks) {
            patterns.append(line)
        }

        let evening = Set(nights.keys.filter { context.followsEveningMatch($0, calendar: calendar) })
        let useEvening = evening.count >= PatternTest.minimumPerGroup
        let matchNights = useEvening ? evening : afterMatch
        let others = Set(nights.keys).subtracting(afterMatch)
        for stage in [SleepStage.deep, .rem] {
            if let line = compare(stage == .deep ? .stagesMatchDeep : .stagesMatchREM, matchNights, others, stage, useEvening ? t.patternEveningMatch : t.patternMatch) {
                patterns.append(line)
            }
        }

        let late = habitNights.filter { entries[$0]?.lateCaffeine == true }
        let notLate = habitNights.filter { entries[$0]?.lateCaffeine == false }
        if let line = compare(.stagesCaffeineDeep, late, notLate, .deep, t.patternCaffeine) { patterns.append(line) }
        return patterns
    }
}
