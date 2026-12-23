import Foundation

/// The six numbers on the player card, all from the player's own recordings.
public enum CardAttribute: String, CaseIterable, Codable, Sendable {
    /// Typical top speed in a match (mean of the matches' 2-s peaks), km/h.
    case speed
    /// Metres above 25.2 km/h per 90 minutes.
    case sprints
    /// Metres at 19.8–25.2 km/h per 90 minutes.
    case fastRunning
    /// Accelerations (`AccelerationAnalyzer`) per 90 minutes; no published reference fits the watch,
    /// so it is shown, not scored.
    case bursts
    /// Kilometres per 90 minutes.
    case stamina
    /// Sessions per week over the last six weeks; shown, never part of the overall.
    case regularity

    /// The running attributes the overall is the mean of.
    public var isPhysical: Bool { self != .regularity }
}

/// One attribute: the raw value and, when a reference exists, its standardised score.
public struct AttributeScore: Hashable, Sendable {
    /// km/h, km per 90, metres per 90, accelerations per 90 or sessions per week.
    public var value: Double
    /// Matches (or weeks for regularity) behind the value.
    public var samples: Int
    /// z against the reference after shrinkage; `nil` without a reference.
    public var z: Double?
    /// Empirical-Bayes shrinkage factor B (0 = none, 1 = all the way to the reference mean).
    public var shrinkage: Double?
    /// Half-width of the 68 % band of the T-score, in T points.
    public var band: Double?
    /// Fast running and sprints: where the value stands against the range of the two amateur references. The
    /// distribution of these metres is strongly skewed, so they get a band in words and no T-score (package B7b).
    /// `z`, `shrinkage` and `band` stay for the "provisional" rule, which asks how much a match-to-match spread can move it.
    public var rangeBand: CardReferences.Band?
    public var range: CardReferences.Range?

    /// 50 + 10 z, clamped to 1–99 like the card (FITNESS.md §2.11 B): 50 is the reference mean, 10 points one
    /// standard deviation [Turner 2019]. `nil` for a banded attribute.
    public var tScore: Double? { rangeBand == nil ? z.map(PlayerRatingCalculator.tScore) : nil }
    /// The card's 1–99 number: `PlayerRatingCalculator.cardNumber`. `nil` for a banded attribute.
    public var card: Int? { rangeBand == nil ? z.map(PlayerRatingCalculator.cardNumber) : nil }
}

/// What a card shows: an overall number and six attributes.
public struct PlayerRating: Hashable, Sendable {
    /// `nil` for goalkeepers (running data says little about them), when the card does not compare the player with a
    /// reference ("I play for fun") and unless all three dimensions are there: stamina, top speed and the bands of
    /// fast running and sprints.
    public var overall: Int?
    /// The overall as a T-score (mean of the scored z values).
    public var overallT: Double?
    public var scores: [CardAttribute: AttributeScore]
    /// Fewer than `PlayerRatingCalculator.settledMatches` matches, or a T-score still uncertain by
    /// more than `PlayerRatingCalculator.settledBand` points.
    public var isProvisional: Bool
    /// Qualifying matches behind the per-90 attributes.
    public var matches: Int
    /// Whether and why the card compares the numbers with a reference.
    public var comparison: Comparison = .compared

    public enum Comparison: String, Hashable, Sendable {
        case compared
        /// "I play for fun": the player asked for no comparison.
        case playForFun
        /// The running references of outfield players say nothing about a goalkeeper.
        case goalkeeper
        /// The season has qualifying matches but none that is 11 a side, 60 minutes or more and not a veterans match:
        /// the card shows the player's own numbers.
        case noComparableMatches
        /// "Values from: women's football": the references are from men's football, so the card shows the player's own
        /// numbers (`ReferenceValues.comparesWithMenReferences`).
        case noWomensReference
    }

    /// The card numbers of the scored attributes.
    public var attributes: [CardAttribute: Int] { scores.compactMapValues(\.card) }
    public func value(_ attribute: CardAttribute) -> Int? { scores[attribute]?.card }
    public func score(_ attribute: CardAttribute) -> AttributeScore? { scores[attribute] }
}

extension PlayerRating {
    /// Why the card is still provisional: too few matches, or matches that still differ too much (`settledBand`);
    /// `nil` when it is settled. A band that rests on the default spread says nothing about the player's matches,
    /// so it names the matches that settle it instead of calling them uneven.
    public func provisionalNote(_ s: PlayerCardStrings) -> String? {
        guard isProvisional else { return nil }
        guard let needed = matchesToSettle else { return s.provisionalUneven }
        return s.provisional(needed)
    }

    /// The matches the card needs while only the default spread keeps it provisional: at least `settledMatches`,
    /// and enough for every such band to reach `settledBand` (a band falls with √n). `nil` when an unsettled band
    /// already uses the player's own spread: then their matches do differ too much. Read it only while provisional.
    var matchesToSettle: Int? {
        let settled = PlayerRatingCalculator.settledBand
        var needed = PlayerRatingCalculator.settledMatches
        for score in scores.values where score.z != nil {
            guard let band = score.band, band > settled else { continue }
            guard score.samples < PlayerRatingCalculator.ownVariationMatches else { return nil }
            let settles = Int((Double(score.samples) * (band / settled) * (band / settled)).rounded(.up))
            needed = max(needed, matches + min(settles, PlayerRatingCalculator.ownVariationMatches) - score.samples)
        }
        return needed
    }
}

/// Standardised scores against published amateur match data (docs/research/PLAYER_CARD.md,
/// FITNESS.md §2.11). For each attribute with a reference: z = (value − reference mean) /
/// reference SD, shrunk towards 0 for few matches with B = (σw²/n) / (σw²/n + σb²) [Efron & Morris
/// 1975], T = 50 + 10 z [Turner 2019]. The card prints 72 + 12 z (= 72 + 1.2 · (T − 50)): a plain
/// relabelling that keeps "about 72 = typical amateur", so +1 SD is 84 and +2 SD 96. Fast running and sprints get no
/// T-score but a band against the range of two amateur studies (`CardReferences.range`). The overall is the plain mean
/// of three dimensions (decision Q3, 19 Dec 2026): stamina, top speed, and fast running with sprints, whose two bands
/// count as -1, 0 or +1 standard deviation (our choice); regularity never counts. Not a scouting grade,
/// and not validated: no validated composite rating from match tracking exists.
public enum PlayerRatingCalculator {
    /// The card number of the reference mean.
    public static let cardCentre = 72.0
    /// Card points per reference standard deviation.
    public static let cardPointsPerSD = 12.0
    /// The reference compares only matches of at least this many played minutes: every reference is from whole
    /// matches, and substitutes cover more fast running per minute (note 11, the row on per-90 numbers from matches of
    /// 30 minutes, which advises 60 minutes for the comparison).
    /// The limit itself is the research's estimate, not a measured threshold. The player's own season sums keep
    /// `SeasonCalculator.minimumAppearanceMinutes`.
    public static let minimumComparisonMinutes = LiteratureBenchmarks.minComparisonMinutes
    /// Provisional until this many matches.
    public static let settledMatches = 3
    /// Provisional while any T-score's 68 % band is wider than ± this.
    public static let settledBand = 5.0
    /// The player's own match-to-match variation replaces the default from this many matches.
    public static let ownVariationMatches = 6
    public static let regularityWeeks = 6

    /// 72 + 12 z, clamped to 1–99.
    public static func cardNumber(_ z: Double) -> Int {
        guard z.isFinite else { return 1 }
        return Int(min(99, max(1, (cardCentre + cardPointsPerSD * z).rounded())))
    }

    /// 50 + 10 z, clamped to 1–99.
    public static func tScore(_ z: Double) -> Double {
        guard z.isFinite else { return 1 }
        return min(99, max(1, 50 + 10 * z))
    }

    /// Scores one attribute: `value` is the season value (pooled per 90, or the mean match peak),
    /// `perMatch` one value per qualifying match for the player's own variation. `nil` z when the
    /// attribute has no reference.
    public static func score(_ attribute: CardAttribute, value: Double, perMatch: [Double],
                             position: PlayingPosition?, compare: Bool = true) -> AttributeScore? {
        let finite = perMatch.filter(\.isFinite)
        guard value.isFinite, !finite.isEmpty else { return nil }
        let n = Double(finite.count)
        guard compare, position != .goalkeeper,
              let reference = CardReferences.reference(attribute, position: position), reference.sd > 0 else {
            return AttributeScore(value: value, samples: finite.count)
        }
        var within = CardReferences.withinShare(attribute) * reference.mean
        if finite.count >= ownVariationMatches {
            let mean = finite.reduce(0, +) / n
            within = (finite.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / (n - 1)).squareRoot()
        }
        let noise = within * within / n
        let shrinkage = noise / (noise + reference.sd * reference.sd)
        let z = (1 - shrinkage) * (value - reference.mean) / reference.sd
        var score = AttributeScore(value: value, samples: finite.count, z: z, shrinkage: shrinkage,
                                   band: 10 * (within / n.squareRoot()) / reference.sd)
        if attribute == .fastRunning || attribute == .sprints, let range = CardReferences.range(attribute, position: position) {
            score.range = range
            score.rangeBand = range.band(of: value)
        }
        return score
    }

    /// The matches the card compares with a reference: qualifying matches (`SeasonCalculator.qualifyingMatches`) of at
    /// least `minimumComparisonMinutes` played minutes that are 11 a side and not veterans matches (decision C16).
    public static func comparisonMatches(_ summaries: [SessionSummary]) -> [SessionSummary] {
        SeasonCalculator.qualifyingMatches(summaries).filter {
            SeasonCalculator.playedMinutes(of: $0) >= minimumComparisonMinutes && ReferenceRule.isComparable($0)
        }
    }

    /// The card for `season`: its comparison matches (`comparisonMatches`) for the running attributes, sessions per week
    /// over the six weeks up to `regularityEnd` for regularity. Without a comparison match the qualifying matches give
    /// the player's own numbers (`Comparison.noComparableMatches`). `compare` false ("I play for fun") leaves the numbers
    /// without a reference. With women's values (`values`) every reference is from men's football: the card shows the
    /// player's own numbers of all qualifying matches, without bands, T-scores and overall (`Comparison.noWomensReference`).
    public static func rating(summaries: [SessionSummary], season: Season, position: PlayingPosition?, now: Date,
                              compare: Bool = true, values: ReferenceValues = .men,
                              calendar: Calendar = Trends.weekCalendar()) -> PlayerRating {
        let inSeason = summaries.filter { season.contains($0.startDate) }
        let comparable = comparisonMatches(inSeason)
        let perWeek = sessionsPerWeek(summaries, now: regularityEnd(season: season, now: now), calendar: calendar)
        if compare, !values.comparesWithMenReferences {
            return rating(matches: SeasonCalculator.qualifyingMatches(inSeason), sessionsPerWeek: perWeek, position: position,
                          compare: false, reason: .noWomensReference)
        }
        // A veterans, small-sided or substitute player keeps a card: their own numbers, without a comparison. A season
        // without any qualifying match has nothing to explain yet and stays on the usual path.
        let own = SeasonCalculator.qualifyingMatches(inSeason)
        if comparable.isEmpty, !own.isEmpty {
            return rating(matches: own, sessionsPerWeek: perWeek, position: position, compare: false,
                          reason: !compare ? .playForFun : (position == .goalkeeper ? .goalkeeper : .noComparableMatches))
        }
        return rating(matches: comparable, sessionsPerWeek: perWeek, position: position, compare: compare)
    }

    /// Where the six weeks of regularity end (decision O7, 4 Dec 2026): `now` in the running season, the last second
    /// of a past one (`Season.end` is exclusive), so a past season's card counts its own last six weeks.
    static func regularityEnd(season: Season, now: Date) -> Date {
        now < season.end ? now : season.end.addingTimeInterval(-1)
    }

    /// The season the card shows for `season` (decision O10, 4 Dec 2026). The running season shows the season before
    /// it, with that season's label, until it has per-90 numbers of its own (`SeasonCalculator.minimumMatchMinutes`
    /// of qualifying matches), as long as the season before has a qualifying match: a new season's card would
    /// otherwise show dashes through the pre-season. Every other season shows itself.
    public static func cardSeason(for season: Season, summaries: [SessionSummary], now: Date,
                                  calendar: Calendar = Trends.weekCalendar()) -> Season {
        guard season.contains(now) else { return season }
        let own = SeasonCalculator.qualifyingMatches(summaries.filter { season.contains($0.startDate) })
        guard SeasonCalculator.per90(own) == nil else { return season }
        let previous = season.previous(calendar: calendar)
        let before = SeasonCalculator.qualifyingMatches(summaries.filter { previous.contains($0.startDate) })
        return before.isEmpty ? season : previous
    }

    /// `matches` are the comparison matches (`comparisonMatches`); per-90 attributes appear once they add up to 90
    /// minutes. `compare` false leaves every number without a reference and the card without an overall; `reason`
    /// says why (the player's choice unless the caller names another).
    public static func rating(matches: [SessionSummary], sessionsPerWeek: Double?, position: PlayingPosition?,
                              compare: Bool = true, reason: PlayerRating.Comparison = .playForFun) -> PlayerRating {
        var scores: [CardAttribute: AttributeScore] = [:]
        let speeds = matches.compactMap(\.sustainedTopSpeed).filter { $0 > 0 }.map { $0 * 3.6 }
        if !speeds.isEmpty {
            scores[.speed] = score(.speed, value: speeds.reduce(0, +) / Double(speeds.count), perMatch: speeds,
                                   position: position, compare: compare)
        }

        if let per90 = SeasonCalculator.per90(matches) {
            func perNinety(_ list: [SessionSummary], _ value: (SessionSummary) -> Double) -> [Double] {
                list.map { value($0) / SeasonCalculator.playedMinutes(of: $0) * 90 }
            }
            let fast: (SessionSummary) -> Double = { SeasonCalculator.ownHighSpeed($0) - SeasonCalculator.ownSprintMeters($0) }
            scores[.stamina] = score(.stamina, value: per90.kilometres, perMatch: perNinety(matches) { $0.meters / 1000 },
                                     position: position, compare: compare)
            scores[.fastRunning] = score(.fastRunning, value: per90.highSpeedMeters - per90.sprintMeters,
                                         perMatch: perNinety(matches, fast), position: position, compare: compare)
            scores[.sprints] = score(.sprints, value: per90.sprintMeters,
                                     perMatch: perNinety(matches, SeasonCalculator.ownSprintMeters), position: position,
                                     compare: compare)
            if let accelerations = per90.accelerations {
                let withAccelerations = matches.filter { $0.accelerations != nil }
                scores[.bursts] = score(.bursts, value: accelerations,
                                        perMatch: perNinety(withAccelerations) { Double($0.accelerations ?? 0) },
                                        position: position, compare: compare)
            }
        }
        if let perWeek = sessionsPerWeek {
            scores[.regularity] = AttributeScore(value: perWeek, samples: regularityWeeks)
        }

        let counted = scores.filter { $0.key.isPhysical && $0.value.z != nil }
        var overall: Int?
        var overallT: Double?
        if let meanZ = overallZ(scores) {
            overall = cardNumber(meanZ)
            overallT = tScore(meanZ)
        }
        let uncertain = counted.values.contains { ($0.band ?? 0) > settledBand }
        let comparison: PlayerRating.Comparison = !compare ? reason : (position == .goalkeeper ? .goalkeeper : .compared)
        return PlayerRating(overall: overall, overallT: overallT, scores: scores,
                            isProvisional: compare && position != .goalkeeper && !matches.isEmpty && (matches.count < settledMatches || uncertain),
                            matches: matches.count, comparison: comparison)
    }

    /// The mean of the three dimensions with equal weight (decision Q3): stamina z, top-speed z and the high-speed
    /// dimension, the mean of the standard scores of the fast-running and sprint bands (-1, 0, +1, our choice).
    /// `nil` unless all three are there, and for a goalkeeper or a card without comparison (no scores then).
    static func overallZ(_ scores: [CardAttribute: AttributeScore]) -> Double? {
        guard let speed = scores[.speed]?.z, let stamina = scores[.stamina]?.z,
              let fast = scores[.fastRunning]?.rangeBand, let sprint = scores[.sprints]?.rangeBand else { return nil }
        let highSpeed = (fast.standardScore + sprint.standardScore) / 2
        return (stamina + speed + highSpeed) / 3
    }

    /// Sessions in the last `regularityWeeks` weeks divided by that many weeks; `nil` with no
    /// session at all yet, so a new player does not start with zero.
    public static func sessionsPerWeek(_ summaries: [SessionSummary], now: Date, calendar: Calendar = Trends.weekCalendar()) -> Double? {
        guard !summaries.isEmpty,
              let start = calendar.date(byAdding: .day, value: -7 * regularityWeeks, to: now) else { return nil }
        let count = summaries.filter { $0.startDate > start && $0.startDate <= now }.count
        return Double(count) / Double(regularityWeeks)
    }
}

/// The picture on the player card, kept on the phone and in backups only.
public struct PlayerPhoto: Hashable, Sendable {
    /// PNG with transparency when the person was cut out, otherwise JPEG.
    public var image: Data
    /// The background was removed, so the card draws the person over its own background.
    public var isCutout: Bool

    public init(image: Data, isCutout: Bool) {
        self.image = image
        self.isCutout = isCutout
    }

    /// One flag byte, then the image: the file on the phone and the backup section.
    public func encoded() -> Data {
        var data = Data([isCutout ? 1 : 0])
        data.append(image)
        return data
    }

    public static func decode(_ data: Data) -> PlayerPhoto? {
        guard data.count > 1, let flag = data.first, flag <= 1 else { return nil }
        return PlayerPhoto(image: Data(data.dropFirst()), isCutout: flag == 1)
    }
}
