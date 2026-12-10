import Foundation

/// The sprint count shown live on the watch. It runs the analysis's own rules (`MovementAnalyzer`: spike
/// removal, accuracy and speed-jump gates, at least two segments, minimum duration) over the fixes of the
/// open interval, one fix behind so the next fix can still reject a jumped one.
struct LiveSprintCounter: Sendable {
    private static let settledSegments = 3

    private let rule: SprintRule
    private let filter: TrackFilter
    private var fixes: [LocationSample] = []
    private var settled = 0
    private var open = 0

    init(rule: SprintRule, filter: TrackFilter) {
        self.rule = rule
        self.filter = filter
    }

    var count: Int { settled + open }

    mutating func add(_ fix: LocationSample) {
        fixes.append(fix)
        recount()
    }

    /// The open interval ends; the next fix starts a new track.
    mutating func endInterval() {
        recount(holdingLastFix: false)
        settled += open
        open = 0
        fixes = []
    }

    private mutating func recount(holdingLastFix: Bool = true) {
        let segments = MovementAnalyzer.segments(holdingLastFix ? Array(fixes.dropLast()) : fixes, filter: filter)
        let sprints = MovementAnalyzer.summarize(segments, sprint: rule).sprints.count
        open = sprints
        // Slow segments at the end close every sprint before them; only the fixes they stand on stay.
        let tail = segments.suffix(Self.settledSegments)
        if tail.count == Self.settledSegments, tail.allSatisfy({ $0.speed * 3.6 < rule.thresholdKmh }) {
            settled += sprints
            open = 0
            fixes = Array(fixes.suffix(Self.settledSegments + 2))
        }
    }
}
