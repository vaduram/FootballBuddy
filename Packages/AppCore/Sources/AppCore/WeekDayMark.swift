import Foundation

/// One day of the reviewed week by the most important thing on it: a match, a team training, a run, another training.
public struct WeekDayMark: Sendable, Equatable, Identifiable {
    public enum Kind: Sendable, Equatable {
        case match, training, run
        case extra(ActivityKind)
        /// A past day, or today so far, without a session.
        case nothing
        case ahead

        public var isActive: Bool { self != .nothing && self != .ahead }
    }

    public var day: Date
    public var kind: Kind
    public var id: Date { day }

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
