import Foundation

/// The running metrics players of one competition are compared on. A performance comparison
/// between players who opted in, not a health or fitness assessment.
public enum ComparisonMetric: String, Codable, Sendable, CaseIterable {
    case distance, highSpeed, sprints, topSpeed, accelerations

    /// Per 90 match minutes for everything that adds up; top speed is the best 2-s value of the
    /// period's matches (of any session for weeks shared before match top speeds existed).
    func value(_ stats: SharedPeriodStats) -> Double {
        switch self {
        case .distance: stats.per90(stats.matches.distanceMeters)
        case .highSpeed: stats.per90(stats.matches.highSpeedMeters)
        case .sprints: stats.per90(Double(stats.matches.sprints))
        case .topSpeed: stats.matches.topSpeed > 0 ? stats.matches.topSpeed : stats.topSpeed
        case .accelerations: stats.per90(Double(stats.matches.accelerations))
        }
    }

    /// Within-player match-to-match variation as a share of the value, for the minutes shrinkage:
    /// distance 4 % and fast running 20 % as on the player card, sprints 30 % (top of Gregson
    /// 2010's 16–30 %), top speed 6 % (Gordon), accelerations 20 % [Inferred].
    var withinShare: Double {
        switch self {
        case .distance: 0.04
        case .highSpeed: 0.20
        case .sprints: 0.30
        case .topSpeed: 0.06
        case .accelerations: 0.20
        }
    }

    /// The published position mean in the unit of `value` (metres per 90), for the position
    /// adjustment; `nil` where the study has nothing comparable.
    func studyMean(_ position: PlayingPosition?) -> Double? {
        switch self {
        case .distance:
            return CardReferences.reference(.stamina, position: position).map { $0.mean * 1000 }
        case .highSpeed:
            guard let fast = CardReferences.reference(.fastRunning, position: position),
                  let sprint = CardReferences.reference(.sprints, position: position) else { return nil }
            return fast.mean + sprint.mean
        case .sprints, .topSpeed, .accelerations:
            return nil
        }
    }

    public var title: String {
        let s = L10n.community
        switch self {
        case .distance: return s.metricDistance
        case .highSpeed: return s.metricHighSpeed
        case .sprints: return s.metricSprints
        case .topSpeed: return s.metricTopSpeed
        case .accelerations: return s.metricAccelerations
        }
    }

    /// "9,8 km / 90 min", "31,2 km/h".
    public func formatted(_ value: Double, language: AppLanguage = .current) -> String {
        let c = L10n.communityStrings(language)
        switch self {
        case .distance: return c.per90(Format.kilometers(value, language: language))
        case .highSpeed: return c.per90("\(Int(value.rounded())) m")
        case .sprints, .accelerations: return c.per90(Format.number(value, digits: 1, language: language))
        case .topSpeed: return Format.speedKmh(value, language: language)
        }
    }
}

/// How one metric of one player compares with the group.
public struct MetricStanding: Sendable, Hashable {
    public var metric: ComparisonMetric
    public var value: Double
    /// Standard deviations from the group's middle after the minutes shrinkage; `nil` when unranked.
    public var z: Double?
    public var weight: Double
}

public enum PeerScope: Sendable, Hashable {
    /// Compared with players of the same position (count without the player).
    case position(PlayingPosition, Int)
    /// Compared with every ranked player, each value adjusted for position (count without the player).
    case everyone(Int)
    case nobody
}

public enum RankingStatus: Sendable, Hashable {
    case ranked
    /// Match minutes in the period, minutes needed.
    case notEnoughMinutes(Int, Int)
    case goalkeeper
}

public struct PlayerStanding: Sendable, Hashable, Identifiable {
    public var profile: PlayerShareProfile
    /// Match minutes (appearances of at least 30 minutes) in the period.
    public var minutes: Double
    public var sessions: Int
    public var status: RankingStatus
    public var metrics: [MetricStanding]
    public var scope: PeerScope
    /// 1–99, 50 + 10 × the weighted mean z; `nil` when not ranked or the table is too small.
    public var score: Int?
    /// The unrounded score the ranks and ties use.
    public var exactScore: Double?
    /// 1 + the number of players clearly ahead (by `LeagueComparison.tieMargin` or more).
    public var rank: Int?
    /// Another player shares the rank.
    public var isLevel: Bool = false

    public var id: UUID { profile.id }

    /// Lowest z first: where the player loses points.
    public var weakest: [MetricStanding] {
        metrics.filter { $0.z != nil }.sorted { ($0.z ?? 0) < ($1.z ?? 0) }
    }
}

/// What a player could raise to overtake the next player up.
public struct ImprovementHint: Sendable, Hashable {
    public struct Step: Sendable, Hashable {
        public var metric: ComparisonMetric
        public var current: Double
        public var target: Double
    }

    public var steps: [Step]
    public var newScore: Int
    public var overtakes: PlayerShareProfile
}

public struct LeagueTable: Sendable {
    public var standings: [PlayerStanding]
    public var periodWeeks: Int
    public var minimumMinutes: Int
    /// Fewer than `LeagueComparison.minimumRanked` ranked players: no scores, own values only.
    public var tooFewRanked: Bool = false

    public func standing(_ id: UUID) -> PlayerStanding? { standings.first { $0.id == id } }
}

/// Ranks the players of one group (FITNESS.md §2.12). Rules, all visible to the player:
/// - matches only (appearances of at least 30 minutes), last `defaultWeeks` weeks; ranked from
///   `minimumMinutes` match minutes; goalkeepers are listed but not ranked on running metrics;
/// - same position when at least `minimumPositionPlayers` ranked players share it; otherwise
///   everyone ranked, each value divided by its position's published mean (Miguel 2022) or, where
///   the study has none, by the group's own position median when at least 3 share it;
/// - z = (value − median) / (1.4826 · MAD) within the compared players (the SD below 5 players),
///   shrunk for few minutes like the player card, n = minutes / 90;
/// - score = 50 + 10 × the weighted mean z (equal weights), clamped to 1–99;
/// - players less than `tieMargin` points apart are level.
public enum LeagueComparison {
    public static let defaultMinimumMinutes = 180
    public static let minimumPositionPlayers = 5
    public static let minimumRanked = 4
    public static let defaultWeeks = 6
    /// About 0.3 SD of the score, above Hopkins' 0.2 SD smallest worthwhile difference.
    public static let tieMargin = 3.0
    /// Group position medians stand in for a missing study mean from this many players.
    static let minimumForGroupMedian = 3
    /// Robust z needs this many players; fewer use mean and SD.
    static let minimumForMedian = 5
    /// The improvement hint looks no further than this many group SDs in one metric.
    public static let maxHintSDs = 2.0

    public static func table(profiles: [PlayerShareProfile], weeks: [SharedWeekStats], since: Date,
                             minimumMinutes: Int = defaultMinimumMinutes,
                             weights: [ComparisonMetric: Double] = [:], periodWeeks: Int = defaultWeeks) -> LeagueTable {
        let scorer = Scorer(profiles: profiles, weeks: weeks, since: since, minimumMinutes: minimumMinutes, weights: weights)
        var standings: [PlayerStanding] = profiles.map { p in
            let stats = scorer.periods[p.id] ?? SharedPeriodStats([])
            return PlayerStanding(profile: p, minutes: stats.matches.minutes, sessions: stats.sessions, status: scorer.status(p),
                                  metrics: ComparisonMetric.allCases.map {
                                      MetricStanding(metric: $0, value: $0.value(stats), z: nil, weight: scorer.weight($0))
                                  },
                                  scope: .nobody, score: nil, exactScore: nil, rank: nil)
        }
        let tooFew = scorer.ranked.count < minimumRanked
        if !tooFew {
            for index in standings.indices where standings[index].status == .ranked {
                let me = standings[index].profile
                standings[index].scope = scorer.scope(me)
                for m in standings[index].metrics.indices {
                    standings[index].metrics[m].z = scorer.z(standings[index].metrics[m].metric, for: me)
                }
                if let exact = scorer.score(standings[index].metrics) {
                    standings[index].exactScore = exact
                    standings[index].score = Int(exact.rounded())
                }
            }
            let scored = standings.compactMap(\.exactScore)
            for index in standings.indices {
                guard let mine = standings[index].exactScore else { continue }
                standings[index].rank = 1 + scored.filter { $0 - mine >= tieMargin }.count
            }
            for index in standings.indices where standings[index].rank != nil {
                standings[index].isLevel = standings.indices.contains { $0 != index && standings[$0].rank == standings[index].rank }
            }
        }
        standings.sort { a, b in
            if (a.rank ?? Int.max) != (b.rank ?? Int.max) { return (a.rank ?? Int.max) < (b.rank ?? Int.max) }
            if (a.exactScore ?? -1) != (b.exactScore ?? -1) { return (a.exactScore ?? -1) > (b.exactScore ?? -1) }
            return a.profile.handle < b.profile.handle
        }
        return LeagueTable(standings: standings, periodWeeks: periodWeeks, minimumMinutes: minimumMinutes, tooFewRanked: tooFew)
    }

    /// The smallest rise of one metric, in steps of half a group SD up to `maxHintSDs`, that lifts
    /// the player past the nearest player clearly ahead, as a concrete target value. `nil` for
    /// players nobody is clearly ahead of, unranked players, or when no single metric is enough.
    public static func improvement(for id: UUID, in table: LeagueTable, profiles: [PlayerShareProfile],
                                   weeks: [SharedWeekStats], since: Date) -> ImprovementHint? {
        guard let me = table.standing(id), me.status == .ranked, let mine = me.exactScore,
              let above = table.standings.filter({ ($0.exactScore ?? -.infinity) - mine >= tieMargin })
                .min(by: { ($0.exactScore ?? 0) < ($1.exactScore ?? 0) }),
              let target = above.exactScore else { return nil }
        let scorer = Scorer(profiles: profiles, weeks: weeks, since: since, minimumMinutes: table.minimumMinutes,
                            weights: Dictionary(uniqueKeysWithValues: me.metrics.map { ($0.metric, $0.weight) }))
        for sds in stride(from: 0.5, through: maxHintSDs, by: 0.5) {
            var best: (step: ImprovementHint.Step, score: Double)?
            for (index, standing) in me.metrics.enumerated() where standing.weight > 0 {
                guard let raised = scorer.raised(standing.metric, for: me.profile, bySD: sds), raised > standing.value else { continue }
                var trial = me.metrics
                trial[index].value = raised
                trial[index].z = scorer.z(standing.metric, for: me.profile, value: raised)
                guard let score = scorer.score(trial), score > target else { continue }
                if best == nil || score > best!.score {
                    best = (ImprovementHint.Step(metric: standing.metric, current: standing.value, target: raised), score)
                }
            }
            if let best {
                return ImprovementHint(steps: [best.step], newScore: Int(best.score.rounded()), overtakes: above.profile)
            }
        }
        return nil
    }

    /// Everything the scores of one group depend on.
    struct Scorer {
        let periods: [UUID: SharedPeriodStats]
        let ranked: [PlayerShareProfile]
        let minimumMinutes: Int
        let weights: [ComparisonMetric: Double]

        init(profiles: [PlayerShareProfile], weeks: [SharedWeekStats], since: Date, minimumMinutes: Int,
             weights: [ComparisonMetric: Double]) {
            let periods = Dictionary(uniqueKeysWithValues: profiles.map { profile in
                (profile.id, SharedPeriodStats(weeks.filter { $0.playerID == profile.id && $0.weekStart >= since }))
            })
            self.periods = periods
            self.minimumMinutes = minimumMinutes
            self.weights = weights
            ranked = profiles.filter { p in
                p.position != .goalkeeper && Int((periods[p.id]?.matches.minutes ?? 0).rounded()) >= minimumMinutes
            }
        }

        func weight(_ metric: ComparisonMetric) -> Double { max(0, weights[metric] ?? 1) }

        func status(_ p: PlayerShareProfile) -> RankingStatus {
            if p.position == .goalkeeper { return .goalkeeper }
            let minutes = Int((periods[p.id]?.matches.minutes ?? 0).rounded())
            return minutes >= minimumMinutes ? .ranked : .notEnoughMinutes(minutes, minimumMinutes)
        }

        func samePosition(_ p: PlayerShareProfile) -> [PlayerShareProfile] {
            guard let position = p.position else { return [] }
            return ranked.filter { $0.position == position }
        }

        func withinPosition(_ p: PlayerShareProfile) -> Bool {
            samePosition(p).count >= LeagueComparison.minimumPositionPlayers
        }

        func scope(_ p: PlayerShareProfile) -> PeerScope {
            if let position = p.position, withinPosition(p) { return .position(position, samePosition(p).count - 1) }
            return ranked.count > 1 ? .everyone(ranked.count - 1) : .nobody
        }

        /// What a player's value is divided by before pooling positions: the study's position mean
        /// over its all-outfield mean, else the group's position median over the group median.
        func adjustment(_ metric: ComparisonMetric, _ p: PlayerShareProfile) -> Double {
            if let mine = metric.studyMean(p.position), let all = metric.studyMean(nil), all > 0, p.position != nil {
                return mine / all
            }
            let same = samePosition(p)
            guard same.count >= LeagueComparison.minimumForGroupMedian else { return 1 }
            let positionMedian = median(same.compactMap { periods[$0.id].map(metric.value) })
            let groupMedian = median(ranked.compactMap { periods[$0.id].map(metric.value) })
            return positionMedian > 0 && groupMedian > 0 ? positionMedian / groupMedian : 1
        }

        /// The compared players and their values on the comparison scale.
        func comparison(_ metric: ComparisonMetric, for p: PlayerShareProfile) -> (values: [Double], adjust: (PlayerShareProfile) -> Double) {
            if withinPosition(p) {
                return (samePosition(p).compactMap { periods[$0.id].map(metric.value) }, { _ in 1 })
            }
            let adjust: (PlayerShareProfile) -> Double = { adjustment(metric, $0) }
            return (ranked.compactMap { q in periods[q.id].map { metric.value($0) / adjust(q) } }, adjust)
        }

        /// Middle and spread of the compared values: median and 1.4826 · MAD, or mean and SD for few players.
        static func centre(_ values: [Double]) -> (middle: Double, spread: Double) {
            if values.count >= LeagueComparison.minimumForMedian {
                let middle = median(values)
                let mad = median(values.map { abs($0 - middle) })
                if mad > 0 { return (middle, 1.4826 * mad) }
            }
            let mean = values.reduce(0, +) / Double(max(values.count, 1))
            let variance = values.count > 1 ? values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count - 1) : 0
            return (mean, variance.squareRoot())
        }

        func z(_ metric: ComparisonMetric, for p: PlayerShareProfile, value: Double? = nil) -> Double? {
            guard let stats = periods[p.id] else { return nil }
            let (values, adjust) = comparison(metric, for: p)
            let (middle, spread) = Self.centre(values)
            guard spread > 0 else { return 0 }
            let x = (value ?? metric.value(stats)) / adjust(p)
            let raw = (x - middle) / spread
            let n = max(stats.matches.minutes / 90, 1e-6)
            let within = metric.withinShare * abs(middle)
            let noise = within * within / n
            return (1 - noise / (noise + spread * spread)) * raw
        }

        /// The player's raw value after a rise of `sds` group standard deviations.
        func raised(_ metric: ComparisonMetric, for p: PlayerShareProfile, bySD sds: Double) -> Double? {
            guard let stats = periods[p.id] else { return nil }
            let (values, adjust) = comparison(metric, for: p)
            let spread = Self.centre(values).spread
            guard spread > 0 else { return nil }
            return metric.value(stats) + sds * spread * adjust(p)
        }

        func score(_ metrics: [MetricStanding]) -> Double? {
            let counted = metrics.filter { $0.z != nil && $0.weight > 0 }
            let total = counted.reduce(0) { $0 + $1.weight }
            guard total > 0 else { return nil }
            let meanZ = counted.reduce(0) { $0 + ($1.z ?? 0) * $1.weight } / total
            return min(99, max(1, 50 + 10 * meanZ))
        }
    }

    static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        guard !sorted.isEmpty else { return 0 }
        let mid = sorted.count / 2
        return sorted.count % 2 == 0 ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
    }
}
