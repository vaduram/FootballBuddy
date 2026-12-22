import Foundation

/// Published match values, shown only as context next to the player's own numbers: never a
/// score or a rank. High-speed and sprint distances are left out on purpose: the studies used
/// 10 Hz GPS vests, the watch records at 1 Hz, and 1 Hz GPS underestimates short fast efforts,
/// so those numbers would not be comparable.
public enum LiteratureBenchmarks {
    public enum Level: String, Sendable, CaseIterable {
        case amateur
    }

    public enum Metric: String, Sendable, CaseIterable {
        /// Kilometres in a full match.
        case distanceKm
        /// Metres per minute of play. Every reference is from whole matches and substitutes cover more fast running per
        /// minute (+15–25 %, note 11), so a short appearance is not comparable: only matches of `minComparisonMinutes`
        /// or more are compared.
        case metersPerMinute
    }

    public struct Source: Sendable, Equatable {
        public let citation: String
        public let doi: String
        /// One line on who was measured, so the player can judge how close it is to them.
        public let sample: String
    }

    public struct Range: Sendable, Equatable {
        public let position: PlayingPosition
        public let level: Level
        public let metric: Metric
        /// Mean ± 1 SD of the positions the study reports, merged where one app position covers two.
        public let low: Double
        public let high: Double
        public let source: Source

        public func contains(_ value: Double) -> Bool { (low...high).contains(value) }
    }

    public static let miguel2022 = Source(
        citation: "Miguel M, Oliveira R, Brito JP, Loureiro N, García-Rubio J, Ibáñez SJ. External match load in amateur soccer. Healthcare 2022;10(4):594",
        doi: "10.3390/healthcare10040594",
        sample: "20 players of one Portuguese regional-league team, 23 matches, 10 Hz GPS"
    )

    /// Miguel et al. 2022, table 1 (full matches): central defender 9443 ± 547 m and
    /// 96.5 ± 5.2 m/min, full back 10129 ± 704 and 103.8 ± 7.2, central midfielder 11020 ± 720
    /// and 112.7 ± 7.5, wide midfielder 10003 ± 1004 and 101.9 ± 9.8, forward 10906 ± 844 and
    /// 110.9 ± 9.3. Defender = central defender + full back, midfielder = central + wide.
    public static let ranges: [Range] = [
        Range(position: .defender, level: .amateur, metric: .distanceKm, low: 8.9, high: 10.8, source: miguel2022),
        Range(position: .defender, level: .amateur, metric: .metersPerMinute, low: 91, high: 111, source: miguel2022),
        Range(position: .midfielder, level: .amateur, metric: .distanceKm, low: 9.0, high: 11.7, source: miguel2022),
        Range(position: .midfielder, level: .amateur, metric: .metersPerMinute, low: 92, high: 120, source: miguel2022),
        Range(position: .forward, level: .amateur, metric: .distanceKm, low: 10.1, high: 11.8, source: miguel2022),
        Range(position: .forward, level: .amateur, metric: .metersPerMinute, low: 102, high: 120, source: miguel2022),
    ]

    /// `nil` for goalkeepers and an unknown position: there is nothing fair to show then.
    public static func range(position: PlayingPosition?, metric: Metric, level: Level = .amateur) -> Range? {
        guard let position else { return nil }
        return ranges.first { $0.position == position && $0.metric == metric && $0.level == level }
    }

    /// Matches shorter than this stay out of the card, the per-90 numbers and the trends (the player's own sums).
    public static let minMatchMinutes = 30.0

    /// Matches shorter than this are not compared with a reference: a short appearance gives a m/min that mostly
    /// reflects fresh legs, and the references are whole matches. The limit is the research's estimate (note 11), not a
    /// measured threshold (decision C16).
    public static let minComparisonMinutes = 60.0

    /// The context line for one match, or `nil` when there is no fair comparison.
    public static func matchContext(position: PlayingPosition?, meters: Double, activeSeconds: Double,
                                    language: AppLanguage = .current) -> String? {
        guard activeSeconds >= minComparisonMinutes * 60, meters > 0,
              let range = range(position: position, metric: .metersPerMinute), let position else { return nil }
        let strings = L10n.fitness(language)
        let yours = Int((meters / (activeSeconds / 60)).rounded())
        return strings.benchmarkMatchLine(yours, strings.positionPlural(position), Int(range.low), Int(range.high))
    }

    /// The context line for one saved match; `nil` for a match the card leaves out (imported, GPS for too little of
    /// the time, too short) so the line never quotes a number the season rows ignore, and for a match that is not 11 a
    /// side or is a veterans match: the references exist only for 11 a side (decision C16, `referenceNote`).
    public static func matchContext(position: PlayingPosition?, summary: SessionSummary,
                                    language: AppLanguage = .current) -> String? {
        guard summary.kind == .match, SeasonCalculator.exclusion(summary) == nil, ReferenceRule.isComparable(summary) else { return nil }
        return matchContext(position: position, meters: summary.meters, activeSeconds: summary.activeSeconds, language: language)
    }

    /// Why a match of another format, or a veterans match, has no comparison; `nil` for a match that gets one or that the
    /// card leaves out anyway.
    public static func referenceNote(summary: SessionSummary, language: AppLanguage = .current) -> String? {
        guard summary.kind == .match, SeasonCalculator.exclusion(summary) == nil, !ReferenceRule.isComparable(summary) else { return nil }
        return MatchRecordStrings.strings(language).referenceOnly11
    }

    /// The same note for a season in which some counted matches are not 11 a side or are veterans matches.
    public static func seasonReferenceNote(matches: [SessionSummary], language: AppLanguage = .current) -> String? {
        SeasonCalculator.qualifyingMatches(matches).contains { !ReferenceRule.isComparable($0) }
            ? MatchRecordStrings.strings(language).referenceOnly11 : nil
    }

    /// Season context: the player's average m/min over matches against the published range.
    public static func seasonContext(position: PlayingPosition?, matches: [SessionSummary],
                                     language: AppLanguage = .current) -> String? {
        let counted = PlayerRatingCalculator.comparisonMatches(matches)
        guard !counted.isEmpty, let range = range(position: position, metric: .metersPerMinute), let position else { return nil }
        let meters = counted.reduce(0) { $0 + $1.meters }
        let minutes = counted.reduce(0) { $0 + $1.activeSeconds } / 60
        let strings = L10n.fitness(language)
        return strings.benchmarkSeasonLine(Int((meters / minutes).rounded()), counted.count, strings.positionPlural(position),
                                           Int(range.low), Int(range.high))
    }

    /// What the card under a match or a season shows in place of a comparison.
    public enum Note: Hashable, Sendable {
        /// The player's m/min against the published range, with its source.
        case context(String)
        /// Why this match has no comparison (not 11 a side, veterans).
        case formatNote(String)
        /// With women's values: no reference from women's amateur football yet (`ValuesStrings.noReference`).
        case noReference(String)
    }

    /// The note of a match summary, or `nil` when there is nothing to say. Women's values leave the comparison and its notes
    /// out and say once that no reference exists, for every match the card would otherwise have looked at.
    public static func matchNote(position: PlayingPosition?, summary: SessionSummary, values: ReferenceValues,
                                 language: AppLanguage = .current) -> Note? {
        guard values.comparesWithMenReferences else {
            guard summary.kind == .match, SeasonCalculator.exclusion(summary) == nil else { return nil }
            return .noReference(ValuesStrings.strings(language).noReference)
        }
        if let line = matchContext(position: position, summary: summary, language: language) { return .context(line) }
        return referenceNote(summary: summary, language: language).map { .formatNote($0) }
    }

    /// The notes of the season screen: the context line and the note of other formats, or with women's values the one sentence
    /// when the season has a match that would have been compared.
    public static func seasonNotes(position: PlayingPosition?, matches: [SessionSummary], values: ReferenceValues,
                                   language: AppLanguage = .current) -> [Note] {
        guard values.comparesWithMenReferences else {
            return SeasonCalculator.qualifyingMatches(matches).isEmpty ? [] : [.noReference(ValuesStrings.strings(language).noReference)]
        }
        var cards: [Note] = []
        if let line = seasonContext(position: position, matches: matches, language: language) { cards.append(.context(line)) }
        if let note = seasonReferenceNote(matches: matches, language: language) { cards.append(.formatNote(note)) }
        return cards
    }

    public static func sourceLine(language: AppLanguage = .current) -> String {
        L10n.fitness(language).benchmarkSource(miguel2022.citation, miguel2022.sample)
    }
}
