import Foundation

/// The rectangle closest, in the least-squares sense, to four corners given in order around a pitch.
/// Five parameters (centre, direction, length, width) against eight coordinates, so what the four
/// corners cannot agree on stays in `residualMeters` instead of turning into a skewed pitch.
///
/// Corner i of the result is the counterpart of corner i of the input, in either walking direction.
/// A fit cannot tell a shape error from an offset all four corners share: that offset moves the
/// rectangle and changes neither its size nor its direction. Design choice, not a measured result
/// (research Dec 2026, note 25: "můj odhad").
public struct PitchFit: Sendable, Equatable {
    public let corners: [GeoCoordinate]
    /// Root mean square distance between a marked corner and its fitted corner, in metres.
    public let residualMeters: Double
    public let lengthMeters: Double
    public let widthMeters: Double

    /// A fitted side this short, in metres, is no rectangle: the corners were marked crosswise or on a line.
    static let minimumSide = 0.01

    /// `nil` unless there are four finite corners that span a rectangle.
    public static func rectangle(through corners: [GeoCoordinate]) -> PitchFit? {
        guard corners.count == 4,
              corners.allSatisfy({ $0.latitude.isFinite && $0.longitude.isFinite }) else { return nil }
        let origin = GeoCoordinate(latitude: corners.map(\.latitude).reduce(0, +) / 4,
                                   longitude: corners.map(\.longitude).reduce(0, +) / 4)
        let projection = LocalProjection(origin: origin)
        let points = corners.map { projection.meters($0) }
        guard let fit = PitchGeometry.fitRectangle(points.map { PitchGeometry.Point(x: $0.x, y: $0.y) }) else { return nil }
        return PitchFit(corners: fit.corners.map { projection.coordinate(x: $0.x, y: $0.y) },
                        residualMeters: fit.residual,
                        lengthMeters: max(fit.halfAlong, fit.halfAcross) * 2,
                        widthMeters: min(fit.halfAlong, fit.halfAcross) * 2)
    }
}

extension PitchGeometry {
    /// The least-squares rectangle through four points in order. With the centroid as centre and the signs
    /// (-,-), (+,-), (+,+), (-,+) for the four corners, a direction θ (u = (cos θ, sin θ), v = (-sin θ, cos θ))
    /// gives the half sides a = mean of s·(q·u) and b = mean of s·(q·v), q the centred points, and a residual sum
    /// of squares of Σ|q|² − 4(a² + b²). So the best θ maximises a² + b², which is a cosine of 2θ: with X, Y the
    /// sign-weighted sums of q as complex numbers, 2θ = arg(X² − Y²). A negative b (or a) is a rectangle walked
    /// the other way round.
    static func fitRectangle(_ points: [Point]) -> (corners: [Point], residual: Double, halfAlong: Double, halfAcross: Double)? {
        guard points.count == 4, points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) else { return nil }
        let cx = points.map(\.x).reduce(0, +) / 4, cy = points.map(\.y).reduce(0, +) / 4
        let q = points.map { (x: $0.x - cx, y: $0.y - cy) }
        let xs = [-1.0, 1, 1, -1], ys = [-1.0, -1, 1, 1]
        var X = (x: 0.0, y: 0.0), Y = (x: 0.0, y: 0.0)
        for i in 0..<4 {
            X.x += xs[i] * q[i].x
            X.y += xs[i] * q[i].y
            Y.x += ys[i] * q[i].x
            Y.y += ys[i] * q[i].y
        }
        let wx = X.x * X.x - X.y * X.y - (Y.x * Y.x - Y.y * Y.y)
        let wy = 2 * X.x * X.y - 2 * Y.x * Y.y
        let theta = atan2(wy, wx) / 2
        let (c, s) = (cos(theta), sin(theta))
        let a = (X.x * c + X.y * s) / 4
        let b = (-Y.x * s + Y.y * c) / 4
        guard a.isFinite, b.isFinite, abs(a) * 2 > PitchFit.minimumSide, abs(b) * 2 > PitchFit.minimumSide else { return nil }
        let fitted = (0..<4).map { i -> Point in
            let u = xs[i] * a, v = ys[i] * b
            return Point(x: cx + u * c - v * s, y: cy + u * s + v * c)
        }
        let squares = (0..<4).map { i in
            (fitted[i].x - points[i].x) * (fitted[i].x - points[i].x) + (fitted[i].y - points[i].y) * (fitted[i].y - points[i].y)
        }
        return (fitted, (squares.reduce(0, +) / 4).squareRoot(), abs(a), abs(b))
    }
}
