import Foundation

// Body measurements a smart scale saves to Apple Health: body mass, body fat and lean mass.
// Evidence and the app defaults below: docs/research/BODY_COMPOSITION.md. The feature is opt-in,
// shows trends rather than single readings, and never sets targets or judges a value.

public enum BodyMetric: String, Codable, Sendable, CaseIterable {
    case mass, fatPercentage, leanMass
}

/// One measurement in Apple Health, from a scale or typed in by the player.
public struct BodyReading: Codable, Sendable, Hashable {
    public var metric: BodyMetric
    public var date: Date
    /// Kilograms for mass and lean mass, percentage points (18.5) for body fat.
    public var value: Double
    public var source: HealthSource

    public init(metric: BodyMetric, date: Date, value: Double, source: HealthSource) {
        self.metric = metric
        self.date = date
        self.value = value
        self.source = source
    }
}

public struct BodySettings: Codable, Sendable, Hashable {
    /// Off until the player turns it on: nothing is read from Health before that.
    public var enabled = false
    /// Which scale the trends use when several write to Health.
    public var source: HealthSourceChoice = .automatic
    /// Body fat and lean mass: a second, separate switch (never offered under 18).
    public var composition = false
    /// Measurements go into backup files only when the player asks for it.
    public var includeInBackups = false

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = BodySettings()
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? d.enabled
        source = (try? c.decodeIfPresent(HealthSourceChoice.self, forKey: .source)) ?? d.source
        composition = try c.decodeIfPresent(Bool.self, forKey: .composition) ?? d.composition
        includeInBackups = try c.decodeIfPresent(Bool.self, forKey: .includeInBackups) ?? d.includeInBackups
    }
}

/// A recorded session as the fluid estimate needs it.
public struct BodySessionWindow: Sendable, Hashable {
    public var id: UUID
    public var start: Date
    public var end: Date
    /// Litres the player noted drinking during the session.
    public var drankLitres: Double?

    public init(id: UUID, start: Date, end: Date, drankLitres: Double? = nil) {
        self.id = id
        self.start = start
        self.end = end
        self.drankLitres = drankLitres
    }
}

// MARK: - Source selection

/// Like `HealthSourceSelector`: values of different scales are never mixed or averaged. Each day
/// takes one scale's first reading of the day (the morning one when the player weighs in the morning).
public enum BodySourceSelector {
    /// One reading per day: the chosen scale when it measured that day, else the scale that measured
    /// `metric` on the most days (ties by name).
    public static func daily(_ readings: [BodyReading], metric: BodyMetric, choice: HealthSourceChoice,
                             calendar: Calendar) -> [BodyReading] {
        let firsts = firstByDayAndSource(readings.filter { $0.metric == metric }, calendar: calendar)
        let ranking = rankedSourceIDs(firsts)
        return firsts.values.compactMap { candidates in
            if case .source(let id) = choice, let chosen = candidates[id] { return chosen }
            return ranking.lazy.compactMap { candidates[$0] }.first
        }
        .sorted { $0.date < $1.date }
    }

    /// The readings a trend and its 7-day average use (decision Z11, 4 Dec 2026): one scale only, the chosen one when it
    /// measured `metric`, else the one that measured it on the most days (ties by name), so two scales never mix in one
    /// line. One reading per day: that scale's first of the day.
    public static func trendReadings(_ readings: [BodyReading], metric: BodyMetric, choice: HealthSourceChoice,
                                     calendar: Calendar) -> [BodyReading] {
        let firsts = firstByDayAndSource(readings.filter { $0.metric == metric }, calendar: calendar)
        var id = rankedSourceIDs(firsts).first
        if case .source(let chosen) = choice, firsts.values.contains(where: { $0[chosen] != nil }) { id = chosen }
        guard let id else { return [] }
        return firsts.values.compactMap { $0[id] }.sorted { $0.date < $1.date }
    }

    /// Scales with any body reading since `since`, most days first.
    public static func usage(_ readings: [BodyReading], since: Date, calendar: Calendar) -> [HealthSourceUsage] {
        let start = calendar.startOfDay(for: since)
        var days: [String: Set<Date>] = [:]
        var sources: [String: HealthSource] = [:]
        for reading in readings where reading.date >= start {
            days[reading.source.id, default: []].insert(calendar.startOfDay(for: reading.date))
            sources[reading.source.id] = reading.source
        }
        return days.compactMap { id, set in sources[id].map { HealthSourceUsage(source: $0, count: set.count) } }
            .sorted { a, b in a.count != b.count ? a.count > b.count : a.source.name < b.source.name }
    }

    /// The scale a pair or a comparison should use among `candidates`: the chosen one, else the one
    /// with the most days of body mass.
    static func preferred(_ candidates: Set<String>, readings: [BodyReading], choice: HealthSourceChoice,
                          calendar: Calendar) -> String? {
        if case .source(let id) = choice, candidates.contains(id) { return id }
        let firsts = firstByDayAndSource(readings.filter { $0.metric == .mass }, calendar: calendar)
        return rankedSourceIDs(firsts).first { candidates.contains($0) }
            ?? candidates.sorted().first
    }

    static func firstByDayAndSource(_ readings: [BodyReading], calendar: Calendar) -> [Date: [String: BodyReading]] {
        var result: [Date: [String: BodyReading]] = [:]
        for reading in readings {
            let day = calendar.startOfDay(for: reading.date)
            if let existing = result[day]?[reading.source.id], existing.date <= reading.date { continue }
            result[day, default: [:]][reading.source.id] = reading
        }
        return result
    }

    /// Source ids, most days first, then by name.
    private static func rankedSourceIDs(_ byDay: [Date: [String: BodyReading]]) -> [String] {
        var counts: [String: Int] = [:]
        var names: [String: String] = [:]
        for candidates in byDay.values {
            for (id, reading) in candidates {
                counts[id, default: 0] += 1
                names[id] = reading.source.name
            }
        }
        return counts.keys.sorted { a, b in
            let ca = counts[a] ?? 0, cb = counts[b] ?? 0
            if ca != cb { return ca > cb }
            return (names[a] ?? a, a) < (names[b] ?? b, b)
        }
    }
}

// MARK: - Trends

public enum BodyTrendDirection: Sendable, Equatable {
    case up, down, aboutTheSame
}

public struct BodyTrendPoint: Sendable, Hashable {
    public var day: Date
    /// The day's reading.
    public var value: Double
    /// Mean of the readings of the 7 days up to this one, once there are at least 3 of them.
    public var average: Double?
}

public struct BodyTrend: Sendable, Hashable, Identifiable {
    public var metric: BodyMetric
    public var weeks: Int
    /// Days inside the period with a reading, oldest first.
    public var points: [BodyTrendPoint]
    public var latest: BodyReading?
    /// Mean of the last 7 days (today included), with at least 3 readings.
    public var weekAverage: Double?
    /// Change over the period from a line through the readings that one odd reading cannot tip;
    /// `nil` until enough readings spread over the period, and always for body fat and lean mass,
    /// whose individual error is larger than a season's change.
    public var change: Double?
    public var id: BodyMetric { metric }

    public var direction: BodyTrendDirection? {
        guard let change else { return nil }
        if abs(change) < BodyTrends.steadyBand(metric) { return .aboutTheSame }
        return change > 0 ? .up : .down
    }
}

public enum BodyTrends {
    public static let averageDays = 7
    public static let minimumReadingsForAverage = 3
    public static let minimumReadingsForChange = 4
    /// The readings of a trend must span at least this share of the period.
    public static let minimumSpanShare = 0.5
    public static let periods = [4, 12]

    /// Changes smaller than this read as "about the same": day-to-day water swings for body mass,
    /// the scatter of a bioimpedance scale for body fat and lean mass (app defaults, see the research).
    public static func steadyBand(_ metric: BodyMetric) -> Double {
        switch metric {
        case .mass: 0.5
        case .fatPercentage: 1.0
        case .leanMass: 1.0
        }
    }

    /// `daily` holds at most one reading per day (`BodySourceSelector.daily`).
    public static func trend(_ daily: [BodyReading], metric: BodyMetric, weeks: Int, today: Date,
                             calendar: Calendar) -> BodyTrend {
        let todayStart = calendar.startOfDay(for: today)
        let periodDays = weeks * 7
        let readings = daily.filter { $0.metric == metric }.sorted { $0.date < $1.date }
        guard let periodStart = calendar.date(byAdding: .day, value: -(periodDays - 1), to: todayStart),
              let periodEnd = calendar.date(byAdding: .day, value: 1, to: todayStart) else {
            return BodyTrend(metric: metric, weeks: weeks, points: [], latest: readings.last, weekAverage: nil, change: nil)
        }
        let inPeriod = readings.filter { $0.date >= periodStart && $0.date < periodEnd }
        let points = inPeriod.map { reading in
            BodyTrendPoint(day: calendar.startOfDay(for: reading.date), value: reading.value,
                           average: Self.average(readings, endingOn: reading.date, calendar: calendar))
        }
        return BodyTrend(metric: metric, weeks: weeks, points: points, latest: readings.last { $0.date < periodEnd },
                         weekAverage: Self.average(readings, endingOn: todayStart, calendar: calendar),
                         change: metric == .mass ? Self.change(inPeriod, from: periodStart, days: periodDays, calendar: calendar) : nil)
    }

    static func average(_ readings: [BodyReading], endingOn date: Date, calendar: Calendar) -> Double? {
        let end = calendar.startOfDay(for: date)
        guard let start = calendar.date(byAdding: .day, value: -(averageDays - 1), to: end),
              let after = calendar.date(byAdding: .day, value: 1, to: end) else { return nil }
        let values = readings.filter { $0.date >= start && $0.date < after }.map(\.value)
        guard values.count >= minimumReadingsForAverage else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    static func change(_ readings: [BodyReading], from start: Date, days: Int, calendar: Calendar) -> Double? {
        guard readings.count >= minimumReadingsForChange else { return nil }
        let points = readings.map { (x: $0.date.timeIntervalSince(start) / 86_400, y: $0.value) }
        guard let first = points.first?.x, let last = points.last?.x,
              last - first >= Double(days) * minimumSpanShare,
              let line = LineFit.theilSen(points, minSpread: 0.5) else { return nil }
        return line.slope * Double(days)
    }
}

// MARK: - Fluid

public struct SweatLoss: Sendable, Hashable {
    public var sessionID: UUID
    public var before: BodyReading
    public var after: BodyReading
    /// What the player noted drinking during the session, if anything.
    public var drankLitres: Double? = nil

    /// Body mass lost between the weigh-ins. Drinks during the session are not known, so the sweat
    /// itself was at least this much.
    public var lossKg: Double { before.value - after.value }
    public var percentOfBodyMass: Double { lossKg / before.value * 100 }
    /// Nothing measurable was lost (the scale's resolution).
    public var isLoss: Bool { lossKg >= Hydration.minimumLossKg - Hydration.slack }
    /// Litres to drink over the next hours: 1.25–1.5 L for each kilogram lost.
    public var fluidLitres: ClosedRange<Double>? {
        guard isLoss else { return nil }
        return lossKg * Hydration.replacementPerKg.lowerBound...lossKg * Hydration.replacementPerKg.upperBound
    }
    /// Sweat ≈ mass lost + drinks during the session (Baker 2017), so a gain counts against the
    /// drinks; only with drinks noted and `nil` when nothing is left. The fluid suggestion stays on the
    /// net loss, which is what is still missing.
    public var sweatLitres: Double? {
        drankLitres.flatMap { drank in
            let sweat = lossKg + drank
            return sweat > 0 ? sweat : nil
        }
    }
    /// Body mass gained between the weigh-ins (the opposite of `lossKg`).
    public var gainKg: Double { -lossKg }
    /// The player drank more than they sweated: the mass went up by at least `Hydration.overDrinkingGainKg`. The threshold is
    /// the research's estimate (above the noise of a scale), not validated.
    public var drankMoreThanSweated: Bool { gainKg >= Hydration.overDrinkingGainKg - Hydration.slack }
    /// Losses above 2 % of body mass are where performance starts to suffer.
    public var isAboveTwoPercent: Bool { percentOfBodyMass > Hydration.performanceLossPercent + Hydration.slack }
}

public struct MorningWeightNote: Sendable, Hashable {
    public var today: BodyReading
    /// Median of the same scale's morning readings on the 7 days before today.
    public var usual: Double
    public var dropPercent: Double
}

public enum Hydration {
    /// A weigh-in counts for a session when it is at most this long before the start or after the end.
    public static let weighInWindow: TimeInterval = 2 * 3600
    /// Litres per kilogram of body mass lost (sports nutrition position statements, see the research).
    public static let replacementPerKg: ClosedRange<Double> = 1.25...1.5
    /// Scale resolution plus noise (app default).
    public static let minimumLossKg = 0.2
    public static let performanceLossPercent = 2.0
    /// A gain from the first weigh-in to the second from which the over-drinking notice shows (C17). An estimate
    /// above the noise of a scale, not validated.
    public static let overDrinkingGainKg = 0.3
    /// Local hours that count as a morning weigh-in (app default).
    public static let morningHours = 4..<11
    public static let morningBaselineDays = 7
    public static let minimumBaselineMornings = 3
    /// A first-morning body mass more than 1 % below the usual hints at low fluid (WUT).
    public static let morningDropPercent = 1.0
    /// Scale values are decimals: 72.6 − 72.4 is 0.19999… in binary, so the thresholds allow this much.
    static let slack = 1e-9

    /// Pre-session reading in the 2 hours before the start, post-session reading in the 2 hours
    /// after the end, both from the same scale.
    public static func sweatLoss(_ session: BodySessionWindow, readings: [BodyReading], choice: HealthSourceChoice,
                                 calendar: Calendar) -> SweatLoss? {
        let mass = readings.filter { $0.metric == .mass }
        let before = mass.filter { $0.date >= session.start.addingTimeInterval(-weighInWindow) && $0.date <= session.start }
        let after = mass.filter { $0.date >= session.end && $0.date <= session.end.addingTimeInterval(weighInWindow) }
        let candidates = Set(before.map(\.source.id)).intersection(after.map(\.source.id))
        guard let source = BodySourceSelector.preferred(candidates, readings: readings, choice: choice, calendar: calendar),
              let pre = before.filter({ $0.source.id == source }).max(by: { $0.date < $1.date }),
              let post = after.filter({ $0.source.id == source }).min(by: { $0.date < $1.date }),
              pre.value > 0 else { return nil }
        return SweatLoss(sessionID: session.id, before: pre, after: post, drankLitres: session.drankLitres)
    }

    /// Newest session first.
    public static func sweatLosses(_ sessions: [BodySessionWindow], readings: [BodyReading], choice: HealthSourceChoice,
                                   calendar: Calendar) -> [SweatLoss] {
        sessions.sorted { $0.start > $1.start }
            .compactMap { Self.sweatLoss($0, readings: readings, choice: choice, calendar: calendar) }
    }

    public static func isMorning(_ date: Date, calendar: Calendar) -> Bool {
        morningHours.contains(calendar.component(.hour, from: date))
    }

    /// Today's first morning reading against the median of the same scale's mornings in the 7 days
    /// before; a note only when it is more than 1 % lower. Information, not a readiness sign.
    public static func morningNote(readings: [BodyReading], choice: HealthSourceChoice, now: Date,
                                   calendar: Calendar) -> MorningWeightNote? {
        let mornings = readings.filter { $0.metric == .mass && isMorning($0.date, calendar: calendar) }
        let todayStart = calendar.startOfDay(for: now)
        guard let today = BodySourceSelector.daily(mornings, metric: .mass, choice: choice, calendar: calendar)
                .last(where: { calendar.isDate($0.date, inSameDayAs: now) }),
              let baselineStart = calendar.date(byAdding: .day, value: -morningBaselineDays, to: todayStart) else { return nil }
        let sameScale = mornings.filter { $0.source.id == today.source.id && $0.date >= baselineStart && $0.date < todayStart }
        let earlier = BodySourceSelector.daily(sameScale, metric: .mass, choice: .automatic, calendar: calendar).map(\.value)
        guard earlier.count >= minimumBaselineMornings, let usual = Stats.median(earlier), usual > 0 else { return nil }
        let drop = (usual - today.value) / usual * 100
        guard drop > morningDropPercent + slack else { return nil }
        return MorningWeightNote(today: today, usual: usual, dropPercent: drop)
    }
}

// MARK: - The opt-in gate

public struct BodyOverview: Sendable, Hashable {
    /// Body mass, then body fat and lean mass when switched on, each only when the scale writes it;
    /// none under 18.
    public var trends: [BodyTrend]
    public var morningNote: MorningWeightNote?
    public var sweatLosses: [SweatLoss]
    public var hasReadings: Bool
    /// Under 18 only percentages are shown: no trends and no kilograms.
    public var isMinor: Bool
}

public enum BodyComposition {
    /// The IOC REDs consensus recommends body composition assessment under 18 only for medical
    /// reasons. With only a birth year, a player who turns 18 this year may still be 17.
    public static func isMinor(birthYear: Int?, now: Date, calendar: Calendar) -> Bool {
        guard let birthYear else { return false }
        return calendar.gregorian.component(.year, from: now) - birthYear <= 18
    }

    /// Body fat and lean mass need a birth year that says the player is an adult; without one they stay hidden.
    public static func isKnownAdult(birthYear: Int?, now: Date, calendar: Calendar) -> Bool {
        birthYear != nil && !isMinor(birthYear: birthYear, now: now, calendar: calendar)
    }

    /// What is read from Health: nothing while off, body mass once on, body fat and lean mass only
    /// with their own switch and only for a known adult.
    public static func readMetrics(_ settings: AppSettings, now: Date, calendar: Calendar) -> [BodyMetric] {
        guard settings.body.enabled else { return [] }
        let composition = settings.body.composition && isKnownAdult(birthYear: settings.birthYear, now: now, calendar: calendar)
        return composition ? BodyMetric.allCases : [.mass]
    }

    /// `nil` while body measurements are off: nothing is computed or shown.
    public static func overview(settings: AppSettings, readings: [BodyReading], sessions: [BodySessionWindow],
                                weeks: Int, now: Date, calendar: Calendar) -> BodyOverview? {
        guard settings.body.enabled else { return nil }
        let minor = isMinor(birthYear: settings.birthYear, now: now, calendar: calendar)
        let metrics = readMetrics(settings, now: now, calendar: calendar)
        let choice = settings.body.source
        let trends = minor ? [] : metrics.compactMap { metric -> BodyTrend? in
            let daily = BodySourceSelector.trendReadings(readings, metric: metric, choice: choice, calendar: calendar)
            guard !daily.isEmpty else { return nil }
            return BodyTrends.trend(daily, metric: metric, weeks: weeks, today: now, calendar: calendar)
        }
        return BodyOverview(
            trends: trends,
            morningNote: Hydration.morningNote(readings: readings, choice: choice, now: now, calendar: calendar),
            sweatLosses: Hydration.sweatLosses(sessions, readings: readings, choice: choice, calendar: calendar),
            hasReadings: readings.contains { $0.metric == .mass },
            isMinor: minor
        )
    }

    public static func sweatLoss(settings: BodySettings, session: BodySessionWindow, readings: [BodyReading],
                                 calendar: Calendar) -> SweatLoss? {
        guard settings.enabled else { return nil }
        return Hydration.sweatLoss(session, readings: readings, choice: settings.source, calendar: calendar)
    }

    public static func morningNote(settings: BodySettings, readings: [BodyReading], now: Date,
                                   calendar: Calendar) -> MorningWeightNote? {
        guard settings.enabled else { return nil }
        return Hydration.morningNote(readings: readings, choice: settings.source, now: now, calendar: calendar)
    }

    /// The explanation under the morning note: "for information only", and with body measurements and the cycle mark both
    /// switched on one more sentence about body mass over the menstrual cycle (package D12b). The player's own explicit choices
    /// decide, not the profile choice "Values from". No phase, no prediction, nothing read from Health.
    public static func morningExplanation(settings: AppSettings, language: AppLanguage = .current) -> String {
        let info = L10n.body(language).morningInfoOnly
        guard settings.body.enabled, settings.cycleMark else { return info }
        return info + " " + ValuesStrings.strings(language).cycleMass
    }

    /// What a backup file carries: nothing unless the player turned on both the feature and backups.
    public static func backupReadings(settings: BodySettings, readings: [BodyReading]) -> [BodyReading] {
        guard settings.enabled, settings.includeInBackups else { return [] }
        return readings.sorted { $0.date < $1.date }
    }

    /// Readings restored from a backup join the ones kept on the phone; the same reading counts once.
    public static func mergeRestored(_ phone: [BodyReading], _ backup: [BodyReading]) -> [BodyReading] {
        struct Key: Hashable { let metric: BodyMetric; let seconds: Int; let source: String }
        var seen = Set(phone.map { Key(metric: $0.metric, seconds: Int($0.date.timeIntervalSince1970), source: $0.source.id) })
        var merged = phone
        for reading in backup
        where seen.insert(Key(metric: reading.metric, seconds: Int(reading.date.timeIntervalSince1970), source: reading.source.id)).inserted {
            merged.append(reading)
        }
        return merged.sorted { $0.date < $1.date }
    }
}

extension BackupContents {
    public func including(bodyReadings readings: [BodyReading]) -> BackupContents {
        var copy = self
        copy.bodyReadings = readings
        return copy
    }
}

extension SessionRecord {
    /// From the start to the end of the last active interval, pauses included.
    public var bodySessionWindow: BodySessionWindow {
        BodySessionWindow(id: id, start: startDate, end: startDate.addingTimeInterval(intervals.map(\.end).max() ?? 0),
                          drankLitres: details.drankLitres)
    }
}

extension SessionSummary {
    /// The recording's end; in indexes from before it was stored, the end is approximated by the
    /// active time, so a half-time break moves it a little early.
    public var bodySessionWindow: BodySessionWindow {
        BodySessionWindow(id: id, start: startDate, end: endDate ?? startDate.addingTimeInterval(activeSeconds), drankLitres: drankLitres)
    }
}
