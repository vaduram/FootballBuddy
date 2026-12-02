import Foundation

/// One regular team training in the week.
public struct TeamSession: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    /// `Calendar` weekday, 1 = Sunday.
    public var weekday: Int
    /// Minutes after midnight; `nil` when only the day is known (settings from before the schedule existed).
    public var startMinutes: Int?
    public var durationMinutes: Int
    public var name: String?

    public static let defaultDuration = 90

    public init(id: UUID = UUID(), weekday: Int, startMinutes: Int?, durationMinutes: Int = TeamSession.defaultDuration,
                name: String? = nil) {
        self.id = id
        self.weekday = weekday
        self.startMinutes = startMinutes
        self.durationMinutes = durationMinutes
        self.name = name
    }

    /// "18:00" (or "6:00 PM") in the given language; `nil` without a start time.
    public func timeText(in language: AppLanguage = .current) -> String? {
        startMinutes.map { ScheduleFormat.time(minutes: $0, language: language) }
    }
}

/// The team's weekly training slots.
public struct WeeklySchedule: Sendable, Hashable {
    public var sessions: [TeamSession]
    /// Team trainings a week when no slots are known: the player's answer or the competition's default
    /// (`AppSettings.teamSessionsEstimate`, LEVEL_AND_OFFSEASON.md L1).
    public var assumedPerWeek: Int?

    public init(sessions: [TeamSession], assumedPerWeek: Int? = nil) {
        self.sessions = sessions
        self.assumedPerWeek = assumedPerWeek
    }

    /// Settings saved before the schedule existed only had weekdays: one session per day, time unknown.
    /// The ids are derived from the weekday so the same day keeps the same id between reads.
    public static func fromTrainingDays(_ days: Set<Int>) -> WeeklySchedule {
        WeeklySchedule(sessions: days.sorted().map { day in
            TeamSession(id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", day)) ?? UUID(),
                        weekday: day, startMinutes: nil)
        })
    }

    /// No team trainings at all (T = 0): the team's week while a break plan pauses it (`TrainingPlanner.pausesTeam`).
    public static let paused = WeeklySchedule(sessions: [], assumedPerWeek: 0)

    public var weekdays: Set<Int> { Set(sessions.map(\.weekday)) }
    /// T: the slots, or the assumed count while there are none.
    public var perWeek: Int { sessions.isEmpty ? max(0, assumedPerWeek ?? 0) : sessions.count }

    /// Monday first, then by start time.
    public var ordered: [TeamSession] {
        sessions.sorted {
            let a = ($0.weekday + 5) % 7, b = ($1.weekday + 5) % 7
            return a != b ? a < b : ($0.startMinutes ?? -1) < ($1.startMinutes ?? -1)
        }
    }

    public func sessions(on day: Date, calendar: Calendar) -> [TeamSession] {
        let weekday = calendar.component(.weekday, from: day)
        return ordered.filter { $0.weekday == weekday }
    }

    public func start(of session: TeamSession, on day: Date, calendar: Calendar) -> Date? {
        guard let minutes = session.startMinutes else { return nil }
        return calendar.clockTime(minutes, on: day)
    }
}

extension Calendar {
    /// `minutes` after midnight as a clock time on that day. Adding the minutes to midnight would
    /// be an hour off on the days the clocks change.
    func clockTime(_ minutes: Int, on day: Date) -> Date? {
        date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
    }
}

extension AppSettings {
    /// The team schedule; falls back to the plain training days of older settings. Without any slots it carries
    /// the assumed T, so plans and the week plan count the team's trainings the same way (L1).
    public var schedule: WeeklySchedule {
        get {
            var schedule = teamSessions.isEmpty ? WeeklySchedule.fromTrainingDays(trainingDays) : WeeklySchedule(sessions: teamSessions)
            if schedule.sessions.isEmpty { schedule.assumedPerWeek = teamPerWeek }
            return schedule
        }
        set {
            teamSessions = newValue.sessions
            trainingDays = newValue.weekdays
        }
    }
}

extension DayContext {
    /// `init(today:fixtures:…)` plus the team training on that day, if any. `teamPaused`: a break plan runs, so no day is a
    /// team day (WEEK_PLANNING.md §6) and every day is the free day the week plan shows.
    public init(today: Date, fixtures: [Fixture], recordedMatches: [Date], manualNextMatch: Date?,
                readiness: Readiness, lastNightHours: Double?, load: LoadTrend, calendar: Calendar,
                schedule: WeeklySchedule, teamPaused: Bool = false) {
        self.init(today: today, fixtures: fixtures, recordedMatches: recordedMatches, manualNextMatch: manualNextMatch,
                  readiness: readiness, lastNightHours: lastNightHours, load: load, calendar: calendar)
        teamSession = teamPaused ? nil : schedule.sessions(on: today, calendar: calendar).first
        self.schedule = schedule
    }
}

extension FIFA11Plus {
    /// Reminders before each team training (two hours before it starts, not before 07:00; at
    /// `defaultHour` when the time is unknown), leaving out the rest of a week that already has
    /// `sessionsPerWeek` warm-ups.
    public static func reminderDates(now: Date, schedule: WeeklySchedule, defaultHour: Int, completions: [Date],
                                     matchDays: [Date] = [],
                                     calendar: Calendar = Trends.weekCalendar(), horizonDays: Int = 14) -> [Date] {
        guard !schedule.sessions.isEmpty else { return [] }
        let weekDone = completionsThisWeek(completions, now: now, calendar: calendar) >= sessionsPerWeek
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)
        let today = calendar.startOfDay(for: now)
        let skipped = Set(matchDays.map { calendar.startOfDay(for: $0) })
        var dates: [Date] = []
        for offset in 0..<horizonDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today), !skipped.contains(day) else { continue }
            guard let session = schedule.sessions(on: day, calendar: calendar).first else { continue }
            let minutes = session.startMinutes.map { max($0 - 120, 7 * 60) } ?? defaultHour * 60
            guard let date = calendar.clockTime(minutes, on: day), date > now else { continue }
            if weekDone, let thisWeek, thisWeek.contains(date) { continue }
            dates.append(date)
        }
        return dates
    }
}

public enum ScheduleFormat {
    /// Clock time in the language's usual style, independent of the device time zone.
    public static func time(minutes: Int, language: AppLanguage) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language.clockLocaleIdentifier)
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: Date(timeIntervalSince1970: TimeInterval(minutes * 60)))
    }

    /// "7 December" in the language's usual order.
    public static func dayMonth(_ date: Date, language: AppLanguage, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language.clockLocaleIdentifier)
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("dMMMM")
        return formatter.string(from: date)
    }
}

extension AppLanguage {
    var clockLocaleIdentifier: String {
        switch self {
        case .en: "en_US"
        case .cs: "cs_CZ"
        case .de: "de_DE"
        case .fr: "fr_FR"
        case .es: "es_ES"
        case .pl: "pl_PL"
        }
    }
}
