public struct ZoneBand: Sendable, Hashable, Codable {
    public static let highSpeedID = "hsr"
    public static let sprintID = "sprint"

    public var id: String
    public var title: String
    /// Inclusive lower bound, in the unit of the scale.
    public var lowerBound: Double

    public init(id: String, title: String, lowerBound: Double) {
        self.id = id
        self.title = title
        self.lowerBound = lowerBound
    }
}

/// Ordered bands; a value belongs to the last band whose lower bound it reaches.
public struct ZoneScale: Sendable, Hashable, Codable {
    public let bands: [ZoneBand]

    public init(bands: [ZoneBand]) {
        precondition(!bands.isEmpty, "A zone scale needs at least one band")
        precondition(zip(bands, bands.dropFirst()).allSatisfy { $0.lowerBound < $1.lowerBound },
                     "Zone bands must be sorted by strictly increasing lower bound")
        self.bands = bands
    }

    /// `nil` when the value is below the first band.
    public func bandIndex(for value: Double) -> Int? {
        bands.lastIndex { value >= $0.lowerBound }
    }
}

extension ZoneScale {
    /// Absolute speed bands in km/h used by most football GPS providers.
    /// They come from elite men's football; amateurs reach them less often.
    public static let footballSpeedKmh = ZoneScale(bands: [
        ZoneBand(id: "walk", title: L10n.s.zoneWalk, lowerBound: 0),
        ZoneBand(id: "jog", title: L10n.s.zoneJog, lowerBound: SpeedThresholds.jogKmh),
        ZoneBand(id: "run", title: L10n.s.zoneRun, lowerBound: SpeedThresholds.standardRunKmh),
        ZoneBand(id: ZoneBand.highSpeedID, title: L10n.s.zoneHighSpeedRun, lowerBound: SpeedThresholds.standardHighSpeedKmh),
        ZoneBand(id: ZoneBand.sprintID, title: L10n.s.zoneSprint, lowerBound: SpeedThresholds.standardSprintKmh),
    ])

    /// Five zones as a share of maximum heart rate, in bpm.
    public static func heartRate(maxHeartRate: Double) -> ZoneScale {
        let shares: [Double] = [0, 0.6, 0.7, 0.8, 0.9]
        return ZoneScale(bands: shares.enumerated().map { index, share in
            ZoneBand(id: "z\(index + 1)", title: L10n.s.heartRateZone(index + 1), lowerBound: share * maxHeartRate)
        })
    }
}
