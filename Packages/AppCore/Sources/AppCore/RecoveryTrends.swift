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
            let usual = baseline.count >= r.wellnessMinEntries
                ? Stats(baseline).map { band($0, width: -r.wellnessDeviationZ, minimumSpread: r.wellnessMinimumDrop) } : nil
            let status = r.wellness(today: day, entries: entries, calendar: calendar).status
            return RecoveryPoint(day: day, value: Double(entry.total), usual: usual, status: status)
        }
        return RecoverySeries(
            id: "wellness", title: L10n.s.signCheckIn, unit: "/25", valueLabel: L10n.s.recoveryCheckInValue, points: points, reference: nil,
            caption: caption(points,
                             empty: L10n.s.recoveryCheckInEmpty,
                             learning: L10n.s.recoveryCheckInLearning(r.wellnessMinEntries),
                             normal: L10n.s.recoveryCheckInNormal,
                             off: L10n.s.recoveryCheckInOff)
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
            id: "sleep", title: L10n.s.signSleep, unit: "h", valueLabel: L10n.s.recoverySleepValue, points: points,
            reference: RecoveryReference(value: r.shortNightHours, label: "\(Int(r.shortNightHours)) h"),
            caption: sourceNote(caption(points,
                                        empty: L10n.s.recoverySleepEmpty,
                                        learning: L10n.s.recoverySleepLearning(r.sleepMinNights),
                                        normal: L10n.s.recoverySleepNormal,
                                        off: L10n.s.recoverySleepOff),
                                lastNight: points.last.flatMap { last in nights.first { calendar.isDate($0.day, inSameDayAs: last.day) } })
        )
    }

    /// Names the device behind the latest night when it is not Apple Watch.
    static func sourceNote(_ caption: String, lastNight: SleepNight?) -> String {
        guard let source = lastNight?.source, !source.isAppleWatch else { return caption }
        return caption + " · " + L10n.s.healthSource(source.name)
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
            id: "restingHR", title: L10n.s.signRestingHeartRate, unit: "bpm", valueLabel: L10n.s.recoveryRestingValue, points: points, reference: nil,
            caption: caption(points,
                             empty: L10n.s.recoveryRestingEmpty,
                             learning: L10n.s.recoveryRestingLearning,
                             normal: L10n.s.recoveryRestingNormal,
                             off: L10n.s.recoveryRestingOff)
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
            id: "hrv", title: L10n.s.signHRV, unit: "ms", valueLabel: L10n.s.recoveryHRVValue, points: points, reference: nil,
            caption: caption(points,
                             empty: L10n.s.recoveryHRVEmpty,
                             learning: L10n.s.recoveryHRVLearning(r.hrvBaselineMin),
                             normal: L10n.s.recoveryHRVNormal,
                             off: L10n.s.recoveryHRVOff)
        )
    }

    /// The window's days, oldest first, ending today.
    static func days(today: Date, calendar: Calendar) -> [Date] {
        let end = calendar.startOfDay(for: today)
        return (0..<windowDays).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: end) }
    }

    private static func band(_ stats: Stats, width: Double, minimumSpread: Double = 0) -> ClosedRange<Double> {
        let spread = max(stats.sd, minimumSpread)
        return (stats.mean - width * spread)...(stats.mean + width * spread)
    }

    private static func caption(_ points: [RecoveryPoint], empty: String, learning: String, normal: String, off: String) -> String {
        guard let latest = points.last else { return empty }
        guard latest.usual != nil else {
            return latest.status == .deviation ? off + " · " + learning.lowercased() : learning
        }
        let judged = points.filter { $0.status != .insufficientData }.count
        let deviations = points.filter { $0.status == .deviation }.count
        let state = latest.status == .deviation ? off : normal
        return state + " · " + L10n.s.recoveryOffDays(deviations, judged)
    }
}
