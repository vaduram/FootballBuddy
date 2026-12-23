import Foundation

public struct BloodOxygenReading: Sendable, Equatable {
    public var date: Date
    public var percent: Double

    public init(date: Date, percent: Double) {
        self.date = date
        self.percent = percent
    }
}

/// A newer reading shortly after a low one. Shown side by side, with no word on what made the difference.
public struct BloodOxygenFollowUp: Sendable, Equatable {
    public var before: BloodOxygenReading
    public var after: BloodOxygenReading

    public var minutesBetween: Int { max(1, Int((after.date.timeIntervalSince(before.date) / 60).rounded())) }

    public init(before: BloodOxygenReading, after: BloodOxygenReading) {
        self.before = before
        self.after = after
    }
}

/// What the Recovery card and the match-day row say about the blood oxygen the watch wrote to Health. Shown only:
/// none of it feeds readiness, load or any score, and no value is judged healthy or ill (SENSORS_AND_SAMPLING.md 1.3).
public struct BloodOxygenReport: Sendable, Equatable {
    /// The newest reading outside sleep.
    public var latest: BloodOxygenReading?
    /// Today's readings outside sleep, oldest first.
    public var today: [BloodOxygenReading]
    /// The player's usual range outside sleep; `nil` until there are readings on enough days.
    public var usual: ClosedRange<Double>?
    /// The average during the sleep that ended today.
    public var lastNight: Double?

    public var isEmpty: Bool { latest == nil && lastNight == nil }

    /// Today's latest reading came within half an hour after a low one.
    public var followUp: BloodOxygenFollowUp?

    /// Under 95 %, or under the player's usual range; compared as the whole percents the player sees.
    public func isLow(_ reading: BloodOxygenReading) -> Bool {
        let shown = reading.percent.rounded()
        return shown < BloodOxygen.lowBelow || usual.map { shown < $0.lowerBound.rounded() } ?? false
    }

    /// Today's latest reading is low: the card offers to sit, breathe calmly and measure again.
    public var offersSteps: Bool { today.last.map(isLow) ?? false }

    public init(latest: BloodOxygenReading?, today: [BloodOxygenReading], usual: ClosedRange<Double>?, lastNight: Double?,
                followUp: BloodOxygenFollowUp? = nil) {
        self.latest = latest
        self.today = today
        self.usual = usual
        self.lastNight = lastNight
        self.followUp = followUp
    }
}

/// Design choices: a reading inside a night's sleep window counts as sleep. The usual range is built like the bands of the
/// Sleep sheet, from one value per day (the median of that day's readings), so a day with many readings counts once.
public enum BloodOxygen {
    public static let lowBelow = 95.0
    public static let followUpWithin: TimeInterval = 30 * 60
    /// Anything outside is a broken sample, not a measurement.
    static let plausible = 50.0...100.0

    public static func report(samples: [HealthValueSample], nights: [SleepNight], now: Date,
                              calendar: Calendar) -> BloodOxygenReport {
        let valid = samples.filter { $0.value.isFinite && plausible.contains($0.value) && $0.date <= now }
        let asleep = nights.compactMap { night -> Range<Date>? in
            guard let end = night.endedAt else { return nil }
            let start = night.startedAt ?? end.addingTimeInterval(-night.asleepSeconds - 3600)
            return start < end ? start..<end : nil
        }
        let awake = valid.filter { sample in !asleep.contains { $0.contains(sample.date) } }
            .sorted { $0.date < $1.date }
            .map { BloodOxygenReading(date: $0.date, percent: $0.value) }

        let start = calendar.startOfDay(for: now)
        let historyStart = calendar.date(byAdding: .day, value: -(SleepDetailChartBuilder.historyDays - 1), to: start) ?? start
        let byDay = Dictionary(grouping: awake.filter { $0.date >= historyStart }) { calendar.startOfDay(for: $0.date) }
        let perDay = byDay.values.compactMap { Stats.median($0.map(\.percent)) }
        var usual: ClosedRange<Double>?
        if perDay.count >= SleepDetailChartBuilder.minimumNights, let median = Stats.median(perDay) {
            let spread = max(Stats.robustSpread(perDay), SleepSeriesKind.oxygenSaturation.minimumSpread)
            usual = (median - spread)...min(median + spread, plausible.upperBound)
        }

        let lastNight = nights.first { calendar.isDate($0.day, inSameDayAs: now) }
            .flatMap { SleepDetailChartBuilder.nightValue($0, metric: .oxygenSaturation, samples: valid) }

        var report = BloodOxygenReport(latest: awake.last, today: awake.filter { $0.date >= start }, usual: usual,
                                       lastNight: lastNight)
        if let after = report.today.last, let before = awake.dropLast().last, before.date < after.date,
           after.date.timeIntervalSince(before.date) <= followUpWithin, report.isLow(before) {
            report.followUp = BloodOxygenFollowUp(before: before, after: after)
        }
        return report
    }

    /// The match-day row shows while a match of today has not kicked off yet; one without a kickoff time counts all day.
    public static func matchAhead(fixtures: [Fixture], now: Date, calendar: Calendar) -> Bool {
        fixtures.contains { fixture in
            let kickoff = fixture.kickoff(in: calendar)
            return calendar.isDate(kickoff, inSameDayAs: now) && (!fixture.hasKickoffTime || kickoff > now)
        }
    }
}
