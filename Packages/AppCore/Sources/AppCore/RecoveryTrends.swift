import Foundation

/// One day of a readiness signal on the Recovery charts.
public struct RecoveryPoint: Sendable, Equatable {
    public var day: Date
    /// What the rule judges: the check-in total, hours of sleep, or a 7-day average.
    public var value: Double
    /// That day's own measurement when the rule judges an average (resting heart rate, HRV).
    public var measured: Double?
    /// The player's usual range on that day; `nil` while it is still being learned.
    public var usual: ClosedRange<Double>?
    public var status: ComponentStatus

    public init(day: Date, value: Double, measured: Double? = nil, usual: ClosedRange<Double>?, status: ComponentStatus) {
        self.day = day
        self.value = value
        self.measured = measured
        self.usual = usual
        self.status = status
    }
}

/// A fixed guide line, such as the 7 hours of sleep recommended for adults.
public struct RecoveryReference: Sendable, Equatable {
    public var value: Double
    public var label: String
}

public struct RecoverySeries: Sendable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var unit: String
    /// What `RecoveryPoint.value` is, for the chart's caption.
    public var valueLabel: String
    public var points: [RecoveryPoint]
    public var reference: RecoveryReference?
    public var caption: String

    public var deviations: Int { points.filter { $0.status == .deviation }.count }
    public var judgedDays: Int { points.filter { $0.status != .insufficientData }.count }
}

/// The readiness signals of the last four weeks, day by day. Each day is judged by the same
/// functions and baselines as the Today verdict, so a chart never disagrees with it.
public enum RecoveryTrends {
    public static let windowDays = 28

    public static func all(today: Date, entries: [WellnessEntry], nights: [SleepNight], restingHeartRate: [DailyValue],
                           hrv: [DailyValue], calendar: Calendar) -> [RecoverySeries] {
        [
            checkIn(today: today, entries: entries, calendar: calendar),
            sleep(today: today, nights: nights, calendar: calendar),
            self.restingHeartRate(today: today, days: restingHeartRate, calendar: calendar),
            self.hrv(today: today, values: hrv, calendar: calendar),
        ]
    }

    public static func checkIn(today: Date, entries: [WellnessEntry], calendar: Calendar) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let points = days(today: today, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let entry = entries.first(where: { calendar.isDate($0.day, inSameDayAs: day) }) else { return nil }
            let baseline = r.wellnessBaseline(day: day, entries: entries, calendar: calendar)
            let usual = baseline.count >= r.wellnessMinEntries ? Stats(baseline).map { band($0, width: -r.wellnessDeviationZ) } : nil
            let status = r.wellness(today: day, entries: entries, calendar: calendar).status
            return RecoveryPoint(day: day, value: Double(entry.total), usual: usual, status: status)
        }
        return RecoverySeries(
            id: "wellness", title: "Check-in", unit: "/25", valueLabel: "Morning check-in total", points: points, reference: nil,
            caption: caption(points,
                             empty: "No check-ins yet. Fill one in on the Today tab.",
                             learning: "Learning your usual: needs \(r.wellnessMinEntries) check-ins",
                             normal: "Latest inside your usual range",
                             off: "Latest below your usual range")
        )
    }

    public static func sleep(today: Date, nights: [SleepNight], calendar: Calendar) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let points = days(today: today, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let night = nights.first(where: { calendar.isDate($0.day, inSameDayAs: day) }) else { return nil }
            let usual = r.sleepMedian(day: day, nights: nights, calendar: calendar)
                .map { ($0 - r.personalSleepMarginHours)...($0 + r.personalSleepMarginHours) }
            let status = r.sleep(today: day, nights: nights, calendar: calendar).status
            return RecoveryPoint(day: day, value: night.hours, usual: usual, status: status)
        }
        return RecoverySeries(
            id: "sleep", title: "Sleep", unit: "h", valueLabel: "Hours asleep", points: points,
            reference: RecoveryReference(value: r.shortNightHours, label: "\(Int(r.shortNightHours)) h"),
            caption: caption(points,
                             empty: "No sleep in Apple Health yet.",
                             learning: "Learning your usual: needs \(r.sleepMinNights) nights",
                             normal: "Last night within your usual",
                             off: "Last night short")
        )
    }

    public static func restingHeartRate(today: Date, days values: [DailyValue], calendar: Calendar) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let points = days(today: today, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let measured = values.first(where: { calendar.isDate($0.day, inSameDayAs: day) })?.value else { return nil }
            let windows = r.restingWindows(day: day, days: values, calendar: calendar)
            guard let now = Stats(windows.recent) else { return nil }
            let learned = windows.recent.count >= r.restingRecentMin && windows.baseline.count >= r.restingBaselineMin
            let usual = learned ? Stats(windows.baseline).map { band($0, width: r.restingBandSD) } : nil
            let status = r.restingHeartRate(today: day, days: values, calendar: calendar).status
            return RecoveryPoint(day: day, value: now.mean, measured: measured, usual: usual, status: status)
        }
        return RecoverySeries(
            id: "restingHR", title: "Resting heart rate", unit: "bpm", valueLabel: "7-day average", points: points, reference: nil,
            caption: caption(points,
                             empty: "No resting heart rate in Apple Health yet.",
                             learning: "Learning your usual: needs about three weeks",
                             normal: "7-day average inside your usual range",
                             off: "7-day average above your usual range")
        )
    }

    /// Shown in milliseconds; the rule works on lnRMSSD, and the conversion keeps the order.
    public static func hrv(today: Date, values: [DailyValue], calendar: Calendar) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let points = days(today: today, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let measured = values.first(where: { calendar.isDate($0.day, inSameDayAs: day) })?.value else { return nil }
            let windows = r.hrvWindows(day: day, values: values, calendar: calendar)
            guard let now = Stats(windows.recent) else { return nil }
            let learned = windows.recent.count >= r.hrvRecentMin && windows.baseline.count >= r.hrvBaselineMin
            let usual = learned ? Stats(windows.baseline).map { band($0, width: r.hrvBandSD) } : nil
            let status = r.hrv(today: day, values: values, calendar: calendar)?.status ?? .insufficientData
            return RecoveryPoint(day: day, value: exp(now.mean), measured: exp(measured),
                                 usual: usual.map { exp($0.lowerBound)...exp($0.upperBound) }, status: status)
        }
        return RecoverySeries(
            id: "hrv", title: "HRV (strap)", unit: "ms", valueLabel: "7-day average of morning RMSSD", points: points, reference: nil,
            caption: caption(points,
                             empty: "Measure morning HRV with a chest strap on the Today tab.",
                             learning: "Learning your usual: needs \(r.hrvBaselineMin) measurements",
                             normal: "7-day average inside your usual range",
                             off: "7-day average below your usual range")
        )
    }

    /// The window's days, oldest first, ending today.
    static func days(today: Date, calendar: Calendar) -> [Date] {
        let end = calendar.startOfDay(for: today)
        return (0..<windowDays).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: end) }
    }

    private static func band(_ stats: Stats, width: Double) -> ClosedRange<Double> {
        (stats.mean - width * stats.sd)...(stats.mean + width * stats.sd)
    }

    private static func caption(_ points: [RecoveryPoint], empty: String, learning: String, normal: String, off: String) -> String {
        guard let latest = points.last else { return empty }
        guard latest.usual != nil else {
            return latest.status == .deviation ? off + " · " + learning.lowercased() : learning
        }
        let judged = points.filter { $0.status != .insufficientData }.count
        let deviations = points.filter { $0.status == .deviation }.count
        let state = latest.status == .deviation ? off : normal
        return state + " · off on \(deviations) of \(judged) days"
    }
}
