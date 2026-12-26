import Foundation

/// What the distance-per-week bar chart draws: the weeks, the stacked parts of each bar with a gap between them
/// and the player's weekly average.
public struct WeeklyDistanceChartData: Sendable, Hashable {
    public enum Kind: Sendable, Hashable, CaseIterable {
        case training, match, run
    }

    /// One colour of one bar, from `low` to `high` on the kilometre axis. It is `km` tall; `low` includes the gaps under it.
    public struct Segment: Sendable, Hashable {
        public var week: Date
        public var kind: Kind
        public var km: Double
        public var low: Double
        public var high: Double
    }

    /// The gap between two colours as a share of the longest week (our choice, about 3 points on a 150 point chart).
    static let gapShare = 0.02

    public var weeks: [WeekTotal]
    public var segments: [Segment]
    /// Kilometres per week since the first recorded one; `nil` when it would read as 0.0.
    public var average: Double?
    /// The top of the kilometre axis, with room above the average for its label.
    public var top: Double

    public init(weeks all: [WeekTotal]) {
        // Weeks before the first recorded session are not part of the player's average or the chart.
        let recorded = Array(all.drop { $0.total == 0 })
        let mean = recorded.isEmpty ? 0 : recorded.reduce(0) { $0 + $1.total } / Double(recorded.count)
        let shown = recorded.count >= 4 ? recorded : Array(all.suffix(4))
        let gap = (shown.map(\.total).max() ?? 0) * Self.gapShare
        var segments: [Segment] = []
        var highest = 0.0
        for week in shown {
            var low = 0.0
            for (kind, km) in [(Kind.training, week.training), (.match, week.match), (.run, week.run)] where km > 0 {
                segments.append(Segment(week: week.start, kind: kind, km: km, low: low, high: low + km))
                highest = max(highest, low + km)
                low += km + gap
            }
        }
        weeks = shown
        self.segments = segments
        average = mean >= 0.05 ? mean : nil
        top = highest > 0 ? max(highest, mean) * 1.15 : 1
    }

    /// "20.3 km", the text on the average line.
    public func averageLabel(language: AppLanguage = .current) -> String? {
        average.map { Format.number($0, digits: 1, language: language) + " km" }
    }

    /// The kilometres of the rows the Sessions list shows under `filter`; `nil` for rows that have none.
    public static func weeks(_ weeks: [WeekTotal], shownBy filter: SessionFilter) -> [WeekTotal]? {
        if filter == .gym || filter == .other { return nil }
        return weeks.map { week in
            var shown = week
            if filter != .all && filter != .training { shown.training = 0 }
            if filter != .all && filter != .match { shown.match = 0 }
            if filter != .all && filter != .run { shown.run = 0 }
            return shown
        }
    }

    /// The week under a finger at `date`: the last one that had started by then.
    public func week(at date: Date) -> WeekTotal? {
        weeks.last { $0.start <= date } ?? weeks.first
    }
}
