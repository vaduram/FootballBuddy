/// Turns GPS fixes, fed in time order, into segments, applying `TrackFilter`.
/// Shared by the post-session analysis and the live recorder on the watch.
public struct TrackSegmenter: Sendable {
    public let filter: TrackFilter
    private var last: LocationSample?

    public init(filter: TrackFilter = TrackFilter()) {
        self.filter = filter
    }

    /// The segment this fix closes, or `nil` when the fix is dropped or starts a new track.
    public mutating func add(_ sample: LocationSample) -> TrackSegment? {
        if let accuracy = sample.horizontalAccuracy, accuracy < 0 || accuracy > filter.maxHorizontalAccuracy {
            return nil
        }
        guard let previous = last else {
            last = sample
            return nil
        }
        let dt = sample.time - previous.time
        guard dt > 0 else { return nil }
        if dt > filter.maxGap {
            last = sample
            return nil
        }
        let meters = Geo.distanceMeters(previous.coordinate, sample.coordinate)
        if meters / dt > filter.maxPlausibleSpeed {
            return nil
        }
        last = sample
        let accuracy = previous.horizontalAccuracy.flatMap { a in sample.horizontalAccuracy.map { max(a, $0) } }
        return TrackSegment(start: previous.time, end: sample.time, meters: meters, accuracy: accuracy)
    }

    /// Forget the last fix, so the next one starts a new track (after a pause).
    public mutating func reset() {
        last = nil
    }
}
