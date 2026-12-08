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

    /// 50 + 10 z, clamped to 1–99 like the card (FITNESS.md §2.11 B): 50 is the reference mean, 10 points one
    /// standard deviation [Turner 2019].
    public var tScore: Double? { z.map(PlayerRatingCalculator.tScore) }
    /// The card's 1–99 number: `PlayerRatingCalculator.cardNumber`.
    public var card: Int? { z.map(PlayerRatingCalculator.cardNumber) }
}

/// What a card shows: an overall number and six attributes.
public struct PlayerRating: Hashable, Sendable {
    /// `nil` for goalkeepers (running data says little about them) and with fewer than
    /// `PlayerRatingCalculator.minimumAttributes` scored running attributes.
    public var overall: Int?
    /// The overall as a T-score (mean of the scored z values).
    public var overallT: Double?
    public var scores: [CardAttribute: AttributeScore]
    /// Fewer than `PlayerRatingCalculator.settledMatches` matches, or a T-score still uncertain by
    /// more than `PlayerRatingCalculator.settledBand` points.
    public var isProvisional: Bool
    /// Qualifying matches behind the per-90 attributes.
    public var matches: Int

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
/// relabelling that keeps "about 72 = typical amateur", so +1 SD is 84 and +2 SD 96. The overall is
/// the plain mean of the scored running attributes; regularity never counts. Not a scouting grade,
/// and not validated: no validated composite rating from match tracking exists.
public enum PlayerRatingCalculator {
    /// The card number of the reference mean.
    public static let cardCentre = 72.0
    /// Card points per reference standard deviation.
    public static let cardPointsPerSD = 12.0
    /// An overall needs at least this many scored running attributes, top speed among them.
    public static let minimumAttributes = 3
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
                             position: PlayingPosition?) -> AttributeScore? {
        let finite = perMatch.filter(\.isFinite)
        guard value.isFinite, !finite.isEmpty else { return nil }
        let n = Double(finite.count)
        guard let reference = CardReferences.reference(attribute, position: position), reference.sd > 0 else {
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
        return AttributeScore(value: value, samples: finite.count, z: z, shrinkage: shrinkage,
                              band: 10 * (within / n.squareRoot()) / reference.sd)
    }

    /// The card for `season`: its qualifying matches (`SeasonCalculator.qualifyingMatches`) for the running
    /// attributes, sessions per week over the six weeks up to `regularityEnd` for regularity.
    public static func rating(summaries: [SessionSummary], season: Season, position: PlayingPosition?, now: Date,
                              calendar: Calendar = Trends.weekCalendar()) -> PlayerRating {
        let matches = SeasonCalculator.qualifyingMatches(summaries.filter { season.contains($0.startDate) })
        let perWeek = sessionsPerWeek(summaries, now: regularityEnd(season: season, now: now), calendar: calendar)
        return rating(matches: matches, sessionsPerWeek: perWeek, position: position)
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

    /// `matches` are the qualifying matches; per-90 attributes appear once they add up to 90 minutes.
    public static func rating(matches: [SessionSummary], sessionsPerWeek: Double?, position: PlayingPosition?) -> PlayerRating {
        var scores: [CardAttribute: AttributeScore] = [:]
        let speeds = matches.compactMap(\.sustainedTopSpeed).filter { $0 > 0 }.map { $0 * 3.6 }
        if !speeds.isEmpty {
            scores[.speed] = score(.speed, value: speeds.reduce(0, +) / Double(speeds.count), perMatch: speeds, position: position)
        }

        if let per90 = SeasonCalculator.per90(matches) {
            func perNinety(_ list: [SessionSummary], _ value: (SessionSummary) -> Double) -> [Double] {
                list.map { value($0) / SeasonCalculator.playedMinutes(of: $0) * 90 }
            }
            let fast: (SessionSummary) -> Double = { SeasonCalculator.highSpeed($0) - SeasonCalculator.sprintMeters($0) }
            scores[.stamina] = score(.stamina, value: per90.kilometres, perMatch: perNinety(matches) { $0.meters / 1000 },
                                     position: position)
            scores[.fastRunning] = score(.fastRunning, value: per90.highSpeedMeters - per90.sprintMeters,
                                         perMatch: perNinety(matches, fast), position: position)
            scores[.sprints] = score(.sprints, value: per90.sprintMeters,
                                     perMatch: perNinety(matches, SeasonCalculator.sprintMeters), position: position)
            if let accelerations = per90.accelerations {
                let withAccelerations = matches.filter { $0.accelerations != nil }
                scores[.bursts] = score(.bursts, value: accelerations,
                                        perMatch: perNinety(withAccelerations) { Double($0.accelerations ?? 0) },
                                        position: position)
            }
        }
        if let perWeek = sessionsPerWeek {
            scores[.regularity] = AttributeScore(value: perWeek, samples: regularityWeeks)
        }

        let counted = scores.filter { $0.key.isPhysical && $0.value.z != nil }
        var overall: Int?
        var overallT: Double?
        if position != .goalkeeper, counted.count >= minimumAttributes, counted[.speed] != nil {
            let meanZ = counted.values.reduce(0) { $0 + ($1.z ?? 0) } / Double(counted.count)
            overall = cardNumber(meanZ)
            overallT = tScore(meanZ)
        }
        let uncertain = counted.values.contains { ($0.band ?? 0) > settledBand }
        return PlayerRating(overall: overall, overallT: overallT, scores: scores,
                            isProvisional: !matches.isEmpty && (matches.count < settledMatches || uncertain),
                            matches: matches.count)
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
