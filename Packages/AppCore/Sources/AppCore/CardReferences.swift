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

    /// Tojo et al. 2023 (Front Sports Act Living 5:1229595): 179 amateur players of 12 Portuguese teams of the 4th and
    /// 5th level, friendly matches, 10 Hz GPS. Values per 45-minute half: distance 4481 ± 550 m, 19.8–25.2 km/h
    /// 170 ± 89 m, above 25.2 km/h 41.8 ± 42.1 m (notes 11 and 30). A match is two halves: the values are doubled here
    /// (our arithmetic, as the notes do), and only the means are used, because the SD of a half says nothing safe about
    /// the SD of a match.
    static let tojoHalf = (distance: 4481.0, veryHighSpeed: 170.0, sprint: 41.8)

    /// Within-player match-to-match variation as a share of the mean, until the player's own
    /// is known: distance 4 % [Inferred, FITNESS.md §2.11], 19.8–25.2 km/h 20 % (inside the 16–30 % range
    /// in Gregson 2010), above 25.2 km/h 40 % (sprint distance varies 36.3–43.6 % between matches in sub-elite
    /// players, Lord et al. 2020, abstract; rounded up to 40 %, package B7b), peak speed 6 % (from the
    /// 5.8 % spread of match peaks around the maximal speed in Gordon; Inferred).
    public static func withinShare(_ attribute: CardAttribute) -> Double {
        switch attribute {
        case .speed: 0.06
        case .stamina: 0.04
        case .fastRunning: 0.20
        case .sprints: 0.40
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
        /// Tojo et al. 2023, Front Sports Act Living 5:1229595.
        case tojo2023
    }

    /// Where the player's value stands against a `Range`.
    public enum Band: String, Sendable, Hashable, CaseIterable {
        case below, within, above

        /// What the band counts as in the overall, in reference standard deviations (our choice: the bands are coarse,
        /// so they count as no more than one SD either way).
        public var standardScore: Double {
            switch self {
            case .below: -1
            case .within: 0
            case .above: 1
            }
        }
    }

    /// Where two amateur studies put the average of a metric (per 90 minutes): from the lower to the higher of their
    /// means. The edges are not a norm: they are two measured averages that can differ twofold (note 30), and the
    /// band words the card prints are our choice.
    public struct Range: Sendable, Hashable {
        public var low: Double
        public var high: Double
        /// The studies behind it: Miguel et al. 2022 and Tojo et al. 2023.
        public var sources: [Source]

        public func band(of value: Double) -> Band {
            value < low ? .below : (value > high ? .above : .within)
        }
    }

    /// The range of the two amateur references for the attributes that have both: stamina (km), fast running and
    /// sprints (metres), all per 90 minutes. `nil` for a goalkeeper (the outfield references say nothing about one),
    /// for top speed (no second amateur reference of match peaks) and for the attributes without any reference.
    public static func range(_ attribute: CardAttribute, position: PlayingPosition?) -> Range? {
        guard position != .goalkeeper, let miguel = reference(attribute, position: position) else { return nil }
        let tojo: Double
        switch attribute {
        case .stamina: tojo = 2 * tojoHalf.distance / 1000
        case .fastRunning: tojo = 2 * tojoHalf.veryHighSpeed
        case .sprints: tojo = 2 * tojoHalf.sprint
        default: return nil
        }
        return Range(low: min(miguel.mean, tojo), high: max(miguel.mean, tojo), sources: [.miguel2022, .tojo2023])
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
