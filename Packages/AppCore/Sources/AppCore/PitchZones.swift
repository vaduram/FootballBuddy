import Foundation

/// Time and distance per pitch zone: three thirds along the length (own goal → opponent's goal)
/// and three channels across it, as seen by a player attacking.
public struct PitchZoneTotals: Sendable, Equatable {
    public enum Third: Int, CaseIterable, Sendable { case defensive, middle, attacking }
    public enum Channel: Int, CaseIterable, Sendable { case left, centre, right }
    public enum Metric: Sendable { case time, distance }

    /// Row-major by third, then channel: index = third × 3 + channel.
    public internal(set) var seconds = Array(repeating: 0.0, count: 9)
    public internal(set) var meters = Array(repeating: 0.0, count: 9)
    /// Time recorded off the outline (bench, warm-up area, GPS drift).
    public internal(set) var outsideSeconds = 0.0

    public init() {}

    static func index(_ third: Third, _ channel: Channel) -> Int { third.rawValue * 3 + channel.rawValue }

    public func value(_ third: Third, _ channel: Channel, _ metric: Metric) -> Double {
        values(metric)[Self.index(third, channel)]
    }

    public func total(_ metric: Metric) -> Double { values(metric).reduce(0, +) }

    /// Share of the on-pitch total, 0...1.
    public func share(_ third: Third, _ channel: Channel, _ metric: Metric) -> Double {
        ratio(value(third, channel, metric), metric)
    }

    public func share(third: Third, _ metric: Metric) -> Double {
        ratio(Channel.allCases.reduce(0) { $0 + value(third, $1, metric) }, metric)
    }

    public func share(channel: Channel, _ metric: Metric) -> Double {
        ratio(Third.allCases.reduce(0) { $0 + value($1, channel, metric) }, metric)
    }

    private func values(_ metric: Metric) -> [Double] { metric == .time ? seconds : meters }

    private func ratio(_ part: Double, _ metric: Metric) -> Double {
        let all = total(metric)
        return all > 0 ? part / all : 0
    }

    /// Every one of the nine zones in `mask`.
    public static let allZones = (1 << 9) - 1

    /// One bit per zone (index = third × 3 + channel) with at least `minSeconds` of play.
    public func mask(minSeconds: Double) -> Int {
        seconds.indices.reduce(0) { seconds[$1] >= minSeconds ? $0 | 1 << $1 : $0 }
    }

    mutating func add(_ other: PitchZoneTotals) {
        for i in 0..<9 {
            seconds[i] += other.seconds[i]
            meters[i] += other.meters[i]
        }
        outsideSeconds += other.outsideSeconds
    }
}

public struct PitchZones: Sendable, Equatable {
    public var total: PitchZoneTotals
    /// One per period (the halves of a match), in order.
    public var periods: [PitchZoneTotals]
    /// The outline was estimated from the track, so the zones are only approximate.
    public var estimatedPitch: Bool

    /// Attacking direction follows the heatmap: towards u = 1 in the first period, ends swapped in
    /// the even-indexed periods of a match, and turned round when the player said the app had it
    /// the wrong way (`flipped`).
    public static func build(record: SessionRecord, projector: PitchProjector,
                             estimatedPitch: Bool, flipped: Bool = false) -> PitchZones {
        let swapsEnds = record.kind == .match
        let periodCount = max(1, record.periodCount)
        var periods = Array(repeating: PitchZoneTotals(), count: periodCount)
        let samples = record.locations.sorted { $0.time < $1.time }
        // GPS noise around the lines still counts as on the pitch. In metres, the 4 m `PitchFinder` uses, since analysis
        // version 17: it was 5 % of the length and the width, 1.4 m across a 27 m pitch.
        let alongTolerance = PitchFinder.edgeToleranceMeters / projector.lengthMeters
        let acrossTolerance = PitchFinder.edgeToleranceMeters / projector.widthMeters
        let active: (Double) -> Bool = { time in
            record.intervals.isEmpty || record.intervals.contains { $0.contains(time) }
        }

        for (i, sample) in samples.enumerated() where active(sample.time) {
            let next = i + 1 < samples.count ? samples[i + 1] : nil
            let dt = next.map { $0.time - sample.time } ?? 1
            guard dt > 0 else { continue }
            let seconds = min(maxGapSeconds, dt)
            var meters = 0.0
            if let next, dt <= maxGapSeconds {
                let d = Geo.distanceMeters(sample.coordinate, next.coordinate)
                if d / dt <= maxSpeed { meters = d }
            }
            let period = min(periodCount - 1, max(0, record.period(at: sample.time) ?? 0))

            var (u, v) = projector.project(sample.coordinate)
            if swapsEnds && period % 2 == 1 { (u, v) = (1 - u, 1 - v) }
            if flipped { (u, v) = (1 - u, 1 - v) }
            guard u >= -alongTolerance, u <= 1 + alongTolerance, v >= -acrossTolerance, v <= 1 + acrossTolerance else {
                periods[period].outsideSeconds += seconds
                continue
            }
            let third = PitchZoneTotals.Third(rawValue: band(min(1, max(0, u))))!
            let channel = PitchZoneTotals.Channel(rawValue: band(min(1, max(0, v))))!
            let index = PitchZoneTotals.index(third, channel)
            periods[period].seconds[index] += seconds
            periods[period].meters[index] += meters
        }

        var total = PitchZoneTotals()
        periods.forEach { total.add($0) }
        return PitchZones(total: total, periods: periods, estimatedPitch: estimatedPitch)
    }

    /// One sentence: the third the player was in most, and which side of the pitch they leaned to.
    public static func sentence(_ totals: PitchZoneTotals, _ metric: PitchZoneTotals.Metric,
                                strings: MotivationStrings = L10n.motivation) -> String? {
        guard totals.total(metric) > 0 else { return nil }
        let third = PitchZoneTotals.Third.allCases.max { totals.share(third: $0, metric) < totals.share(third: $1, metric) }!
        let percent = Int((totals.share(third: third, metric) * 100).rounded())
        let left = totals.share(channel: .left, metric)
        let right = totals.share(channel: .right, metric)
        let side: ZoneSide = abs(left - right) < sideMargin ? .even : left > right ? .left : .right
        return strings.zoneSentence(percent, third, side, metric == .distance)
    }

    /// Below this difference between the left and right channel the player counts as balanced.
    public static let sideMargin = 0.08
    static let maxGapSeconds = 5.0
    /// Faster than a sprint is a GPS jump, not distance.
    static let maxSpeed = 12.0

    private static func band(_ x: Double) -> Int { x < 1.0 / 3 ? 0 : x < 2.0 / 3 ? 1 : 2 }
}

public enum ZoneSide: Sendable { case left, right, even }
