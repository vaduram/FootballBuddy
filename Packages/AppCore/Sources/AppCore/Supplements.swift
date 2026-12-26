import Foundation

// Food supplements: what the player has at home, what makes sense and when to take it. Evidence and every choice of ours:
// docs/research/SUPPLEMENTS.md. Known adults only: without a birth year or under 18 there is no advice, no plan and no
// reminder. The answers stay on the iPhone and in the player's own backup.

public enum Supplement: String, Codable, CaseIterable, Sendable, Identifiable {
    case creatine, caffeine, protein, carbs
    case vitaminD, electrolytes, beetroot, omega3, vitaminB12, iron, calcium, zinc
    case magnesium, multivitamin, vitaminC, bcaa, collagen, preWorkout

    public var id: Self { self }

    public enum Verdict: String, CaseIterable, Sendable {
        case worthIt, sometimes, skip
    }

    public enum Timing: Sendable, Equatable, CaseIterable {
        case breakfast, dinner
        /// Fasting, ahead of breakfast.
        case beforeBreakfast
        /// Between the meals, when neither is far enough from iron.
        case apartFromIron
        /// About an hour before kickoff.
        case beforeKickoff
        /// Two to three hours before kickoff.
        case hoursBeforeKickoff
        /// Into the bag before leaving for the match.
        case matchBag
        case afterFootball
        /// The app never plans it.
        case never
    }

    public var verdict: Verdict {
        switch self {
        case .creatine, .caffeine, .protein, .carbs: .worthIt
        case .vitaminD, .electrolytes, .beetroot, .omega3, .vitaminB12, .iron, .calcium, .zinc: .sometimes
        case .magnesium, .multivitamin, .vitaminC, .bcaa, .collagen, .preWorkout: .skip
        }
    }

    public var timing: Timing {
        switch self {
        case .creatine, .vitaminB12, .multivitamin, .vitaminC, .collagen: .breakfast
        case .iron: .beforeBreakfast
        case .vitaminD, .omega3, .magnesium, .calcium, .zinc: .dinner
        case .caffeine: .beforeKickoff
        case .beetroot: .hoursBeforeKickoff
        case .carbs, .electrolytes: .matchBag
        case .protein, .bcaa: .afterFootball
        case .preWorkout: .never
        }
    }

    public var canRemind: Bool { timing != .never }

    /// Our choice: only what makes sense for most players starts with its reminder on. Caffeine (sleep) and iron (only after
    /// a blood test) wait for the player's own tap.
    public var remindsByDefault: Bool {
        switch self {
        case .creatine, .protein, .carbs, .vitaminD, .electrolytes, .vitaminB12: true
        default: false
        }
    }
}

public struct SupplementSettings: Codable, Sendable, Hashable {
    /// Our choices: 8:00 and 19:00.
    public static let defaultMorningMinutes = 8 * 60
    public static let defaultEveningMinutes = 19 * 60

    public var atHome: Set<Supplement> = []
    /// The ones the player wants in the day's plan; only those at home count (`planned`).
    public var reminders: Set<Supplement> = []
    /// On from the start; nothing is sent, and iOS is not asked, before something is planned.
    public var notifications = true
    /// When the player confirmed the safety notice; before that nothing is planned.
    public var noticeRead: Date?
    public var offerDismissed = false
    public var morningMinutes = defaultMorningMinutes
    public var eveningMinutes = defaultEveningMinutes
    /// Ticked off on `takenDay`; earlier days are not kept.
    public private(set) var takenDay: Date?
    public private(set) var taken: Set<Supplement> = []

    public init() {}

    /// Every key is optional, and a supplement this version does not know is left out.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func set(_ key: CodingKeys) -> Set<Supplement> {
            Set(((try? c.decodeIfPresent([String].self, forKey: key)) ?? []).compactMap(Supplement.init(rawValue:)))
        }
        func minutes(_ key: CodingKeys, _ fallback: Int) -> Int {
            let value = (try? c.decodeIfPresent(Int.self, forKey: key)) ?? fallback
            return (0..<1440).contains(value) ? value : fallback
        }
        atHome = set(.atHome)
        reminders = set(.reminders)
        notifications = (try? c.decodeIfPresent(Bool.self, forKey: .notifications)) ?? true
        noticeRead = try? c.decodeIfPresent(Date.self, forKey: .noticeRead)
        offerDismissed = (try? c.decodeIfPresent(Bool.self, forKey: .offerDismissed)) ?? false
        morningMinutes = minutes(.morningMinutes, Self.defaultMorningMinutes)
        eveningMinutes = minutes(.eveningMinutes, Self.defaultEveningMinutes)
        takenDay = try? c.decodeIfPresent(Date.self, forKey: .takenDay)
        taken = set(.taken)
    }

    public var planned: Set<Supplement> {
        noticeRead == nil ? [] : atHome.intersection(reminders).filter(\.canRemind)
    }

    public mutating func setAtHome(_ supplement: Supplement, _ on: Bool) {
        if on {
            guard atHome.insert(supplement).inserted else { return }
            if supplement.remindsByDefault { reminders.insert(supplement) }
        } else {
            atHome.remove(supplement)
            reminders.remove(supplement)
        }
    }

    public mutating func setReminder(_ supplement: Supplement, _ on: Bool) {
        if on { reminders.insert(supplement) } else { reminders.remove(supplement) }
    }

    public func taken(on day: Date, calendar: Calendar) -> Set<Supplement> {
        guard let takenDay, calendar.isDate(takenDay, inSameDayAs: day) else { return [] }
        return taken
    }

    public mutating func setTaken(_ supplements: Set<Supplement>, _ on: Bool, day: Date, calendar: Calendar) {
        let current = taken(on: day, calendar: calendar)
        takenDay = calendar.startOfDay(for: day)
        taken = on ? current.union(supplements) : current.subtracting(supplements)
    }

    /// "Delete all data": the answers and ticks go.
    public mutating func clear() { self = SupplementSettings() }
}

public enum SupplementAccess: Sendable, Equatable {
    case adult, minor, unknownAge

    public static func of(birthYear: Int?, now: Date, calendar: Calendar) -> SupplementAccess {
        guard birthYear != nil else { return .unknownAge }
        return BodyComposition.isMinor(birthYear: birthYear, now: now, calendar: calendar) ? .minor : .adult
    }
}

/// The football the plan hangs on: kickoffs with a known time, and when team trainings end.
public struct SupplementDay: Sendable, Equatable {
    public var kickoffs: [Date]
    public var trainingEnds: [Date]
    /// Caffeine after this many minutes past midnight costs sleep (`SleepPlanner.caffeineCutoff`).
    public var caffeineCutoffMinutes: Int

    public init(kickoffs: [Date] = [], trainingEnds: [Date] = [], caffeineCutoffMinutes: Int = SupplementPlanner.fallbackCutoffMinutes) {
        self.kickoffs = kickoffs
        self.trainingEnds = trainingEnds
        self.caffeineCutoffMinutes = caffeineCutoffMinutes
    }
}

public struct SupplementDose: Sendable, Equatable, Identifiable {
    public var supplement: Supplement
    public var due: Date
    /// Not always the supplement's own: what iron would get in the way of moves.
    public var timing: Supplement.Timing
    public var id: Supplement { supplement }

    public init(supplement: Supplement, due: Date, timing: Supplement.Timing? = nil) {
        self.supplement = supplement
        self.due = due
        self.timing = timing ?? supplement.timing
    }
}

public struct SupplementReminder: Sendable, Equatable {
    public var date: Date
    public var supplements: [Supplement]
}

public enum SupplementPlanner {
    /// 60 minutes before the match (IOC 2018), five more so it comes before the quiet hour (`QuietBeforeKickoff`).
    public static let caffeineMinutesBefore = 65
    /// Nitrate 2–3 hours before (IOC 2018).
    public static let beetrootMinutesBefore = 150
    /// Our choice: with the pre-match meal, 3–4 hours before kickoff.
    public static let bagMinutesBefore = 180
    /// Our choices: a match with half-time and a shower; the way home from training.
    public static let minutesAfterKickoff = 135
    public static let minutesAfterTraining = 30
    /// Without sleep data: 14:00, as the check-in's caffeine question.
    public static let fallbackCutoffMinutes = 14 * 60
    /// October to March: too little sun for vitamin D in Central Europe (DGE).
    public static let vitaminDMonths: Set<Int> = [10, 11, 12, 1, 2, 3]
    public static let reminderDays = 7
    /// iOS keeps 64 pending requests for the whole app (`PhoneReminder.systemLimit`).
    public static let reminderLimit = 13

    /// The day's supplements by time. Several kickoffs (a tournament): the first counts for what comes before, the last for
    /// what comes after.
    public static func doses(on day: Date, settings: SupplementSettings, football: SupplementDay, calendar: Calendar) -> [SupplementDose] {
        let kickoffs = football.kickoffs.filter { calendar.isDate($0, inSameDayAs: day) }.sorted()
        let ends = football.trainingEnds.filter { calendar.isDate($0, inSameDayAs: day) }
        let month = calendar.component(.month, from: day)
        func before(_ minutes: Int) -> Date? { kickoffs.first?.addingTimeInterval(-Double(minutes) * 60) }

        return Supplement.allCases.filter(settings.planned.contains).compactMap { supplement -> SupplementDose? in
            if supplement == .vitaminD && !vitaminDMonths.contains(month) { return nil }
            if let slot = slot(supplement, on: day, settings: settings, football: football, calendar: calendar) {
                return calendar.clockTime(slot.minutes, on: day).map { SupplementDose(supplement: supplement, due: $0, timing: slot.timing) }
            }
            let due: Date? = switch supplement.timing {
            case .breakfast, .beforeBreakfast, .dinner, .apartFromIron: nil
            case .beforeKickoff: before(caffeineMinutesBefore).flatMap { isTooLate($0, football, calendar) ? nil : $0 }
            case .hoursBeforeKickoff: before(beetrootMinutesBefore)
            case .matchBag: before(bagMinutesBefore)
            case .afterFootball:
                kickoffs.last?.addingTimeInterval(Double(minutesAfterKickoff) * 60)
                    ?? ends.max()?.addingTimeInterval(Double(minutesAfterTraining) * 60)
            case .never: nil
            }
            return due.map { SupplementDose(supplement: supplement, due: $0) }
        }
        .enumerated().sorted { ($0.element.due, $0.offset) < ($1.element.due, $1.offset) }.map(\.element)
    }

    private static func slot(_ supplement: Supplement, on day: Date, settings: SupplementSettings, football: SupplementDay,
                             calendar: Calendar) -> SupplementSpacing.Slot? {
        let start = calendar.startOfDay(for: day)
        return SupplementSpacing.slot(for: supplement, settings: settings) { minutes in
            guard let date = calendar.clockTime(minutes, on: day),
                  let moved = QuietBeforeKickoff.earlier(date, kickoffs: football.kickoffs, now: .distantPast), moved != date else {
                return minutes
            }
            return Int(moved.timeIntervalSince(start) / 60)
        }
    }

    /// The day's supplements that could not be kept far enough from iron.
    public static func tooCloseToIron(on day: Date, settings: SupplementSettings, football: SupplementDay, calendar: Calendar) -> [Supplement] {
        Supplement.allCases.filter {
            settings.planned.contains($0) && slot($0, on: day, settings: settings, football: football, calendar: calendar)?.tooClose == true
        }
    }

    /// Breakfast is set so early that iron cannot come the full time before it on the same day.
    public static func ironLacksTimeBeforeBreakfast(_ settings: SupplementSettings) -> Bool {
        settings.planned.contains(.iron) && settings.morningMinutes < SupplementSpacing.ironMinutesBeforeBreakfast
    }

    /// The player wants caffeine before matches, but this day's kickoff is too close to the usual bedtime.
    public static func leavesOutCaffeine(on day: Date, settings: SupplementSettings, football: SupplementDay, calendar: Calendar) -> Bool {
        guard settings.planned.contains(.caffeine),
              let first = football.kickoffs.filter({ calendar.isDate($0, inSameDayAs: day) }).min() else { return false }
        return isTooLate(first.addingTimeInterval(-Double(caffeineMinutesBefore) * 60), football, calendar)
    }

    private static func isTooLate(_ date: Date, _ football: SupplementDay, _ calendar: Calendar) -> Bool {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        return (time.hour ?? 0) * 60 + (time.minute ?? 0) > football.caffeineCutoffMinutes
    }

    /// One notification for everything due at the same minute, for the coming days, without what is ticked off today. None in
    /// the quiet hour before a kickoff: it comes just before that hour.
    public static func reminders(now: Date, settings: SupplementSettings, football: SupplementDay, calendar: Calendar) -> [SupplementReminder] {
        guard settings.notifications else { return [] }
        let done = settings.taken(on: now, calendar: calendar)
        let quiet = football.kickoffs.filter { $0 > now }
        var byDate: [Date: [Supplement]] = [:]
        for offset in 0..<reminderDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            for dose in doses(on: day, settings: settings, football: football, calendar: calendar)
            where offset > 0 || !done.contains(dose.supplement) {
                guard let date = QuietBeforeKickoff.apply(.supplements, to: [dose.due], kickoffs: quiet, now: now).first, date > now else { continue }
                byDate[date, default: []].append(dose.supplement)
            }
        }
        return byDate.map { SupplementReminder(date: $0.key, supplements: $0.value) }.sorted { $0.date < $1.date }.prefix(reminderLimit).map { $0 }
    }
}
