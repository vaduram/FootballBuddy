import Foundation

/// One day of a week by the most important thing on it: a match, a team training, a run, another training.
public struct WeekDayMark: Sendable, Equatable, Identifiable, Codable {
    public enum Kind: Sendable, Equatable, Codable {
        case match, training, run
        case extra(ActivityKind)
        /// A past day, or today so far, without a session.
        case nothing
        case ahead

        public var isActive: Bool { self != .nothing && self != .ahead }
    }

    public var day: Date
    public var kind: Kind
    /// Still to come: what the week plan puts there, not something done.
    public var isPlanned: Bool
    public var id: Date { day }

    public init(day: Date, kind: Kind, isPlanned: Bool = false) {
        self.day = day
        self.kind = kind
        self.isPlanned = isPlanned
    }

    /// The main thing the week plan has on a day; an empty mark on a free one.
    public static func planned(_ day: PlannedDay) -> WeekDayMark {
        let kind: Kind? = if day.isMatchDay {
            .match
        } else if !day.teamSessions.isEmpty {
            .training
        } else {
            day.suggestions.first.map { .extra($0.kind) }
        }
        return WeekDayMark(day: day.day, kind: kind ?? .ahead, isPlanned: kind != nil)
    }

    static func week(_ week: DateInterval, sessions: [SessionSummary], runs: [GuidedRunRecord], extras: [ActivityLogEntry],
                     now: Date, calendar: Calendar) -> [WeekDayMark] {
        (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: week.start) else { return nil }
            func on(_ date: Date) -> Bool { calendar.isDate(date, inSameDayAs: day) }
            let played = sessions.filter { on($0.startDate) }
            let kind: Kind = if played.contains(where: { $0.kind == .match }) {
                .match
            } else if !played.isEmpty {
                .training
            } else if runs.contains(where: { on($0.start) }) {
                .run
            } else if let extra = extras.first(where: { $0.done && on($0.day(in: calendar)) }) {
                .extra(extra.kind)
            } else {
                day > now ? .ahead : .nothing
            }
            return WeekDayMark(day: day, kind: kind)
        }
    }
}
