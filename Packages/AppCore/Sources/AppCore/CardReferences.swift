import Foundation

/// Published distributions the player card compares with (docs/research/PLAYER_CARD.md).
/// Every value is from a study's table; the per-90 and position-pooled numbers are arithmetic on it.
public enum CardReferences {
    /// One row of Miguel et al. 2022, table 1 (full matches, 10 Hz GPS, one Portuguese regional team):
    /// total distance (m), distance per minute (m/min), 19.8–25.2 km/h (m), above 25.2 km/h (m).
    struct Row {
        var cases: Double
        var distance: (mean: Double, sd: Double)
        var perMinute: (mean: Double, sd: Double)
        var veryHighSpeed: (mean: Double, sd: Double)
        var sprint: (mean: Double, sd: Double)

        /// Full-match values to per 90: the match lasted distance / (m/min) minutes.
        var per90Factor: Double { 90 * perMinute.mean / distance.mean }
    }

    static let centralDefender = Row(cases: 35, distance: (9443, 547), perMinute: (96.5, 5.2),
                                     veryHighSpeed: (268, 74.7), sprint: (59.6, 41.8))
    static let fullBack = Row(cases: 38, distance: (10129, 704), perMinute: (103.8, 7.2),
                              veryHighSpeed: (636, 188), sprint: (239, 115))
    static let centralMidfielder = Row(cases: 44, distance: (11020, 720), perMinute: (112.7, 7.5),
                                       veryHighSpeed: (515, 166), sprint: (97.5, 77.3))
    static let wideMidfielder = Row(cases: 28, distance: (10003, 1004), perMinute: (101.9, 9.8),
                                    veryHighSpeed: (579, 132), sprint: (190, 54.7))
    static let forward = Row(cases: 10, distance: (10906, 844), perMinute: (110.9, 9.3),
                             veryHighSpeed: (667, 158), sprint: (299, 96.6))
    /// The study's own all-outfield column (155 cases).
    static let outfield = Row(cases: 155, distance: (10265, 963), perMinute: (104.6, 9.8),
                              veryHighSpeed: (503, 198), sprint: (148, 111))

    /// Gordon, Ali, Simpkin, Foskett: average peak sprint speed in high-level amateur men's
    /// matches, 29.1 ± 2.1 km/h (89.4 ± 5.8 % of maximal sprint speed). J Aust Strength Cond 30(5).
    public static let matchPeakSpeedKmh = (mean: 29.1, sd: 2.1)

    /// Within-player match-to-match variation as a share of the mean, until the player's own
    /// is known: distance 4 % [Inferred, FITNESS.md §2.11], 19.8–25.2 km/h 20 % and above 25.2 km/h
    /// 30 % (inside and at the top of the 16–30 % range in Gregson 2010), peak speed 6 % (from the
    /// 5.8 % spread of match peaks around the maximal speed in Gordon; Inferred).
    public static func withinShare(_ attribute: CardAttribute) -> Double {
        switch attribute {
        case .speed: 0.06
        case .stamina: 0.04
        case .fastRunning: 0.20
        case .sprints: 0.30
        case .bursts, .regularity: 0.25
        }
    }

    /// A distribution in the unit the card shows: km/h, km per 90 or metres per 90.
    public struct Reference: Sendable, Hashable {
        public var mean: Double
        public var sd: Double
        public var source: Source
    }

    public enum Source: String, Sendable, Hashable {
        /// Miguel et al. 2022, Healthcare 10(4):594, table 1.
        case miguel2022
        /// Gordon et al., J Aust Strength Cond 30(5).
        case gordon
    }

    /// `nil` where no fair reference exists: accelerations at 1 Hz match no published count, and
    /// regularity is behaviour, not running. Goalkeepers and an unknown position use all outfield players.
    public static func reference(_ attribute: CardAttribute, position: PlayingPosition?) -> Reference? {
        switch attribute {
        case .speed:
            return Reference(mean: matchPeakSpeedKmh.mean, sd: matchPeakSpeedKmh.sd, source: .gordon)
        case .stamina:
            return pooled(position) { ($0.perMinute.mean * 0.09, $0.perMinute.sd * 0.09) }
        case .fastRunning:
            return pooled(position) { ($0.veryHighSpeed.mean * $0.per90Factor, $0.veryHighSpeed.sd * $0.per90Factor) }
        case .sprints:
            return pooled(position) { ($0.sprint.mean * $0.per90Factor, $0.sprint.sd * $0.per90Factor) }
        case .bursts, .regularity:
            return nil
        }
    }

    static func rows(_ position: PlayingPosition?) -> [Row] {
        switch position {
        case .defender?: [centralDefender, fullBack]
        case .midfielder?: [centralMidfielder, wideMidfielder]
        case .forward?: [forward]
        case .goalkeeper?, nil: [outfield]
        }
    }

    /// Mixture of the study's sub-positions weighted by their cases: the mean of the means, and a
    /// variance of the within-position variances plus the spread of the means.
    static func pooled(_ position: PlayingPosition?, _ value: (Row) -> (mean: Double, sd: Double)) -> Reference {
        let rows = rows(position)
        let total = rows.reduce(0) { $0 + $1.cases }
        let mean = rows.reduce(0) { $0 + $1.cases * value($1).mean } / total
        let variance = rows.reduce(0) { sum, row in
            let v = value(row)
            return sum + row.cases * (v.sd * v.sd + (v.mean - mean) * (v.mean - mean))
        } / total
        return Reference(mean: mean, sd: variance.squareRoot(), source: .miguel2022)
    }
}
