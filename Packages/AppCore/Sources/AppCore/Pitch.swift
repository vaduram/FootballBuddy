import Foundation

/// A pitch outline from four corners: found on OpenStreetMap, estimated from the track, marked on
/// the watch or placed by hand on the map. Corners go around the pitch in order: A, B, C, D.
public struct PitchCalibration: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var corners: [GeoCoordinate]
    public var source: PitchSource
    /// The OpenStreetMap way or relation the outline came from, so the same ground is saved once.
    public var osmID: Int64?
    /// When the outline was last saved or confirmed; `nil` for pitches saved before it existed.
    public var savedAt: Date?
    /// Pitches merged into this one: sessions that still point to them use this pitch.
    public var mergedIDs: [UUID]?
    /// The OpenStreetMap ways or relations of pitches merged into this one, so the map does not bring them back.
    public var mergedOSMIDs: [Int64]?
    /// The app chose the name (from OpenStreetMap, the address or a number); the player has not renamed it.
    public var namedAutomatically: Bool?
    /// The player's answer to "Do you know where the nearest AED is at this pitch?"; `nil` until answered. Stays on the device.
    public var aedAnswer: AEDAnswer?
    /// The player's own note about the AED ("in the clubhouse, the groundsman has the key"). Never looked up, never sent anywhere.
    public var aedNote: String?

    public init(id: UUID = UUID(), name: String, corners: [GeoCoordinate], source: PitchSource = .watch, osmID: Int64? = nil,
                savedAt: Date? = nil, namedAutomatically: Bool? = nil) {
        precondition(corners.count == 4, "A pitch needs four corners")
        self.id = id
        self.name = name
        self.corners = corners
        self.source = source
        self.osmID = osmID
        self.savedAt = savedAt
        self.namedAutomatically = namedAutomatically
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, corners, source, osmID, savedAt, mergedIDs, mergedOSMIDs, namedAutomatically, aedAnswer, aedNote
    }

    /// Pitches saved before `source` existed were marked on the watch.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        corners = try c.decode([GeoCoordinate].self, forKey: .corners)
        source = (try? c.decodeIfPresent(PitchSource.self, forKey: .source)) ?? .watch
        osmID = try c.decodeIfPresent(Int64.self, forKey: .osmID)
        savedAt = try c.decodeIfPresent(Date.self, forKey: .savedAt)
        mergedIDs = try c.decodeIfPresent([UUID].self, forKey: .mergedIDs)
        mergedOSMIDs = try c.decodeIfPresent([Int64].self, forKey: .mergedOSMIDs)
        namedAutomatically = try c.decodeIfPresent(Bool.self, forKey: .namedAutomatically)
        aedAnswer = try? c.decodeIfPresent(AEDAnswer.self, forKey: .aedAnswer)
        aedNote = try? c.decodeIfPresent(String.self, forKey: .aedNote)
    }

    /// The note without surrounding blanks; `nil` when it is empty.
    public var trimmedAEDNote: String? {
        let text = aedNote?.trimmingCharacters(in: .whitespacesAndNewlines)
        return text?.isEmpty == false ? text : nil
    }

    /// Sets the answer and the note; an empty note is dropped.
    public mutating func setAED(answer: AEDAnswer?, note: String?) {
        aedAnswer = answer
        let text = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        aedNote = text?.isEmpty == false ? text : nil
    }

    /// This pitch, or one merged into it.
    public func answers(to id: UUID) -> Bool {
        self.id == id || mergedIDs?.contains(id) == true
    }

    /// The OpenStreetMap way or relation is this pitch's, or one merged into it.
    public func answers(toOSM osmID: Int64) -> Bool {
        self.osmID == osmID || mergedOSMIDs?.contains(osmID) == true
    }

    /// The centre of the four corners.
    public var center: GeoCoordinate {
        GeoCoordinate(latitude: corners.map(\.latitude).reduce(0, +) / 4,
                      longitude: corners.map(\.longitude).reduce(0, +) / 4)
    }

    /// Length and width in meters, averaged over opposite sides.
    public var size: (length: Double, width: Double) {
        let ab = Geo.distanceMeters(corners[0], corners[1])
        let bc = Geo.distanceMeters(corners[1], corners[2])
        let cd = Geo.distanceMeters(corners[2], corners[3])
        let da = Geo.distanceMeters(corners[3], corners[0])
        let first = (ab + cd) / 2
        let second = (bc + da) / 2
        return (max(first, second), min(first, second))
    }
}

public enum AEDAnswer: String, Codable, Sendable {
    case known
    case notKnown
}

/// Flat east/north meters around an origin; accurate enough at pitch scale.
public struct LocalProjection: Sendable {
    public let origin: GeoCoordinate
    private let metersPerDegreeLatitude: Double
    private let metersPerDegreeLongitude: Double

    public init(origin: GeoCoordinate) {
        self.origin = origin
        metersPerDegreeLatitude = Geo.earthRadiusMeters * .pi / 180
        metersPerDegreeLongitude = metersPerDegreeLatitude * cos(origin.latitude * .pi / 180)
    }

    public func meters(_ coordinate: GeoCoordinate) -> (x: Double, y: Double) {
        ((coordinate.longitude - origin.longitude) * metersPerDegreeLongitude,
         (coordinate.latitude - origin.latitude) * metersPerDegreeLatitude)
    }

    public func coordinate(x: Double, y: Double) -> GeoCoordinate {
        GeoCoordinate(latitude: origin.latitude + y / metersPerDegreeLatitude,
                      longitude: origin.longitude + x / metersPerDegreeLongitude)
    }
}

/// Projective map of the plane, used to turn a pitch quadrilateral into the unit square.
public struct Homography: Sendable {
    private let m: [Double]

    /// Maps `source[i]` to `target[i]` for four point pairs; `nil` when the points are degenerate.
    public init?(from source: [(Double, Double)], to target: [(Double, Double)]) {
        guard source.count == 4, target.count == 4 else { return nil }
        var rows: [[Double]] = []
        for ((x, y), (u, v)) in zip(source, target) {
            rows.append([x, y, 1, 0, 0, 0, -u * x, -u * y, u])
            rows.append([0, 0, 0, x, y, 1, -v * x, -v * y, v])
        }
        guard let h = Self.solve(rows) else { return nil }
        m = h + [1]
    }

    public func apply(_ x: Double, _ y: Double) -> (Double, Double) {
        let w = m[6] * x + m[7] * y + m[8]
        return ((m[0] * x + m[1] * y + m[2]) / w, (m[3] * x + m[4] * y + m[5]) / w)
    }

    /// Gaussian elimination with partial pivoting on an n × (n + 1) augmented matrix.
    private static func solve(_ input: [[Double]]) -> [Double]? {
        var a = input
        let n = a.count
        for col in 0..<n {
            guard let pivot = (col..<n).max(by: { abs(a[$0][col]) < abs(a[$1][col]) }),
                  abs(a[pivot][col]) > 1e-12 else { return nil }
            a.swapAt(col, pivot)
            for row in 0..<n where row != col {
                let factor = a[row][col] / a[col][col]
                if factor != 0 {
                    for k in col...n {
                        a[row][k] -= factor * a[col][k]
                    }
                }
            }
        }
        return (0..<n).map { a[$0][n] / a[$0][$0] }
    }
}

/// Maps coordinates onto the pitch: u along the length (0 own goal line, 1 the other), v across
/// the width from the left touchline to the right one as seen attacking towards u = 1; both 0...1
/// inside the pitch.
public struct PitchProjector: Sendable {
    private let projection: LocalProjection
    private let homography: Homography
    /// Whether the corners run so that the raw width coordinate grows to the left of a player
    /// facing increasing u (outlines come clockwise or anticlockwise); `project` turns it round.
    let widthRunsLeft: Bool
    /// The pitch's length (along u) and width (along v) in metres: the means of the opposite sides of the outline.
    public let lengthMeters: Double
    public let widthMeters: Double

    public init?(calibration: PitchCalibration) {
        var corners = calibration.corners
        // Make A→B a touchline so u runs along the length.
        if Geo.distanceMeters(corners[0], corners[1]) < Geo.distanceMeters(corners[1], corners[2]) {
            corners = [corners[1], corners[2], corners[3], corners[0]]
        }
        let projection = LocalProjection(origin: corners[0])
        let source = corners.map { projection.meters($0) }
        guard let homography = Homography(
            from: source.map { ($0.x, $0.y) },
            to: [(0, 0), (1, 0), (1, 1), (0, 1)]
        ) else { return nil }
        self.projection = projection
        self.homography = homography
        // x east, y north: D lies left of A→B when A→B then A→D turns anticlockwise.
        let ab = (source[1].x - source[0].x, source[1].y - source[0].y)
        let ad = (source[3].x - source[0].x, source[3].y - source[0].y)
        widthRunsLeft = ab.0 * ad.1 - ab.1 * ad.0 > 0
        lengthMeters = (Geo.distanceMeters(corners[0], corners[1]) + Geo.distanceMeters(corners[2], corners[3])) / 2
        widthMeters = (Geo.distanceMeters(corners[1], corners[2]) + Geo.distanceMeters(corners[3], corners[0])) / 2
    }

    /// Without a calibrated pitch: the rectangle around the track, aligned with its main direction.
    public init?(fitting samples: [LocationSample]) {
        guard let corners = PitchFinder.estimatedCorners(from: samples),
              let projector = PitchProjector(calibration: PitchCalibration(name: "", corners: corners, source: .estimated))
        else { return nil }
        self = projector
    }

    public func project(_ coordinate: GeoCoordinate) -> (u: Double, v: Double) {
        let p = projection.meters(coordinate)
        let (u, v) = homography.apply(p.x, p.y)
        return (u, widthRunsLeft ? 1 - v : v)
    }
}

/// How many cells a heat map has: the cell side is as close to `cellMeters` as divides the pitch evenly. The 5 m is our
/// choice (research Dec 2026, note 25, simulation, not a published result): a watch's position error is about 1.5-3 m
/// under open sky and much more beside buildings, so a finer cell shows noise as detail. The limits keep a tiny or a huge
/// outline readable; a 105 x 68 m pitch stays 21 x 14.
public struct HeatmapGrid: Sendable, Equatable {
    public static let cellMeters = 5.0
    public static let minimumColumns = 3
    public static let minimumRows = 2
    public static let maximumColumns = 24
    public static let maximumRows = 18

    public let columns: Int
    public let rows: Int

    public init(length: Double, width: Double) {
        columns = Self.count(length, minimum: Self.minimumColumns, maximum: Self.maximumColumns)
        rows = Self.count(width, minimum: Self.minimumRows, maximum: Self.maximumRows)
    }

    public init(projector: PitchProjector) {
        self.init(length: projector.lengthMeters, width: projector.widthMeters)
    }

    private static func count(_ meters: Double, minimum: Int, maximum: Int) -> Int {
        guard meters.isFinite else { return minimum }
        return min(maximum, max(minimum, Int((meters / cellMeters).rounded())))
    }
}

/// Time spent per pitch cell, normalized so the busiest cell is 1.
public struct Heatmap: Sendable, Equatable {
    public let columns: Int
    public let rows: Int
    /// Row-major, `rows × columns`, 0...1.
    public let values: [Double]

    public init(columns: Int, rows: Int, values: [Double]) {
        precondition(values.count == columns * rows)
        self.columns = columns
        self.rows = rows
        self.values = values
    }

    public func value(column: Int, row: Int) -> Double {
        values[row * columns + column]
    }

    /// What the brightest cell means in absolute terms: its share of all the time on the pitch, 0...1. The values are the
    /// cells divided by the busiest one, so that cell's share is one over their sum. `nil` for an empty map.
    public var peakShare: Double? {
        let total = values.reduce(0, +)
        return total > 0 ? 1 / total : nil
    }

    /// `mirrored` tells for a sample time whether to flip the pitch (teams change ends at half-time),
    /// so attacking always points the same way. Without `columns` and `rows` the grid follows the pitch's size in
    /// metres (`HeatmapGrid`).
    public static func build(
        samples: [LocationSample],
        projector: PitchProjector,
        columns: Int? = nil,
        rows: Int? = nil,
        maxWeight: Double = 5,
        mirrored: (Double) -> Bool = { _ in false }
    ) -> Heatmap {
        let grid = HeatmapGrid(projector: projector)
        let columns = columns ?? grid.columns
        let rows = rows ?? grid.rows
        var cells = Array(repeating: 0.0, count: columns * rows)
        let sorted = samples.sorted { $0.time < $1.time }
        for (index, sample) in sorted.enumerated() {
            let weight = index + 1 < sorted.count ? min(maxWeight, sorted[index + 1].time - sample.time) : 1
            guard weight > 0 else { continue }
            var (u, v) = projector.project(sample.coordinate)
            if mirrored(sample.time) {
                u = 1 - u
                v = 1 - v
            }
            guard u >= 0, u <= 1, v >= 0, v <= 1 else { continue }
            let column = min(columns - 1, Int(u * Double(columns)))
            let row = min(rows - 1, Int(v * Double(rows)))
            cells[row * columns + column] += weight
        }
        let peak = cells.max() ?? 0
        return Heatmap(columns: columns, rows: rows, values: peak > 0 ? cells.map { $0 / peak } : cells)
    }
}
