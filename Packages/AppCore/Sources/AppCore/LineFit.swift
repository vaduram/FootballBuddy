/// Straight lines through measurements, for the fitness trends.
enum LineFit {
    struct Line: Sendable, Equatable {
        var intercept: Double
        var slope: Double

        func value(at x: Double) -> Double { intercept + slope * x }
    }

    static func leastSquares(_ points: [(x: Double, y: Double)]) -> Line? {
        guard points.count >= 2 else { return nil }
        let n = Double(points.count)
        let meanX = points.reduce(0) { $0 + $1.x } / n
        let meanY = points.reduce(0) { $0 + $1.y } / n
        let sxx = points.reduce(0) { $0 + ($1.x - meanX) * ($1.x - meanX) }
        guard sxx > 0 else { return nil }
        let slope = points.reduce(0) { $0 + ($1.x - meanX) * ($1.y - meanY) } / sxx
        return Line(intercept: meanY - slope * meanX, slope: slope)
    }

    /// Theil–Sen: the median of the slopes between every pair of points, so one bad point cannot
    /// tip the line (Sen 1968). Pairs closer than `minSpread` in x are skipped.
    static func theilSen(_ points: [(x: Double, y: Double)], minSpread: Double = 0) -> Line? {
        var slopes: [Double] = []
        for i in points.indices {
            for j in points.indices where j > i {
                let dx = points[j].x - points[i].x
                guard abs(dx) > max(minSpread, 1e-9) else { continue }
                slopes.append((points[j].y - points[i].y) / dx)
            }
        }
        guard let slope = Stats.median(slopes), let intercept = Stats.median(points.map { $0.y - slope * $0.x }) else { return nil }
        return Line(intercept: intercept, slope: slope)
    }
}
