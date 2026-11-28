/// GPS fix recorded during a session. `time` is seconds since the session start.
public struct LocationSample: Sendable, Hashable, Codable {
    public var time: Double
    public var coordinate: GeoCoordinate
    /// Meters; `nil` when the source does not report it.
    public var horizontalAccuracy: Double?

    public init(time: Double, coordinate: GeoCoordinate, horizontalAccuracy: Double? = nil) {
        self.time = time
        self.coordinate = coordinate
        self.horizontalAccuracy = horizontalAccuracy
    }
}

/// `time` is seconds since the session start.
public struct HeartRateSample: Sendable, Hashable, Codable {
    public var time: Double
    public var bpm: Double

    public init(time: Double, bpm: Double) {
        self.time = time
        self.bpm = bpm
    }
}
