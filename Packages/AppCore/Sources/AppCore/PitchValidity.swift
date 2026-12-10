import Foundation

public extension PitchCalibration {
    /// Why four corners cannot be a pitch outline the analysis can use.
    enum Problem: Sendable, Equatable {
        /// The corners cross (two swapped) or one lies inside the others: the outline is not a convex four-sided shape.
        case crossed
        /// Three corners are nearly in line, or two sit on the same spot.
        case degenerate
        /// Shorter or narrower than `PitchFinder`'s ranges (a pitch is not that small).
        case tooSmall
        /// Longer or wider than `PitchFinder`'s ranges.
        case tooLarge
    }

    /// `nil` when the outline can be saved: convex, with every corner clearly turning, in a football size, and with a
    /// homography (what `PitchProjector` needs). A design choice, not a rule from the research: it keeps a slip of the
    /// finger from silently replacing the track-based estimate with a twisted outline.
    var problem: Problem? {
        guard corners.count == 4 else { return .degenerate }
        let projection = LocalProjection(origin: corners[0])
        let points = corners.map { projection.meters($0) }
        var sign = 0.0
        for i in 0..<4 {
            let a = points[i], b = points[(i + 1) % 4], c = points[(i + 2) % 4]
            let ab = (x: b.x - a.x, y: b.y - a.y), bc = (x: c.x - b.x, y: c.y - b.y)
            let lengths = hypot(ab.x, ab.y) * hypot(bc.x, bc.y)
            guard lengths > 1e-9 else { return .degenerate }
            let cross = ab.x * bc.y - ab.y * bc.x
            if abs(cross) / lengths < 0.2 { return .degenerate }
            if sign == 0 { sign = cross > 0 ? 1 : -1 } else if cross * sign < 0 { return .crossed }
        }
        let size = self.size
        if size.length < PitchFinder.lengthRange.lowerBound || size.width < PitchFinder.widthRange.lowerBound { return .tooSmall }
        if size.length > PitchFinder.lengthRange.upperBound || size.width > PitchFinder.widthRange.upperBound { return .tooLarge }
        return PitchProjector(calibration: self) == nil ? .degenerate : nil
    }
}
