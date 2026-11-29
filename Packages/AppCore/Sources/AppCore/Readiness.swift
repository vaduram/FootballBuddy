import Foundation

// Readiness follows docs/research/SPORTS_SCIENCE.md (sections 1.3, 2.6, 5.3, 6.2).
// It shows the components and simple rules, never a single opaque score, and it never
// talks about injury risk.

/// Morning check-in, five items on 1...5 where 5 is the best state
/// (fatigue, sleep quality, muscle soreness, stress, mood).
public struct WellnessEntry: Codable, Sendable, Hashable {
    public var day: Date
    public var fatigue: Int
    public var sleepQuality: Int
    public var soreness: Int
    public var stress: Int
    public var mood: Int
    /// Optional habit questions (Settings, off by default). They stay on the device and in backups.
    public var alcohol: AlcoholAmount?
    /// Coffee, energy drink or cola after 14:00 the day before.
    public var lateCaffeine: Bool?
    /// Stress outside football (work, school, home), 1...5 where 5 is calm like the other items.
    public var outsideStress: Int?

    public init(day: Date, fatigue: Int, sleepQuality: Int, soreness: Int, stress: Int, mood: Int,
                alcohol: AlcoholAmount? = nil, lateCaffeine: Bool? = nil, outsideStress: Int? = nil) {
        self.day = day
        self.fatigue = fatigue
        self.sleepQuality = sleepQuality
        self.soreness = soreness
        self.stress = stress
        self.mood = mood
        self.alcohol = alcohol
        self.lateCaffeine = lateCaffeine
        self.outsideStress = outsideStress
    }

    public var total: Int { fatigue + sleepQuality + soreness + stress + mood }
}

/// Total sleep time of the night that ended on `day`.
public struct SleepNight: Codable, Sendable, Hashable {
    public var day: Date
    public var asleepSeconds: Double
    /// The device that recorded the night; `nil` for demo data.
    public var source: HealthSource?
    /// When the last sleep interval of the night ended: the usual wake-up time comes from it.
    public var endedAt: Date?

    public init(day: Date, asleepSeconds: Double, source: HealthSource? = nil, endedAt: Date? = nil) {
        self.day = day
        self.asleepSeconds = asleepSeconds
        self.source = source
        self.endedAt = endedAt
    }

    public var hours: Double { asleepSeconds / 3600 }
}

public struct DailyValue: Codable, Sendable, Hashable {
    public var day: Date
    public var value: Double

    public init(day: Date, value: Double) {
        self.day = day
        self.value = value
    }
}

public enum ComponentStatus: Sendable, Equatable {
    case normal
    case deviation
    case insufficientData
}

public struct ReadinessComponent: Sendable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var status: ComponentStatus
    public var detail: String

    public init(id: String, title: String, status: ComponentStatus, detail: String) {
        self.id = id
        self.title = title
        self.status = status
        self.detail = detail
    }
}

public enum ReadinessLevel: String, Sendable, Equatable {
    case green, orange, red, unknown
}

public struct Readiness: Sendable, Equatable {
    public var level: ReadinessLevel
    public var components: [ReadinessComponent]

    public init(level: ReadinessLevel, components: [ReadinessComponent]) {
        self.level = level
        self.components = components
    }

    public var deviations: Int { components.filter { $0.status == .deviation }.count }
}

/// This week's session load compared with the player's usual week. Descriptive only.
public struct LoadTrend: Sendable, Equatable {
    public var thisWeek: Double
    /// Average of the four previous weeks; `nil` until four weeks of history exist.
    public var usual: Double?

    public init(thisWeek: Double, usual: Double?) {
        self.thisWeek = thisWeek
        self.usual = usual
    }

    public var ratio: Double? {
        guard let usual, usual > 0 else { return nil }
        return thisWeek / usual
    }

    public var isWellAbove: Bool {
        (ratio ?? 0) > ReadinessCalculator.wellAboveUsualLoad
    }
}

public enum ReadinessCalculator {
    public static let wellnessWindowDays = 28
    public static let wellnessMinEntries = 10
    /// App default: a check-in one standard deviation below the player's own average.
    public static let wellnessDeviationZ = -1.0
    public static let sleepWindowNights = 28
    public static let sleepMinNights = 14
    /// Consensus recommendation for adults.
    public static let shortNightHours = 7.0
    /// App default; studies give no personal threshold.
    public static let personalSleepMarginHours = 1.0
    public static let restingRecentDays = 7
    public static let restingRecentMin = 3
    public static let restingBaselineDays = 30
    public static let restingBaselineMin = 14
    /// App default: a 7-day average one standard deviation above the usual resting heart rate.
    public static let restingBandSD = 1.0
    /// App default for "well above your usual week"; a description of training, not a risk zone.
    public static let wellAboveUsualLoad = 1.3

    public static func wellness(today: Date, entries: [WellnessEntry], calendar: Calendar) -> ReadinessComponent {
        let day = calendar.startOfDay(for: today)
        guard let entry = entries.first(where: { calendar.isDate($0.day, inSameDayAs: day) }) else {
            return ReadinessComponent(id: "wellness", title: L10n.s.signCheckIn, status: .insufficientData,
                                      detail: L10n.s.checkInMissing)
        }
        let baseline = wellnessBaseline(day: day, entries: entries, calendar: calendar)
        guard baseline.count >= wellnessMinEntries, let stats = Stats(baseline) else {
            return ReadinessComponent(id: "wellness", title: L10n.s.signCheckIn, status: .insufficientData,
                                      detail: L10n.s.checkInLearning(entry.total, baseline.count, wellnessMinEntries))
        }
        let z = stats.sd > 0 ? (Double(entry.total) - stats.mean) / stats.sd : 0
        let low = z <= wellnessDeviationZ
        let worst = worstItem(entry)
        return ReadinessComponent(
            id: "wellness", title: L10n.s.signCheckIn, status: low ? .deviation : .normal,
            detail: L10n.s.checkInDetail(entry.total, Int(stats.mean.rounded()), low ? worst : nil)
        )
    }

    public static func sleep(today: Date, nights: [SleepNight], calendar: Calendar) -> ReadinessComponent {
        let day = calendar.startOfDay(for: today)
        guard let night = nights.first(where: { calendar.isDate($0.day, inSameDayAs: day) }) else {
            return ReadinessComponent(id: "sleep", title: L10n.s.signSleep, status: .insufficientData,
                                      detail: L10n.s.sleepMissing)
        }
        let median = sleepMedian(day: day, nights: nights, calendar: calendar)
        let short = night.hours < shortNightHours
        let belowUsual = median.map { night.hours < $0 - personalSleepMarginHours } ?? false
        let detail = withSource(L10n.s.sleepDetail(hoursText(night.hours), median.map { hoursText($0) }), night.source)
        return ReadinessComponent(id: "sleep", title: L10n.s.signSleep, status: short || belowUsual ? .deviation : .normal, detail: detail)
    }

    /// "Last night 7 h 24 min (source: Oura)." when the night is not from Apple Watch.
    static func withSource(_ sentence: String, _ source: HealthSource?) -> String {
        guard let source, !source.isAppleWatch else { return sentence }
        let note = "(\(L10n.s.healthSource(source.name)))"
        guard sentence.hasSuffix(".") else { return sentence + " " + note }
        return String(sentence.dropLast()) + " " + note + "."
    }

    public static func restingHeartRate(today: Date, days: [DailyValue], calendar: Calendar) -> ReadinessComponent {
        let day = calendar.startOfDay(for: today)
        let windows = restingWindows(day: day, days: days, calendar: calendar)
        guard windows.recent.count >= restingRecentMin, windows.baseline.count >= restingBaselineMin,
              let now = Stats(windows.recent), let usual = Stats(windows.baseline) else {
            return ReadinessComponent(id: "restingHR", title: L10n.s.signRestingHeartRate, status: .insufficientData,
                                      detail: L10n.s.restingLearning)
        }
        let elevated = now.mean > usual.mean + restingBandSD * usual.sd
        return ReadinessComponent(
            id: "restingHR", title: L10n.s.signRestingHeartRate, status: elevated ? .deviation : .normal,
            detail: L10n.s.restingDetail(Int(now.mean.rounded()), Int(usual.mean.rounded()))
        )
    }

    public static let hrvRecentDays = 7
    public static let hrvRecentMin = 3
    public static let hrvBaselineDays = 60
    public static let hrvBaselineMin = 10
    /// Practice convention for the normal band (mean ± 0.5 SD); the report notes no evidence backs the exact width.
    public static let hrvBandSD = 0.5

    /// Morning lnRMSSD from a chest strap. `nil` for players who never measure, so the
    /// component only appears for those who do.
    public static func hrv(today: Date, values: [DailyValue], calendar: Calendar) -> ReadinessComponent? {
        guard !values.isEmpty else { return nil }
        let day = calendar.startOfDay(for: today)
        let (recent, baseline) = hrvWindows(day: day, values: values, calendar: calendar)
        guard recent.count >= hrvRecentMin, baseline.count >= hrvBaselineMin,
              let now = Stats(recent), let usual = Stats(baseline) else {
            return ReadinessComponent(id: "hrv", title: L10n.s.signHRV, status: .insufficientData,
                                      detail: L10n.s.hrvLearning(recent.count, hrvRecentMin, baseline.count, hrvBaselineMin))
        }
        let low = now.mean < usual.mean - hrvBandSD * usual.sd
        let ms = { (ln: Double) in Int(exp(ln).rounded()) }
        return ReadinessComponent(
            id: "hrv", title: L10n.s.signHRV, status: low ? .deviation : .normal,
            detail: L10n.s.hrvDetail(ms(now.mean), ms(usual.mean))
        )
    }

    // Baseline windows, shared with RecoveryTrends so the charts and the verdict agree.

    static func wellnessBaseline(day: Date, entries: [WellnessEntry], calendar: Calendar) -> [Double] {
        wellnessBaselineEntries(day: day, entries: entries, calendar: calendar).map { Double($0.total) }
    }

    /// The check-ins the usual is computed from; PersonalInsights also reads their single items.
    static func wellnessBaselineEntries(day: Date, entries: [WellnessEntry], calendar: Calendar) -> [WellnessEntry] {
        let windowStart = calendar.date(byAdding: .day, value: -wellnessWindowDays, to: day) ?? day
        return entries.filter { $0.day >= windowStart && $0.day < day }
    }

    /// Median of the previous nights, once there are enough of them.
    static func sleepMedian(day: Date, nights: [SleepNight], calendar: Calendar) -> Double? {
        let windowStart = calendar.date(byAdding: .day, value: -sleepWindowNights, to: day) ?? day
        let baseline = nights.filter { $0.day >= windowStart && $0.day < day }.map(\.hours)
        return baseline.count >= sleepMinNights ? Stats.median(baseline) : nil
    }

    static func restingWindows(day: Date, days: [DailyValue], calendar: Calendar) -> (recent: [Double], baseline: [Double]) {
        windows(day: day, values: days, recentDays: restingRecentDays, baselineDays: restingBaselineDays, calendar: calendar)
    }

    static func hrvWindows(day: Date, values: [DailyValue], calendar: Calendar) -> (recent: [Double], baseline: [Double]) {
        windows(day: day, values: values, recentDays: hrvRecentDays, baselineDays: hrvBaselineDays, calendar: calendar)
    }

    /// The last `recentDays` up to `day`, and the `baselineDays` before them.
    private static func windows(day: Date, values: [DailyValue], recentDays: Int, baselineDays: Int,
                                calendar: Calendar) -> (recent: [Double], baseline: [Double]) {
        guard let recentStart = calendar.date(byAdding: .day, value: -(recentDays - 1), to: day),
              let baselineStart = calendar.date(byAdding: .day, value: -baselineDays, to: recentStart) else { return ([], []) }
        let recent = values.filter { $0.day >= recentStart && $0.day <= day }.map(\.value)
        let baseline = values.filter { $0.day >= baselineStart && $0.day < recentStart }.map(\.value)
        return (recent, baseline)
    }

    /// Green with no deviation, orange with one, red with two or more; only components with data count.
    public static func readiness(_ components: [ReadinessComponent]) -> Readiness {
        let known = components.filter { $0.status != .insufficientData }
        let level: ReadinessLevel
        if known.isEmpty {
            level = .unknown
        } else {
            switch known.filter({ $0.status == .deviation }).count {
            case 0: level = .green
            case 1: level = .orange
            default: level = .red
            }
        }
        return Readiness(level: level, components: components)
    }

    public static func loadTrend(_ summaries: [SessionSummary], now: Date, calendar: Calendar = Trends.weekCalendar()) -> LoadTrend {
        let weeks = Trends.weekly(summaries, weeks: 5, now: now, calendar: calendar) { $0.load }
        let thisWeek = weeks.last?.total ?? 0
        let previous = weeks.dropLast()
        // The usual week needs history in all four previous weeks, the first one included.
        let firstSession = summaries.map(\.startDate).min()
        guard let first = previous.first, let firstSession,
              let firstWeekEnd = calendar.date(byAdding: .weekOfYear, value: 1, to: first.start),
              firstSession < firstWeekEnd else {
            return LoadTrend(thisWeek: thisWeek, usual: nil)
        }
        return LoadTrend(thisWeek: thisWeek, usual: previous.reduce(0) { $0 + $1.total } / Double(previous.count))
    }

    private static func worstItem(_ e: WellnessEntry) -> String {
        let s = L10n.s
        let items = [(s.itemFatigue, e.fatigue), (s.itemSleepQuality, e.sleepQuality), (s.itemSoreness, e.soreness),
                     (s.itemStress, e.stress), (s.itemMood, e.mood)]
        return items.min { $0.1 < $1.1 }?.0 ?? ""
    }

    static func hoursText(_ hours: Double, language: AppLanguage = .current) -> String {
        L10n.strings(language).hours(Int((hours * 60).rounded()))
    }
}

struct Stats {
    let mean: Double
    let sd: Double

    init?(_ values: [Double]) {
        guard !values.isEmpty else { return nil }
        let average = values.reduce(0, +) / Double(values.count)
        let variance = values.count > 1
            ? values.reduce(0) { $0 + ($1 - average) * ($1 - average) } / Double(values.count - 1)
            : 0
        mean = average
        sd = variance.squareRoot()
    }

    static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 0 ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
    }
}
