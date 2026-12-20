import Foundation

/// How many play on a side, or indoors. Decision C16: the format changes the distance per minute up to twofold, so a
/// match carries it and the references are used only for 11 a side. Raw values are what the files store.
public enum MatchFormat: String, Codable, Sendable, CaseIterable, Hashable {
    case elevenASide = "11"
    case nineASide = "9"
    case sevenASide = "7"
    case fiveASide = "5"
    case indoor

    /// What a match counts as until the player says otherwise: what the app assumed before the format existed.
    public static let standard = MatchFormat.elevenASide

    public func title(in language: AppLanguage = .current) -> String { MatchRecordStrings.strings(language).format(self) }
}

/// A league match, a friendly or a veterans match. A friendly is a label only: nothing is corrected for it.
public enum MatchType: String, Codable, Sendable, CaseIterable, Hashable {
    case league
    case friendly
    case veterans

    public static let standard = MatchType.league

    public func title(in language: AppLanguage = .current) -> String { MatchRecordStrings.strings(language).type(self) }
}

/// The two values a new match starts with.
public struct MatchSetup: Sendable, Hashable {
    public var format: MatchFormat
    public var type: MatchType

    public static let standard = MatchSetup(format: .standard, type: .standard)

    public init(format: MatchFormat, type: MatchType) {
        self.format = format
        self.type = type
    }
}

extension MatchDiary {
    /// A match without a stored format counts as 11 a side: what the app assumed before there was one (our choice).
    public var effectiveFormat: MatchFormat { format ?? .standard }
    public var effectiveType: MatchType { type ?? .standard }
    public var hasSetup: Bool { format != nil || type != nil }
}

extension SessionSummary {
    public var matchFormat: MatchFormat { diary?.effectiveFormat ?? .standard }
    public var matchType: MatchType { diary?.effectiveType ?? .standard }
}

public enum MatchDefaults {
    /// What a new match starts with: the format and type of the player's last earlier match where they entered them,
    /// else 11 a side, league. The app has one competition (the player's own), so "the last match in the same
    /// competition" is the last match. A match whose setup the player never entered says nothing and is skipped.
    public static func setup(before start: Date, in summaries: [SessionSummary]) -> MatchSetup {
        let last = summaries
            .filter { $0.kind == .match && $0.startDate < start && $0.diary?.hasSetup == true }
            .max { $0.startDate < $1.startDate }
        guard let diary = last?.diary else { return .standard }
        return MatchSetup(format: diary.effectiveFormat, type: diary.effectiveType)
    }
}

/// Where a published reference may be put next to the player's numbers (decision C16, report chapter 4.4).
public enum ReferenceRule {
    /// References exist only for 11 a side that is not a veterans match.
    public static func isComparable(format: MatchFormat, type: MatchType) -> Bool {
        format == .elevenASide && type != .veterans
    }

    public static func isComparable(_ summary: SessionSummary) -> Bool {
        isComparable(format: summary.matchFormat, type: summary.matchType)
    }
}

extension AppSettings {
    /// The half length the player entered for `format`, else the one for all formats (`defaultHalfMinutes`). The app
    /// has no other source of a half length (nothing learns it from past matches), so the player's value is the one used.
    public func halfMinutes(for format: MatchFormat) -> Int {
        guard let own = halfMinutesByFormat[format.rawValue] else { return defaultHalfMinutes }
        return Self.halfMinutesRange.contains(own) ? own : defaultHalfMinutes
    }

    public static let halfMinutesRange = 10...60

    public mutating func setHalfMinutes(_ minutes: Int?, for format: MatchFormat) {
        if let minutes {
            halfMinutesByFormat[format.rawValue] = min(Self.halfMinutesRange.upperBound, max(Self.halfMinutesRange.lowerBound, minutes))
        } else {
            halfMinutesByFormat[format.rawValue] = nil
        }
    }
}

/// The player's average rating after a win, a draw and a loss, with the number of matches behind each (decision P33).
/// A mirror, not a verdict: the result pulls a rating (Kausel 2019, abstract: 1,157 players in 43 games rated by reporters).
public struct RatingByResult: Sendable, Hashable {
    public enum Result: String, Sendable, CaseIterable, Hashable {
        case win, draw, loss
    }

    public struct Group: Sendable, Hashable {
        public var result: Result
        public var average: Double
        public var matches: Int
    }

    /// A group needs this many matches with a result and a rating to be shown (our choice, not from a source).
    public static let minimumMatches = 5

    public var groups: [Group]

    /// The groups with at least `minimumMatches`; `nil` unless two of them qualify, as one group has nothing to mirror.
    public static func mirror(_ matches: [SessionSummary]) -> RatingByResult? {
        var ratings: [Result: [Int]] = [:]
        for match in matches where match.kind == .match {
            guard let goalsFor = match.goalsFor, let goalsAgainst = match.goalsAgainst, let rating = match.diary?.rating else { continue }
            let result: Result = goalsFor > goalsAgainst ? .win : goalsFor == goalsAgainst ? .draw : .loss
            ratings[result, default: []].append(rating)
        }
        let groups = Result.allCases.compactMap { result -> Group? in
            guard let list = ratings[result], list.count >= minimumMatches else { return nil }
            return Group(result: result, average: Double(list.reduce(0, +)) / Double(list.count), matches: list.count)
        }
        return groups.count >= 2 ? RatingByResult(groups: groups) : nil
    }
}

/// The matches the season's per-minute numbers are averaged over when the season has more than one format.
public struct FormatBasis: Sendable, Hashable {
    public var format: MatchFormat
    public var matches: [SessionSummary]
    /// Matches of another format, left out.
    public var leftOut: Int

    /// The most frequent format; a tie goes to the one with more minutes, then to the larger pitch (case order).
    public static func dominant(_ matches: [SessionSummary]) -> FormatBasis? {
        guard !matches.isEmpty else { return nil }
        let order = MatchFormat.allCases
        let best = Dictionary(grouping: matches, by: \.matchFormat).max { a, b in
            if a.value.count != b.value.count { return a.value.count < b.value.count }
            let minutesA = a.value.reduce(0) { $0 + $1.activeSeconds }, minutesB = b.value.reduce(0) { $0 + $1.activeSeconds }
            if minutesA != minutesB { return minutesA < minutesB }
            return order.firstIndex(of: a.key)! > order.firstIndex(of: b.key)!
        }!
        return FormatBasis(format: best.key, matches: best.value, leftOut: matches.count - best.value.count)
    }
}
