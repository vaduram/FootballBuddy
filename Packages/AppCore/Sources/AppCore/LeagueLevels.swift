import Foundation

/// The middle player of one competition on the running metrics, from players who share
/// (docs/research/LEAGUE_LEVELS.md). Only competitions with `LeagueLevels.minimumPlayers` ranked
/// players get one, so no number can be pinned on a single player.
public struct CompetitionMedians: Sendable, Hashable, Identifiable {
    /// `PlayerShareProfile.groupKey`.
    public var key: String
    /// The spelling most of its players use.
    public var name: String
    public var country: String?
    /// Ranked players behind the medians (league rules).
    public var players: Int
    public var medians: [ComparisonMetric: Double]
    /// 1.4826 · MAD of the players' values, the SD where the MAD is 0.
    public var spreads: [ComparisonMetric: Double]

    public var id: String { key }

    public func median(_ metric: ComparisonMetric) -> Double? { medians[metric] }

    /// Standard error of the median, 1.2533 · σ / √n: the normal approximation, rough for 5–10 players.
    public func uncertainty(_ metric: ComparisonMetric) -> Double? {
        guard let spread = spreads[metric], players > 0 else { return nil }
        return 1.2533 * spread / Double(players).squareRoot()
    }
}

/// Published levels shown next to the app's competitions, always marked approximate: the studies
/// used 10–25 Hz vests or cameras, other thresholds and minimum durations, and per full match.
public enum StudyLevel: String, Sendable, CaseIterable {
    case eliteProfessional, lowerProfessional, semiProfessional, regionalAmateur
}

/// A study value in the unit of `ComparisonMetric.value` (metres, count, m/s): a mean, or a range
/// where the study gives only that.
public struct StudyValue: Sendable, Hashable {
    public var mean: Double?
    public var low: Double?
    public var high: Double?

    init(mean: Double) { self.mean = mean }
    init(low: Double, high: Double) {
        self.low = low
        self.high = high
    }
}

public enum StudyLevels {
    /// Per full match. Sæterbakken 2019 (Norway, same club, ZXY 20 Hz) for the two professional
    /// levels, Jackson 2025 (England tier 6, 10 Hz GPS), Miguel 2022 (Portugal regional, 10 Hz);
    /// fast running is 19.8–25.2 plus above 25.2 km/h. Top speed: Silva 2025 (Brazil, match peaks
    /// 29.1–31.6 km/h) and Gordon (high-level amateurs, 29.1 km/h). No study counts sprints the way
    /// the watch does, so sprints have none.
    public static func value(_ level: StudyLevel, _ metric: ComparisonMetric) -> StudyValue? {
        switch (level, metric) {
        case (.eliteProfessional, .distance): StudyValue(mean: 11_151)
        case (.eliteProfessional, .highSpeed): StudyValue(mean: 842 + 218)
        case (.eliteProfessional, .topSpeed): StudyValue(low: 29.11 / 3.6, high: 31.64 / 3.6)
        case (.lowerProfessional, .distance): StudyValue(mean: 11_037)
        case (.lowerProfessional, .highSpeed): StudyValue(mean: 679 + 135)
        case (.semiProfessional, .distance): StudyValue(mean: 10_479)
        case (.semiProfessional, .highSpeed): StudyValue(mean: 431 + 99)
        case (.regionalAmateur, .distance): StudyValue(mean: 10_265)
        case (.regionalAmateur, .highSpeed): StudyValue(mean: 503 + 148)
        case (.regionalAmateur, .topSpeed): StudyValue(mean: CardReferences.matchPeakSpeedKmh.mean / 3.6)
        default: nil
        }
    }

    /// How much more of a metric one level up meant in studies, as a share of the value: the
    /// largest step measured with one system (Norway +30 % fast running, Bundesliga +25 % sprints
    /// and +3 % distance) down to none (England, Spain per effective minute; no top-speed difference
    /// in Djaoui 2017). From professional football; no amateur study compares adjacent levels.
    public static func step(_ metric: ComparisonMetric) -> ClosedRange<Double> {
        switch metric {
        case .distance: 0...0.03
        case .highSpeed: 0...0.30
        case .sprints: 0...0.25
        case .topSpeed, .accelerations: 0...0
        }
    }
}

/// What it would take to reach the next level on one metric.
public enum LevelGap: Sendable, Hashable {
    /// The nearest more demanding competition in the app: its median, the rise and its share of
    /// the player's value, and how uncertain that median is.
    case competition(name: String, target: Double, difference: Double, percent: Double, uncertainty: Double?)
    /// That median is closer to the player's value than its own uncertainty.
    case sameLevel(name: String)
    /// No more demanding competition in the app: one level up in studies, at most `difference`.
    case studyStep(difference: Double, percent: Double)
    /// Studies found no difference between levels (top speed).
    case noStudyDifference
}

public struct MetricLevels: Sendable, Hashable {
    public var metric: ComparisonMetric
    /// The player's own value on the league rules; `nil` under the minimum minutes.
    public var you: Double?
    /// Competitions in the app: the player's country first, each part most demanding first.
    public var competitions: [CompetitionMedians]
    /// Place of the player's competition in `competitions` on this metric, 1-based.
    public var ownPlace: Int?
    public var gap: LevelGap?

    public var studies: [(level: StudyLevel, value: StudyValue)] {
        StudyLevel.allCases.compactMap { level in StudyLevels.value(level, metric).map { (level, $0) } }
    }
}

/// How demanding the player's competition is among those in the app.
public struct DemandStanding: Sendable, Hashable {
    /// 1 = most demanding.
    public var place: Int
    public var of: Int
    /// The places count only competitions of the player's country.
    public var country: String?
    /// 100 × the mean of median / middle of all competitions over the metrics; 100 = the middle.
    public var index: Int
}

public struct LevelsReport: Sendable, Hashable {
    public var minimumMinutes: Int
    /// The player's match minutes in the window.
    public var minutes: Int
    public var own: CompetitionMedians?
    /// Ranked players in the player's competition, also when too few for a median.
    public var ownPlayers: Int
    public var demand: DemandStanding?
    public var metrics: [MetricLevels]

    public var hasYourValues: Bool { minutes >= minimumMinutes }

    /// With women's values (`ReferenceValues`): the gap lines that rest on levels from studies of men's football are left
    /// out. The gaps between competitions in the app stay: they come from the players' own shared weeks.
    public func withoutMenReferences() -> LevelsReport {
        var copy = self
        copy.metrics = metrics.map { row in
            var row = row
            if let gap = row.gap {
                switch gap {
                case .studyStep, .noStudyDifference: row.gap = nil
                case .competition, .sameLevel: break
                }
            }
            return row
        }
        return copy
    }
    public func levels(_ metric: ComparisonMetric) -> MetricLevels? { metrics.first { $0.metric == metric } }
}

/// Compares the player and their competition with other competitions in the app and with studies
/// (docs/research/LEAGUE_LEVELS.md). Same rules as `LeagueComparison`: matches of at least 30
/// minutes in the last six weeks, players with `LeagueComparison.defaultMinimumMinutes`, no
/// goalkeepers; a competition gets medians from `minimumPlayers` such players.
public enum LeagueLevels {
    public static let minimumPlayers = 5
    public static let metrics: [ComparisonMetric] = [.distance, .highSpeed, .sprints, .topSpeed]

    /// Medians of every competition with at least `minimumPlayers` ranked players who share in it.
    public static func competitions(profiles: [PlayerShareProfile], weeks: [SharedWeekStats], since: Date,
                                    minimumMinutes: Int = LeagueComparison.defaultMinimumMinutes) -> [CompetitionMedians] {
        let groups = Dictionary(grouping: profiles.filter { $0.sharing.appearInCompetition && $0.groupKey != nil }) { $0.groupKey! }
        return groups.compactMap { key, members in
            medians(key: key, members: members, weeks: weeks, since: since, minimumMinutes: minimumMinutes)
        }
        .sorted { $0.key < $1.key }
    }

    /// Ranked players of one competition, also below `minimumPlayers`.
    public static func rankedPlayers(profiles: [PlayerShareProfile], weeks: [SharedWeekStats], since: Date,
                                     minimumMinutes: Int = LeagueComparison.defaultMinimumMinutes) -> Int {
        LeagueComparison.Scorer(profiles: profiles.filter(\.sharing.appearInCompetition), weeks: weeks, since: since,
                                minimumMinutes: minimumMinutes, weights: [:]).ranked.count
    }

    static func medians(key: String, members: [PlayerShareProfile], weeks: [SharedWeekStats], since: Date,
                        minimumMinutes: Int) -> CompetitionMedians? {
        let scorer = LeagueComparison.Scorer(profiles: members, weeks: weeks, since: since, minimumMinutes: minimumMinutes, weights: [:])
        guard scorer.ranked.count >= minimumPlayers else { return nil }
        var medians: [ComparisonMetric: Double] = [:]
        var spreads: [ComparisonMetric: Double] = [:]
        for metric in metrics {
            let values = scorer.ranked.compactMap { scorer.periods[$0.id].map(metric.value) }
            let centre = LeagueComparison.Scorer.centre(values)
            medians[metric] = LeagueComparison.median(values)
            spreads[metric] = centre.spread
        }
        let names = Dictionary(grouping: members.compactMap(\.competition)) { $0 }
        let name = names.max { a, b in a.value.count != b.value.count ? a.value.count < b.value.count : a.key > b.key }?.key ?? key
        let countries = Dictionary(grouping: members.compactMap(\.country)) { $0 }
        let country = countries.max { a, b in a.value.count != b.value.count ? a.value.count < b.value.count : a.key > b.key }?.key
        return CompetitionMedians(key: key, name: name, country: country, players: scorer.ranked.count, medians: medians, spreads: spreads)
    }

    /// The player's country first, each part by `metric`, most demanding first.
    public static func ordered(_ competitions: [CompetitionMedians], by metric: ComparisonMetric, country: String?) -> [CompetitionMedians] {
        competitions.sorted { a, b in
            let aHome = sameCountry(a.country, country), bHome = sameCountry(b.country, country)
            if aHome != bHome { return aHome }
            let am = a.median(metric) ?? 0, bm = b.median(metric) ?? 0
            return am != bm ? am > bm : a.name < b.name
        }
    }

    /// Where the player's competition stands among those of its country (or all, when it is the only
    /// one there), by the mean ratio of its medians to the middle of all competitions.
    public static func demand(of ownKey: String, in competitions: [CompetitionMedians]) -> DemandStanding? {
        guard let own = competitions.first(where: { $0.key == ownKey }) else { return nil }
        let home = competitions.filter { sameCountry($0.country, own.country) }
        let pool = home.count >= 2 ? home : competitions
        guard pool.count >= 2 else { return nil }
        let middles = Dictionary(uniqueKeysWithValues: metrics.map { m in (m, LeagueComparison.median(competitions.compactMap { $0.median(m) })) })
        func index(_ c: CompetitionMedians) -> Double {
            let ratios = metrics.compactMap { m -> Double? in
                guard let value = c.median(m), let middle = middles[m], middle > 0 else { return nil }
                return value / middle
            }
            return ratios.isEmpty ? 0 : 100 * ratios.reduce(0, +) / Double(ratios.count)
        }
        let mine = index(own)
        let place = 1 + pool.filter { $0.key != ownKey && index($0) > mine }.count
        return DemandStanding(place: place, of: pool.count, country: home.count >= 2 ? own.country : nil, index: Int(mine.rounded()))
    }

    /// The nearest competition above both the player's value and their own competition's median
    /// (their country first); without one, one level up in studies as a share of the player's value.
    public static func gap(_ metric: ComparisonMetric, you: Double, own: CompetitionMedians?,
                           competitions: [CompetitionMedians], country: String?) -> LevelGap? {
        guard you > 0 else { return nil }
        let floor = max(you, own?.median(metric) ?? 0)
        let above = competitions.filter { $0.key != own?.key && ($0.median(metric) ?? 0) > floor }
        let home = above.filter { sameCountry($0.country, country) }
        if let target = (home.isEmpty ? above : home).min(by: { ($0.median(metric) ?? 0) < ($1.median(metric) ?? 0) }),
           let median = target.median(metric) {
            let uncertainty = target.uncertainty(metric)
            if let uncertainty, median - you <= uncertainty { return .sameLevel(name: target.name) }
            return .competition(name: target.name, target: median, difference: median - you,
                                percent: (median - you) / you * 100, uncertainty: uncertainty)
        }
        let step = StudyLevels.step(metric)
        guard step.upperBound > 0 else { return .noStudyDifference }
        return .studyStep(difference: you * step.upperBound, percent: step.upperBound * 100)
    }

    /// The whole comparison: `you` are the player's own shared weeks (or the same built from their
    /// sessions), `competitions` those with medians, the player's own among them when it has enough.
    public static func report(you weeks: [SharedWeekStats], since: Date, ownKey: String?, ownPlayers: Int, country: String?,
                              competitions: [CompetitionMedians],
                              minimumMinutes: Int = LeagueComparison.defaultMinimumMinutes) -> LevelsReport {
        let stats = SharedPeriodStats(weeks.filter { $0.weekStart >= since })
        let minutes = Int(stats.matches.minutes.rounded())
        let own = ownKey.flatMap { key in competitions.first { $0.key == key } }
        let country = country ?? own?.country
        let rows = metrics.map { metric -> MetricLevels in
            let you = minutes >= minimumMinutes ? metric.value(stats) : nil
            let list = ordered(competitions, by: metric, country: country)
            return MetricLevels(metric: metric, you: you, competitions: list,
                                ownPlace: own.flatMap { o in list.firstIndex { $0.key == o.key }.map { $0 + 1 } },
                                gap: you.flatMap { gap(metric, you: $0, own: own, competitions: competitions, country: country) })
        }
        return LevelsReport(minimumMinutes: minimumMinutes, minutes: minutes, own: own,
                            ownPlayers: own?.players ?? ownPlayers,
                            demand: ownKey.flatMap { demand(of: $0, in: competitions) }, metrics: rows)
    }

    static func sameCountry(_ a: String?, _ b: String?) -> Bool {
        guard let a, let b else { return false }
        return a.caseInsensitiveCompare(b) == .orderedSame
    }
}
