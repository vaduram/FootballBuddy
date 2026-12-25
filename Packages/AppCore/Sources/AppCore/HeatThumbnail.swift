import Foundation

/// A session's heat map small enough for its summary: 12 × 8 cells in 16 steps, one hex digit each. Places on the pitch
/// only, no coordinates. The sessions list draws it without opening the recording.
public struct HeatThumbnail: Codable, Sendable, Hashable {
    public static let columns = 12
    public static let rows = 8

    /// Row by row, `rows × columns` hex digits; the busiest cell is `f`.
    public let cells: String

    /// `nil` for a map without any time on the pitch.
    public init?(_ map: Heatmap) {
        var sums = Array(repeating: 0.0, count: Self.columns * Self.rows)
        for row in 0..<map.rows {
            for column in 0..<map.columns {
                let value = map.value(column: column, row: row)
                guard value > 0 else { continue }
                for (y, down) in Self.overlaps(row, of: map.rows, with: Self.rows) {
                    for (x, across) in Self.overlaps(column, of: map.columns, with: Self.columns) {
                        sums[y * Self.columns + x] += value * down * across
                    }
                }
            }
        }
        guard let peak = sums.max(), peak > 0 else { return nil }
        cells = sums.map { String(Int(($0 / peak * 15).rounded()), radix: 16) }.joined()
    }

    /// The map to draw; `nil` when the stored text is not one.
    public var heatmap: Heatmap? {
        let values = cells.compactMap(\.hexDigitValue)
        guard values.count == cells.count, values.count == Self.columns * Self.rows else { return nil }
        return Heatmap(columns: Self.columns, rows: Self.rows, values: values.map { Double($0) / 15 })
    }

    /// The target cells one of `count` equal source cells covers, each with the share of the source cell in it.
    private static func overlaps(_ index: Int, of count: Int, with target: Int) -> [(Int, Double)] {
        let scale = Double(target) / Double(count)
        let start = Double(index) * scale, end = start + scale
        return (Int(start)...min(target - 1, Int(end))).compactMap { cell in
            let share = (min(end, Double(cell + 1)) - max(start, Double(cell))) / scale
            return share > 1e-9 ? (cell, share) : nil
        }
    }
}
