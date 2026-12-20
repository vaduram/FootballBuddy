import Foundation

// The match diary's counters and two reflection questions (package D7a; docs/research/algorithms/FITNESS.md "Match diary: counters
// and reflection"). The player's own record: no number, advice, badge, reference or challenge reads them, the player card never
// does, and nothing here leaves the device (`SessionRecord.forSharing` drops them).

/// One answer to a reflection question: a few tag words and an optional short text.
public struct DiaryAnswer: Codable, Sendable, Hashable {
    /// At most this many tags per question (our choice).
    public static let tagLimit = 6
    /// At most this many characters of text (our choice).
    public static let textLimit = 140
    /// A stored key longer than this is not one of ours and is dropped.
    static let keyLimit = 40

    /// Raw keys (`DiaryTag.rawValue`), so a later change of the list cannot break an old entry: a key this version does not
    /// know stays in storage and is not shown.
    public var tags: [String]
    public var text: String?

    public init(tags: [String] = [], text: String? = nil) {
        self.tags = Self.cleaned(tags)
        self.text = Self.cleaned(text)
    }

    /// A value of the wrong kind drops that field, not the answer.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tags = Self.cleaned((try? c.decodeIfPresent([String].self, forKey: .tags)) ?? [])
        let stored: String? = (try? c.decodeIfPresent(String.self, forKey: .text)) ?? nil
        text = Self.cleaned(stored)
    }

    public var isEmpty: Bool { tags.isEmpty && text == nil }
    var nonEmpty: DiaryAnswer? { isEmpty ? nil : self }

    /// The tags this version knows, in the order they were chosen.
    public var knownTags: [DiaryTag] { tags.compactMap(DiaryTag.init(rawValue:)) }

    /// Nothing to show: a stored key this version does not know and no text.
    public var hasVisibleContent: Bool { !knownTags.isEmpty || text != nil }

    public func contains(_ tag: DiaryTag) -> Bool { tags.contains(tag.rawValue) }

    /// Adds or removes `tag`; a seventh tag is not added.
    public mutating func toggle(_ tag: DiaryTag) {
        if let index = tags.firstIndex(of: tag.rawValue) {
            tags.remove(at: index)
        } else if tags.count < Self.tagLimit {
            tags.append(tag.rawValue)
        }
    }

    public var canAddTag: Bool { tags.count < Self.tagLimit }

    /// Keeps the first occurrence of each key, trims, drops empty keys and cuts the list at the limit.
    static func cleaned(_ tags: [String]) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for raw in tags {
            let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty, key.count <= keyLimit, seen.insert(key).inserted else { continue }
            out.append(key)
            if out.count == tagLimit { break }
        }
        return out
    }

    /// Trimmed, cut at the limit; empty is `nil`.
    static func cleaned(_ text: String?) -> String? {
        guard let text else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let cut = trimmed.count > textLimit ? String(trimmed.prefix(textLimit)).trimmingCharacters(in: .whitespacesAndNewlines) : trimmed
        return cut.isEmpty ? nil : cut
    }
}

/// The words the player can tap, the same list for both questions. Plain football words: a design choice with no source.
/// The raw values are what is stored.
public enum DiaryTag: String, CaseIterable, Sendable, Hashable {
    case effort, positioning, passing, shooting, duels, communication, calm
}

/// The events worth writing down right after a match: few, rare and countable. Passes, duels and touches are never counted
/// (the memory for match events is weak, report 4.4 / note 23 [42]); a header counter is not built (decision P29).
public enum DiaryCounter: String, CaseIterable, Sendable, Hashable {
    case shotsOnTarget, saves, goalsConceded

    /// The counters the sheet shows for the position chosen in this diary: a goalkeeper's saves and goals conceded, shots on
    /// target for every other position (also when no position is chosen).
    public static func shown(for position: PlayingPosition?) -> [DiaryCounter] {
        position == .goalkeeper ? [.saves, .goalsConceded] : [.shotsOnTarget]
    }

    public func value(in diary: MatchDiary) -> Int? {
        switch self {
        case .shotsOnTarget: diary.shotsOnTarget
        case .saves: diary.saves
        case .goalsConceded: diary.goalsConceded
        }
    }

    public func set(_ value: Int?, in diary: inout MatchDiary) {
        let bounded = value.map(MatchDiary.clampedCounter)
        switch self {
        case .shotsOnTarget: diary.shotsOnTarget = bounded
        case .saves: diary.saves = bounded
        case .goalsConceded: diary.goalsConceded = bounded
        }
    }
}

extension MatchDiary {
    /// The counters the sheet shows for this diary's position.
    public var shownCounters: [DiaryCounter] { DiaryCounter.shown(for: position) }

    /// The counters that have a value, the position's own first: what the summary's diary card lists.
    public var countersWithValue: [(counter: DiaryCounter, value: Int)] {
        let order = shownCounters + DiaryCounter.allCases.filter { !shownCounters.contains($0) }
        return order.compactMap { counter in counter.value(in: self).map { (counter: counter, value: $0) } }
    }

    /// The answers that have something to show, in the order of the questions.
    public var visibleAnswers: [(isWentWell: Bool, answer: DiaryAnswer)] {
        var out: [(isWentWell: Bool, answer: DiaryAnswer)] = []
        if let wentWell, wentWell.hasVisibleContent { out.append((true, wentWell)) }
        if let nextTime, nextTime.hasVisibleContent { out.append((false, nextTime)) }
        return out
    }

    /// What the sheet saves: the counters within their bounds, and a counter the chosen position does not show is dropped, so
    /// a position changed after a counter was set leaves no value nobody can see; empty answers are `nil`.
    mutating func normaliseForSaving() {
        let shown = shownCounters
        for counter in DiaryCounter.allCases {
            counter.set(shown.contains(counter) ? counter.value(in: self) : nil, in: &self)
        }
        wentWell = wentWell.flatMap { DiaryAnswer(tags: $0.tags, text: $0.text).nonEmpty }
        nextTime = nextTime.flatMap { DiaryAnswer(tags: $0.tags, text: $0.text).nonEmpty }
    }
}

public enum DiaryCounters {
    /// The goals conceded the sheet starts from: the result's goals against, only for a goalkeeper in this diary, only when
    /// the diary's minutes (its own, else the recorded ones) cover the whole match and the score is known. The player can
    /// change it. Shots on target and saves are never prefilled.
    public static func concededPrefill(_ details: SessionDetails, recordedMinutes: Int, wholeMatchMinutes: Int) -> Int? {
        guard let diary = details.diary, diary.position == .goalkeeper, let score = details.enteredScore else { return nil }
        let minutes = diary.minutesPlayed ?? recordedMinutes
        guard minutes >= wholeMatchMinutes else { return nil }
        return MatchDiary.clampedCounter(score.goalsAgainst)
    }

    /// Two halves of the half length set for the format (`AppSettings.halfMinutes(for:)`): our choice for "the whole match".
    public static func wholeMatchMinutes(format: MatchFormat, settings: AppSettings) -> Int {
        2 * settings.halfMinutes(for: format)
    }

    /// The value the stepper shows: the player's own, else the prefill.
    public static func shownConceded(_ details: SessionDetails, recordedMinutes: Int, wholeMatchMinutes: Int) -> Int? {
        details.diary?.goalsConceded ?? concededPrefill(details, recordedMinutes: recordedMinutes, wholeMatchMinutes: wholeMatchMinutes)
    }
}

/// A counter added up over matches that have a value for it.
public struct DiaryCounterTotal: Sendable, Hashable {
    public var counter: DiaryCounter
    public var total: Int
    /// The matches the total comes from: those with a value, a 0 included. An untouched counter is no 0.
    public var matches: Int
}

public enum DiaryTotals {
    /// Totals over `matches` (sessions of other kinds are ignored), one per counter that has a value in at least one match.
    /// No per-90 value, no average, no trend, no comparison. Goalkeeper counters come first when `position` is goalkeeper.
    public static func totals(_ matches: [SessionSummary], position: PlayingPosition?) -> [DiaryCounterTotal] {
        let diaries = matches.filter { $0.kind == .match }.compactMap(\.diary)
        let order = DiaryCounter.shown(for: position) + DiaryCounter.allCases.filter { !DiaryCounter.shown(for: position).contains($0) }
        return order.compactMap { counter in
            let values = diaries.compactMap { counter.value(in: $0) }
            return values.isEmpty ? nil : DiaryCounterTotal(counter: counter, total: values.reduce(0, +), matches: values.count)
        }
    }
}

extension MatchDayCard {
    /// How far back "last time" reaches (our choice).
    public static let lastTimeDays = 30

    /// The one grey line "Last time you wrote: ..." under the player's goal: when the newest match before `now` (not one of
    /// today) lies within `lastTimeDays` and has a "next time" answer with something to show: its text, else its tags. Shown,
    /// never copied into the process goal. `nil` while the card is off. A design choice, not a finding.
    public static func lastTimeLine(now: Date, summaries: [SessionSummary], settings: MatchDaySettings, calendar: Calendar,
                                    language: AppLanguage = .current) -> String? {
        guard settings.enabled else { return nil }
        let today = calendar.startOfDay(for: now)
        guard let from = calendar.date(byAdding: .day, value: -lastTimeDays, to: today) else { return nil }
        let newest = summaries
            .filter { $0.kind == .match && $0.startDate < today && $0.startDate >= from }
            .max { $0.startDate < $1.startDate }
        guard let answer = newest?.diary?.nextTime, answer.hasVisibleContent else { return nil }
        let strings = DiaryReflectionStrings.strings(language)
        let words = answer.text ?? answer.knownTags.map { strings.tag($0) }.joined(separator: ", ")
        return strings.lastTime(words)
    }
}
