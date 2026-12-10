import Foundation

public extension SessionRecord {
    /// Whether a point at `time` is drawn turned round on the pitch: in a match the teams swap ends at the half,
    /// and the player may have flipped the direction for the session. The heatmap and the sprint arrows share it.
    func isPitchMirrored(at time: Double) -> Bool {
        (kind == .match && (period(at: time) ?? 0) % 2 == 1) != (details.attackingDirectionFlipped == true)
    }
}

/// The longest sprints as lines on the pitch, in the same orientation as the heatmap.
public enum SprintRoutes {
    public struct Route: Sendable, Equatable {
        public var from: (u: Double, v: Double)
        public var to: (u: Double, v: Double)

        public static func == (a: Route, b: Route) -> Bool { a.from == b.from && a.to == b.to }
    }

    public static func longest(_ sprints: [SprintEvent], in record: SessionRecord, projector: PitchProjector,
                               limit: Int = 10) -> [Route] {
        sprints.sorted { $0.meters > $1.meters }.prefix(limit).compactMap { sprint in
            guard let a = record.locations.first(where: { $0.time >= sprint.start }),
                  let b = record.locations.last(where: { $0.time <= sprint.end }) else { return nil }
            var from = projector.project(a.coordinate)
            var to = projector.project(b.coordinate)
            if record.isPitchMirrored(at: sprint.start) {
                from = (1 - from.u, 1 - from.v)
                to = (1 - to.u, 1 - to.v)
            }
            return Route(from: from, to: to)
        }
    }
}
