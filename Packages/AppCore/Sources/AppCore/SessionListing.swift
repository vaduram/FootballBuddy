import Foundation

/// The chips above the Sessions list.
public enum SessionFilter: Hashable, Sendable {
    case all, match, training, run, gym
}

/// One row of the Sessions list: a recorded match or training, a guided run, or a gym session from the diary.
public enum SessionListItem: Identifiable, Hashable, Sendable {
    case summary(SessionSummary)
    case run(GuidedRunRecord)
    case gym(GymSessionLog)

    public var id: UUID {
        switch self {
        case .summary(let summary): summary.id
        case .run(let run): run.id
        case .gym(let session): session.id
        }
    }

    public var date: Date {
        switch self {
        case .summary(let summary): summary.startDate
        case .run(let run): run.start
        case .gym(let session): session.date
        }
    }
}

public enum SessionListing {
    /// All, Matches and Training always; Run and Gym only once there is a record of that type.
    public static func filters(runs: [GuidedRunRecord], gym: [GymSessionLog]) -> [SessionFilter] {
        [.all, .match, .training] + (runs.isEmpty ? [] : [.run]) + (gym.isEmpty ? [] : [.gym])
    }

    /// Newest first. The summaries keep the order they came in; a run or a gym session goes in by its date.
    public static func items(summaries: [SessionSummary], runs: [GuidedRunRecord], gym: [GymSessionLog],
                             filter: SessionFilter) -> [SessionListItem] {
        var items: [SessionListItem] = []
        switch filter {
        case .all: items = summaries.map(SessionListItem.summary) + runs.map(SessionListItem.run) + gym.map(SessionListItem.gym)
        case .match: items = summaries.filter { $0.kind == .match }.map(SessionListItem.summary)
        case .training: items = summaries.filter { $0.kind == .training }.map(SessionListItem.summary)
        case .run: items = runs.map(SessionListItem.run)
        case .gym: items = gym.map(SessionListItem.gym)
        }
        guard items.contains(where: { if case .summary = $0 { false } else { true } }) else { return items }
        return items.enumerated().sorted { a, b in
            a.element.date != b.element.date ? a.element.date > b.element.date : a.offset < b.offset
        }.map(\.element)
    }
}
