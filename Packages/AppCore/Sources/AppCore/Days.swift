import Foundation

/// Calendar days as plain integers, so a streak is a run of consecutive numbers whatever the
/// daylight saving changes in between; and how a stored day is read (docs/CALENDAR.md).
enum Days {
    /// Stored days (check-ins, nights, HRV, important matches, "Done", all-day fixtures …) are the local midnight of their
    /// day where they were made (P9, P10). Read 12 hours later, a stamp stays inside its day after the phone moves up to
    /// 11 hours east or 12 hours west, and on the 23- and 25-hour days the clocks change.
    static let noonOffset: TimeInterval = 12 * 3600

    /// A stored day read at noon: a moment inside the day the stamp names.
    static func noon(_ stamp: Date) -> Date {
        stamp.addingTimeInterval(noonOffset)
    }

    /// On a whole quarter hour, as every time zone's midnight is; a moment taken from the clock practically never is.
    static func isWholeQuarterHour(_ date: Date) -> Bool {
        date.timeIntervalSince1970.truncatingRemainder(dividingBy: 900) == 0
    }

    /// Days since 1970-01-01 of the calendar day `date` falls on in `calendar`'s time zone.
    static func day(_ date: Date, _ calendar: Calendar) -> Int {
        let c = calendar.gregorian.dateComponents([.year, .month, .day], from: date)
        return civil(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }

    /// The day number of a stored day, read at noon.
    static func stampDay(_ date: Date, _ calendar: Calendar) -> Int {
        day(noon(date), calendar)
    }

    /// The day of a logged extra (`ActivityLogEntry.isStampedDay`).
    static func day(_ entry: ActivityLogEntry, _ calendar: Calendar) -> Int {
        entry.isStampedDay ? stampDay(entry.day, calendar) : day(entry.day, calendar)
    }

    /// Local midnight of day number `day`.
    static func date(_ day: Int, _ calendar: Calendar) -> Date {
        let c = components(day)
        return calendar.gregorian.date(from: DateComponents(year: c.year, month: c.month, day: c.day))
            ?? Date(timeIntervalSince1970: Double(day) * 86_400)
    }

    /// Monday-based week number; 1970-01-01 was a Thursday.
    static func week(_ day: Int) -> Int {
        let shifted = day + 3
        return shifted >= 0 ? shifted / 7 : (shifted - 6) / 7
    }

    /// Unique keys in ascending order, each with its earliest date.
    static func firsts(_ items: [(Int, Date)]) -> [(key: Int, date: Date)] {
        var byKey: [Int: Date] = [:]
        for (key, date) in items { byKey[key] = min(byKey[key] ?? date, date) }
        return byKey.keys.sorted().map { ($0, byKey[$0]!) }
    }

    /// Howard Hinnant's days_from_civil for the proleptic Gregorian calendar.
    static func civil(year: Int, month: Int, day: Int) -> Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    /// Howard Hinnant's civil_from_days, the inverse of `civil`.
    static func components(_ day: Int) -> (year: Int, month: Int, day: Int) {
        let z = day + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let doe = z - era * 146097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        return (yoe + era * 400 + (m <= 2 ? 1 : 0), m, d)
    }
}

extension Calendar {
    /// The local midnight, in this calendar's time zone, of the day the stored day `stamp` names (P9, P10). While the
    /// phone stays in the time zone that made the stamp, this is the stamp itself.
    public func storedDay(_ stamp: Date) -> Date {
        startOfDay(for: Days.noon(stamp))
    }

    /// Whether the stored day `stamp` names the calendar day `date` falls on.
    public func isStoredDay(_ stamp: Date, sameDayAs date: Date) -> Bool {
        isSameDay(Days.noon(stamp), date)
    }
}

extension ActivityLogEntry {
    /// "Done" on a planned day stores that day's local midnight without minutes: a whole quarter hour, as every time
    /// zone's midnight is. Anything logged with its length is the moment it was done.
    var isStampedDay: Bool {
        minutes == nil && Days.isWholeQuarterHour(day)
    }

    /// The entry's date for day arithmetic in `calendar`: a stamped day read at noon (its midnight here, P9), else the
    /// moment it was logged.
    public func day(in calendar: Calendar) -> Date {
        isStampedDay ? calendar.storedDay(day) : day
    }
}

extension Fixture {
    /// The kickoff for day arithmetic in `calendar`. An all-day entry stores the midnight of the time zone the feed was
    /// read in; read at noon it is the same day's midnight here (P10). A kickoff with a time is a moment.
    public func kickoff(in calendar: Calendar) -> Date {
        hasKickoffTime ? kickoff : calendar.storedDay(kickoff)
    }
}

extension TrainingPlan {
    /// The first day of the plan's first week in `calendar`. The planners start a plan on a week's first day, at midnight
    /// (`TrainingPlanner.suggest`) or at noon (`BreakPlanner.plan`): such a start is read at noon (P9), and a noon start
    /// then reads as the next midnight, still in its week. A start the player set to "now" is that moment.
    public func startWeek(_ calendar: Calendar) -> Date {
        TrainingPlanner.weekStart(Days.isWholeQuarterHour(start) ? Days.noon(start) : start, calendar)
    }
}
