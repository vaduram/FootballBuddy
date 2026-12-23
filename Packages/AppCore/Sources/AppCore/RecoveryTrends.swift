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
    /// How the day was judged, for the day-by-day list: the rule that put it off, why it was expected,
    /// or where it sits against the band.
    public var note: String?

    public init(day: Date, value: Double, measured: Double? = nil, usual: ClosedRange<Double>?, status: ComponentStatus,
                alert: Double? = nil, marker: RecoveryMarker? = nil, note: String? = nil) {
        self.day = day
        self.value = value
        self.measured = measured
        self.usual = usual
        self.status = status
        self.alert = alert
        self.marker = marker
        self.note = note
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

    /// Decimals the values are printed with: tenths of an hour for sleep, whole numbers otherwise.
    public var digits: Int { id == "sleep" ? 1 : 0 }

    /// A day's value and usual range as printed, so the numbers say what the day's note says: check-in
    /// totals are whole points and the range is the totals inside the band; the other signs get more
    /// decimals where rounding would put the value on the other side of the range (as Today's sentences,
    /// `ReadinessCalculator.quote`).
    public func quote(_ point: RecoveryPoint) -> RecoveryQuote {
        guard let band = point.usual else {
            let scale = pow(10, Double(digits))
            return RecoveryQuote(value: (point.value * scale).rounded() / scale, usual: nil, digits: digits)
        }
        if id == "wellness" {
            let low = band.lowerBound.rounded(.up), high = band.upperBound.rounded(.down)
            return RecoveryQuote(value: point.value.rounded(), usual: low...max(low, high), digits: 0)
        }
        let q = ReadinessCalculator.quoteNumbers([point.value], against: band, minimumDigits: digits)
        return RecoveryQuote(value: q.values[0], usual: q.band, digits: q.digits)
    }
}

/// Numbers already rounded to `digits` decimals.
public struct RecoveryQuote: Sendable, Equatable {
    public var value: Double
    public var usual: ClosedRange<Double>?
    public var digits: Int
}

/// The readiness signals of the last four weeks, day by day. Each day is judged by the same
/// functions and baselines as the Today verdict, so a chart never disagrees with it.
public enum RecoveryTrends {
    public static let windowDays = 28
    /// The shorter period of the Recovery screen, shown first (Martin, 23 Dec 2026: today, then the week, a month at most).
    public static let weekDays = 7
    /// Days of sleep the app reads from Health (decision R13, 4 Dec 2026): the four-week charts plus the nights the sleep
    /// need of their oldest day looks back over, so every chart day is judged on its full history.
    public static let healthSleepDays = windowDays + SleepPlanner.windowDays

    public static func all(today: Date, entries: [WellnessEntry], nights: [SleepNight], restingHeartRate: [DailyValue],
                           hrv: [DailyValue], calendar: Calendar) -> [RecoverySeries] {
        all(ReadinessInput(now: today, wellness: entries, sleep: nights, restingHeartRate: restingHeartRate, morningHRV: hrv),
            calendar: calendar)
    }

    /// `count` days ending today; any period is judged day by day with the same rules.
    public static func all(_ input: ReadinessInput, calendar: Calendar, days count: Int = windowDays) -> [RecoverySeries] {
        [checkIn(input, calendar: calendar, days: count), sleep(input, calendar: calendar, days: count),
         restingHeartRate(input, calendar: calendar, days: count), hrv(input, calendar: calendar, days: count)]
    }

    public static func checkIn(today: Date, entries: [WellnessEntry], calendar: Calendar) -> RecoverySeries {
        checkIn(ReadinessInput(now: today, wellness: entries), calendar: calendar)
    }

    public static func checkIn(_ input: ReadinessInput, calendar: Calendar, days count: Int = windowDays) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let context = input.context(calendar: calendar)
        let points = days(today: input.now, count: count, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let entry = input.wellness.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) }) else { return nil }
            let verdict = r.wellness(today: day, entries: input.wellness, context: context, calendar: calendar)
            let usual = checkInBand(day: day, input: input, context: context, calendar: calendar)
            let value = Double(entry.total)
            return RecoveryPoint(day: day, value: value, usual: usual, status: verdict.status,
                                 marker: marker(day, context: context, calendar: calendar),
                                 note: checkInNote(verdict, value: value, usual: usual))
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
        guard baseline.count >= r.wellnessMinEntries, r.spanDays(baseline.map { Days.noon($0.day) }, calendar: calendar) >= r.wellnessMinSpanDays,
              let stats = Stats(baseline.map { Double($0.total) }) else { return nil }
        if let offset = context.daysAfterMatch(day, calendar: calendar) {
            let history = r.postMatchTotals(offset: offset, before: day, entries: input.wellness, context: context, calendar: calendar)
            if history.count >= r.postMatchMinMatches, let past = Stats(history) {
                let margin = r.wellnessDropMargin(past.sd)
                // With the verdict's tolerance: a total on the line is as expected.
                return (past.mean - margin - 1e-9)...(past.mean + margin + 1e-9)
            }
        }
        let margin = r.wellnessDropMargin(stats.sd)
        // A total on the lower line is off (18 ± 2: 16 is off), so the band starts just above it.
        return (stats.mean - margin + 1e-9)...(stats.mean + margin)
    }

    static func checkInNote(_ verdict: ReadinessComponent, value: Double, usual: ClosedRange<Double>?) -> String {
        let t = L10n.readiness(.current)
        switch verdict.status {
        case .insufficientData:
            return t.recoveryDayLearning
        case .expected:
            return t.recoveryDayExpectedAfterMatch
        case .deviation:
            if verdict.findings.contains(.belowPostMatch) { return t.recoveryDayBelowPostMatch }
            return verdict.findings.contains(.focalItem) ? t.recoveryDayFocal : t.recoveryDayBelow
        case .normal:
            return position(value, in: usual, inside: t.recoveryDayInside, above: t.recoveryDayAbove, below: t.recoveryDayBelowNotOff)
        }
    }

    public static func sleep(today: Date, nights: [SleepNight], calendar: Calendar) -> RecoverySeries {
        sleep(ReadinessInput(now: today, sleep: nights), calendar: calendar)
    }

    public static func sleep(_ input: ReadinessInput, calendar: Calendar, days count: Int = windowDays) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let context = input.context(calendar: calendar)
        let points = days(today: input.now, count: count, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let night = input.sleep.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) && $0.countsAsNight }) else { return nil }
            let verdict = r.sleepVerdict(day: day, nights: input.sleep, wellness: input.wellness, context: context, calendar: calendar)
            // Below: the decision line, under which a night is off (6 h, or under 7 h and 1 h under the usual).
            let usual = verdict.median.map { median -> ClosedRange<Double> in
                let low = max(r.acuteShortNightHours, min(r.shortNightHours, median - r.personalSleepMarginHours))
                return low...max(low, median + r.personalSleepMarginHours)
            }
            return RecoveryPoint(day: day, value: night.hours, usual: usual, status: verdict.status,
                                 marker: marker(day, context: context, calendar: calendar),
                                 note: sleepNote(verdict, hours: night.hours, usual: usual))
        }
        let need = SleepPlanner.need(nights: input.sleep, wellness: input.wellness, today: input.now, calendar: calendar, context: context)
        var references = [RecoveryReference(value: r.shortNightHours, label: wholeHours(r.shortNightHours)),
                          RecoveryReference(value: r.acuteShortNightHours, label: wholeHours(r.acuteShortNightHours))]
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
                                lastNight: points.last.flatMap { last in input.sleep.first { calendar.isStoredDay($0.day, sameDayAs: last.day) } })
        )
    }

    static func sleepNote(_ verdict: ReadinessCalculator.SleepVerdict, hours: Double, usual: ClosedRange<Double>?) -> String {
        let r = ReadinessCalculator.self, t = L10n.readiness(.current)
        switch verdict.status {
        case .expected:
            return t.recoveryDaySleepExpected
        case .deviation:
            var reasons: [String] = []
            if verdict.findings.contains(.expectedAfterMatch) { reasons.append(t.recoveryDaySleepExpected) }
            if verdict.findings.contains(.shortNight) {
                reasons.append(t.recoveryDayShortNight(wholeHours(r.acuteShortNightHours)))
            } else if verdict.findings.contains(.belowUsual) {
                reasons.append(t.recoveryDaySleepBelowUsual(wholeHours(r.shortNightHours), wholeHours(r.personalSleepMarginHours)))
            }
            if verdict.findings.contains(.sleepDebt) { reasons.append(t.recoverySleepDebt) }
            return reasons.joined(separator: " · ")
        default:
            return position(hours, in: usual, inside: t.recoveryDayInside, above: t.recoveryDaySleepLonger, below: t.recoveryDayInside)
        }
    }

    /// The guide lines' own labels: "7 h".
    private static func wholeHours(_ hours: Double) -> String {
        "\(Int(hours)) h"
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
    public static func restingHeartRate(_ input: ReadinessInput, calendar: Calendar, days count: Int = windowDays) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let context = input.context(calendar: calendar)
        let source = r.restingSource(today: input.now, apple: input.restingHeartRate, strap: input.morningHeartRate, context: context,
                                     calendar: calendar)
        let values = source.isStrap ? input.morningHeartRate : input.restingHeartRate
        let points = days(today: input.now, count: count, calendar: calendar).compactMap { day -> RecoveryPoint? in
            let usable = source.isStrap ? values : r.appleRestingUsable(values, now: moment(day, input: input, calendar: calendar),
                                                                        calendar: calendar)
            guard let measured = usable.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) })?.value else { return nil }
            let windows = r.restingWindows(day: day, days: usable, context: context, calendar: calendar)
            guard let now = Stats(windows.recent.map(\.value)) else { return nil }
            let verdict = r.restingVerdict(day: day, values: usable, context: context, calendar: calendar)
            // Like HRV: the band is known once the baseline is, though a day with under 3 values in its
            // last 7 days is not judged.
            let median = windows.baseline.count >= r.restingBaselineMin ? Stats.median(windows.baseline) : nil
            let usual = verdict?.band ?? median.map { r.restingBand(median: $0, spread: Stats.robustSpread(windows.baseline)) }
            return RecoveryPoint(day: day, value: now.mean, measured: measured, usual: usual,
                                 status: verdict.map { $0.findings.isEmpty ? .normal : .deviation } ?? .insufficientData,
                                 alert: verdict?.acuteLine, marker: marker(day, context: context, calendar: calendar),
                                 note: restingNote(verdict, learned: usual != nil))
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

    static func restingNote(_ verdict: ReadinessCalculator.RestingVerdict?, learned: Bool) -> String {
        let t = L10n.readiness(.current)
        guard let verdict else { return learned ? t.recoveryDayNotJudged : t.recoveryDayLearning }
        var reasons: [String] = []
        if verdict.findings.contains(.sustainedRise) { reasons.append(L10n.s.recoveryRestingOff) }
        if verdict.findings.contains(.acuteRise) { reasons.append(t.recoveryRestingAcute(verdict.acuteHits)) }
        if !reasons.isEmpty { return reasons.joined(separator: " · ") }
        return verdict.mean < verdict.band.lowerBound ? t.recoveryRestingBelow : L10n.s.recoveryRestingNormal
    }

    public static func hrv(today: Date, values: [DailyValue], calendar: Calendar) -> RecoverySeries {
        hrv(ReadinessInput(now: today, morningHRV: values), calendar: calendar)
    }

    /// Shown in milliseconds; the rule works on lnRMSSD, and the conversion keeps the order.
    public static func hrv(_ input: ReadinessInput, calendar: Calendar, days count: Int = windowDays) -> RecoverySeries {
        let r = ReadinessCalculator.self
        let context = input.context(calendar: calendar)
        let values = input.morningHRV
        let points = days(today: input.now, count: count, calendar: calendar).compactMap { day -> RecoveryPoint? in
            guard let measured = values.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) })?.value else { return nil }
            let windows = r.hrvWindows(day: day, values: values, context: context, calendar: calendar)
            guard let now = Stats(windows.recent.map(\.value)) else { return nil }
            let usual = r.hrvBaseline(windows.baseline, calendar: calendar)
            let verdict = r.hrv(today: day, values: values, context: context, calendar: calendar)
            return RecoveryPoint(day: day, value: exp(now.mean), measured: exp(measured),
                                 usual: usual.map { exp($0.band.lowerBound)...exp($0.band.upperBound) },
                                 status: verdict?.status ?? .insufficientData,
                                 alert: usual.map { exp($0.acuteLine) }, marker: marker(day, context: context, calendar: calendar),
                                 note: hrvNote(verdict, learned: usual != nil))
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

    static func hrvNote(_ verdict: ReadinessComponent?, learned: Bool) -> String {
        let t = L10n.readiness(.current)
        guard let verdict, verdict.status != .insufficientData else { return learned ? t.recoveryDayNotJudged : t.recoveryDayLearning }
        var reasons: [String] = []
        if verdict.findings.contains(.belowUsual) { reasons.append(L10n.s.recoveryHRVOff) }
        if verdict.findings.contains(.sharpDrop) { reasons.append(t.recoveryDayHRVSharpDrop) }
        if !reasons.isEmpty { return reasons.joined(separator: " · ") }
        return verdict.findings.contains(.aboveUsual) ? t.recoveryHRVAbove : L10n.s.recoveryHRVNormal
    }

    /// Where a day that is not off sits against its band.
    private static func position(_ value: Double, in band: ClosedRange<Double>?, inside: String, above: String,
                                 below: String) -> String {
        guard let band else { return L10n.readiness(.current).recoveryDayLearning }
        if value > band.upperBound { return above }
        if value < band.lowerBound { return below }
        return inside
    }

    /// The window's days, oldest first, ending today.
    static func days(today: Date, count: Int = windowDays, calendar: Calendar) -> [Date] {
        let end = calendar.startOfDay(for: today)
        return (0..<count).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: end) }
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
        if latest.status == .insufficientData, latest.usual != nil { return L10n.readiness(.current).recoveryDayNotJudged }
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
