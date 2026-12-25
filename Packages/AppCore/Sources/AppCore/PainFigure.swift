import Foundation

/// The body drawn in the pain log's "where" question: the spot of each region on a figure 140 wide and 310 high, seen from
/// the front and from behind. It only picks the place, like the list under it; it says nothing about the pain.
public enum PainFigure {
    public static let width = 140.0
    public static let height = 310.0
    /// A tap this far outside a spot still counts for it (our choice: a finger is wider than the ankle).
    public static let reach = 14.0

    public enum Side: String, CaseIterable, Sendable {
        case front, back
    }

    /// An ellipse on the figure. A spot off the middle line is drawn on both sides of the body: the log keeps no side.
    public struct Spot: Sendable, Equatable {
        public var region: BodyRegion
        public var x: Double
        public var y: Double
        public var radiusX: Double
        public var radiusY: Double
    }

    public static func spots(_ side: Side) -> [Spot] {
        let half: [Spot]
        switch side {
        case .front:
            half = [Spot(region: .hip, x: 44, y: 130, radiusX: 9, radiusY: 11),
                    Spot(region: .groin, x: 62, y: 152, radiusX: 7, radiusY: 9),
                    Spot(region: .knee, x: 54, y: 212, radiusX: 12, radiusY: 14),
                    Spot(region: .ankle, x: 52, y: 283, radiusX: 11, radiusY: 11)]
        case .back:
            half = [Spot(region: .hamstring, x: 55, y: 178, radiusX: 11, radiusY: 23),
                    Spot(region: .calf, x: 53, y: 245, radiusX: 11, radiusY: 23)]
        }
        let both = half + half.map { Spot(region: $0.region, x: width - $0.x, y: $0.y, radiusX: $0.radiusX, radiusY: $0.radiusY) }
        return side == .back ? both + [Spot(region: .lowerBack, x: width / 2, y: 112, radiusX: 22, radiusY: 13)] : both
    }

    /// The region at a tap in the figure's own units; the nearest spot in reach, `nil` away from all of them.
    public static func region(x: Double, y: Double, side: Side) -> BodyRegion? {
        func gap(_ spot: Spot) -> Double {
            let dx = x - spot.x, dy = y - spot.y
            let distance = (dx * dx + dy * dy).squareRoot()
            guard distance > 0 else { return -min(spot.radiusX, spot.radiusY) }
            // How far the ellipse's edge is from its centre in the tap's direction.
            let edge = distance / ((dx / spot.radiusX) * (dx / spot.radiusX) + (dy / spot.radiusY) * (dy / spot.radiusY)).squareRoot()
            return distance - edge
        }
        return spots(side).map { ($0.region, gap($0)) }.filter { $0.1 <= reach }.min { $0.1 < $1.1 }?.0
    }

    public static func side(of region: BodyRegion) -> Side? {
        Side.allCases.first { side in spots(side).contains { $0.region == region } }
    }
}
