import Foundation

/// Everything the Today light reads. Built by the app from Health, the strap and the check-ins.
public struct ReadinessInput: Sendable {
    public var now: Date
    public var wellness: [WellnessEntry]
    public var sleep: [SleepNight]
    /// Apple Health's daily resting heart rate.
    public var restingHeartRate: [DailyValue]
    /// Mean heart rate of the strap's morning HRV recording.
    public var morningHeartRate: [DailyValue]
    public var morningHRV: [DailyValue]
    public var matches: [PlayedMatch]
    /// The player's own words about their sleep (SleepProfile.swift): the sleep need answer, the shift switch and the labelled nights.
    public var sleepProfile: SleepProfile
    /// A match is today, played or not (`ReadinessContext.matchToday`).
    public var matchToday: Bool

    public init(now: Date, wellness: [WellnessEntry] = [], sleep: [SleepNight] = [], restingHeartRate: [DailyValue] = [],
                morningHeartRate: [DailyValue] = [], morningHRV: [DailyValue] = [], matches: [PlayedMatch] = [],
                sleepProfile: SleepProfile = SleepProfile(), matchToday: Bool = false) {
        self.now = now
        self.wellness = wellness
        self.sleep = sleep.filter(\.isUsable)
        self.restingHeartRate = restingHeartRate.filter(\.isUsable)
        self.morningHeartRate = morningHeartRate.filter(\.isUsable)
        self.morningHRV = morningHRV.filter(\.isUsable)
        self.matches = matches
        self.sleepProfile = sleepProfile
        self.matchToday = matchToday
    }

    public func context(calendar: Calendar) -> ReadinessContext {
        ReadinessContext(matches: matches, wellness: wellness, calendar: calendar, sleepProfile: sleepProfile, matchToday: matchToday)
    }

    /// Everything `ReadinessCalculator.evaluate`, `RecoveryTrends.all` and `ReadinessCalculator.levels` (from a given
    /// morning) read: the data, the matches over by `now`, the day and the hour of `now` (Apple's resting value for today
    /// counts from 14:00), the calendar and the language of the text. Equal keys give equal results, so the app keeps a
    /// result until its key changes (PERFORMANCE.md V3, V4).
    public struct Key: Hashable, Sendable {
        var wellness: [WellnessEntry]
        var sleep: [SleepNight]
        var restingHeartRate: [DailyValue]
        var morningHeartRate: [DailyValue]
        var morningHRV: [DailyValue]
        var matches: [PlayedMatch]
        var sleepProfile: SleepProfile
        var matchToday: Bool
        var day: Date
        var hour: Int
        var calendar: Calendar
        var language: AppLanguage
    }

    public func key(calendar: Calendar, language: AppLanguage = .current) -> Key {
        Key(wellness: wellness, sleep: sleep, restingHeartRate: restingHeartRate, morningHeartRate: morningHeartRate,
            morningHRV: morningHRV, matches: matches, sleepProfile: sleepProfile, matchToday: matchToday,
            day: calendar.startOfDay(for: now),
            hour: calendar.component(.hour, from: now), calendar: calendar, language: language)
    }

    /// The key without the day and the hour: what a past morning's level reads (PERFORMANCE.md V8).
    func pastMorningsKey(calendar: Calendar, language: AppLanguage) -> Key {
        var key = key(calendar: calendar, language: language)
        key.day = .distantPast
        key.hour = 0
        key.matchToday = false
        return key
    }
}

extension ReadinessCalculator {
    /// A sign off this many days in a row says so under the light; the colour stays (READINESS.md 3.5).
    public static let persistentDays = 3

    /// The four signs for `date`; HRV only for players who measure.
    public static func components(_ input: ReadinessInput, at date: Date, context: ReadinessContext,
                                  calendar: Calendar, language: AppLanguage = .current) -> [ReadinessComponent] {
        let marked = affectedMorning(input, at: date, context: context, calendar: calendar)
        var components = [
            wellness(today: date, entries: input.wellness, context: context, calendar: calendar, language: language),
            sleep(today: date, nights: input.sleep, wellness: input.wellness, context: context, calendar: calendar, language: language),
            restingHeartRate(today: date, apple: input.restingHeartRate, strap: input.morningHeartRate, context: context,
                             calendar: calendar, language: language, withCause: !marked.applies),
        ]
        if let sign = hrv(today: date, values: input.morningHRV, context: context, calendar: calendar, language: language) {
            components.append(sign)
        }
        if marked.applies { return affected(components, marks: marked.marks, language: language) }
        return afterEveningMatch(components, input: input, at: date, context: context, calendar: calendar, language: language)
    }

    /// The morning after an evening match the resting heart rate and the HRV are expected to move together (Leota 2025), so
    /// when both are off they count as one sign: the HRV becomes `expected` and the heart rate stays off. The check-in and
    /// the sleep count as before, and so does everything when alcohol is logged for the evening, which moves both the same
    /// way and is not the match (READINESS.md 3.5).
    static func afterEveningMatch(_ components: [ReadinessComponent], input: ReadinessInput, at date: Date, context: ReadinessContext,
                                  calendar: Calendar, language: AppLanguage) -> [ReadinessComponent] {
        let day = calendar.startOfDay(for: date)
        guard context.followsEveningMatch(day, calendar: calendar), !drankLastEvening(input, on: day, calendar: calendar),
              components.first(where: { $0.id == "restingHR" })?.status == .deviation,
              let index = components.firstIndex(where: { $0.id == "hrv" && $0.status == .deviation }) else { return components }
        var softened = components
        softened[index].status = .expected
        softened[index].detail += " " + L10n.readiness(language).hrvExpectedAfterEveningMatch
        return softened
    }

    static func drankLastEvening(_ input: ReadinessInput, on day: Date, calendar: Calendar) -> Bool {
        input.wellness.first { calendar.isStoredDay($0.day, sameDayAs: day) }?.alcohol.map { $0 != .zero } ?? false
    }

    /// The Today light: the count of signs off, plus the lines that explain it. Ill days rest
    /// whatever the signs say; without a check-in the colour is provisional.
    public static func evaluate(_ input: ReadinessInput, calendar: Calendar, language: AppLanguage = .current) -> Readiness {
        let context = input.context(calendar: calendar)
        let day = calendar.startOfDay(for: input.now)
        var result = readiness(components(input, at: input.now, context: context, calendar: calendar, language: language))
        let r = L10n.readiness(language)
        let entry = input.wellness.first { calendar.isStoredDay($0.day, sameDayAs: day) }
        result.provisional = entry == nil
        result.ill = entry?.ill == true

        var notes: [String] = []
        // The notes that name the night, kept for the end: on a match day they come after the others (decision C10).
        var sleepNotes: [String] = []
        if result.ill {
            result.level = .red
            notes.append(r.illRest)
        }
        let off = result.components.filter { $0.status == .deviation }
        if off.count >= 2, let cause = sharedCause(off, entry: entry, day: day, context: context, calendar: calendar) {
            let note = r.sharedCause(r.joinAnd(off.map { r.signName($0.id) ?? $0.title }), r.causes[cause.rawValue] ?? "")
            if context.matchToday && off.contains(where: { $0.id == "sleep" }) { sleepNotes.append(note) } else { notes.append(note) }
        }
        for component in off {
            let days = deviationStreak(component.id, input: input, context: context, calendar: calendar)
            if days >= persistentDays {
                let note = r.offForDays(r.signName(component.id) ?? component.title, days)
                if context.matchToday && component.id == "sleep" { sleepNotes.append(note) } else { notes.append(note) }
            }
        }
        let marked = affectedMorning(input, at: input.now, context: context, calendar: calendar)
        if context.followsEveningMatch(day, calendar: calendar) {
            if marked.applies, marked.marks != [.alcohol] {
                notes.append(eveningMatchNote(marks: marked.marks, language: language))
            } else {
                notes.append(drankLastEvening(input, on: day, calendar: calendar) ? r.eveningMatchWithAlcohol : r.eveningMatchExpected)
            }
        }
        if !result.ill { notes += eveningNotes(marked, entry: entry, language: language) }
        if result.provisional, result.level != .unknown { notes.append(r.provisional) }
        if result.level != .unknown { notes.append(r.basedOn(result.judged, result.components.count)) }
        result.notes = notes + sleepNotes
        return result
    }

    public enum SharedCause: String, Sendable, CaseIterable {
        case alcohol, eveningMatch, match, shortNight
    }

    /// One likely reason for several signs at once, so the copy names one cause, not three problems.
    static func sharedCause(_ off: [ReadinessComponent], entry: WellnessEntry?, day: Date, context: ReadinessContext,
                            calendar: Calendar) -> SharedCause? {
        if entry?.alcohol == .threeOrMore { return .alcohol }
        if context.followsEveningMatch(day, calendar: calendar) { return .eveningMatch }
        if context.daysAfterMatch(day, calendar: calendar) == 1 { return .match }
        let shortNight = off.contains { $0.id == "sleep" && $0.findings.contains(.shortNight) }
        return shortNight ? .shortNight : nil
    }

    /// Consecutive days, today included, on which the sign was off. Past days use the whole day's data.
    static func deviationStreak(_ id: String, input: ReadinessInput, context: ReadinessContext, calendar: Calendar) -> Int {
        let start = calendar.startOfDay(for: input.now)
        var streak = 0
        for back in 0..<14 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: start),
                  let date = back == 0 ? input.now : calendar.clockTime(24 * 60 - 1, on: day),
                  component(id, input: input, at: date, context: context, calendar: calendar)?.status == .deviation,
                  !(id == "hrv" || id == "restingHR") || !affectedMorning(input, at: date, context: context, calendar: calendar).applies
            else { break }
            streak += 1
        }
        return streak
    }

    static func component(_ id: String, input: ReadinessInput, at date: Date, context: ReadinessContext,
                          calendar: Calendar, language: AppLanguage = .current) -> ReadinessComponent? {
        switch id {
        case "wellness": wellness(today: date, entries: input.wellness, context: context, calendar: calendar, language: language)
        case "sleep": sleep(today: date, nights: input.sleep, wellness: input.wellness, context: context, calendar: calendar,
                            language: language)
        case "restingHR": restingHeartRate(today: date, apple: input.restingHeartRate, strap: input.morningHeartRate,
                                           context: context, calendar: calendar, language: language)
        case "hrv": hrv(today: date, values: input.morningHRV, context: context, calendar: calendar, language: language)
        default: nil
        }
    }
}
