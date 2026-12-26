import Foundation

/// The sprints on the time axis of their session: the periods side by side with a gap, a bar as high as the sprint was fast.
public struct SprintTimeline: Sendable, Equatable {
    public struct Mark: Sendable, Equatable, Identifiable {
        /// The sprint's place in the list it came from.
        public var id: Int
        /// Where it started on the axis, 0...1.
        public var position: Double
        /// 0...1 of the tallest bar.
        public var height: Double
        public var sprint: SprintDetail
    }

    public struct Period: Sendable, Equatable {
        /// The period's number in the record.
        public var index: Int
        public var start: Double
        public var end: Double
    }

    public var periods: [Period]
    public var marks: [Mark]
    /// The `id` of the fastest sprint.
    public var fastest: Int?

    /// The share of the axis between two periods.
    public static let gap = 0.05
    /// The axis of speed starts this share below the slowest sprint, so the differences show.
    static let floorShare = 0.9

    public init(sprints: [SprintDetail], intervals: [ActiveInterval], activeSeconds: Double) {
        let numbers = Set(intervals.map(\.period)).sorted()
        // A record without intervals is one period from its start.
        let played = intervals.isEmpty
            ? [ActiveInterval(period: 0, start: 0, end: max(activeSeconds, sprints.map(\.start).max() ?? 0, 1))]
            : intervals.sorted { $0.start < $1.start }
        let order = intervals.isEmpty ? [0] : numbers
        let seconds = order.map { number in played.filter { $0.period == number }.reduce(0) { $0 + $1.duration } }
        let total = max(seconds.reduce(0, +), 1)
        let usable = 1 - Self.gap * Double(order.count - 1)
        var starts: [Double] = [], periods: [Period] = []
        var x = 0.0
        for (place, number) in order.enumerated() {
            let width = seconds[place] / total * usable
            starts.append(x)
            periods.append(Period(index: number, start: x, end: x + width))
            x += width + Self.gap
        }
        self.periods = periods

        let top = sprints.map(\.topSpeed).max() ?? 0
        let floor = (sprints.map(\.topSpeed).min() ?? 0) * Self.floorShare
        marks = sprints.enumerated().map { id, sprint in
            var before = 0.0, place = 0
            for interval in played {
                guard interval.end < sprint.start else { break }
                place = order.firstIndex(of: interval.period) ?? place
            }
            if let holding = played.first(where: { $0.contains(sprint.start) }) {
                place = order.firstIndex(of: holding.period) ?? place
                before = played.filter { $0.period == holding.period && $0.end < sprint.start && $0.start < holding.start }
                    .reduce(0) { $0 + $1.duration } + sprint.start - holding.start
            } else {
                before = seconds[place]
            }
            let position = starts[place] + min(before, seconds[place]) / total * usable
            return Mark(id: id, position: position, height: top > floor ? (sprint.topSpeed - floor) / (top - floor) : 1,
                        sprint: sprint)
        }
        fastest = marks.max { $0.sprint.topSpeed < $1.sprint.topSpeed }?.id
    }

    /// The sprint nearest to a place on the axis, for a tap between the thin bars.
    public func nearest(to position: Double) -> Int? {
        marks.min { abs($0.position - position) < abs($1.position - position) }?.id
    }
}
