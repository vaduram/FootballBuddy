import Foundation

// What the readiness signs need to know about the player's days besides the measurements:
// matches played (the day after a match has its own usual values) and days marked ill (left
// out of every usual value). docs/research/algorithms/READINESS.md, section 2.

/// A match the player has played: a recorded match session or a fixture that is over.
public struct PlayedMatch: Sendable, Hashable {
    public var kickoff: Date
    /// Calendar fixtures without a time cannot tell an evening match.
    public var hasKickoffTime: Bool

    public init(kickoff: Date, hasKickoffTime: Bool = true) {
        self.kickoff = kickoff
        self.hasKickoffTime = hasKickoffTime
    }

    /// Recorded match sessions and fixtures that are over, one per day; a recording knows the real start.
    public static func from(sessions: [SessionSummary], fixtures: [Fixture], now: Date, calendar: Calendar) -> [PlayedMatch] {
        var byDay: [Date: PlayedMatch] = [:]
        for fixture in MatchSchedule.past(fixtures, now: now, calendar: calendar) {
            let kickoff = fixture.kickoff(in: calendar)
            byDay[calendar.startOfDay(for: kickoff)] = PlayedMatch(kickoff: kickoff, hasKickoffTime: fixture.hasKickoffTime)
        }
        for session in sessions where session.kind == .match && session.startDate <= now {
            byDay[calendar.startOfDay(for: session.startDate)] = PlayedMatch(kickoff: session.startDate)
        }
        return byDay.values.sorted { $0.kickoff < $1.kickoff }
    }
}

public struct ReadinessContext: Sendable {
    /// Kickoff at this hour or later is an evening match, the definition of Fullagar 2016.
    public static let eveningKickoffHour = 18

    public let matchDays: Set<Date>
    public let eveningMatchDays: Set<Date>
    /// Days whose check-in says "I feel ill".
    public let illDays: Set<Date>
    /// Mornings marked with cold water or alcohol the evening before, or with the cycle mark (`EveningContext`): their HRV
    /// and resting heart rate stay out of the usual values, unless the guard keeps them in.
    public let affectedDays: Set<Date>

    public static let none = ReadinessContext(matchDays: [], eveningMatchDays: [], illDays: [])

    init(matchDays: Set<Date>, eveningMatchDays: Set<Date>, illDays: Set<Date>, affectedDays: Set<Date> = []) {
        self.matchDays = matchDays
        self.eveningMatchDays = eveningMatchDays
        self.illDays = illDays
        self.affectedDays = affectedDays
    }

    public init(matches: [PlayedMatch] = [], wellness: [WellnessEntry] = [], calendar: Calendar) {
        matchDays = Set(matches.map { calendar.startOfDay(for: $0.kickoff) })
        eveningMatchDays = Set(matches.filter {
            $0.hasKickoffTime && calendar.component(.hour, from: $0.kickoff) >= Self.eveningKickoffHour
        }.map { calendar.startOfDay(for: $0.kickoff) })
        illDays = Set(wellness.filter { $0.ill == true }.map { calendar.storedDay($0.day) })
        affectedDays = Set(wellness.filter { !EveningContext.marks(of: $0).isEmpty }.map { calendar.storedDay($0.day) })
    }

    /// The same days without the marked mornings: what the habit patterns compare against, so they stay as they were.
    var ignoringMarks: ReadinessContext {
        ReadinessContext(matchDays: matchDays, eveningMatchDays: eveningMatchDays, illDays: illDays)
    }

    func isAffected(_ day: Date, calendar: Calendar) -> Bool {
        affectedDays.contains(calendar.startOfDay(for: day))
    }

    func isIll(_ day: Date, calendar: Calendar) -> Bool {
        illDays.contains(calendar.startOfDay(for: day))
    }

    /// 1 on the day after a match, 2 on the day after that; `nil` otherwise.
    func daysAfterMatch(_ day: Date, calendar: Calendar) -> Int? {
        let start = calendar.startOfDay(for: day)
        return (1...ReadinessCalculator.postMatchDays).first { offset in
            calendar.date(byAdding: .day, value: -offset, to: start).map { matchDays.contains($0) } ?? false
        }
    }

    func isMatchDay(_ day: Date, calendar: Calendar) -> Bool {
        matchDays.contains(calendar.startOfDay(for: day))
    }

    /// The night that ended on `day` followed an evening match.
    func followsEveningMatch(_ day: Date, calendar: Calendar) -> Bool {
        calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: day)).map { eveningMatchDays.contains($0) } ?? false
    }
}
