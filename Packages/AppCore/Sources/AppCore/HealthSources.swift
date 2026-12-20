import Foundation

/// An app or device that writes to Apple Health: an Apple Watch, the Oura or Garmin Connect app.
public struct HealthSource: Codable, Sendable, Hashable, Identifiable {
    /// The writing app's bundle identifier; every Apple Watch writes under its own.
    public var id: String
    public var name: String
    public var isAppleWatch: Bool

    public init(id: String, name: String, isAppleWatch: Bool) {
        self.id = id
        self.name = name
        self.isAppleWatch = isAppleWatch
    }
}

/// One sleep analysis sample as Health stores it.
public struct HealthSleepSample: Sendable, Hashable {
    public var source: HealthSource
    public var start: Date
    public var end: Date
    /// Any asleep stage. "In bed" and "awake" samples are not sleep.
    public var isAsleep: Bool
    /// `nil` for "in bed" and for sleep without a stage (older watches, rings that write only "asleep").
    public var stage: SleepStage?
    /// The major version of the operating system that wrote the sample (`HKSourceRevision.operatingSystemVersion`: the
    /// watchOS version for an Apple Watch); `nil` when Health does not tell.
    public var osMajor: Int?

    public init(source: HealthSource, start: Date, end: Date, isAsleep: Bool, stage: SleepStage? = nil, osMajor: Int? = nil) {
        self.source = source
        self.start = start
        self.end = end
        self.isAsleep = isAsleep
        self.stage = stage
        self.osMajor = osMajor
    }
}

/// One quantity sample, such as a day's resting heart rate.
public struct HealthValueSample: Sendable, Hashable {
    public var source: HealthSource
    public var date: Date
    public var value: Double

    public init(source: HealthSource, date: Date, value: Double) {
        self.source = source
        self.date = date
        self.value = value
    }
}

/// Which writer the player trusts for one kind of data.
public enum HealthSourceChoice: Codable, Sendable, Hashable {
    case automatic
    /// A `HealthSource.id`; nights or days it has no data for fall back to automatic.
    case source(String)
}

/// How much data a source wrote recently, for the settings screen.
public struct HealthSourceUsage: Sendable, Hashable, Identifiable {
    public var source: HealthSource
    /// Nights for sleep, days for resting heart rate.
    public var count: Int
    public var id: String { source.id }

    public init(source: HealthSource, count: Int) {
        self.source = source
        self.count = count
    }
}

/// Several devices may write the same night or day to Health (a watch and a ring). Their values
/// are never added up: each night or day takes exactly one source.
public enum HealthSourceSelector {
    /// Sleep samples of one source further apart than this are separate episodes (a nap after a night).
    public static let episodeGap: TimeInterval = 2 * 3600
    /// Nights this close count as equally complete; Apple Watch then wins.
    public static let tieMargin: TimeInterval = 10 * 60

    // MARK: Sleep

    /// One night per day: the user's chosen source when it has that night, else the source with the most complete night
    /// (longest main sleep), Apple Watch winning a tie. The night's sleep is that source's whole sleep in the 24 hours up to
    /// the wake-up, naps included (`nightsBySource`). Its stages come from the device that measures them (`pickStages`,
    /// decision Z10), which can be another one.
    public static func sleepNights(_ samples: [HealthSleepSample], choice: HealthSourceChoice,
                                   calendar: Calendar) -> [SleepNight] {
        let bySource = Dictionary(grouping: samples, by: \.source.id)
        return nightsBySource(samples, calendar: calendar).compactMap { day, candidates in
            pick(candidates, choice: choice).map { night in
                let staged = pickStages(candidates, samples: bySource, choice: choice)
                return SleepNight(day: day, asleepSeconds: night.total, source: night.source, endedAt: night.end,
                                  stages: staged?.stages, stageSource: staged?.source, startedAt: night.start,
                                  stagesOSMajor: staged?.osMajor)
            }
        }
        .sorted { $0.day < $1.day }
    }

    /// Sources with at least one night since `since`, most nights first.
    public static func sleepUsage(_ samples: [HealthSleepSample], since: Date, calendar: Calendar) -> [HealthSourceUsage] {
        var counts: [String: HealthSourceUsage] = [:]
        for (day, candidates) in nightsBySource(samples, calendar: calendar) where day >= calendar.startOfDay(for: since) {
            for candidate in candidates.values {
                counts[candidate.source.id, default: HealthSourceUsage(source: candidate.source, count: 0)].count += 1
            }
        }
        return ordered(Array(counts.values))
    }

    /// `seconds` is the main sleep, which picks the source; `total` is all of that source's sleep that belongs to the
    /// night; `start` and `end` span the whole night, the first start and the last end of its parts (see `nightsBySource`).
    typealias Night = (source: HealthSource, seconds: TimeInterval, start: Date, end: Date, total: TimeInterval)

    /// Per day and source, that source's main sleep episode ending on that day (asleep time), the sleep of the
    /// 24 hours up to that wake-up and the span of the night: from the first start to the last end of the episodes
    /// of a split night, so the wake-up and the stage window come from the whole night (SLEEP_STAGES.md 6.7). Every episode counts towards one night: the
    /// night of the day it ends on when it ends by that day's wake-up or before noon (a split night),
    /// otherwise the next day's night (a nap in the afternoon or evening), if that wake-up comes
    /// within 24 hours.
    static func nightsBySource(_ samples: [HealthSleepSample], calendar: Calendar) -> [Date: [String: Night]] {
        var result: [Date: [String: Night]] = [:]
        let bySource = Dictionary(grouping: samples.filter { $0.isAsleep && $0.end > $0.start }, by: \.source.id)
        for sourceSamples in bySource.values {
            let source = sourceSamples[0].source
            let all = episodes(merged(sourceSamples.map { ($0.start, $0.end) }))
            var main: [Date: (start: Date, end: Date, asleep: TimeInterval)] = [:]
            for episode in all {
                let day = calendar.startOfDay(for: episode.end)
                if (main[day]?.asleep ?? 0) < episode.asleep { main[day] = episode }
            }
            var totals: [Date: TimeInterval] = [:]
            var spans: [Date: (start: Date, end: Date)] = [:]
            for episode in all {
                let day = calendar.startOfDay(for: episode.end)
                guard let night = main[day], let noon = calendar.clockTime(12 * 60, on: day) else { continue }
                if episode.end <= night.end || episode.end < noon {
                    totals[day, default: 0] += episode.asleep
                    let span = spans[day] ?? (night.start, night.end)
                    spans[day] = (min(span.start, episode.start), max(span.end, episode.end))
                } else if let next = calendar.date(byAdding: .day, value: 1, to: day), let nextNight = main[next],
                          nextNight.end.timeIntervalSince(episode.end) <= 24 * 3600 {
                    totals[next, default: 0] += episode.asleep
                }
            }
            for (day, night) in main {
                let span = spans[day] ?? (night.start, night.end)
                result[day, default: [:]][source.id] = (source, night.asleep, span.start, span.end, totals[day] ?? night.asleep)
            }
        }
        return result
    }

    /// Overlapping or touching intervals of one source joined (stage samples often overlap).
    static func merged(_ intervals: [(Date, Date)]) -> [(start: Date, end: Date)] {
        var out: [(start: Date, end: Date)] = []
        for (start, end) in intervals.sorted(by: { $0.0 < $1.0 }) {
            if let last = out.last, start <= last.end {
                out[out.count - 1].end = max(last.end, end)
            } else {
                out.append((start, end))
            }
        }
        return out
    }

    /// Intervals with short wake gaps grouped into sleep episodes; the gaps don't count as sleep.
    static func episodes(_ intervals: [(start: Date, end: Date)]) -> [(start: Date, end: Date, asleep: TimeInterval)] {
        var out: [(start: Date, end: Date, asleep: TimeInterval)] = []
        var lastEnd: Date?
        for interval in intervals {
            let duration = interval.end.timeIntervalSince(interval.start)
            if let previous = lastEnd, interval.start.timeIntervalSince(previous) <= episodeGap, !out.isEmpty {
                out[out.count - 1].end = interval.end
                out[out.count - 1].asleep += duration
            } else {
                out.append((interval.start, interval.end, duration))
            }
            lastEnd = interval.end
        }
        return out
    }

    static func pick(_ candidates: [String: Night], choice: HealthSourceChoice) -> Night? {
        if case .source(let id) = choice, let chosen = candidates[id] { return chosen }
        guard let longest = candidates.values.map(\.seconds).max() else { return nil }
        return candidates.values
            .filter { longest - $0.seconds <= tieMargin }
            .min { a, b in
                if a.source.isAppleWatch != b.source.isAppleWatch { return a.source.isAppleWatch }
                if a.seconds != b.seconds { return a.seconds > b.seconds }
                return a.source.name < b.source.name
            }
    }

    /// The stages of one night (SLEEP_STAGES.md 6.1; decision Z10, 4 Dec 2026): from the chosen source when it wrote stages
    /// for its main sleep, else from an Apple Watch that did, else from any other source that did, the longest main sleep
    /// first. A watch and a ring worn together so give the watch's stages every night.
    static func pickStages(_ candidates: [String: Night], samples bySource: [String: [HealthSleepSample]],
                           choice: HealthSourceChoice) -> (stages: SleepStageBreakdown, source: HealthSource, osMajor: Int?)? {
        let ordered = candidates.values.sorted { a, b in
            let chosenA = choice == .source(a.source.id), chosenB = choice == .source(b.source.id)
            if chosenA != chosenB { return chosenA }
            if a.source.isAppleWatch != b.source.isAppleWatch { return a.source.isAppleWatch }
            if a.seconds != b.seconds { return a.seconds > b.seconds }
            return (a.source.name, a.source.id) < (b.source.name, b.source.id)
        }
        for night in ordered {
            let samples = bySource[night.source.id] ?? []
            if let stages = SleepStageBreakdown(samples: samples, from: night.start, to: night.end) {
                // Only an Apple Watch's system version says which sleep algorithm wrote the stages; a ring's app runs on the phone.
                return (stages, night.source, night.source.isAppleWatch ? osMajor(of: samples, from: night.start, to: night.end) : nil)
            }
        }
        return nil
    }

    /// The newest major operating system version among the night's staged samples; a night that spans an update counts for the new
    /// version. `nil` when no sample says.
    static func osMajor(of samples: [HealthSleepSample], from start: Date, to end: Date) -> Int? {
        samples.filter { $0.stage != nil && $0.end > start && $0.start < end }.compactMap(\.osMajor).max()
    }

    // MARK: Resting heart rate

    /// One value per day, the day's last sample of one source: the chosen source, else an Apple Watch,
    /// else the source that wrote the most days.
    public static func restingHeartRate(_ samples: [HealthValueSample], choice: HealthSourceChoice,
                                        calendar: Calendar) -> [DailyValue] {
        let byDay = lastValueByDayAndSource(samples, calendar: calendar)
        let frequency = restingUsageCounts(byDay)
        return byDay.compactMap { day, candidates -> DailyValue? in
            let chosen: (source: HealthSource, value: Double)?
            if case .source(let id) = choice, let value = candidates[id] {
                chosen = value
            } else {
                chosen = candidates.values.min { a, b in
                    if a.source.isAppleWatch != b.source.isAppleWatch { return a.source.isAppleWatch }
                    let fa = frequency[a.source.id] ?? 0, fb = frequency[b.source.id] ?? 0
                    if fa != fb { return fa > fb }
                    return a.source.name < b.source.name
                }
            }
            return chosen.map { DailyValue(day: day, value: $0.value) }
        }
        .sorted { $0.day < $1.day }
    }

    /// Sources with at least one resting heart rate since `since`, most days first.
    public static func restingUsage(_ samples: [HealthValueSample], since: Date, calendar: Calendar) -> [HealthSourceUsage] {
        let start = calendar.startOfDay(for: since)
        let byDay = lastValueByDayAndSource(samples, calendar: calendar).filter { $0.key >= start }
        var sources: [String: HealthSource] = [:]
        for candidates in byDay.values { for c in candidates.values { sources[c.source.id] = c.source } }
        return ordered(restingUsageCounts(byDay).compactMap { id, count in sources[id].map { HealthSourceUsage(source: $0, count: count) } })
    }

    static func lastValueByDayAndSource(_ samples: [HealthValueSample],
                                        calendar: Calendar) -> [Date: [String: (source: HealthSource, value: Double)]] {
        var result: [Date: [String: (source: HealthSource, value: Double, date: Date)]] = [:]
        for sample in samples where sample.value.isFinite {
            let day = calendar.startOfDay(for: sample.date)
            if let existing = result[day]?[sample.source.id], existing.date > sample.date { continue }
            result[day, default: [:]][sample.source.id] = (sample.source, sample.value, sample.date)
        }
        return result.mapValues { $0.mapValues { ($0.source, $0.value) } }
    }

    private static func restingUsageCounts(_ byDay: [Date: [String: (source: HealthSource, value: Double)]]) -> [String: Int] {
        var counts: [String: Int] = [:]
        for candidates in byDay.values { for id in candidates.keys { counts[id, default: 0] += 1 } }
        return counts
    }

    private static func ordered(_ usage: [HealthSourceUsage]) -> [HealthSourceUsage] {
        usage.sorted { a, b in
            if a.count != b.count { return a.count > b.count }
            if a.source.isAppleWatch != b.source.isAppleWatch { return a.source.isAppleWatch }
            return a.source.name < b.source.name
        }
    }
}
