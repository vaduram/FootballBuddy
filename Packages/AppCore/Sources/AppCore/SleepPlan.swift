import Foundation

// Personal sleep need and tonight's bedtime. Method and sources: docs/research/DAY_PLANNING.md,
// section 2. The 7-hour floor is the athletes' sleep consensus; the other constants are our choice.

public struct SleepNeed: Sendable, Equatable {
    public enum Basis: Sendable, Equatable {
        /// Median of nights after which the check-in rated sleep quality 4 or 5.
        case goodNights(Int)
        /// Median of all recent nights: too few rated good nights.
        case allNights(Int)
        /// Not enough nights from the watch yet.
        case typical
    }

    public var hours: Double
    public var basis: Basis
    /// The player's own value was under 7 h and was raised to it.
    public var raisedToFloor: Bool
}

public struct BedtimePlan: Sendable, Equatable {
    public enum WakeBasis: Sendable, Equatable {
        case usual(mornings: Int)
        case typical
    }

    /// Start of the evening's day.
    public var night: Date
    public var bedtime: Date
    public var wake: Date
    public var need: SleepNeed
    public var wakeBasis: WakeBasis
    /// Tomorrow's match, when there is one.
    public var match: Fixture?
    /// The kickoff moved the wake-up earlier than usual.
    public var wakeFromKickoff: Bool
    /// Hours the last three nights fell short of the need, summed.
    public var shortfallHours: Double

    public func headline(calendar: Calendar, language: AppLanguage = .current) -> String {
        L10n.plan(language).bedtimeHeadline(SleepPlanner.clock(bedtime, calendar: calendar, language: language))
    }

    /// Need and wake-up, the match line, the shortfall, then where the numbers come from.
    public func lines(calendar: Calendar, language: AppLanguage = .current) -> [String] {
        let s = L10n.plan(language)
        let needText = ReadinessCalculator.hoursText(need.hours, language: language)
        var lines = [s.bedtimeDetail(needText, SleepPlanner.clock(wake, calendar: calendar, language: language))]
        if let match {
            let kickoff = match.hasKickoffTime ? SleepPlanner.clock(match.kickoff, calendar: calendar, language: language) : nil
            lines.append(s.bedtimeMatch(match.opponent, kickoff) + (wakeFromKickoff ? " " + s.wakeForKickoff : ""))
        }
        if shortfallHours >= SleepPlanner.shortfallToMentionHours {
            lines.append(s.shortfall(ReadinessCalculator.hoursText(shortfallHours, language: language)))
        }
        return lines
    }

    public func basisLines(language: AppLanguage = .current) -> [String] {
        let s = L10n.plan(language)
        let needText = switch need.basis {
        case .goodNights(let n): s.needGoodNights(n)
        case .allNights(let n): s.needAllNights(n)
        case .typical: s.needTypical
        }
        let wakeText = switch wakeBasis {
        case .usual(let n): s.wakeUsual(n)
        case .typical: s.wakeTypical
        }
        return need.raisedToFloor ? [needText, s.needFloor, wakeText] : [needText, wakeText]
    }

    public func reminderBody(calendar: Calendar, language: AppLanguage = .current) -> String {
        let s = L10n.plan(language)
        let time = SleepPlanner.clock(bedtime, calendar: calendar, language: language)
        return match == nil
            ? s.reminderBody(time, ReadinessCalculator.hoursText(need.hours, language: language))
            : s.reminderMatchBody(time)
    }
}

public enum SleepPlanner {
    public static let floorHours = 7.0
    public static let typicalNeedHours = 8.0
    static let ceilingHours = 10.0
    /// Nights shorter than this are treated as a broken recording, not as sleep.
    static let shortestCountedHours = 3.0
    public static let windowDays = 60
    public static let minimumGoodNights = 5
    public static let minimumNights = 7
    public static let wakeWindowDays = 28
    static let minimumMornings = 3
    public static let typicalWakeMinutes = 7 * 60
    public static let fallAsleepMinutes = 15
    public static let beforeMatchMinutes = 30
    public static let wakeBeforeKickoffMinutes = 180
    public static let reminderLeadMinutes = 30
    static let shortfallToMentionHours = 1.5

    public static func need(nights: [SleepNight], wellness: [WellnessEntry], today: Date, calendar: Calendar) -> SleepNeed {
        let day = calendar.startOfDay(for: today)
        let start = calendar.date(byAdding: .day, value: -windowDays, to: day) ?? day
        let recent = nights.filter { $0.day > start && $0.day <= day && $0.hours >= shortestCountedHours }
        let goodDays = Set(wellness.filter { $0.sleepQuality >= 4 }.map { calendar.startOfDay(for: $0.day) })
        let good = recent.filter { goodDays.contains(calendar.startOfDay(for: $0.day)) }

        let median: Double
        let basis: SleepNeed.Basis
        if good.count >= minimumGoodNights, let value = Stats.median(good.map(\.hours)) {
            median = value
            basis = .goodNights(good.count)
        } else if recent.count >= minimumNights, let value = Stats.median(recent.map(\.hours)) {
            median = value
            basis = .allNights(recent.count)
        } else {
            return SleepNeed(hours: typicalNeedHours, basis: .typical, raisedToFloor: false)
        }
        return SleepNeed(hours: min(ceilingHours, max(floorHours, median)), basis: basis, raisedToFloor: median < floorHours)
    }

    /// The evening of `day`: bed in time to sleep the need before tomorrow's wake-up.
    public static func plan(night day: Date, nights: [SleepNight], wellness: [WellnessEntry], fixtures: [Fixture],
                            today: Date, calendar: Calendar) -> BedtimePlan? {
        let evening = calendar.startOfDay(for: day)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: evening) else { return nil }
        let need = need(nights: nights, wellness: wellness, today: today, calendar: calendar)
        let (usualWake, wakeBasis) = usualWakeMinutes(nights: nights, before: today, tomorrow: tomorrow, calendar: calendar)

        let match = fixtures.filter { calendar.isDate($0.kickoff, inSameDayAs: tomorrow) }.min { $0.kickoff < $1.kickoff }
        var wakeMinutes = usualWake
        var wakeFromKickoff = false
        if let match, match.hasKickoffTime {
            let kickoff = calendar.dateComponents([.hour, .minute], from: match.kickoff)
            let latest = (kickoff.hour ?? 0) * 60 + (kickoff.minute ?? 0) - wakeBeforeKickoffMinutes
            if latest < wakeMinutes {
                wakeMinutes = max(0, latest)
                wakeFromKickoff = true
            }
        }
        guard let wake = calendar.date(byAdding: .minute, value: wakeMinutes, to: tomorrow) else { return nil }
        let before = Int((need.hours * 60).rounded()) + fallAsleepMinutes + (match == nil ? 0 : beforeMatchMinutes)
        let raw = wake.addingTimeInterval(-Double(before) * 60)
        let bedtime = raw.addingTimeInterval(-raw.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 300))

        let lastThree = (0..<3).compactMap { calendar.date(byAdding: .day, value: -$0, to: calendar.startOfDay(for: today)) }
        let shortfall = lastThree.reduce(0.0) { sum, day in
            guard let night = nights.first(where: { calendar.isDate($0.day, inSameDayAs: day) }) else { return sum }
            return sum + max(0, need.hours - night.hours)
        }
        return BedtimePlan(night: evening, bedtime: bedtime, wake: wake, need: need, wakeBasis: wakeBasis, match: match,
                           wakeFromKickoff: wakeFromKickoff, shortfallHours: shortfall)
    }

    /// Tonight and the following evenings, for the reminders.
    public static func plans(from now: Date, days: Int, nights: [SleepNight], wellness: [WellnessEntry], fixtures: [Fixture],
                             calendar: Calendar) -> [BedtimePlan] {
        (0..<days).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: now).flatMap {
                plan(night: $0, nights: nights, wellness: wellness, fixtures: fixtures, today: now, calendar: calendar)
            }
        }
    }

    /// When to remind: half an hour before bedtime; past times are dropped.
    public static func reminderDates(_ plans: [BedtimePlan], now: Date) -> [(date: Date, plan: BedtimePlan)] {
        plans.compactMap { plan in
            let date = plan.bedtime.addingTimeInterval(-Double(reminderLeadMinutes) * 60)
            return date > now ? (date, plan) : nil
        }
    }

    /// Median wake-up minute of the recent mornings of the same kind (work day or weekend) as tomorrow.
    static func usualWakeMinutes(nights: [SleepNight], before today: Date, tomorrow: Date,
                                 calendar: Calendar) -> (Int, BedtimePlan.WakeBasis) {
        let day = calendar.startOfDay(for: today)
        let start = calendar.date(byAdding: .day, value: -wakeWindowDays, to: day) ?? day
        let mornings = nights.compactMap { night -> (weekend: Bool, minutes: Double)? in
            guard let end = night.endedAt, night.day > start, night.day <= day, night.hours >= shortestCountedHours else {
                return nil
            }
            let time = calendar.dateComponents([.hour, .minute], from: end)
            return (calendar.isDateInWeekend(night.day), Double((time.hour ?? 0) * 60 + (time.minute ?? 0)))
        }
        let sameKind = mornings.filter { $0.weekend == calendar.isDateInWeekend(tomorrow) }
        let chosen = sameKind.count >= minimumMornings ? sameKind : mornings
        guard chosen.count >= minimumMornings, let median = Stats.median(chosen.map(\.minutes)) else {
            return (typicalWakeMinutes, .typical)
        }
        return (Int((median / 5).rounded()) * 5, .usual(mornings: chosen.count))
    }

    static func clock(_ date: Date, calendar: Calendar, language: AppLanguage) -> String {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        return L10n.plan(language).clock(time.hour ?? 0, time.minute ?? 0)
    }
}
