import Foundation

/// A quantity the watch (or another device) measures during sleep and writes to Health. Shown as charts on the Sleep sheet only:
/// none of them feeds readiness or any score (SLEEP_CHARTS.md).
public enum SleepMetric: String, CaseIterable, Sendable, Hashable {
    /// SDNN in ms: measured at random moments at rest, noisy and lower than a chest strap (SPORTS_SCIENCE.md 2, R47).
    case heartRateVariability
    /// Breaths per minute.
    case respiratoryRate
    /// Apple's sleeping wrist temperature in degrees Celsius; charted as the difference from the player's own usual.
    case wristTemperature
    /// Blood oxygen in percent.
    case oxygenSaturation
    /// Beats per minute while asleep; the resting heart rate from Apple leaves sleep out.
    case heartRate
}

/// What a series on the Sleep sheet charts.
public enum SleepSeriesKind: String, CaseIterable, Sendable, Hashable, Identifiable {
    case nightHeartRate, heartRateVariability, respiratoryRate, wristTemperature, oxygenSaturation, restingHeartRate

    public var id: String { rawValue }

    init(_ metric: SleepMetric) {
        switch metric {
        case .heartRateVariability: self = .heartRateVariability
        case .respiratoryRate: self = .respiratoryRate
        case .wristTemperature: self = .wristTemperature
        case .oxygenSaturation: self = .oxygenSaturation
        case .heartRate: self = .nightHeartRate
        }
    }

    /// The smallest spread the usual band gets, so a very steady series does not draw a hairline.
    var minimumSpread: Double {
        switch self {
        case .heartRateVariability: 1
        case .respiratoryRate: 0.3
        case .wristTemperature: 0.1
        case .oxygenSaturation: 0.5
        case .restingHeartRate, .nightHeartRate: 1
        }
    }
}

public struct NightValue: Sendable, Equatable {
    public var day: Date
    public var value: Double?

    public init(day: Date, value: Double?) {
        self.day = day
        self.value = value
    }
}

/// One night of the time-asleep chart: the stages stacked, or just the total when the night has no stages.
public struct SleepNightStack: Sendable, Equatable {
    public var day: Date
    public var asleepSeconds: Double
    public var stages: SleepStageBreakdown?

    public init(day: Date, asleepSeconds: Double, stages: SleepStageBreakdown?) {
        self.day = day
        self.asleepSeconds = asleepSeconds
        self.stages = stages
    }
}

public struct SleepSeries: Sendable, Equatable, Identifiable {
    public var kind: SleepSeriesKind
    /// One entry per night of the window, oldest first; `nil` where the night has no measurement.
    public var values: [NightValue]
    public var usual: ClosedRange<Double>?

    public var id: String { kind.rawValue }
    public var latest: NightValue? { values.last { $0.value != nil } }

    public init(kind: SleepSeriesKind, values: [NightValue], usual: ClosedRange<Double>?) {
        self.kind = kind
        self.values = values
        self.usual = usual
    }
}

public struct SleepDetailCharts: Sendable, Equatable {
    /// Oldest first, only nights with sleep.
    public var stacks: [SleepNightStack]
    /// The usual time asleep in hours, the band of the Sleep glance card; `nil` while it is still being learned.
    public var usualHours: ClosedRange<Double>?
    /// Only series with at least one value in the window.
    public var series: [SleepSeries]

    public var isEmpty: Bool { stacks.isEmpty && series.isEmpty }

    public init(stacks: [SleepNightStack], usualHours: ClosedRange<Double>?, series: [SleepSeries]) {
        self.stacks = stacks
        self.usualHours = usualHours
        self.series = series
    }
}

/// Samples to one value per night and the usual band of each series (design choices, SLEEP_CHARTS.md):
/// - A night's value is the mean of one writer's samples inside the night's sleep window, from the first sleep to the wake-up.
///   The writer is the one whose sleep the night counts, otherwise an Apple Watch, otherwise the one with most samples.
/// - The heart rate is the median instead, so a few beats after turning over do not move it, and needs at least 10 samples.
/// - The usual band is the median of the nights of the last 42 days plus and minus one robust spread (1.4826 x MAD), never
///   narrower than a per-series minimum; it needs at least 7 nights.
/// - The wrist temperature is charted as the difference from that median.
public enum SleepDetailChartBuilder {
    public static let windowNights = 14
    public static let historyDays = 42
    public static let minimumNights = 7
    public static let minimumHeartRateSamples = 10

    public static func build(today: Date, nights: [SleepNight], restingHeartRate: [DailyValue],
                             samples: [SleepMetric: [HealthValueSample]], usualHours: ClosedRange<Double>?,
                             calendar: Calendar) -> SleepDetailCharts {
        let start = calendar.startOfDay(for: today)
        let days = (0..<windowNights).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: start) }
        let historyStart = calendar.date(byAdding: .day, value: -(historyDays - 1), to: start) ?? start
        let recent = nights.filter { $0.day >= historyStart && $0.day <= start }

        let stacks = days.compactMap { day -> SleepNightStack? in
            guard let night = nights.first(where: { calendar.isDate($0.day, inSameDayAs: day) }), night.asleepSeconds > 0 else { return nil }
            return SleepNightStack(day: day, asleepSeconds: night.asleepSeconds, stages: night.stages)
        }

        var series: [SleepSeries] = []
        for metric in [SleepMetric.heartRate] + SleepMetric.allCases.filter({ $0 != .heartRate }) {
            let perNight = recent.compactMap { night -> (day: Date, value: Double)? in
                nightValue(night, metric: metric, samples: samples[metric] ?? []).map { (calendar.startOfDay(for: night.day), $0) }
            }
            if let built = makeSeries(SleepSeriesKind(metric), perDay: perNight, days: days,
                                      centered: metric == .wristTemperature) {
                series.append(built)
            }
        }
        let resting = restingHeartRate.filter { $0.isUsable && $0.day >= historyStart }
            .map { (calendar.startOfDay(for: $0.day), $0.value) }
        if let built = makeSeries(.restingHeartRate, perDay: resting, days: days, centered: false) { series.append(built) }
        return SleepDetailCharts(stacks: stacks, usualHours: usualHours, series: series)
    }

    static func nightValue(_ night: SleepNight, metric: SleepMetric, samples: [HealthValueSample]) -> Double? {
        let values = nightSamples(night, samples: samples).map(\.value)
        if metric == .heartRate { return values.count >= minimumHeartRateSamples ? Stats.median(values) : nil }
        return values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    /// One writer's samples between the first sleep and the wake-up (the end is the wake-up, so it counts out).
    private static func nightSamples(_ night: SleepNight, samples: [HealthValueSample]) -> [HealthValueSample] {
        guard let end = night.endedAt else { return [] }
        let start = night.startedAt ?? end.addingTimeInterval(-night.asleepSeconds - 3600)
        let inside = samples.filter { $0.value.isFinite && $0.date >= start && $0.date < end }
        let bySource = Dictionary(grouping: inside, by: { $0.source.id })
        let chosen: [HealthValueSample]?
        if let own = night.source?.id, let mine = bySource[own] {
            chosen = mine
        } else {
            chosen = bySource.values.max { lhs, rhs in
                let l = (lhs.first?.source.isAppleWatch == true ? 1 : 0, lhs.count, lhs.first?.source.id ?? "")
                let r = (rhs.first?.source.isAppleWatch == true ? 1 : 0, rhs.count, rhs.first?.source.id ?? "")
                return l < r
            }
        }
        return chosen ?? []
    }

    private static func makeSeries(_ kind: SleepSeriesKind, perDay: [(day: Date, value: Double)], days: [Date],
                                   centered: Bool) -> SleepSeries? {
        var byDay: [Date: Double] = [:]
        for entry in perDay { byDay[entry.day] = entry.value }
        let all = Array(byDay.values)
        guard let median = Stats.median(all) else { return nil }
        let enough = all.count >= minimumNights
        if centered, !enough { return nil }
        let shift = centered ? median : 0
        let values = days.map { NightValue(day: $0, value: byDay[$0].map { $0 - shift }) }
        guard values.contains(where: { $0.value != nil }) else { return nil }
        var usual: ClosedRange<Double>?
        if enough {
            let spread = max(Stats.robustSpread(all), kind.minimumSpread)
            usual = (median - shift - spread)...(median - shift + spread)
        }
        return SleepSeries(kind: kind, values: values, usual: usual)
    }
}
