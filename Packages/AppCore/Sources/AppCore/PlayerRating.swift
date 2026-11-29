import Foundation

/// The six numbers on the player card, all from the player's own recordings.
public enum CardAttribute: String, CaseIterable, Codable, Sendable {
    /// Top speed of the season, km/h.
    case speed
    /// Sprints (runs above the sprint zone) per 90 minutes.
    case sprints
    /// Metres above 19.8 km/h per 90 minutes.
    case fastRunning
    /// Accelerations (`AccelerationAnalyzer`) per 90 minutes.
    case bursts
    /// Kilometres per 90 minutes.
    case stamina
    /// Sessions per week over the last six weeks.
    case regularity
}

/// What a card shows: an overall number and up to six attributes, each 1–99.
public struct PlayerRating: Hashable, Sendable {
    /// `nil` for goalkeepers (running data says little about them) and when fewer than
    /// `PlayerRatingCalculator.minimumAttributes` attributes are known.
    public var overall: Int?
    /// Missing attributes have no data yet (no session, under 90 minutes, older recordings).
    public var attributes: [CardAttribute: Int]
    /// Fewer than `PlayerRatingCalculator.provisionalMinutes` minutes behind the per-90 numbers.
    public var isProvisional: Bool

    public func value(_ attribute: CardAttribute) -> Int? { attributes[attribute] }
}

/// The raw values the scores come from.
public struct PlayerRatingInput: Hashable, Sendable {
    public var topSpeedKmh: Double?
    public var per90: Per90?
    /// Minutes the per-90 numbers are based on.
    public var per90Minutes: Double
    public var sessionsPerWeek: Double?
    public var position: PlayingPosition?

    public init(topSpeedKmh: Double?, per90: Per90?, per90Minutes: Double, sessionsPerWeek: Double?, position: PlayingPosition?) {
        self.topSpeedKmh = topSpeedKmh
        self.per90 = per90
        self.per90Minutes = per90Minutes
        self.sessionsPerWeek = sessionsPerWeek
        self.position = position
    }
}

/// Maps the player's numbers onto 1–99 with fixed anchors from published amateur and
/// professional match data (docs/research/PLAYER_CARD.md): about 72 is a typical amateur match
/// value, the high 90s the professional end. Between anchors the score is linear, outside it is
/// clamped. Not a scouting grade: GPS at 1 Hz under-reads short sprints, so the running numbers
/// lean low for everyone.
public enum PlayerRatingCalculator {
    /// Below this the per-90 numbers still move a lot (three full matches).
    public static let provisionalMinutes = 270.0
    /// An overall needs at least this many known attributes.
    public static let minimumAttributes = 4
    public static let regularityWeeks = 6

    /// (value, score) pairs in ascending value order.
    public static let anchors: [CardAttribute: [(value: Double, score: Double)]] = [
        // Amateur match peak ≈ 28–29 km/h, professional ≈ 31 km/h, elite season peak ≈ 33 km/h.
        .speed: [(18, 20), (24, 50), (28.5, 72), (31, 86), (33, 94), (35, 99)],
        // Inferred from sprint distance (amateur 148 ± 111 m above 25.2 km/h) and ~15 m per sprint.
        .sprints: [(1, 25), (4, 50), (9, 72), (14, 85), (22, 97)],
        // Amateur ≈ 650 m above 19.8 km/h; professional ≈ 770–1 300 m.
        .fastRunning: [(100, 25), (350, 50), (650, 72), (900, 85), (1300, 97)],
        // App-specific threshold (2 m/s² at 1 Hz), no published amateur counts: anchored on our own data.
        .bursts: [(8, 25), (18, 50), (28, 72), (38, 85), (55, 97)],
        // Amateur 10.3 ± 1.0 km per match; professional 9–14 km.
        .stamina: [(6, 25), (8, 50), (10.3, 72), (11.5, 85), (13, 97)],
        // Typical amateur week: two team sessions and a match.
        .regularity: [(0, 1), (0.5, 25), (1, 45), (2, 70), (3, 87), (4, 97)],
    ]

    /// Score 1–99 for a raw value.
    public static func score(_ attribute: CardAttribute, _ value: Double) -> Int {
        guard value.isFinite, let points = anchors[attribute], let first = points.first, let last = points.last else { return 1 }
        let raw: Double
        if value <= first.value {
            raw = first.score
        } else if value >= last.value {
            raw = last.score
        } else {
            let upper = points.firstIndex { $0.value >= value } ?? points.count - 1
            let a = points[upper - 1], b = points[upper]
            raw = a.score + (value - a.value) / (b.value - a.value) * (b.score - a.score)
        }
        return Int(min(99, max(1, raw.rounded())))
    }

    /// How much each attribute counts in the overall, by position. Each set adds up to 1.
    public static func weights(for position: PlayingPosition?) -> [CardAttribute: Double] {
        switch position {
        case .forward?:
            return [.speed: 0.25, .sprints: 0.20, .fastRunning: 0.15, .bursts: 0.15, .stamina: 0.05, .regularity: 0.20]
        case .midfielder?:
            return [.speed: 0.10, .sprints: 0.10, .fastRunning: 0.15, .bursts: 0.20, .stamina: 0.25, .regularity: 0.20]
        case .defender?:
            return [.speed: 0.20, .sprints: 0.15, .fastRunning: 0.15, .bursts: 0.15, .stamina: 0.15, .regularity: 0.20]
        case .goalkeeper?, nil:
            let even = 1.0 / Double(CardAttribute.allCases.count)
            return Dictionary(uniqueKeysWithValues: CardAttribute.allCases.map { ($0, even) })
        }
    }

    public static func rating(_ input: PlayerRatingInput) -> PlayerRating {
        var attributes: [CardAttribute: Int] = [:]
        if let top = input.topSpeedKmh, top > 0 { attributes[.speed] = score(.speed, top) }
        if let per90 = input.per90 {
            attributes[.sprints] = score(.sprints, per90.sprints)
            attributes[.fastRunning] = score(.fastRunning, per90.highSpeedMeters)
            attributes[.stamina] = score(.stamina, per90.kilometres)
            if let bursts = per90.accelerations { attributes[.bursts] = score(.bursts, bursts) }
        }
        if let perWeek = input.sessionsPerWeek { attributes[.regularity] = score(.regularity, perWeek) }

        var overall: Int?
        if input.position != .goalkeeper, attributes.count >= minimumAttributes {
            let weights = weights(for: input.position)
            let known = attributes.keys.reduce(0) { $0 + (weights[$1] ?? 0) }
            if known > 0 {
                let sum = attributes.reduce(0) { $0 + Double($1.value) * (weights[$1.key] ?? 0) }
                overall = Int(min(99, max(1, (sum / known).rounded())))
            }
        }
        return PlayerRating(overall: overall, attributes: attributes,
                            isProvisional: input.per90 != nil && input.per90Minutes < provisionalMinutes)
    }

    /// The card for a season: top speed of the season, its per-90 numbers (matches when they add up
    /// to 90 minutes, otherwise all sessions) and sessions per week over the last six weeks.
    public static func rating(summaries: [SessionSummary], season: Season, position: PlayingPosition?, now: Date,
                              calendar: Calendar = Trends.weekCalendar()) -> PlayerRating {
        let summary = SeasonCalculator.summary(summaries, season: season, calendar: calendar)
        let inSeason = summaries.filter { season.contains($0.startDate) }
        let basis = summary.per90Basis == .matches ? inSeason.filter { $0.kind == .match } : inSeason
        let minutes = basis.reduce(0) { $0 + SeasonCalculator.playedMinutes(of: $1) }
        return rating(PlayerRatingInput(
            topSpeedKmh: summary.sessions > 0 ? summary.topSpeed * 3.6 : nil,
            per90: summary.per90,
            per90Minutes: minutes,
            sessionsPerWeek: sessionsPerWeek(summaries, now: now, calendar: calendar),
            position: position
        ))
    }

    /// Sessions in the last `regularityWeeks` weeks divided by that many weeks; `nil` with no
    /// session at all yet, so a new player does not start with a 1.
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
