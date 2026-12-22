import Foundation

/// The distance of a live GPS track, added up fix by fix with the filtering of `MovementAnalyzer.segments` (bad accuracy,
/// a fix that jumps out and back, a gap that splits the track), so the watch's running total agrees with the whole-track
/// number the recording gives afterwards. The spike test needs the fix after, so the newest fix counts one fix later
/// (about a second at 1 Hz).
public struct RunDistanceTracker: Sendable {
    public private(set) var meters = 0.0
    private let filter: TrackFilter
    private var segmenter: TrackSegmenter
    /// The usable fix before `candidate`, as it was received (a dropped fix still counts as a neighbour, as in the batch filter).
    private var before: LocationSample?
    /// The newest usable fix, not added yet; the first fix of a track is added at once.
    private var candidate: LocationSample?

    public init(filter: TrackFilter = TrackFilter()) {
        self.filter = filter
        segmenter = TrackSegmenter(filter: filter)
    }

    /// Fixes arrive in time order.
    public mutating func add(_ fix: LocationSample) {
        if let accuracy = fix.horizontalAccuracy, accuracy < 0 || accuracy > filter.maxHorizontalAccuracy { return }
        guard let middle = candidate else {
            candidate = fix
            take(fix)
            return
        }
        guard let first = before else {
            before = middle
            candidate = fix
            return
        }
        if MovementAnalyzer.withoutSpikes([first, middle, fix], filter: filter).count == 3 { take(middle) }
        before = middle
        candidate = fix
    }

    private mutating func take(_ fix: LocationSample) {
        if let segment = segmenter.add(fix) { meters += segment.meters }
    }
}

public enum RunDistanceFormat {
    /// "2,34 km": kilometres with two decimals, a decimal comma in the languages that write one.
    public static func text(meters: Double, language: AppLanguage = .current) -> String {
        "\(Format.number(max(0, meters) / 1000, digits: 2, language: language)) km"
    }
}
