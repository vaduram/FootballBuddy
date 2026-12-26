import Foundation

// What the player tells the app about their own sleep: how many hours they need, whether they work shifts, the nights they
// mark as not usual and the departure time of an away match. Kept in `AppSettings`, so it stays on the iPhone and in the
// player's own backup; no recording, analysis export or community file reads it (docs/research/SLEEP_STAGES.md 6.8).

/// A label the player puts on one night. Both kinds leave the night out of the usual range, the sleep need, the usual wake-up
/// time and the regularity; neither is a verdict on the night.
public enum NightLabel: String, Codable, Sendable, CaseIterable {
    case nightShift
    case unusual
}

public struct LabelledNight: Codable, Sendable, Hashable {
    /// The night's day as `calendar.storedDay` reads it: the day the night ended on.
    public var day: Date
    public var label: NightLabel

    public init(day: Date, label: NightLabel) {
        self.day = day
        self.label = label
    }
}

public struct SleepProfile: Codable, Sendable, Hashable {
    /// "How many hours of sleep do you need to feel rested?" `nil` = not answered.
    public var needAnswerHours: Double?
    /// The question was answered on the sleep card, "Not sure" included. `nil` = saved before this was kept.
    public var needAsked: Bool? = false
    /// "I work shifts" (decision P22).
    public var worksShifts = false
    public var nights: [LabelledNight] = []
    /// Departure of an away match, by fixture id, in minutes after midnight on the match day (decision P23). Kept here and not
    /// on the fixture, so a calendar refresh that replaces the fixtures keeps it and the watch never gets it.
    public var departureMinutes: [String: Int] = [:]

    /// The answers the question offers, in half hours.
    public static let answerChoices: [Double] = stride(from: 5.0, through: 10.0, by: 0.5).map { $0 }

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SleepProfile()
        let answer = try? c.decodeIfPresent(Double.self, forKey: .needAnswerHours)
        needAnswerHours = answer.flatMap { $0.isFinite && (4.0...12.0).contains($0) ? $0 : nil }
        needAsked = try? c.decodeIfPresent(Bool.self, forKey: .needAsked)
        worksShifts = (try? c.decodeIfPresent(Bool.self, forKey: .worksShifts)) ?? d.worksShifts
        nights = (try? c.decodeIfPresent([LabelledNight].self, forKey: .nights)) ?? d.nights
        departureMinutes = ((try? c.decodeIfPresent([String: Int].self, forKey: .departureMinutes)) ?? d.departureMinutes)
            .filter { (0..<(24 * 60)).contains($0.value) }
    }

    public func label(ofNight day: Date, calendar: Calendar) -> NightLabel? {
        let key = calendar.storedDay(day)
        return nights.first { calendar.storedDay($0.day) == key }?.label
    }

    /// `nil` takes the label off.
    public mutating func setLabel(_ label: NightLabel?, ofNight day: Date, calendar: Calendar) {
        let key = calendar.storedDay(day)
        nights.removeAll { calendar.storedDay($0.day) == key }
        if let label { nights.append(LabelledNight(day: key, label: label)) }
        nights.sort { $0.day < $1.day }
    }

    public mutating func setDeparture(minutes: Int?, fixture id: String) {
        if let minutes, (0..<(24 * 60)).contains(minutes) {
            departureMinutes[id] = minutes
        } else {
            departureMinutes[id] = nil
        }
    }
}

// MARK: Regularity

/// Average fall-asleep and wake-up time after a week of nights, and the night-to-night variation after about six weeks.
/// Information only: no goal, no badge, no verdict (decision P21).
public struct SleepRegularity: Sendable, Equatable {
    /// Nights the averages come from, without the nights the player marked.
    public var nights: Int
    /// Minutes after midnight; `nil` before `SleepRegularityCalculator.averageNights` nights.
    public var averageFallAsleep: Int?
    public var averageWake: Int?
    /// Spread of the fall-asleep time from night to night, in minutes; `nil` before `SleepRegularityCalculator.variationNights` nights.
    public var variationMinutes: Int?
    /// Nights in the variation window; the variation needs `variationNights` of them.
    public var variationNightsHave: Int
    public var leftOut: Int
    public var worksShifts: Bool

    public var isEmpty: Bool { nights == 0 && leftOut == 0 }

    /// The lines for the Sleep sheet: the averages, the variation or what it waits for, and what the numbers are.
    public func lines(language: AppLanguage = .current) -> [String] {
        let t = L10n.sleepProfile(language)
        guard let fall = averageFallAsleep, let wake = averageWake else { return [t.regularityLearning] }
        func clock(_ minutes: Int) -> String { ScheduleFormat.time(minutes: minutes, language: language) }
        var lines = [t.regularityAverages(clock(fall), clock(wake))]
        lines.append(variationMinutes.map(t.regularityVariation) ?? t.regularityVariationLater)
        if leftOut > 0 { lines.append(t.regularityLeftOut) }
        lines.append(worksShifts ? t.regularityShiftNote : t.regularityNote)
        return lines.map(\.singleFullStops)
    }
}

public enum SleepRegularityCalculator {
    /// 7 nights give a reliable average of the sleep length, 3 of the fall-asleep time (Leota 2026, abstract only); the seven
    /// nights are our choice for both times, so the averages show together after one week.
    public static let averageNights = 7
    /// Nights of the last `averageWindowDays` days (our choice).
    public static let averageWindowDays = 28
    /// 44 nights for the fall-asleep time's night-to-night variation (Leota 2026, abstract only).
    public static let variationNights = 44
    /// The longest the Health reading reaches back, with a few days of margin (our choice).
    public static let variationWindowDays = 84

    public static func report(nights: [SleepNight], profile: SleepProfile, today: Date, calendar: Calendar) -> SleepRegularity {
        let day = calendar.startOfDay(for: today)
        let marked = Set(profile.nights.map { calendar.storedDay($0.day) })
        let usable = nights.filter { night in
            let noon = Days.noon(night.day)
            return night.countsAsNight && night.startedAt != nil && night.endedAt != nil && calendar.storedDay(night.day) <= day
                && noon >= (calendar.date(byAdding: .day, value: -variationWindowDays, to: day) ?? day)
        }
        let kept = usable.filter { !marked.contains(calendar.storedDay($0.day)) }
        let windowStart = calendar.date(byAdding: .day, value: -averageWindowDays, to: day) ?? day
        let recent = kept.filter { Days.noon($0.day) > windowStart }
        let leftOut = usable.count - kept.count
        var report = SleepRegularity(nights: recent.count, averageFallAsleep: nil, averageWake: nil, variationMinutes: nil,
                                     variationNightsHave: kept.count, leftOut: leftOut, worksShifts: profile.worksShifts)
        guard recent.count >= averageNights else { return report }
        let falls = recent.compactMap { $0.startedAt.map { minuteOfDay($0, calendar) } }
        let wakes = recent.compactMap { $0.endedAt.map { minuteOfDay($0, calendar) } }
        report.averageFallAsleep = circularMean(falls)
        report.averageWake = circularMean(wakes)
        if kept.count >= variationNights {
            report.variationMinutes = circularSpread(kept.compactMap { $0.startedAt.map { minuteOfDay($0, calendar) } })
        }
        return report
    }

    static func minuteOfDay(_ date: Date, _ calendar: Calendar) -> Double {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return Double((parts.hour ?? 0) * 60 + (parts.minute ?? 0))
    }

    /// The mean of clock times, so 23:30 and 00:30 average to midnight and not to noon.
    static func circularMean(_ minutes: [Double]) -> Int? {
        guard let (sine, cosine) = sums(minutes) else { return nil }
        var angle = atan2(sine, cosine)
        if angle < 0 { angle += 2 * .pi }
        return Int((angle / (2 * .pi) * 1440).rounded()) % 1440
    }

    /// The circular standard deviation in minutes, `sqrt(-2 ln R)` of the mean resultant length R.
    static func circularSpread(_ minutes: [Double]) -> Int? {
        guard let (sine, cosine) = sums(minutes) else { return nil }
        let length = min(1, (sine * sine + cosine * cosine).squareRoot() / Double(minutes.count))
        guard length > 0 else { return nil }
        return Int((-2 * log(length)).squareRoot() / (2 * .pi) * 1440 + 0.5)
    }

    private static func sums(_ minutes: [Double]) -> (Double, Double)? {
        guard !minutes.isEmpty else { return nil }
        let angles = minutes.map { $0 / 1440 * 2 * .pi }
        return (angles.map(sin).reduce(0, +), angles.map(cos).reduce(0, +))
    }
}
