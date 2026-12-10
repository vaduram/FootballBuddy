import Foundation

/// One recorded session as the routine learner needs it.
public struct RoutineSession: Sendable, Hashable {
    public var start: Date
    public var kind: SessionKind
    public var durationMinutes: Double

    public init(start: Date, kind: SessionKind, durationMinutes: Double) {
        self.start = start
        self.kind = kind
        self.durationMinutes = durationMinutes
    }
}

/// Settings the app can learn from the player's history instead of asking for them.
public enum RoutineLearner {
    /// Six weeks of history: long enough to see a weekly habit, short enough to follow a new season.
    public static let lookbackDays = 42
    /// A training slot needs sessions in at least this many different weeks (half of six).
    public static let minimumWeeks = 3
    /// Sessions starting up to this far apart on the same weekday belong to one slot.
    public static let slotSpanMinutes = 90
    public static let maxSlotsPerDay = 2

    /// The team trainings the history suggests: per weekday, the start times that recur in at
    /// least `minimumWeeks` of the last six weeks. Matches are left out. Times are rounded to a
    /// quarter of an hour (players start the watch a little before or after the official time).
    public static func teamSessions(from sessions: [RoutineSession], now: Date, calendar: Calendar) -> [TeamSession] {
        guard let since = calendar.date(byAdding: .day, value: -lookbackDays, to: calendar.startOfDay(for: now)) else { return [] }
        let trainings = sessions.filter { $0.kind == .training && $0.start >= since && $0.start <= now }
        var result: [TeamSession] = []
        for (weekday, daySessions) in Dictionary(grouping: trainings, by: { calendar.component(.weekday, from: $0.start) }) {
            var remaining = daySessions.map { session in
                (minute: minuteOfDay(session.start, calendar: calendar),
                 week: calendar.dateInterval(of: .weekOfYear, for: session.start)?.start ?? session.start,
                 duration: session.durationMinutes)
            }.sorted { $0.minute < $1.minute }
            for _ in 0..<maxSlotsPerDay {
                var best: (from: Int, to: Int, weeks: Int)?
                for i in remaining.indices {
                    var j = i
                    while j + 1 < remaining.count, remaining[j + 1].minute - remaining[i].minute <= slotSpanMinutes { j += 1 }
                    let weeks = Set(remaining[i...j].map(\.week)).count
                    if weeks > (best?.weeks ?? 0) { best = (i, j, weeks) }
                }
                guard let slot = best, slot.weeks >= minimumWeeks else { break }
                let members = Array(remaining[slot.from...slot.to])
                let start = roundToQuarter(median(members.map { Double($0.minute) }))
                let durations = members.map(\.duration).filter { $0 > 0 }
                let duration = durations.isEmpty
                    ? TeamSession.defaultDuration
                    : min(180, max(30, roundToQuarter(median(durations))))
                result.append(TeamSession(id: slotID(weekday: weekday, minutes: start), weekday: weekday,
                                          startMinutes: start, durationMinutes: duration))
                remaining.removeSubrange(slot.from...slot.to)
            }
        }
        return WeeklySchedule(sessions: result).ordered
    }

    /// Wake-ups considered for the reminder hour: the last two weeks.
    public static let wakeLookbackDays = 14
    public static let minimumWakeUps = 5
    /// The reminder comes this long after the usual wake-up.
    public static let checkInDelayMinutes = 15
    /// The hours the reminder setting offers.
    public static let checkInHours = 5...11

    /// The hour for the morning check-in reminder: the median wake-up of the last two weeks plus
    /// a quarter of an hour, rounded up to the hour, so it never comes before the usual wake-up. Wake-ups outside 03:00–13:00 (night shifts,
    /// a long sleep after a late match) are ignored; `nil` with fewer than five usable mornings.
    public static func checkInHour(wakeTimes: [Date], now: Date, calendar: Calendar) -> Int? {
        guard let wake = usualWakeMinutes(wakeTimes: wakeTimes, now: now, calendar: calendar) else { return nil }
        let hour = Int((Double(wake + checkInDelayMinutes) / 60).rounded(.up))
        return min(checkInHours.upperBound, max(checkInHours.lowerBound, hour))
    }

    /// The median wake-up of the last two weeks in minutes after midnight (03:00–13:00 only).
    public static func usualWakeMinutes(wakeTimes: [Date], now: Date, calendar: Calendar) -> Int? {
        guard let since = calendar.date(byAdding: .day, value: -wakeLookbackDays, to: now) else { return nil }
        let minutes = wakeTimes
            .filter { $0 >= since && $0 <= now }
            .map { minuteOfDay($0, calendar: calendar) }
            .filter { (3 * 60...13 * 60).contains($0) }
        guard minutes.count >= minimumWakeUps else { return nil }
        return Int(median(minutes.map(Double.init)).rounded())
    }

    static func minuteOfDay(_ date: Date, calendar: Calendar) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        guard !sorted.isEmpty else { return 0 }
        let mid = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
    }

    static func roundToQuarter(_ minutes: Double) -> Int {
        Int((minutes / 15).rounded()) * 15
    }

    /// The same slot gets the same id every time it is learned, so a repeated suggestion is equal.
    static func slotID(weekday: Int, minutes: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0001-%04d%08d", weekday, minutes)) ?? UUID()
    }
}

extension AppSettings {
    /// The country the phone is set to, as the default for where the player plays. Only real
    /// two-letter ISO 3166 codes; "001" (world) and similar region codes give `nil`.
    public static func defaultCountry(regionIdentifier: String?) -> String? {
        guard let code = regionIdentifier?.uppercased(), code.count == 2,
              code.unicodeScalars.allSatisfy({ ("A"..."Z").contains($0) }) else { return nil }
        return code
    }

    /// The birth year from Health's date of birth, if it is a plausible one for a player.
    public static func birthYear(fromHealthYear year: Int?, currentYear: Int) -> Int? {
        guard let year, (currentYear - 90...currentYear - 5).contains(year) else { return nil }
        return year
    }
}

/// The morning HRV screen starts the measurement by itself once the strap connects: a 10 s
/// countdown the player can cancel, at most once per opening of the screen, and never when
/// today's value is already saved.
public struct HRVAutoStart: Sendable, Equatable {
    public static let countdownSeconds = 10

    /// Seconds left before the measurement starts; `nil` when no countdown runs.
    public private(set) var remaining: Int?
    /// The countdown finished or was cancelled; it doesn't come back until the screen opens again.
    public private(set) var used = false
    public let enabled: Bool

    public init(measuredToday: Bool) {
        enabled = !measuredToday
    }

    /// Returns `true` when a countdown starts.
    public mutating func strapConnected() -> Bool {
        guard enabled, !used, remaining == nil else { return false }
        remaining = Self.countdownSeconds
        return true
    }

    /// The strap dropped out during the countdown: wait for it to come back.
    public mutating func strapLost() {
        remaining = nil
    }

    /// One second passed; returns `true` when the measurement should start now.
    public mutating func tick() -> Bool {
        guard let left = remaining else { return false }
        if left > 1 {
            remaining = left - 1
            return false
        }
        remaining = nil
        used = true
        return true
    }

    /// The player cancelled, or started the measurement by hand.
    public mutating func cancel() {
        remaining = nil
        used = true
    }
}
