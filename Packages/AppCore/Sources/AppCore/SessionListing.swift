import Foundation

/// The chips above the Sessions list.
public enum SessionFilter: Hashable, Sendable, CaseIterable {
    case all, match, training, run, gym, other
}

/// A chip and how many rows it shows.
public struct SessionFilterCount: Hashable, Sendable {
    public var filter: SessionFilter
    public var count: Int

    public init(filter: SessionFilter, count: Int) {
        self.filter = filter
        self.count = count
    }
}

/// An activity-log entry listed under "Other": a library workout logged by Done or by a watch result without a track, a mobility
/// set, swimming, cycling. The id is made from the entry, so the row keeps its identity from one launch to the next.
public struct OtherActivity: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var entry: ActivityLogEntry

    public init(id: UUID, entry: ActivityLogEntry) {
        self.id = id
        self.entry = entry
    }

    /// The library workout's activity, else the family of the kind (swimming, cycling, mobility, run, gym).
    public var family: WorkoutActivity {
        if let workout = entry.workout { return workout.workout.activity }
        switch entry.kind {
        case .gymStrength, .gymUpperCore: return .gym
        case .swimming: return .swimming
        case .cycling: return .cycling
        case .mobility: return .mobility
        case .easyRun, .intervals: return .running
        }
    }

    public var title: String {
        if let home = entry.home { return HomeStrength.title(home.areas) }
        if let workout = entry.workout { return workout.title() }
        if let mobility = entry.mobility { return MobilityFormat.title(mobility) }
        return entry.kind.title()
    }

    /// Session effort times minutes, the load every other session carries; `nil` without both.
    public var load: Double? {
        guard let minutes = entry.minutes, let effort = entry.effort else { return nil }
        return Double(effort * minutes)
    }
}

/// One row of the Sessions list: a recorded match or training, a guided run, a gym session from the diary, or another logged activity.
public enum SessionListItem: Identifiable, Hashable, Sendable {
    case summary(SessionSummary)
    case run(GuidedRunRecord)
    case gym(GymSessionLog)
    case other(OtherActivity)

    public var id: UUID {
        switch self {
        case .summary(let summary): summary.id
        case .run(let run): run.id
        case .gym(let session): session.id
        case .other(let activity): activity.id
        }
    }

    public var date: Date {
        switch self {
        case .summary(let summary): summary.startDate
        case .run(let run): run.start
        case .gym(let session): session.date
        case .other(let activity): activity.entry.day
        }
    }
}

/// The rows of one calendar month with what they add up to, for the month's heading.
public struct SessionMonth: Identifiable, Hashable, Sendable {
    /// The first moment of the month.
    public var id: Date
    public var items: [SessionListItem]

    public var matches: Int { count { $0.filter == .match } }
    public var trainings: Int { count { $0.filter == .training } }
    public var runs: Int { count { $0.filter == .run } }
    public var gym: Int { count { $0.filter == .gym } }
    public var other: Int { count { $0.filter == .other } }

    /// Recorded sessions and runs; the other rows have no distance.
    public var meters: Double {
        items.reduce(0) { total, item in
            switch item {
            case .summary(let summary): total + summary.meters
            case .run(let run): total + (run.meters ?? 0)
            case .gym, .other: total
            }
        }
    }

    private func count(_ matching: (SessionListItem) -> Bool) -> Int { items.filter(matching).count }
}

extension SessionListItem {
    /// The chip that narrows the list to rows like this one.
    public var filter: SessionFilter {
        switch self {
        case .summary(let summary): summary.kind == .match ? .match : .training
        case .run: .run
        case .gym: .gym
        case .other: .other
        }
    }
}

public enum SessionListing {
    /// The rows by calendar month, months and rows in the order they came in.
    public static func months(_ items: [SessionListItem], calendar: Calendar = .current) -> [SessionMonth] {
        var months: [SessionMonth] = []
        var index: [Date: Int] = [:]
        for item in items {
            let start = calendar.dateInterval(of: .month, for: item.date)?.start ?? item.date
            if let found = index[start] {
                months[found].items.append(item)
            } else {
                index[start] = months.count
                months.append(SessionMonth(id: start, items: [item]))
            }
        }
        return months
    }

    /// All, then a chip for every type that has a record, each with its number of rows.
    public static func filters(summaries: [SessionSummary], runs: [GuidedRunRecord], gym: [GymSessionLog],
                               other: [OtherActivity] = []) -> [SessionFilterCount] {
        let all = items(summaries: summaries, runs: runs, gym: gym, other: other, filter: .all)
        let counts = Dictionary(grouping: all, by: \.filter).mapValues(\.count)
        return SessionFilter.allCases.compactMap { filter in
            let count = filter == .all ? all.count : counts[filter] ?? 0
            return filter == .all || count > 0 ? SessionFilterCount(filter: filter, count: count) : nil
        }
    }

    /// The activity log's done entries that have no row of their own: not a gym set (the gym diary lists it), not a workout a guided
    /// run record of the same day already shows, not the entry of a Health run (`healthRun`), not a running entry that
    /// another Health run without a workout of that day stands for. Everything else (a library workout logged by Done, a watch result without a track,
    /// a mobility set, swimming, cycling) is one row. Newest first.
    public static func otherActivities(log: [ActivityLogEntry], runs: [GuidedRunRecord], calendar: Calendar = .current) -> [OtherActivity] {
        var seen: [String: Int] = [:]
        var result: [OtherActivity] = []
        let counted = Set(log.compactMap(\.healthRun))
        var unclaimed = runs.filter { $0.isFromHealth && $0.workout == nil && !counted.contains($0.id) }
        for entry in log where entry.done && entry.gym == nil {
            if let run = entry.healthRun, runs.contains(where: { $0.id == run }) { continue }
            if runs.contains(where: { $0.records(entry, calendar: calendar) }) { continue }
            let activity = OtherActivity(id: UUID(), entry: entry)
            if activity.family == .running,
               let index = unclaimed.firstIndex(where: { calendar.isDate($0.start, inSameDayAs: entry.day) }) {
                unclaimed.remove(at: index)
                continue
            }
            let key = [String(entry.day.timeIntervalSince1970), entry.kind.rawValue, entry.workout?.rawValue ?? "",
                       entry.mobility.map { "\($0.set)-\($0.length)" } ?? "", String(entry.minutes ?? -1),
                       String(entry.effort ?? -1)].joined(separator: "|")
            let n = seen[key, default: 0]
            seen[key] = n + 1
            result.append(OtherActivity(id: stableID("\(key)|\(n)"), entry: entry))
        }
        return result.sorted { $0.entry.day > $1.entry.day }
    }

    /// Two FNV-1a runs over the text, as the 16 bytes of an id.
    static func stableID(_ text: String) -> UUID {
        func fnv(_ seed: UInt64) -> UInt64 { text.utf8.reduce(seed) { ($0 ^ UInt64($1)) &* 0x100000001b3 } }
        let a = fnv(0xcbf29ce484222325), b = fnv(0x84222325cbf29ce4)
        let bytes = (0..<8).map { UInt8(truncatingIfNeeded: a >> (8 * UInt64($0))) } + (0..<8).map { UInt8(truncatingIfNeeded: b >> (8 * UInt64($0))) }
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7], bytes[8], bytes[9],
                           bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }

    /// Newest first. The summaries keep the order they came in; a run or a gym session goes in by its date.
    public static func items(summaries: [SessionSummary], runs: [GuidedRunRecord], gym: [GymSessionLog],
                             other: [OtherActivity] = [], filter: SessionFilter) -> [SessionListItem] {
        var items: [SessionListItem] = []
        switch filter {
        case .all: items = summaries.map(SessionListItem.summary) + runs.map(SessionListItem.run) + gym.map(SessionListItem.gym)
            + other.map(SessionListItem.other)
        case .match: items = summaries.filter { $0.kind == .match }.map(SessionListItem.summary)
        case .training: items = summaries.filter { $0.kind == .training }.map(SessionListItem.summary)
        case .run: items = runs.map(SessionListItem.run)
        case .gym: items = gym.map(SessionListItem.gym)
        case .other: items = other.map(SessionListItem.other)
        }
        guard items.contains(where: { if case .summary = $0 { false } else { true } }) else { return items }
        return items.enumerated().sorted { a, b in
            a.element.date != b.element.date ? a.element.date > b.element.date : a.offset < b.offset
        }.map(\.element)
    }
}
