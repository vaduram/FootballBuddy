/// GPS fix recorded during a session. `time` is seconds since the session start.
public struct LocationSample: Sendable, Hashable, Codable {
    public var time: Double
    public var coordinate: GeoCoordinate
    /// Meters; `nil` when the source does not report it.
    public var horizontalAccuracy: Double?
    /// The receiver's own speed in m/s (Doppler), as reported with the fix. Nothing reads it yet.
    public var speed: Double?
    /// m/s.
    public var speedAccuracy: Double?
    /// Direction of travel in degrees from true north.
    public var course: Double?
    /// Degrees.
    public var courseAccuracy: Double?

    public init(
        time: Double,
        coordinate: GeoCoordinate,
        horizontalAccuracy: Double? = nil,
        speed: Double? = nil,
        speedAccuracy: Double? = nil,
        course: Double? = nil,
        courseAccuracy: Double? = nil
    ) {
        self.time = time
        self.coordinate = coordinate
        self.horizontalAccuracy = horizontalAccuracy
        self.speed = speed
        self.speedAccuracy = speedAccuracy
        self.course = course
        self.courseAccuracy = courseAccuracy
    }

    /// A fix from the raw numbers of `CLLocation`, which reports an invalid value as a negative number.
    public init(
        time: Double,
        coordinate: GeoCoordinate,
        horizontalAccuracy: Double,
        receiverSpeed: Double,
        receiverSpeedAccuracy: Double,
        receiverCourse: Double,
        receiverCourseAccuracy: Double
    ) {
        self.init(
            time: time, coordinate: coordinate, horizontalAccuracy: horizontalAccuracy,
            speed: Self.receiverValue(receiverSpeed), speedAccuracy: Self.receiverValue(receiverSpeedAccuracy),
            course: Self.receiverValue(receiverCourse), courseAccuracy: Self.receiverValue(receiverCourseAccuracy)
        )
    }

    /// `nil` for a negative or non-finite reading; zero is a valid reading.
    public static func receiverValue(_ raw: Double) -> Double? {
        raw.isFinite && raw >= 0 ? raw : nil
    }

    var hasReceiverFields: Bool {
        speed != nil || speedAccuracy != nil || course != nil || courseAccuracy != nil
    }

    var withoutReceiverFields: LocationSample {
        LocationSample(time: time, coordinate: coordinate, horizontalAccuracy: horizontalAccuracy)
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
