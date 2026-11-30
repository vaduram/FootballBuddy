import Foundation

/// What else happened on a day of the Recovery charts.
public enum RecoveryMarker: String, Sendable, Equatable {
    case match, eveningMatch, ill
}

/// One day of a readiness signal on the Recovery charts.
public struct RecoveryPoint: Sendable, Equatable {
    public var day: Date
    /// What the rule judges: the check-in total, hours of sleep, or a 7-day average.
    public var value: Double
    /// That day's own measurement when the rule judges an average (resting heart rate, HRV).
    public var measured: Double?
    /// The player's usual range on that day, exactly the decision band; `nil` while it is still being learned.
    public var usual: ClosedRange<Double>?
    public var status: ComponentStatus
    /// The second rule's line on daily values: resting heart rate's acute line, HRV's sharp-drop line.
    public var alert: Double?
    public var marker: RecoveryMarker?

    public init(day: Date, value: Double, measured: Double? = nil, usual: ClosedRange<Double>?, status: ComponentStatus,
                alert: Double? = nil, marker: RecoveryMarker? = nil) {
        self.day = day
        self.value = value
        self.measured = measured
        self.usual = usual
        self.status = status
        self.alert = alert
        self.marker = marker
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
    /// Guide lines, the main one first.
    public var references: [RecoveryReference]
    public var caption: String

    public var reference: RecoveryReference? { references.first }
    public var deviations: Int { points.filter { $0.status == .deviation }.count }
    public var judgedDays: Int { points.filter { $0.status != .insufficientData }.count }
}

/// The readiness signals of the last four weeks, day by day. Each day is judged by the same
/// functions and baselines as the Today verdict, so a chart never disagrees with it.
public enum RecoveryTrends {
    public static let windowDays = 28

    public static func all(today: Date, entries: [WellnessEntry], nights: [SleepNight], restingHeartRate: [DailyValue],
                           hrv: [DailyValue], calendar: Calendar) -> [RecoverySeries] {
        all(ReadinessInput(now: today, wellness: entries, sleep: nights, restingHeartRate: restingHeartRate, morningHRV: hrv),
            calendar: calendar)
    }

    public static func all(_ input: ReadinessInput, calendar: Calendar) -> [RecoverySeries] {
        [checkIn(input, calendar: calendar), sleep(input, calendar: calendar), restingHeartRate(input, calendar: calendar),
         hrv(input, calendar: calendar)]
    }

    public static func checkIn(today: Date, entries: [WellnessEntry], calendar: Calendar) -> RecoverySeries {
        checkIn(ReadinessInput(now: today, wellness: entries), calendar: calendar)
    }

    public static func checkIn(_ input: ReadinessInput, calendar: Calendar) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let context = input.context(calendar: calendar)
        let points = days(today: input.now, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let entry = input.wellness.first(where: { calendar.isDate($0.day, inSameDayAs: day) }) else { return nil }
            let status = r.wellness(today: day, entries: input.wellness, context: context, calendar: calendar).status
            return RecoveryPoint(day: day, value: Double(entry.total), usual: checkInBand(day: day, input: input, context: context, calendar: calendar),
                                 status: status, marker: marker(day, context: context, calendar: calendar))
        }
        let focal = points.last.map {
            r.wellness(today: $0.day, entries: input.wellness, context: context, calendar: calendar).findings == [.focalItem]
        } ?? false
        let latest = state(points.last, off: focal ? L10n.readiness(.current).recoveryCheckInFocal : L10n.s.recoveryCheckInOff,
                           normal: L10n.s.recoveryCheckInNormal, above: L10n.readiness(.current).recoveryCheckInAbove)
        return RecoverySeries(
            id: "wellness", title: L10n.s.signCheckIn, unit: "/25", valueLabel: L10n.s.recoveryCheckInValue, points: points, references: [],
            caption: caption(points,
                             empty: L10n.s.recoveryCheckInEmpty,
                             learning: L10n.s.recoveryCheckInLearning(r.wellnessMinEntries),
                             state: latest)
        )
    }

    /// The band the rule used that day: the post-match range on the two days after a match with
    /// enough history, otherwise the usual ± max(1 SD, 2 points).
    static func checkInBand(day: Date, input: ReadinessInput, context: ReadinessContext, calendar: Calendar) -> ClosedRange<Double>? {
        let r = ReadinessCalculator.self
        let baseline = r.wellnessBaselineEntries(day: day, entries: input.wellness, context: context, calendar: calendar)
        guard baseline.count >= r.wellnessMinEntries, r.spanDays(baseline.map(\.day), calendar: calendar) >= r.wellnessMinSpanDays,
              let stats = Stats(baseline.map { Double($0.total) }) else { return nil }
        if let offset = context.daysAfterMatch(day, calendar: calendar) {
            let history = r.postMatchTotals(offset: offset, before: day, entries: input.wellness, context: context, calendar: calendar)
            if history.count >= r.postMatchMinMatches, let past = Stats(history) {
                let margin = r.wellnessDropMargin(past.sd)
                return (past.mean - margin)...(past.mean + margin)
            }
        }
        let margin = r.wellnessDropMargin(stats.sd)
        return (stats.mean - margin)...(stats.mean + margin)
    }

    public static func sleep(today: Date, nights: [SleepNight], calendar: Calendar) -> RecoverySeries {
        sleep(ReadinessInput(now: today, sleep: nights), calendar: calendar)
    }

    public static func sleep(_ input: ReadinessInput, calendar: Calendar) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let context = input.context(calendar: calendar)
        let points = days(today: input.now, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let night = input.sleep.first(where: { calendar.isDate($0.day, inSameDayAs: day) && $0.countsAsNight }) else { return nil }
            let verdict = r.sleepVerdict(day: day, nights: input.sleep, wellness: input.wellness, context: context, calendar: calendar)
            // Below: the decision line, under which a night is off (6 h, or under 7 h and 1 h under the usual).
            let usual = verdict.median.map { median -> ClosedRange<Double> in
                let low = max(r.acuteShortNightHours, min(r.shortNightHours, median - r.personalSleepMarginHours))
                return low...max(low, median + r.personalSleepMarginHours)
            }
            return RecoveryPoint(day: day, value: night.hours, usual: usual, status: verdict.status,
                                 marker: marker(day, context: context, calendar: calendar))
        }
        let need = SleepPlanner.need(nights: input.sleep, wellness: input.wellness, today: input.now, calendar: calendar, context: context)
        var references = [RecoveryReference(value: r.shortNightHours, label: "\(Int(r.shortNightHours)) h"),
                          RecoveryReference(value: r.acuteShortNightHours, label: "\(Int(r.acuteShortNightHours)) h")]
        if need.basis != .typical {
            references.append(RecoveryReference(value: need.hours, label: L10n.readiness(.current).recoveryNeed(r.hoursText(need.hours))))
        }
        let findings = points.last.map {
            r.sleepVerdict(day: $0.day, nights: input.sleep, wellness: input.wellness, context: context, calendar: calendar).findings
        } ?? []
        let short = findings.contains(.shortNight) || findings.contains(.belowUsual)
        let latest = points.last?.status == .expected ? L10n.readiness(.current).recoverySleepExpected
            : state(points.last, off: short ? L10n.s.recoverySleepOff : L10n.readiness(.current).recoverySleepDebt,
                    normal: L10n.s.recoverySleepNormal, above: L10n.readiness(.current).recoverySleepLonger)
        return RecoverySeries(
            id: "sleep", title: L10n.s.signSleep, unit: "h", valueLabel: L10n.s.recoverySleepValue, points: points,
            references: references,
            caption: sourceNote(caption(points,
                                        empty: L10n.s.recoverySleepEmpty,
                                        learning: L10n.s.recoverySleepLearning(r.sleepMinNights),
                                        state: latest),
                                lastNight: points.last.flatMap { last in input.sleep.first { calendar.isDate($0.day, inSameDayAs: last.day) } })
        )
    }

    /// Names the device behind the latest night when it is not Apple Watch.
    static func sourceNote(_ caption: String, lastNight: SleepNight?) -> String {
        guard let source = lastNight?.source, !source.isAppleWatch else { return caption }
        return caption + " · " + L10n.s.healthSource(source.name)
    }

    public static func restingHeartRate(today: Date, days values: [DailyValue], calendar: Calendar) -> RecoverySeries {
        restingHeartRate(ReadinessInput(now: today, restingHeartRate: values), calendar: calendar)
    }

    /// The same source as today's verdict: the strap's morning heart rate, else Apple Health.
    public static func restingHeartRate(_ input: ReadinessInput, calendar: Calendar) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let context = input.context(calendar: calendar)
        let source = r.restingSource(today: input.now, apple: input.restingHeartRate, strap: input.morningHeartRate, context: context,
                                     calendar: calendar)
        let values = source.isStrap ? input.morningHeartRate : input.restingHeartRate
        let points = days(today: input.now, calendar: calendar).compactMap { day -> RecoveryPoint? in
            let usable = source.isStrap ? values : r.appleRestingUsable(values, now: moment(day, input: input, calendar: calendar),
                                                                        calendar: calendar)
            guard let measured = usable.first(where: { calendar.isDate($0.day, inSameDayAs: day) })?.value else { return nil }
            let windows = r.restingWindows(day: day, days: usable, context: context, calendar: calendar)
            guard let now = Stats(windows.recent.map(\.value)) else { return nil }
            let verdict = r.restingVerdict(day: day, values: usable, context: context, calendar: calendar)
            return RecoveryPoint(day: day, value: now.mean, measured: measured, usual: verdict?.band,
                                 status: verdict.map { $0.findings.isEmpty ? .normal : .deviation } ?? .insufficientData,
                                 alert: verdict?.acuteLine, marker: marker(day, context: context, calendar: calendar))
        }
        let verdict = points.last.flatMap { last in
            r.restingVerdict(day: last.day, values: source.isStrap ? values
                                : r.appleRestingUsable(values, now: moment(last.day, input: input, calendar: calendar), calendar: calendar),
                             context: context, calendar: calendar)
        }
        let sustained = verdict?.findings.contains(.sustainedRise) ?? false
        let latest = state(points.last, off: sustained ? L10n.s.recoveryRestingOff : L10n.readiness(.current).recoveryRestingAcute(verdict?.acuteHits ?? 0),
                           normal: L10n.s.recoveryRestingNormal, below: L10n.readiness(.current).recoveryRestingBelow)
        return RecoverySeries(
            id: "restingHR", title: L10n.s.signRestingHeartRate, unit: "bpm", valueLabel: L10n.s.recoveryRestingValue, points: points,
            references: [],
            caption: caption(points,
                             empty: L10n.s.recoveryRestingEmpty,
                             learning: L10n.s.recoveryRestingLearning,
                             state: latest)
        )
    }

    public static func hrv(today: Date, values: [DailyValue], calendar: Calendar) -> RecoverySeries {
        hrv(ReadinessInput(now: today, morningHRV: values), calendar: calendar)
    }

    /// Shown in milliseconds; the rule works on lnRMSSD, and the conversion keeps the order.
    public static func hrv(_ input: ReadinessInput, calendar: Calendar) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let context = input.context(calendar: calendar)
        let values = input.morningHRV
        let points = days(today: input.now, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let measured = values.first(where: { calendar.isDate($0.day, inSameDayAs: day) })?.value else { return nil }
            let windows = r.hrvWindows(day: day, values: values, context: context, calendar: calendar)
            guard let now = Stats(windows.recent.map(\.value)) else { return nil }
            let usual = r.hrvBaseline(windows.baseline, calendar: calendar)
            let status = r.hrv(today: day, values: values, context: context, calendar: calendar)?.status ?? .insufficientData
            return RecoveryPoint(day: day, value: exp(now.mean), measured: exp(measured),
                                 usual: usual.map { exp($0.band.lowerBound)...exp($0.band.upperBound) }, status: status,
                                 alert: usual.map { exp($0.acuteLine) }, marker: marker(day, context: context, calendar: calendar))
        }
        let low = points.last.flatMap { r.hrv(today: $0.day, values: values, context: context, calendar: calendar)?.findings.contains(.belowUsual) }
        let latest = state(points.last, off: low ?? false ? L10n.s.recoveryHRVOff : L10n.readiness(.current).recoveryHRVSharpDrop,
                           normal: L10n.s.recoveryHRVNormal, above: L10n.readiness(.current).recoveryHRVAbove)
        return RecoverySeries(
            id: "hrv", title: L10n.s.signHRV, unit: "ms", valueLabel: L10n.s.recoveryHRVValue, points: points, references: [],
            caption: caption(points,
                             empty: L10n.s.recoveryHRVEmpty,
                             learning: L10n.s.recoveryHRVLearning(r.hrvBaselineMin),
                             state: latest)
        )
    }

    /// The window's days, oldest first, ending today.
    static func days(today: Date, calendar: Calendar) -> [Date] {
        let end = calendar.startOfDay(for: today)
        return (0..<windowDays).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: end) }
    }

    /// Now for today; the end of the day for past days, whose values are final.
    private static func moment(_ day: Date, input: ReadinessInput, calendar: Calendar) -> Date {
        calendar.isDate(day, inSameDayAs: input.now) ? input.now : calendar.clockTime(24 * 60 - 1, on: day) ?? day
    }

    static func marker(_ day: Date, context: ReadinessContext, calendar: Calendar) -> RecoveryMarker? {
        let start = calendar.startOfDay(for: day)
        if context.illDays.contains(start) { return .ill }
        if context.eveningMatchDays.contains(start) { return .eveningMatch }
        return context.matchDays.contains(start) ? .match : nil
    }

    /// What the caption says about the latest day: the rule that put it off, or where it sits against the
    /// band, so a caption never says "inside" for a point drawn outside it.
    private static func state(_ latest: RecoveryPoint?, off: String, normal: String, above: String? = nil,
                              below: String? = nil) -> String {
        guard let latest else { return normal }
        if latest.status == .deviation { return off }
        if let band = latest.usual {
            if let above, latest.value > band.upperBound { return above }
            if let below, latest.value < band.lowerBound { return below }
        }
        return normal
    }

    private static func caption(_ points: [RecoveryPoint], empty: String, learning: String, state: String) -> String {
        guard let latest = points.last else { return empty }
        guard latest.usual != nil else {
            return latest.status == .deviation ? state + " · " + learning.lowercased() : learning
        }
        let judged = points.filter { $0.status != .insufficientData }.count
        let deviations = points.filter { $0.status == .deviation }.count
        let expected = points.filter { $0.status == .expected }.count
        var text = state + " · " + L10n.s.recoveryOffDays(deviations, judged)
        if expected > 0 { text += " · " + L10n.readiness(.current).recoveryExpectedDays(expected) }
        return text
    }
}
