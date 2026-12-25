import Foundation

// The iPhone's reminders count themselves and thin out (P36, decided 19 Dec 2026; docs/research/algorithms/REMINDERS.md).
// What the app counts is only its own reminders: how many came and how many the player acted on. It stays on the phone
// (UserDefaults, outside the settings, so it is in no backup and no export) and is shown to the player on one settings
// screen. A kind of reminder the player leaves alone three times in a row comes half as often until the player acts on one;
// bedtime, plan and supplement reminders never thin, as the app cannot see whether they were followed.
// Nothing here ever makes a reminder come more often.

/// The kinds of reminder the iPhone schedules.
public enum ReminderKind: String, Codable, CaseIterable, Sendable {
    case checkIn, warmUp, bedtime, weeklyReview, effort, plan, supplements, homeStrength

    /// Days between two reminders of the kind in the usual case, which "twice the interval" doubles. Our choice: the
    /// daily kinds 1, the weekly ones 7, and the ones that follow training days or sessions 3 (about two a week).
    public var intervalDays: Int {
        switch self {
        case .checkIn, .bedtime, .supplements: 1
        case .weeklyReview, .plan: 7
        case .warmUp, .effort, .homeStrength: 3
        }
    }

    /// Whether the kind can come less often. Bedtime and the plan cannot: the app cannot see whether the player went to bed
    /// or did the exercise, so it cannot tell a followed reminder from an ignored one. Supplements cannot either: they may be
    /// taken without a tick. Our choice. They are still counted.
    public var canThin: Bool {
        switch self {
        case .bedtime, .plan, .supplements: false
        case .checkIn, .warmUp, .weeklyReview, .effort, .homeStrength: true
        }
    }

    /// `nil` for a request the iPhone did not schedule.
    public init?(identifier: String) {
        switch PhoneReminder(identifier: identifier) {
        case .checkIn: self = .checkIn
        case .warmUp: self = .warmUp
        case .bedtime: self = .bedtime
        case .weeklyReview: self = .weeklyReview
        case .effort, .guidedEffort: self = .effort
        case .plan: self = .plan
        case .supplements: self = .supplements
        case .homeStrength: self = .homeStrength
        case .missedDay, .gymRest, nil: return nil
        }
    }
}

public struct ReminderEngagement: Codable, Sendable, Equatable {
    /// A reminder whose time came.
    public struct Sent: Codable, Sendable, Equatable {
        public var kind: ReminderKind
        public var identifier: String
        public var at: Date
        public var acted: Bool

        public init(kind: ReminderKind, identifier: String, at: Date, acted: Bool = false) {
            self.kind = kind
            self.identifier = identifier
            self.at = at
            self.acted = acted
        }
    }

    /// A reminder waiting for its time.
    public struct Pending: Codable, Sendable, Equatable {
        public var kind: ReminderKind
        public var identifier: String
        public var fires: Date

        public init(kind: ReminderKind, identifier: String, fires: Date) {
            self.kind = kind
            self.identifier = identifier
            self.fires = fires
        }
    }

    /// Ignored this many times in a row, a kind comes less often (P36).
    public static let ignoredInARow = 3
    /// The factor of "twice the interval": our choice.
    public static let thinningFactor = 2
    /// Days the counts on the settings screen look back.
    public static let windowDays = 28
    /// Older entries are dropped, except the newest `ignoredInARow` of each kind, which the rule reads.
    public static let keepDays = 56
    /// The slack of a daylight-saving hour when two reminders are compared; it only makes a reminder rarer, never commoner.
    static let slack: TimeInterval = 3 * 3600

    /// Oldest first.
    public private(set) var sent: [Sent] = []
    public private(set) var pending: [Pending] = []
    /// The daily check-in repeats by itself, so its reminders are counted by the day: its hour while it repeats, and the
    /// last one counted.
    public private(set) var repeatingCheckInHour: Int?
    public private(set) var repeatingSettledThrough: Date?

    public init() {}

    private enum CodingKeys: String, CodingKey { case sent, pending, repeatingCheckInHour, repeatingSettledThrough }

    /// An older or damaged record starts empty: the counts are only a convenience.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sent = (try? c.decodeIfPresent([Sent].self, forKey: .sent)) ?? []
        pending = (try? c.decodeIfPresent([Pending].self, forKey: .pending)) ?? []
        repeatingCheckInHour = try? c.decodeIfPresent(Int.self, forKey: .repeatingCheckInHour)
        repeatingSettledThrough = try? c.decodeIfPresent(Date.self, forKey: .repeatingSettledThrough)
    }

    // MARK: Recording

    /// The reminders of `kind` that now wait are exactly `items`: each kind is rebuilt whole.
    public mutating func setPending(_ kind: ReminderKind, _ items: [(identifier: String, fires: Date)]) {
        pending.removeAll { $0.kind == kind }
        pending += items.map { Pending(kind: kind, identifier: $0.identifier, fires: $0.fires) }
    }

    /// One more waiting reminder; the same identifier replaces the earlier one.
    public mutating func addPending(_ kind: ReminderKind, identifier: String, fires: Date) {
        pending.removeAll { $0.identifier == identifier }
        pending.append(Pending(kind: kind, identifier: identifier, fires: fires))
    }

    /// A reminder taken back before its time (an effort rated meanwhile) was never sent.
    public mutating func removePending(identifiers: [String]) {
        pending.removeAll { identifiers.contains($0.identifier) }
    }

    /// The daily check-in reminder was turned on at `hour` or off (`nil`). Turning it on counts from `now`.
    public mutating func setRepeatingCheckIn(hour: Int?, now: Date) {
        if hour != repeatingCheckInHour { repeatingSettledThrough = now }
        repeatingCheckInHour = hour
        if hour == nil { repeatingSettledThrough = nil }
    }

    /// Moves what has come due into the history. `followed` says whether the player did what a reminder asks (filled in the
    /// check-in, did the warm-up, rated the session): that counts as acting on it, tapped or not. It is asked of every
    /// reminder not acted on yet.
    public mutating func settle(now: Date, calendar: Calendar, followed: (Sent) -> Bool = { _ in false }) {
        let due = pending.filter { $0.fires <= now }
        pending.removeAll { $0.fires <= now }
        for item in due where !sent.contains(where: { $0.identifier == item.identifier && $0.at == item.fires }) {
            sent.append(Sent(kind: item.kind, identifier: item.identifier, at: item.fires))
        }
        if let hour = repeatingCheckInHour, let through = repeatingSettledThrough {
            var day = calendar.startOfDay(for: through)
            // Days the app was not opened still count, up to the history it keeps.
            let earliest = calendar.date(byAdding: .day, value: -Self.keepDays, to: calendar.startOfDay(for: now)) ?? day
            day = max(day, earliest)
            while day <= now, let fires = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) {
                if fires > through, fires <= now {
                    sent.append(Sent(kind: .checkIn, identifier: PhoneReminder.checkInIdentifier, at: fires))
                    repeatingSettledThrough = fires
                }
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
            }
        }
        for index in sent.indices where !sent[index].acted && followed(sent[index]) {
            sent[index].acted = true
        }
        sent.sort { $0.at < $1.at }
        trim(now: now)
    }

    /// The player opened the reminder. `firedAt` is when iOS delivered it (a repeating reminder has one identifier for
    /// every day).
    public mutating func acted(identifier: String, firedAt: Date, now: Date) {
        if let index = pending.firstIndex(where: { $0.identifier == identifier && $0.fires <= max(now, firedAt) }) {
            let item = pending.remove(at: index)
            sent.append(Sent(kind: item.kind, identifier: item.identifier, at: item.fires, acted: true))
        } else if let index = sent.lastIndex(where: { $0.identifier == identifier && abs($0.at.timeIntervalSince(firedAt)) < 12 * 3600 }) {
            sent[index].acted = true
        } else if let kind = ReminderKind(identifier: identifier) {
            sent.append(Sent(kind: kind, identifier: identifier, at: firedAt, acted: true))
        }
        sent.sort { $0.at < $1.at }
    }

    /// The player opened a screen that is what a reminder of `kind` asks for (the weekly review): the reminders of the kind
    /// that came in the last `within` and were not acted on count as acted on.
    public mutating func opened(_ kind: ReminderKind, now: Date, within: TimeInterval = 24 * 3600) {
        for index in sent.indices where sent[index].kind == kind && !sent[index].acted
            && sent[index].at <= now && now.timeIntervalSince(sent[index].at) <= within {
            sent[index].acted = true
        }
    }

    private mutating func trim(now: Date) {
        let cutoff = now.addingTimeInterval(-Double(Self.keepDays) * 86_400)
        var newest: [ReminderKind: Int] = [:]
        var keep: [Sent] = []
        for item in sent.reversed() {
            newest[item.kind, default: 0] += 1
            if item.at >= cutoff || newest[item.kind, default: 0] <= Self.ignoredInARow { keep.append(item) }
        }
        sent = keep.reversed()
    }

    // MARK: Reading

    /// Reminders of `kind` left alone one after another, counted back from the newest.
    public func ignoredInARow(_ kind: ReminderKind) -> Int {
        var count = 0
        for item in sent.reversed() where item.kind == kind {
            if item.acted { break }
            count += 1
        }
        return count
    }

    public func isThinned(_ kind: ReminderKind) -> Bool { kind.canThin && ignoredInARow(kind) >= Self.ignoredInARow }

    public var thinnedKinds: [ReminderKind] { ReminderKind.allCases.filter(isThinned) }

    /// The reminders of `kind` to schedule out of `dates`. While the kind is thinned, the next one comes no sooner than
    /// twice its interval after the last one that was sent, and each after that twice the interval after the one before.
    /// Never more than `dates`, never earlier.
    public func thinned(_ kind: ReminderKind, _ dates: [Date]) -> [Date] {
        guard isThinned(kind) else { return dates }
        let gap = Double(Self.thinningFactor * kind.intervalDays) * 86_400 - Self.slack
        var last = sent.last { $0.kind == kind }?.at
        var kept: [Date] = []
        for date in dates.sorted() {
            if let last, date.timeIntervalSince(last) < gap { continue }
            kept.append(date)
            last = date
        }
        return kept
    }

    /// The counts of the last four weeks.
    public func counts(now: Date) -> (sent: Int, acted: Int) {
        let start = now.addingTimeInterval(-Double(Self.windowDays) * 86_400)
        let recent = sent.filter { $0.at > start && $0.at <= now }
        return (recent.count, recent.filter(\.acted).count)
    }
}
