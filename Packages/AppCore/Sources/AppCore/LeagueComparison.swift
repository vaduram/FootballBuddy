import Foundation

/// The running metrics players of one competition are compared on. A performance comparison
/// between players who opted in, not a health or fitness assessment.
public enum ComparisonMetric: String, Codable, Sendable, CaseIterable {
    case distance, highSpeed, sprints, topSpeed, accelerations

    /// Per 90 match minutes for everything that adds up; top speed is the best of the period.
    func value(_ stats: SharedPeriodStats) -> Double {
        switch self {
        case .distance: stats.per90(stats.matches.distanceMeters)
        case .highSpeed: stats.per90(stats.matches.highSpeedMeters)
        case .sprints: stats.per90(Double(stats.matches.sprints))
        case .topSpeed: stats.topSpeed
        case .accelerations: stats.per90(Double(stats.matches.accelerations))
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

/// How one metric of one player compares with the peers.
public struct MetricStanding: Sendable, Hashable {
    public var metric: ComparisonMetric
    public var value: Double
    /// 0–100: share of peers below the player (ties count half); `nil` without peers.
    public var percentile: Double?
    public var weight: Double
}

public enum PeerScope: Sendable, Hashable {
    /// Compared with players of the same position (count without the player).
    case position(PlayingPosition, Int)
    /// Too few in the position: compared with every ranked player (count without the player).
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
    /// Match minutes in the period, the basis of the per-90 values.
    public var minutes: Double
    public var sessions: Int
    public var status: RankingStatus
    public var metrics: [MetricStanding]
    public var scope: PeerScope
    /// 0–100, the weighted mean of the metric percentiles; `nil` when not ranked.
    public var score: Int?
    public var rank: Int?

    public var id: UUID { profile.id }

    /// Lowest percentile first: where the player loses points.
    public var weakest: [MetricStanding] {
        metrics.filter { $0.percentile != nil }.sorted { ($0.percentile ?? 0) < ($1.percentile ?? 0) }
    }
}

/// What a player could raise to overtake the next player up: the fewest, smallest steps.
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

    public func standing(_ id: UUID) -> PlayerStanding? { standings.first { $0.id == id } }
}

/// Ranks the players of one group. Rules, all visible to the player:
/// - only players with at least `minimumMinutes` of matches in the period are ranked (per-90 values
///   from a few minutes are noise, and training is not match play); goalkeepers are listed but not
///   ranked on running metrics;
/// - each metric becomes a percentile among the player's peers: same position when at least
///   `minimumPositionPeers` ranked players share it, otherwise everyone ranked;
/// - the score is the weighted mean of those percentiles (equal weights by default).
public enum LeagueComparison {
    public static let defaultMinimumMinutes = 180
    public static let minimumPositionPeers = 3
    public static let defaultWeeks = 4

    public static func table(profiles: [PlayerShareProfile], weeks: [SharedWeekStats], since: Date,
                             minimumMinutes: Int = defaultMinimumMinutes,
                             weights: [ComparisonMetric: Double] = [:], periodWeeks: Int = defaultWeeks) -> LeagueTable {
        let weight = { (m: ComparisonMetric) in max(0, weights[m] ?? 1) }
        let periods: [UUID: SharedPeriodStats] = Dictionary(uniqueKeysWithValues: profiles.map { profile in
            (profile.id, SharedPeriodStats(weeks.filter { $0.playerID == profile.id && $0.weekStart >= since }))
        })

        func status(_ p: PlayerShareProfile) -> RankingStatus {
            if p.position == .goalkeeper { return .goalkeeper }
            let minutes = Int((periods[p.id]?.matches.minutes ?? 0).rounded())
            return minutes >= minimumMinutes ? .ranked : .notEnoughMinutes(minutes, minimumMinutes)
        }

        let ranked = profiles.filter { status($0) == .ranked }
        var standings: [PlayerStanding] = profiles.map { p in
            let stats = periods[p.id] ?? SharedPeriodStats([])
            return PlayerStanding(profile: p, minutes: stats.matches.minutes, sessions: stats.sessions, status: status(p),
                                  metrics: ComparisonMetric.allCases.map {
                                      MetricStanding(metric: $0, value: $0.value(stats), percentile: nil, weight: weight($0))
                                  },
                                  scope: .nobody, score: nil, rank: nil)
        }

        for index in standings.indices where standings[index].status == .ranked {
            let me = standings[index].profile
            let samePosition = ranked.filter { $0.position != nil && $0.position == me.position }
            let peers: [PlayerShareProfile]
            if let position = me.position, samePosition.count >= minimumPositionPeers {
                peers = samePosition
                standings[index].scope = .position(position, samePosition.count - 1)
            } else {
                peers = ranked
                standings[index].scope = ranked.count > 1 ? .everyone(ranked.count - 1) : .nobody
            }
            let others = peers.filter { $0.id != me.id }.compactMap { periods[$0.id] }
            for m in standings[index].metrics.indices {
                let metric = standings[index].metrics[m].metric
                let value = standings[index].metrics[m].value
                standings[index].metrics[m].percentile = percentile(value, among: others.map(metric.value))
            }
            standings[index].score = score(standings[index].metrics)
        }

        let order = standings.indices.filter { standings[$0].score != nil }.sorted { a, b in
            let sa = standings[a].score ?? 0, sb = standings[b].score ?? 0
            if sa != sb { return sa > sb }
            return (standings[a].metrics.first { $0.metric == .distance }?.value ?? 0)
                > (standings[b].metrics.first { $0.metric == .distance }?.value ?? 0)
        }
        for (place, index) in order.enumerated() { standings[index].rank = place + 1 }
        standings.sort { ($0.rank ?? Int.max, $0.profile.handle) < ($1.rank ?? Int.max, $1.profile.handle) }
        return LeagueTable(standings: standings, periodWeeks: periodWeeks, minimumMinutes: minimumMinutes)
    }

    /// Share of `others` below `value`, ties counting half, as 0–100.
    static func percentile(_ value: Double, among others: [Double]) -> Double? {
        guard !others.isEmpty else { return nil }
        let below = Double(others.filter { $0 < value - 1e-9 }.count)
        let ties = Double(others.filter { abs($0 - value) <= 1e-9 }.count)
        return (below + ties / 2) / Double(others.count) * 100
    }

    static func score(_ metrics: [MetricStanding]) -> Int? {
        let counted = metrics.filter { $0.percentile != nil && $0.weight > 0 }
        let total = counted.reduce(0) { $0 + $1.weight }
        guard total > 0 else { return nil }
        let mean = counted.reduce(0) { $0 + ($1.percentile ?? 0) * $1.weight } / total
        return Int(mean.rounded())
    }

    /// Raises one metric at a time (the cheapest relative step that adds points) until the player
    /// would score above the next player up, judged against that player's current score. `nil` for
    /// the leader, unranked players, or when no combination of reachable values is enough.
    public static func improvement(for id: UUID, in table: LeagueTable, profiles: [PlayerShareProfile],
                                   weeks: [SharedWeekStats], since: Date) -> ImprovementHint? {
        guard let me = table.standing(id), let rank = me.rank, rank > 1, let myScore = me.score,
              let above = table.standings.first(where: { $0.rank == rank - 1 }), let target = above.score else { return nil }
        let peerIDs = peers(of: me, in: table)
        let peerValues: [ComparisonMetric: [Double]] = Dictionary(uniqueKeysWithValues: ComparisonMetric.allCases.map { metric in
            (metric, table.standings.filter { peerIDs.contains($0.id) }.compactMap { $0.metrics.first { $0.metric == metric }?.value })
        })
        var metrics = me.metrics
        var steps: [ImprovementHint.Step] = []
        var score = myScore
        while score <= target {
            var best: (index: Int, value: Double, score: Int, cost: Double)?
            for (index, standing) in metrics.enumerated() where standing.weight > 0 {
                guard let next = peerValues[standing.metric]?.filter({ $0 > standing.value + 1e-9 }).min() else { continue }
                let raised = next * 1.001 + 1e-6
                var trial = metrics
                trial[index].value = raised
                trial[index].percentile = percentile(raised, among: peerValues[standing.metric] ?? [])
                guard let trialScore = self.score(trial), trialScore > score else { continue }
                let cost = (raised - standing.value) / max(standing.value, 1e-6) / Double(trialScore - score)
                if best == nil || cost < best!.cost { best = (index, raised, trialScore, cost) }
            }
            guard let step = best else { return nil }
            let metric = metrics[step.index].metric
            if let existing = steps.firstIndex(where: { $0.metric == metric }) {
                steps[existing].target = step.value
            } else {
                steps.append(.init(metric: metric, current: metrics[step.index].value, target: step.value))
            }
            metrics[step.index].value = step.value
            metrics[step.index].percentile = percentile(step.value, among: peerValues[metric] ?? [])
            score = step.score
        }
        return ImprovementHint(steps: steps, newScore: score, overtakes: above.profile)
    }

    private static func peers(of me: PlayerStanding, in table: LeagueTable) -> Set<UUID> {
        let ranked = table.standings.filter { $0.status == .ranked && $0.id != me.id }
        switch me.scope {
        case .position(let position, _): return Set(ranked.filter { $0.profile.position == position }.map(\.id))
        case .everyone: return Set(ranked.map(\.id))
        case .nobody: return []
        }
    }
}
