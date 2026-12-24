import Foundation

/// What the Today card says about the number: the number and the sentences under it, or why there is none.
public struct ReadinessScoreReport: Sendable, Equatable {
    public var score: ReadinessScore?
    public var lines: [String]

    public init(score: ReadinessScore?, lines: [String]) {
        self.score = score
        self.lines = lines
    }
}

/// One day of the number on the Recovery screen.
public struct ReadinessScorePoint: Sendable, Equatable {
    public var day: Date
    public var value: Int
    public var level: ReadinessLevel
    /// No check-in that day.
    public var provisional: Bool
    public var marker: RecoveryMarker?

    public init(day: Date, value: Int, level: ReadinessLevel, provisional: Bool, marker: RecoveryMarker? = nil) {
        self.day = day
        self.value = value
        self.level = level
        self.provisional = provisional
        self.marker = marker
    }
}

/// The number over the Recovery charts' four weeks; days without a number (ill, too few signs) are left out.
public struct ReadinessScoreTrend: Sendable, Equatable {
    public var points: [ReadinessScorePoint]
    /// Match and ill days of the period, marked like on the sign charts.
    public var markers: [ScoreDayMarker]
    public var caption: String
}

public struct ScoreDayMarker: Sendable, Equatable {
    public var day: Date
    public var marker: RecoveryMarker
}

extension ReadinessScoring {
    /// Today's number and its sentences. `readiness` is `ReadinessCalculator.evaluate(input, …)`, the light on the card.
    public static func report(_ readiness: Readiness, input: ReadinessInput, calendar: Calendar,
                              language: AppLanguage = .current) -> ReadinessScoreReport {
        let t = L10n.score(language)
        if readiness.ill && illDayCap == nil { return ReadinessScoreReport(score: nil, lines: [t.ill]) }
        guard let today = score(readiness, input: input, calendar: calendar) else {
            return ReadinessScoreReport(score: nil, lines: [t.learning(minimumSigns, readiness.judged, readiness.components.count)])
        }
        let context = input.context(calendar: calendar)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: input.now))
            .flatMap { score(on: $0, input: input, context: context, calendar: calendar) }
        var lines = sentences(today, yesterday: yesterday, language: language, matchDay: input.matchToday)
        let affected = signsInNumber(readiness).filter(\.affected).map { signName($0.id, language: language) }
        if !affected.isEmpty { lines.append(t.affectedInside(L10n.readiness(language).joinAnd(affected))) }
        return ReadinessScoreReport(score: today, lines: lines)
    }

    /// The sentences under the number. They quote the same whole points as the bars, and name only signs with at
    /// least `namedPoints`. On a match day (decision C10) a sleep that is off never makes the first sentence: the number against
    /// the usual day comes first, then the signs that are off with sleep last. The same numbers, only another order.
    static func sentences(_ score: ReadinessScore, yesterday: ReadinessScore?, language: AppLanguage,
                          matchDay: Bool = false) -> [String] {
        let t = L10n.score(language)
        let name = { (id: String) in signName(id, language: language) }
        var lines: [String] = []
        let off = score.contributions.filter(\.off)
        let sleepFirst = matchDay && off.contains { $0.id == "sleep" }
        let gap = score.value - usualDay
        let numberLine = abs(gap) <= nearUsualPoints ? t.todayNear(score.value, usualDay)
            : gap > 0 ? t.todayAbove(score.value, usualDay) : t.todayBelow(score.value, usualDay)
        if off.isEmpty {
            lines.append(numberLine)
        } else if sleepFirst {
            let line = (off.count >= maxPenalisedSigns ? band(.orange) : band(.green))?.lowerBound ?? 0
            let ordered = off.filter { $0.id != "sleep" } + off.filter { $0.id == "sleep" }
            let list = L10n.readiness(language).joinAnd(ordered.map { "\(name($0.id)) (\(signed($0.points)))" })
            lines.append(numberLine)
            lines.append(L10n.sleepProfile(language).matchDayOff(list, line))
        } else {
            let line = (off.count >= maxPenalisedSigns ? band(.orange) : band(.green))?.lowerBound ?? 0
            let list = L10n.readiness(language).joinAnd(off.map { "\(name($0.id)) (\(signed($0.points)))" })
            lines.append(t.off(list, score.value, line))
        }
        let others = score.contributions.filter { !$0.off && $0.id != "ill" }
        let expected = others.filter { $0.expected && abs($0.points) >= namedPoints }
        for c in expected {
            lines.append(t.expectedAfterMatch(name(c.id), signed(c.points)))
        }
        let rest = others.filter { !$0.expected }
        let up = rest.filter { $0.points >= namedPoints }.sorted { $0.points > $1.points }
        let down = rest.filter { $0.points <= -namedPoints }.sorted { $0.points < $1.points }
        if !up.isEmpty { lines.append(t.adding(up.map { "\(name($0.id)) \(signed($0.points))" }.joined(separator: ", "))) }
        if !down.isEmpty { lines.append(t.taking(down.map { "\(name($0.id)) \(signed($0.points))" }.joined(separator: ", "))) }
        if up.isEmpty && down.isEmpty && expected.isEmpty {
            lines.append(off.isEmpty ? t.allNearUsual : t.restNearUsual)
        }
        if let yesterday, let change = change(from: yesterday, to: score) {
            lines.append(change.points > 0 ? t.changeUp(change.points, name(change.sign)) : t.changeDown(-change.points, name(change.sign)))
        }
        if score.provisional { lines.append(t.provisional) }
        return lines
    }

    /// A change of at least `changeSentencePoints`, or any change of colour (READINESS_SCORE.md 2.9), and the
    /// sign whose points moved most the same way. Only signs with a result on both days are compared: a sign
    /// missing on one of them was not measured, it did not change. `nil` when no such sign moved that way.
    static func change(from yesterday: ReadinessScore, to today: ReadinessScore) -> (points: Int, sign: String)? {
        let delta = today.value - yesterday.value
        guard delta != 0, abs(delta) >= changeSentencePoints || today.level != yesterday.level else { return nil }
        let points = { (score: ReadinessScore, id: String) in score.contributions.first { $0.id == id }?.points }
        let moved = ReadinessSign.allCases.map(\.rawValue).compactMap { id -> (String, Int)? in
            guard let now = points(today, id), let before = points(yesterday, id) else { return nil }
            return (id, (now - before) * delta.signum())
        }
        guard let sign = moved.max(by: { $0.1 < $1.1 }), sign.1 > 0 else { return nil }
        return (delta, sign.0)
    }

    /// "+5", "−2" (a real minus sign) or "0".
    public static func signed(_ points: Int) -> String {
        points > 0 ? "+\(points)" : points < 0 ? "−\(-points)" : "0"
    }

    /// The sign's name inside a sentence ("resting heart rate").
    public static func signName(_ id: String, language: AppLanguage = .current) -> String {
        id == "ill" ? L10n.score(language).illName : L10n.readiness(language).signName(id) ?? id
    }

    // MARK: Recovery chart

    /// The number of each day of the Recovery charts, judged on that whole day's data like the "off for N days" note.
    public static func trend(_ input: ReadinessInput, calendar: Calendar, days count: Int = RecoveryTrends.windowDays,
                             language: AppLanguage = .current) -> ReadinessScoreTrend {
        let context = input.context(calendar: calendar)
        let days = RecoveryTrends.days(today: input.now, count: count, calendar: calendar)
        let points = days.compactMap { day -> ReadinessScorePoint? in
            guard let score = score(on: day, input: input, context: context, calendar: calendar) else { return nil }
            return ReadinessScorePoint(day: day, value: score.value, level: score.level, provisional: score.provisional,
                                       marker: RecoveryTrends.marker(day, context: context, calendar: calendar))
        }
        let markers = days.compactMap { day in RecoveryTrends.marker(day, context: context, calendar: calendar).map { ScoreDayMarker(day: day, marker: $0) } }
        let t = L10n.score(language)
        let count = { (level: ReadinessLevel) in points.filter { $0.level == level }.count }
        let caption = points.isEmpty ? t.trendEmpty : t.trendCaption(points.count, count(.green), count(.orange), count(.red))
        return ReadinessScoreTrend(points: points, markers: markers, caption: caption)
    }
}
