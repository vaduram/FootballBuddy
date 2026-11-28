import Foundation

/// A pitch outline from four corners, marked on the watch or placed by hand.
/// Corners go around the pitch in order: A, B, C, D.
public struct PitchCalibration: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var corners: [GeoCoordinate]

    public init(id: UUID = UUID(), name: String, corners: [GeoCoordinate]) {
        precondition(corners.count == 4, "A pitch needs four corners")
        self.id = id
        self.name = name
        self.corners = corners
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

/// Maps coordinates onto the pitch: u along the length (0 own goal line, 1 the other),
/// v across the width, both 0...1 inside the pitch.
public struct PitchProjector: Sendable {
    private let projection: LocalProjection
    private let homography: Homography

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
    }

    /// Without a calibrated pitch: the rectangle around the track, aligned with its main direction.
    public init?(fitting samples: [LocationSample]) {
        guard let first = samples.first, samples.count >= 3 else { return nil }
        let projection = LocalProjection(origin: first.coordinate)
        let points = samples.map { projection.meters($0.coordinate) }
        let n = Double(points.count)
        let mx = points.reduce(0) { $0 + $1.x } / n
        let my = points.reduce(0) { $0 + $1.y } / n
        var sxx = 0.0, syy = 0.0, sxy = 0.0
        for p in points {
            sxx += (p.x - mx) * (p.x - mx)
            syy += (p.y - my) * (p.y - my)
            sxy += (p.x - mx) * (p.y - my)
        }
        let angle = 0.5 * atan2(2 * sxy, sxx - syy)
        let (c, s) = (cos(angle), sin(angle))
        let rotated = points.map { ((($0.x - mx) * c + ($0.y - my) * s), (-($0.x - mx) * s + ($0.y - my) * c)) }
        let us = rotated.map { $0.0 }
        let vs = rotated.map { $0.1 }
        guard let minU = us.min(), let maxU = us.max(), let minV = vs.min(), let maxV = vs.max(),
              maxU - minU > 1, maxV - minV > 1 else { return nil }
        let corners = [(minU, minV), (maxU, minV), (maxU, maxV), (minU, maxV)].map { u, v in
            (mx + u * c - v * s, my + u * s + v * c)
        }
        guard let homography = Homography(from: corners, to: [(0, 0), (1, 0), (1, 1), (0, 1)]) else { return nil }
        self.projection = projection
        self.homography = homography
    }

    public func project(_ coordinate: GeoCoordinate) -> (u: Double, v: Double) {
        let p = projection.meters(coordinate)
        let (u, v) = homography.apply(p.x, p.y)
        return (u, v)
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

    /// `mirrored` tells for a sample time whether to flip the pitch (teams change ends at half-time),
    /// so attacking always points the same way.
    public static func build(
        samples: [LocationSample],
        projector: PitchProjector,
        columns: Int = 21,
        rows: Int = 14,
        maxWeight: Double = 5,
        mirrored: (Double) -> Bool = { _ in false }
    ) -> Heatmap {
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
