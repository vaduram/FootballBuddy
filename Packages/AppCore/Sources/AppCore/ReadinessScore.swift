import Foundation

// Readiness as one number 0–100: formula A of docs/research/READINESS_SCORE.md with the defaults recommended there
// (the live rules and each decision are listed in docs/research/algorithms/IMPLEMENTED_READINESS.md 3a). The number
// restates the light: its bands are the light's colours, and no rule (day advice, week plan, workouts) reads it.

/// The points one sign adds to or takes from the usual day.
public struct ScoreContribution: Sendable, Equatable, Identifiable {
    /// `ReadinessComponent.id`, or "ill" for the cap on a day marked ill (only with `ReadinessScoring.illDayCap`).
    public var id: String
    public var points: Int
    /// The sign is off: its points include its share of the penalty.
    public var off: Bool
    /// Counted as normal for a known reason, such as the day after a match.
    public var expected: Bool

    public init(id: String, points: Int, off: Bool = false, expected: Bool = false) {
        self.id = id
        self.points = points
        self.off = off
        self.expected = expected
    }
}

public struct ReadinessScore: Sendable, Equatable {
    /// 10–100, a whole number.
    public var value: Int
    /// The light the number restates.
    public var level: ReadinessLevel
    /// Signs off first, then the largest; they add up to `value − usualDay` exactly.
    public var contributions: [ScoreContribution]
    /// No check-in today: the most sensitive sign can still move the number a lot.
    public var provisional: Bool
    /// Signs with a result, and all signs on the card ("based on 3 of 4").
    public var judged: Int
    public var signs: Int

    public init(value: Int, level: ReadinessLevel, contributions: [ScoreContribution], provisional: Bool, judged: Int, signs: Int) {
        self.value = value
        self.level = level
        self.contributions = contributions
        self.provisional = provisional
        self.judged = judged
        self.signs = signs
    }

    public var signsOff: Int { contributions.filter(\.off).count }
}

/// The formula and its defaults. Every number here is our own design choice (READINESS_SCORE.md 2), not a study's.
public enum ReadinessScoring {
    /// Every sign exactly at the player's usual value.
    public static let usualDay = 85
    /// A day inside its colour moves at most this many points either way.
    public static let spread = 15
    /// Points taken for each sign off ...
    public static let offPenalty = 30
    /// ... for at most this many signs (the light is red from 2).
    public static let maxPenalisedSigns = 2
    /// Decision 3: check-in, sleep and the heart one third each; resting HR and HRV split the heart's third.
    public static let weights: [String: Double] = Dictionary(uniqueKeysWithValues: ReadinessSign.allCases.map { ($0.rawValue, $0.weight) })
    /// Signs that share one weight: without an HRV result resting HR carries the whole third, and the other way round.
    static let heartSigns = [ReadinessSign.restingHR.rawValue, ReadinessSign.hrv.rawValue]
    /// Decision 4: the day after a match (and the night after an evening match) sits against the usual day, so an
    /// expected dip still takes points while the light stays green. `false`: against the player's post-match range.
    public static let afterMatchAgainstUsualDay = true
    /// Decision 5: HRV above and resting HR below the usual add points up to the top of the band. `false`: at most 0.
    public static let betterThanUsualAddsPoints = true
    /// Decision 6: no number on a day marked ill. A value instead caps the number on such days (25 was the alternative).
    public static let illDayCap: Int? = nil
    /// Decision 8: the number needs this many signs with a result.
    public static let minimumSigns = 2
    /// The daily noise is estimated at about ±5 points (READINESS_SCORE.md 2.9): sentences about a change from
    /// yesterday start at this many points, or at a change of colour ...
    public static let changeSentencePoints = 10
    /// ... "close to your usual day" covers this many points either way ...
    public static let nearUsualPoints = 5
    /// ... and sentences name only signs with at least this many points.
    public static let namedPoints = 2

    /// The values a day of this colour can take; nothing outside them occurs (the property tests check it).
    public static func band(_ level: ReadinessLevel) -> ClosedRange<Int>? {
        let lightest = (weights.values.min() ?? 0) / weights.values.reduce(0, +)
        let usual = Double(usualDay), spread = Double(spread), penalty = Double(offPenalty)
        let round = { (value: Double) in Int(value.rounded(.toNearestOrAwayFromZero)) }
        switch level {
        case .green:
            return round(usual - spread)...round(usual + spread)
        case .orange:
            return round(usual - spread - penalty)...round(usual + spread * (1 - 2 * lightest) - penalty)
        case .red:
            let penalised = Double(maxPenalisedSigns)
            return round(usual - spread - penalised * penalty)...round(usual + spread * (1 - 2 * penalised * lightest) - penalised * penalty)
        case .unknown:
            return nil
        }
    }

    /// The lowest value of a colour: the chart's dashed lines (70 and 40).
    public static var colourLines: [Int] { [band(.green)?.lowerBound, band(.orange)?.lowerBound].compactMap { $0 } }

    // MARK: Number

    /// The number for `readiness`, the light of `date` built from `input`. `nil` on a day marked ill (unless
    /// `illDayCap` is set) and with fewer than `minimumSigns` signs (`signsInNumber`).
    public static func score(_ readiness: Readiness, input: ReadinessInput, at date: Date? = nil, calendar: Calendar) -> ReadinessScore? {
        if readiness.ill && illDayCap == nil { return nil }
        let judged = signsInNumber(readiness)
        guard judged.count >= minimumSigns else { return nil }
        let date = date ?? input.now
        let context = input.context(calendar: calendar)
        let parts = judged.map { component -> Part in
            let off = component.status == .deviation
            var place = off ? -1 : position(of: component.id, input: input, at: date, context: context, calendar: calendar) ?? 0
            place = min(max(place, -1), 1)
            if !betterThanUsualAddsPoints && heartSigns.contains(component.id) { place = min(place, 0) }
            return Part(id: component.id, position: place, off: off, expected: component.status == .expected)
        }
        var (value, contributions) = compose(parts)
        if readiness.ill, let cap = illDayCap, value > cap {
            contributions.append(ScoreContribution(id: "ill", points: cap - value))
            value = cap
        }
        return ReadinessScore(value: value, level: readiness.level, contributions: ordered(contributions),
                              provisional: readiness.provisional, judged: judged.count, signs: readiness.components.count)
    }

    /// The signs with a result. When too few are left only because the morning is marked (EveningContext.swift), the affected
    /// heart signs come in too: they move the number inside its colour and are never off, so an honest check-in does not
    /// take away the number the player saw before it.
    static func signsInNumber(_ readiness: Readiness) -> [ReadinessComponent] {
        let judged = readiness.components.filter(\.hasVerdict)
        guard !judged.isEmpty, judged.count < minimumSigns else { return judged }
        return readiness.components.filter { $0.hasVerdict || $0.affected }
    }

    /// One sign in the formula: its place in the band (−1…+1) and whether it is off.
    struct Part: Sendable {
        var id: String
        var position: Double
        var off: Bool
        var expected = false
    }

    /// `usualDay + spread × weighted mean position − offPenalty × min(off, maxPenalisedSigns)`, rounded half up, and
    /// each sign's share of it rounded so the shares add up to the number exactly (largest remainder).
    static func compose(_ parts: [Part]) -> (value: Int, contributions: [ScoreContribution]) {
        let share = shares(parts.map(\.id))
        let off = parts.filter(\.off).count
        let penalty = Double(offPenalty * min(off, maxPenalisedSigns))
        let raw = parts.map { part in
            Double(spread) * (share[part.id] ?? 0) * part.position - (part.off ? penalty / Double(off) : 0)
        }
        let value = Int((Double(usualDay) + raw.reduce(0, +)).rounded(.toNearestOrAwayFromZero))
        let points = largestRemainder(raw, total: value - usualDay)
        let contributions = parts.indices.map {
            ScoreContribution(id: parts[$0].id, points: points[$0], off: parts[$0].off, expected: parts[$0].expected)
        }
        return (value, contributions)
    }

    /// Each sign's weight among the signs with a result, the heart's weight shared by the heart signs present.
    static func shares(_ ids: [String]) -> [String: Double] {
        var weight = Dictionary(ids.map { ($0, weights[$0] ?? 0) }, uniquingKeysWith: { a, _ in a })
        let heart = ids.filter(heartSigns.contains)
        let present = heart.reduce(0) { $0 + (weights[$1] ?? 0) }
        if present > 0 {
            let full = heartSigns.reduce(0) { $0 + (weights[$1] ?? 0) }
            for id in heart { weight[id] = (weights[id] ?? 0) * full / present }
        }
        let total = weight.values.reduce(0, +)
        return total > 0 ? weight.mapValues { $0 / total } : weight
    }

    /// Whole numbers that add up to `total`: everything rounded down, then one more point for the largest remainders.
    static func largestRemainder(_ values: [Double], total: Int) -> [Int] {
        var result = values.map { Int($0.rounded(.down)) }
        let remainder = { (i: Int) in values[i] - values[i].rounded(.down) }
        let left = total - result.reduce(0, +)
        let order = values.indices.sorted { remainder($0) != remainder($1) ? remainder($0) > remainder($1) : $0 < $1 }
        for i in order.prefix(max(0, left)) { result[i] += 1 }
        return result
    }

    /// Signs off first, then the largest share, then the card's order.
    static func ordered(_ contributions: [ScoreContribution]) -> [ScoreContribution] {
        let order = ReadinessSign.allCases.map(\.rawValue) + ["ill"]
        let rank = { (c: ScoreContribution) in order.firstIndex(of: c.id) ?? order.count }
        return contributions.sorted {
            if $0.off != $1.off { return $0.off }
            if abs($0.points) != abs($1.points) { return abs($0.points) > abs($1.points) }
            return rank($0) < rank($1)
        }
    }

    // MARK: Position in the band

    /// Where a sign sits in the band the Recovery chart draws: 0 = the player's usual value, −1 = the line under which
    /// the sign is off, +1 = the top of the band; higher is always better. The same functions and baselines as the
    /// sign's verdict. `nil` without a result.
    static func position(of id: String, input: ReadinessInput, at date: Date, context: ReadinessContext,
                         calendar: Calendar) -> Double? {
        let r = ReadinessCalculator.self
        let day = calendar.startOfDay(for: date)
        switch id {
        case "wellness":
            guard let entry = input.wellness.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) }) else { return nil }
            let baseline = r.wellnessBaselineEntries(day: day, entries: input.wellness, context: context, calendar: calendar)
            guard baseline.count >= r.wellnessMinEntries, r.spanDays(baseline.map { Days.noon($0.day) }, calendar: calendar) >= r.wellnessMinSpanDays,
                  let usual = Stats(baseline.map { Double($0.total) }) else { return nil }
            var centre = usual.mean, unit = r.wellnessDropMargin(usual.sd)
            if !afterMatchAgainstUsualDay, let offset = context.daysAfterMatch(day, calendar: calendar) {
                let history = r.postMatchTotals(offset: offset, before: day, entries: input.wellness, context: context, calendar: calendar)
                if history.count >= r.postMatchMinMatches, let past = Stats(history) {
                    centre = past.mean
                    unit = r.wellnessDropMargin(past.sd)
                }
            }
            return (Double(entry.total) - centre) / unit
        case "sleep":
            let nights = input.sleep.filter(\.countsAsNight)
            guard let night = nights.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) }) else { return nil }
            let verdict = r.sleepVerdict(day: day, nights: nights, wellness: input.wellness, context: context, calendar: calendar)
            // A night the player marked is not compared with the usual nights: it counts only when a rule that needs no usual
            // puts it off (6 hours or less, the 3-night debt).
            if context.isUnusualNight(night.day, calendar: calendar), verdict.status != .deviation { return nil }
            if !afterMatchAgainstUsualDay, verdict.status == .expected, let range = verdict.eveningRange {
                let half = (range.upperBound - range.lowerBound) / 2
                return half > 0 ? (night.hours - (range.lowerBound + half)) / half : 0
            }
            // Until 14 nights: 7 h is the usual and 6 h the line, as the sign's own rules.
            let centre = verdict.median ?? r.shortNightHours
            let line = verdict.median.map { max(r.acuteShortNightHours, min(r.shortNightHours, $0 - r.personalSleepMarginHours)) }
                ?? r.acuteShortNightHours
            let below = max(centre - line, r.sleepSWCHours)
            return night.hours >= centre ? (night.hours - centre) / r.personalSleepMarginHours : (night.hours - centre) / below
        case "restingHR":
            let source = r.restingSource(today: date, apple: input.restingHeartRate, strap: input.morningHeartRate,
                                         context: context, calendar: calendar)
            guard let verdict = r.restingVerdict(day: day, values: source.values, context: context, calendar: calendar) else { return nil }
            let unit = verdict.band.upperBound - verdict.median
            return unit > 0 ? (verdict.median - verdict.mean) / unit : 0
        case "hrv":
            let windows = r.hrvWindows(day: day, values: input.morningHRV, context: context, calendar: calendar)
            guard let usual = r.hrvBaseline(windows.baseline, calendar: calendar), windows.recent.count >= r.hrvRecentMin,
                  let now = Stats(windows.recent.map(\.value)) else { return nil }
            return (now.mean - usual.mean) / usual.halfBand
        default:
            return nil
        }
    }

    // MARK: Past days

    /// The light of a past day on that whole day's data, as the "off for N days" note judges it; today at `input.now`.
    static func readiness(on day: Date, input: ReadinessInput, context: ReadinessContext, calendar: Calendar) -> (readiness: Readiness, moment: Date) {
        let start = calendar.startOfDay(for: day)
        let moment = calendar.isDate(start, inSameDayAs: input.now) ? input.now : calendar.clockTime(24 * 60 - 1, on: start) ?? start
        var result = ReadinessCalculator.readiness(ReadinessCalculator.components(input, at: moment, context: context, calendar: calendar))
        let entry = input.wellness.first { calendar.isStoredDay($0.day, sameDayAs: start) }
        result.provisional = entry == nil
        result.ill = entry?.ill == true
        if result.ill { result.level = .red }
        return (result, moment)
    }

    /// The number of a past day; `nil` when that day had none.
    static func score(on day: Date, input: ReadinessInput, context: ReadinessContext, calendar: Calendar) -> ReadinessScore? {
        let past = readiness(on: day, input: input, context: context, calendar: calendar)
        return score(past.readiness, input: input, at: past.moment, calendar: calendar)
    }
}
