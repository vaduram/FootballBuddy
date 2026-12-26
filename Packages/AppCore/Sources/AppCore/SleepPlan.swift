import Foundation

// Personal sleep need and tonight's bedtime. Method and sources: docs/research/DAY_PLANNING.md,
// section 2, and docs/research/algorithms/READINESS.md, section 3.7. The 7-hour floor is the
// athletes' sleep consensus; the other constants are our choice.

public struct SleepNeed: Sendable, Equatable {
    public enum Basis: Sendable, Equatable {
        /// Median of nights after which the check-in rated sleep quality 4 or 5.
        case goodNights(Int)
        /// Median of all recent nights: too few rated good nights.
        case allNights(Int)
        /// Not enough nights from the watch yet: the player's own answer to "how many hours do you need to feel rested?".
        case answered
        /// Not enough nights from the watch yet.
        case typical
    }

    public var hours: Double
    public var basis: Basis
    /// The player's own value was under 7 h and was raised to it.
    public var raisedToFloor: Bool
    /// 25th to 75th percentile of the good nights, when the need comes from them.
    public var goodRange: ClosedRange<Double>? = nil
    /// The player's own answer, inside the 7 to 10 hours of the rule, when the nights give a need an hour or more away from it:
    /// shown next to the computed value as a check. The plan keeps the computed value.
    public var answer: Double? = nil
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
    /// The player's departure for this away match, in minutes after midnight, when it moved the wake-up (decision P23).
    public var departure: Int? = nil
    /// Hours the last three nights fell short of the need, summed.
    public var shortfallHours: Double
    /// A match the day after tomorrow: the second of the two earlier nights before it.
    public var matchInTwoDays: Fixture? = nil
    /// An evening match today: a later night is normal.
    public var eveningMatchTonight: Bool = false
    /// Yesterday was an evening match: earlier tonight and a nap if the day allows.
    public var afterEveningMatch: Bool = false
    /// Hours the last seven nights fell short of the need, summed.
    public var weekShortfallHours: Double = 0

    public func headline(calendar: Calendar, language: AppLanguage = .current) -> String {
        L10n.plan(language).bedtimeHeadline(SleepPlanner.clock(bedtime, calendar: calendar, language: language))
    }

    /// Need and wake-up, the match lines, the shortfall, then where the numbers come from.
    public func lines(calendar: Calendar, language: AppLanguage = .current) -> [String] {
        let s = L10n.plan(language)
        let r = L10n.readiness(language)
        let needText = ReadinessCalculator.hoursText(need.hours, language: language)
        var lines = [s.bedtimeDetail(needText, SleepPlanner.clock(wake, calendar: calendar, language: language))]
        if let match {
            let kickoff = match.hasKickoffTime ? SleepPlanner.clock(match.kickoff, calendar: calendar, language: language) : nil
            lines.append(s.bedtimeMatch(match.opponent, kickoff) + (wakeFromKickoff ? " " + s.wakeForKickoff : ""))
            if wakeFromKickoff { lines.append(r.planEarlyKickoff) }
            if let departure {
                lines.append(L10n.sleepProfile(language).planDeparture(ScheduleFormat.time(minutes: departure, language: language)))
                lines.append(r.planEarlyKickoff)
            }
        } else if matchInTwoDays != nil {
            lines.append(r.planBanking(SleepPlanner.beforeMatchMinutes))
        }
        if eveningMatchTonight { lines.append(r.planEveningMatchTonight) }
        if afterEveningMatch { lines.append(r.planAfterEveningMatch(SleepPlanner.afterEveningMatchMinutes)) }
        if shortfallHours >= SleepPlanner.shortfallToMentionHours {
            lines.append(s.shortfall(ReadinessCalculator.hoursText(shortfallHours, language: language)))
        } else if weekShortfallHours >= SleepPlanner.weekShortfallToMentionHours {
            lines.append(r.planWeekDebt(ReadinessCalculator.hoursText(weekShortfallHours, language: language)))
        }
        return lines.map(\.singleFullStops)
    }

    /// The one line the Tonight card keeps: the match the night is for, else the need and the wake-up. The rest of `lines`
    /// waits behind the info button.
    public func cardLine(calendar: Calendar, language: AppLanguage = .current) -> String {
        guard let match else { return lines(calendar: calendar, language: language)[0] }
        let kickoff = match.hasKickoffTime ? SleepPlanner.clock(match.kickoff, calendar: calendar, language: language) : nil
        return L10n.plan(language).bedtimeMatch(match.opponent, kickoff).singleFullStops
    }

    public func basisLines(language: AppLanguage = .current) -> [String] {
        let s = L10n.plan(language)
        var needText = switch need.basis {
        case .goodNights(let n): s.needGoodNights(n)
        case .allNights(let n): s.needAllNights(n)
        case .answered: L10n.sleepProfile(language).needAnswered
        case .typical: s.needTypical
        }
        if let range = need.goodRange {
            needText += " " + L10n.readiness(language).needGoodRange(ReadinessCalculator.hoursText(range.lowerBound, language: language),
                                                                    ReadinessCalculator.hoursText(range.upperBound, language: language))
        }
        if let answer = need.answer {
            needText += " " + L10n.sleepProfile(language).needCheck(ReadinessCalculator.hoursText(answer, language: language),
                                                                    ReadinessCalculator.hoursText(need.hours, language: language))
        }
        let wakeText = switch wakeBasis {
        case .usual(let n): s.wakeUsual(n)
        case .typical: s.wakeTypical(ScheduleFormat.time(minutes: SleepPlanner.typicalWakeMinutes, language: language))
        }
        return (need.raisedToFloor ? [needText, s.needFloor, wakeText] : [needText, wakeText]).map(\.singleFullStops)
    }

    public func reminderBody(calendar: Calendar, language: AppLanguage = .current) -> String {
        let s = L10n.plan(language)
        let time = SleepPlanner.clock(bedtime, calendar: calendar, language: language)
        return (match == nil
            ? s.reminderBody(time, ReadinessCalculator.hoursText(need.hours, language: language))
            : s.reminderMatchBody(time)).singleFullStops
    }
}

public enum SleepPlanner {
    public static let floorHours = 7.0
    public static let typicalNeedHours = 8.0
    static let ceilingHours = 10.0
    /// Nights shorter than this are treated as a broken recording, not as sleep. Ask `SleepNight.countsAsNight`, the one
    /// rule for what counts as a night in the plan, the habits, the patterns and the readiness sign.
    static let shortestCountedHours = 3.0
    public static let windowDays = 60
    public static let minimumGoodNights = 5
    public static let minimumNights = 7
    public static let wakeWindowDays = 28
    static let minimumMornings = 3
    public static let typicalWakeMinutes = 7 * 60
    public static let fallAsleepMinutes = 15
    /// Earlier on each of the two nights before a match (our choice; banking is in the consensus toolbox).
    public static let beforeMatchMinutes = 30
    /// Earlier the evening after an evening match, to make up the short night (our choice).
    public static let afterEveningMatchMinutes = 30
    public static let wakeBeforeKickoffMinutes = 180
    /// Up at least this long before the player leaves for an away match: time to get ready (our choice; the research only
    /// says an early departure means an earlier wake-up).
    public static let wakeBeforeDepartureMinutes = 60
    public static let reminderLeadMinutes = 30
    /// The bedtime reminders reach this many evenings ahead; new sleep, check-ins or fixtures rebuild them.
    public static let reminderNights = 7
    /// The player's answer is shown next to the computed need when they are this far apart (our choice).
    public static let answerCheckHours = 1.0
    static let shortfallToMentionHours = 1.5
    static let weekShortfallToMentionHours = 3.0

    public static func need(nights: [SleepNight], wellness: [WellnessEntry], today: Date, calendar: Calendar,
                            context: ReadinessContext = .none) -> SleepNeed {
        let day = calendar.startOfDay(for: today)
        let start = calendar.date(byAdding: .day, value: -windowDays, to: day) ?? day
        let atypical = atypicalNights(wellness: wellness, context: context, calendar: calendar)
        let afterStart = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        let end = calendar.date(byAdding: .day, value: 1, to: day) ?? day
        let recent = nights.filter {
            let noon = Days.noon($0.day)
            return noon >= afterStart && noon < end && $0.countsAsNight
                && !atypical.contains(calendar.startOfDay(for: noon))
        }
        // Only check-ins next to the window can share a day with its nights: the rest of the year needs no calendar work.
        let near = start.addingTimeInterval(-2 * 86_400)...day.addingTimeInterval(2 * 86_400)
        let goodDays = Set(wellness.filter { $0.sleepQuality >= 4 && near.contains($0.day) }.map { calendar.storedDay($0.day) })
        let good = recent.filter { goodDays.contains(calendar.storedDay($0.day)) }

        let answered = context.sleepNeedAnswer
        let answer = answered.map { min(ceilingHours, max(floorHours, $0)) }
        let median: Double
        let basis: SleepNeed.Basis
        var goodRange: ClosedRange<Double>?
        if good.count >= minimumGoodNights, let value = Stats.median(good.map(\.hours)) {
            median = value
            basis = .goodNights(good.count)
            if let low = Stats.percentile(good.map(\.hours), 0.25), let high = Stats.percentile(good.map(\.hours), 0.75) {
                goodRange = low...high
            }
        } else if recent.count >= minimumNights, let value = Stats.median(recent.map(\.hours)) {
            median = value
            basis = .allNights(recent.count)
        } else if let answer, let answered {
            return SleepNeed(hours: answer, basis: .answered, raisedToFloor: answered < floorHours)
        } else {
            return SleepNeed(hours: typicalNeedHours, basis: .typical, raisedToFloor: false)
        }
        let hours = min(ceilingHours, max(floorHours, median))
        let check = answer.flatMap { abs($0 - hours) >= answerCheckHours - 1e-9 ? $0 : nil }
        return SleepNeed(hours: hours, basis: basis, raisedToFloor: median < floorHours, goodRange: goodRange, answer: check)
    }

    /// Nights that say little about the need: after an evening match, after 3 or more drinks, ill nights and the nights the
    /// player marked as night shift or unusual.
    static func atypicalNights(wellness: [WellnessEntry], context: ReadinessContext, calendar: Calendar) -> Set<Date> {
        var days = context.illDays.union(context.unusualNights)
        for entry in wellness where entry.ill == true || entry.alcohol == .threeOrMore {
            days.insert(calendar.storedDay(entry.day))
        }
        for match in context.eveningMatchDays {
            if let next = calendar.date(byAdding: .day, value: 1, to: match) { days.insert(next) }
        }
        return days
    }

    /// The evening of `day`: bed in time to sleep the need before tomorrow's wake-up.
    public static func plan(night day: Date, nights: [SleepNight], wellness: [WellnessEntry], fixtures: [Fixture],
                            today: Date, calendar: Calendar, context: ReadinessContext = .none) -> BedtimePlan? {
        // The nights the player marked stay out of the need and the usual wake-up; the hours they lacked still count.
        let counted = nights.filter(\.countsAsNight)
        let nights = counted.filter { !context.isUnusualNight($0.day, calendar: calendar) }
        let evening = calendar.startOfDay(for: day)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: evening),
              let dayAfter = calendar.date(byAdding: .day, value: 2, to: evening) else { return nil }
        let need = need(nights: nights, wellness: wellness, today: today, calendar: calendar, context: context)
        let (usualWake, wakeBasis) = usualWakeMinutes(nights: nights, before: today, tomorrow: tomorrow, calendar: calendar)

        func firstMatch(on date: Date) -> Fixture? {
            fixtures.filter { calendar.isDate($0.kickoff(in: calendar), inSameDayAs: date) }.min { $0.kickoff < $1.kickoff }
        }
        let match = firstMatch(on: tomorrow)
        let matchInTwoDays = match == nil ? firstMatch(on: dayAfter) : nil
        let eveningMatchTonight = fixtures.contains {
            calendar.isDate($0.kickoff, inSameDayAs: evening) && $0.hasKickoffTime
                && calendar.component(.hour, from: $0.kickoff) >= ReadinessContext.eveningKickoffHour
        }
        let yesterday = calendar.date(byAdding: .day, value: -1, to: evening) ?? evening
        let afterEveningMatch = context.eveningMatchDays.contains(yesterday) || fixtures.contains {
            calendar.isDate($0.kickoff, inSameDayAs: yesterday) && $0.hasKickoffTime
                && calendar.component(.hour, from: $0.kickoff) >= ReadinessContext.eveningKickoffHour
        }

        var wakeMinutes = usualWake
        var wakeFromKickoff = false
        var wakeFromDeparture: Int?
        if let match {
            var kickoffMinutes: Int?
            if match.hasKickoffTime {
                let kickoff = calendar.dateComponents([.hour, .minute], from: match.kickoff)
                kickoffMinutes = (kickoff.hour ?? 0) * 60 + (kickoff.minute ?? 0)
            }
            // The departure counts only where it is earlier than the kickoff.
            var leaves = context.departureMinutes[match.id]
            if let departure = leaves, let kickoffMinutes, departure >= kickoffMinutes { leaves = nil }
            let byKickoff = kickoffMinutes.map { $0 - wakeBeforeKickoffMinutes }
            let byDeparture = leaves.map { $0 - wakeBeforeDepartureMinutes }
            if let latest = [byKickoff, byDeparture].compactMap({ $0 }).min(), latest < wakeMinutes {
                wakeMinutes = max(0, latest)
                // A tie goes to the kickoff rule, the one with a source.
                if let leaves, let byDeparture, byDeparture < (byKickoff ?? Int.max) { wakeFromDeparture = leaves } else { wakeFromKickoff = true }
            }
        }
        guard let wake = calendar.clockTime(wakeMinutes, on: tomorrow) else { return nil }
        var earlier = match != nil || matchInTwoDays != nil ? beforeMatchMinutes : 0
        if afterEveningMatch { earlier = max(earlier, afterEveningMatchMinutes) }
        let before = Int((need.hours * 60).rounded()) + fallAsleepMinutes + earlier
        let raw = wake.addingTimeInterval(-Double(before) * 60)
        let bedtime = raw.addingTimeInterval(-raw.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 300))

        // After midnight the card still plans the evening that has begun: the night ending today has not happened yet.
        let lastNight = min(calendar.startOfDay(for: today), evening)
        func shortfall(nightsBack: Int) -> Double {
            (0..<nightsBack).compactMap { calendar.date(byAdding: .day, value: -$0, to: lastNight) }
                .reduce(0.0) { sum, day in
                    guard let night = counted.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) }) else { return sum }
                    return sum + max(0, need.hours - night.hours)
                }
        }
        return BedtimePlan(night: evening, bedtime: bedtime, wake: wake, need: need, wakeBasis: wakeBasis, match: match,
                           wakeFromKickoff: wakeFromKickoff, departure: wakeFromDeparture, shortfallHours: shortfall(nightsBack: 3),
                           matchInTwoDays: matchInTwoDays, eveningMatchTonight: eveningMatchTonight,
                           afterEveningMatch: afterEveningMatch, weekShortfallHours: shortfall(nightsBack: 7))
    }

    /// Tonight and the following evenings, for the reminders.
    public static func plans(from now: Date, days: Int, nights: [SleepNight], wellness: [WellnessEntry], fixtures: [Fixture],
                             calendar: Calendar, context: ReadinessContext = .none) -> [BedtimePlan] {
        (0..<days).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: now).flatMap {
                plan(night: $0, nights: nights, wellness: wellness, fixtures: fixtures, today: now, calendar: calendar, context: context)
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
        let afterStart = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: day) ?? day
        let mornings = nights.compactMap { night -> (weekend: Bool, minutes: Double)? in
            let noon = Days.noon(night.day)
            guard let end = night.endedAt, noon >= afterStart, noon < dayEnd, night.countsAsNight else {
                return nil
            }
            let time = calendar.dateComponents([.hour, .minute], from: end)
            return (calendar.isDateInWeekend(noon), Double((time.hour ?? 0) * 60 + (time.minute ?? 0)))
        }
        let sameKind = mornings.filter { $0.weekend == calendar.isDateInWeekend(tomorrow) }
        let chosen = sameKind.count >= minimumMornings ? sameKind : mornings
        guard chosen.count >= minimumMornings, let median = Stats.median(chosen.map(\.minutes)) else {
            return (typicalWakeMinutes, .typical)
        }
        // From 23:58 the 5 minutes round to 24:00, which is 00:00 on the clock.
        return (Int((median / 5).rounded()) * 5 % (24 * 60), .usual(mornings: chosen.count))
    }

    /// The usual bedtime on the evening of `day`: the need before the usual wake-up of the next morning, without the
    /// earlier nights before a match or after an evening match. The caffeine cut-off counts from it
    /// (IMPLEMENTED_READINESS.md: "usual bedtime − 9 h").
    public static func usualBedtime(evening day: Date, nights: [SleepNight], wellness: [WellnessEntry], today: Date,
                                    calendar: Calendar, context: ReadinessContext = .none) -> Date? {
        let evening = calendar.startOfDay(for: day)
        guard let morning = calendar.date(byAdding: .day, value: 1, to: evening) else { return nil }
        let need = need(nights: nights, wellness: wellness, today: today, calendar: calendar, context: context)
        let usual = nights.filter { !context.isUnusualNight($0.day, calendar: calendar) }
        let (wakeMinutes, _) = usualWakeMinutes(nights: usual, before: today, tomorrow: morning, calendar: calendar)
        guard let wake = calendar.clockTime(wakeMinutes, on: morning) else { return nil }
        let raw = wake.addingTimeInterval(-Double(Int((need.hours * 60).rounded()) + fallAsleepMinutes) * 60)
        return raw.addingTimeInterval(-raw.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 300))
    }

    /// The check-in's "caffeine after …" time for yesterday: the usual bedtime of yesterday evening − 9 h.
    public static func caffeineCutoff(nights: [SleepNight], wellness: [WellnessEntry], today: Date, calendar: Calendar,
                                      context: ReadinessContext = .none) -> (hour: Int, minute: Int)? {
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: today)),
              let bedtime = usualBedtime(evening: yesterday, nights: nights, wellness: wellness, today: today, calendar: calendar,
                                         context: context) else { return nil }
        return caffeineCutoff(bedtime: bedtime, calendar: calendar)
    }

    /// Caffeine within this many hours of bedtime costs sleep (Gardiner 2023: about 8.8 h for a coffee).
    public static let caffeineHoursBeforeBed = 9

    /// The latest time for coffee before `bedtime`, rounded down to the half hour.
    public static func caffeineCutoff(bedtime: Date, calendar: Calendar) -> (hour: Int, minute: Int) {
        let cutoff = bedtime.addingTimeInterval(-Double(caffeineHoursBeforeBed) * 3600)
        let time = calendar.dateComponents([.hour, .minute], from: cutoff)
        return (time.hour ?? 14, (time.minute ?? 0) >= 30 ? 30 : 0)
    }

    static func clock(_ date: Date, calendar: Calendar, language: AppLanguage) -> String {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        return ScheduleFormat.time(minutes: (time.hour ?? 0) * 60 + (time.minute ?? 0), language: language)
    }
}
