import Foundation

/// What the edit screen draws and offers. The app only offers: the player confirms, nothing is trimmed by itself.
public enum RecordingEditHints {
    /// Below this speed the player counts as standing or walking (5.4 km/h; a walk is about 1.2–1.5 m/s). Our choice, not a
    /// measured limit.
    public static let standingSpeed = 1.5

    /// A run of standing or walking this long at the start or the end of the recording is offered as a trim. Our choice.
    public static let standingMinutes = 5.0

    /// Seconds per point of the curve and per window the standing is judged in (our choice; 1 Hz GPS is noisy).
    public static let binSeconds = 10.0

    public enum Edge: Sendable, Hashable {
        case start
        case end
    }

    public struct Trim: Sendable, Equatable {
        public let edge: Edge
        /// Seconds since the session start: where the movement begins (`.start`) or stops (`.end`).
        public let time: Double
    }

    public enum Unit: Sendable, Equatable {
        case kmh
        case bpm
    }

    public struct Point: Sendable, Equatable, Identifiable {
        public let time: Double
        public let value: Double
        public var id: Double { time }
    }

    public struct Curve: Sendable, Equatable {
        public let unit: Unit
        public let points: [Point]
    }

    /// Speed over time from the GPS fixes, or heart rate when there is no GPS: the mean per `binSeconds`.
    public static func curve(of record: SessionRecord) -> Curve? {
        let segments = MovementAnalyzer.segments(record.locations)
        if !segments.isEmpty {
            return Curve(unit: .kmh, points: bins(segments.map { (($0.start + $0.end) / 2, $0.speed * 3.6) }))
        }
        let heart = HeartRateProfile.valid(record.heartRates)
        guard !heart.isEmpty else { return nil }
        return Curve(unit: .bpm, points: bins(heart.map { ($0.time, $0.bpm) }))
    }

    private static func bins(_ values: [(time: Double, value: Double)]) -> [Point] {
        var sums: [Int: (total: Double, count: Int)] = [:]
        for (time, value) in values {
            let key = Int((time / binSeconds).rounded(.down))
            let entry = sums[key] ?? (0, 0)
            sums[key] = (entry.total + value, entry.count + 1)
        }
        return sums.keys.sorted().map { key in
            let entry = sums[key] ?? (0, 1)
            return Point(time: (Double(key) + 0.5) * binSeconds, value: entry.total / Double(entry.count))
        }
    }

    /// The trims to offer: the recording begins or ends with at least `standingMinutes` of standing or walking inside the
    /// stretches. Needs GPS. A goalkeeper often stands for minutes in play, so none is offered for one. A trim that would break
    /// the rules of the edit is not offered.
    public static func trims(for record: SessionRecord, position: PlayingPosition?) -> [Trim] {
        guard position != .goalkeeper,
              let first = record.intervals.map(\.start).min(), let last = record.intervals.map(\.end).max(),
              !record.locations.isEmpty else { return [] }
        let segments = MovementAnalyzer.segments(record.locations, within: record.intervals)
        let moving = bins(segments.map { (($0.start + $0.end) / 2, $0.speed) })
            .filter { $0.value >= standingSpeed }
            .map(\.time)
        guard let firstMove = moving.first, let lastMove = moving.last else { return [] }
        let basis = RecordingEdit.Basis(record: record)
        var out: [Trim] = []
        let startTime = firstMove - binSeconds / 2
        if startTime - first >= standingMinutes * 60,
           (try? basis.trimStart(record.intervals, to: startTime)) != nil {
            out.append(Trim(edge: .start, time: startTime))
        }
        let endTime = lastMove + binSeconds / 2
        if last - endTime >= standingMinutes * 60,
           (try? basis.trimEnd(record.intervals, to: endTime)) != nil {
            out.append(Trim(edge: .end, time: endTime))
        }
        return out
    }
}
