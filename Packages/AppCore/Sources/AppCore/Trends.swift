import Foundation

public struct WeekTotal: Sendable, Hashable {
    public var start: Date
    public var training: Double
    public var match: Double
    /// Runs: the guided ones and those from Apple Health (docs/RUN_LOG.md).
    public var run: Double = 0

    public var total: Double { training + match + run }
}

public struct PersonalRecord: Sendable, Hashable, Identifiable {
    public var id: String
    public var title: String
    public var value: Double
    public var unit: String
    public var digits: Int
    public var date: Date
    public var sessionID: UUID?
    public var detail: String
    /// The whole value as text ("5:12 /km", "1 h 25 min") where a number with a unit does not say it.
    public var text: String?
    /// The record this one replaced, unless it reads the same as this one (`RecordBook`).
    public var previous: PreviousRecord?
    /// How the record grew, oldest first and ending with this one; values that read the same are one step (`RecordBook`).
    public var steps: [PreviousRecord] = []
    /// The difference to the step before, for a record written as text ("+5 min", "−0:12 /km").
    public var gain: String?
    /// The exercise whose history a gym record opens.
    public var exercise: Exercise?
}

public struct PreviousRecord: Sendable, Hashable {
    public var value: Double
    public var text: String?
    public var date: Date
}

public struct ComparisonRow: Sendable, Hashable, Identifiable {
    public var id: String { title }
    public var title: String
    public var a: Double
    public var b: Double
    public var unit: String
    public var digits: Int

    public var delta: Double { a - b }

    /// The two read the same at the row's precision.
    public var isSame: Bool { abs(delta) < pow(10, -Double(digits)) / 2 }

    /// The difference for a bar from a centre line, -1...1: against the larger of the two, where a full side stands for
    /// `fullDifference` and more (an app choice, so that the few percent between two matches can be seen).
    public var differenceShare: Double {
        let top = max(abs(a), abs(b))
        guard !isSame, top > 0 else { return 0 }
        return max(-1, min(1, delta / top / Self.fullDifference))
    }

    public static let fullDifference = 0.3
}

public enum Trends {
    /// Calendar weeks starting on Monday.
    public static func weekCalendar(timeZone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        calendar.timeZone = timeZone
        return calendar
    }

    /// The week holding `date`, half open: next Monday's start of day is the week's `end` and is not in it, which
    /// `DateInterval.contains` would say.
    public static func week(containing date: Date, calendar: Calendar = Trends.weekCalendar()) -> Range<Date>? {
        calendar.dateInterval(of: .weekOfYear, for: date).map { $0.start..<$0.end }
    }

    /// The calendar weekly bar charts bin and label their weeks with: the phone's own calendar (its era,
    /// month names and time zone) with the Monday weeks of `weekCalendar`. With the phone's week, which
    /// starts on Sunday in the US, a bar and its axis label would sit a day before the week `weekly` summed.
    public static func chartCalendar(device: Calendar = .current) -> Calendar {
        let weeks = weekCalendar(timeZone: device.timeZone)
        var calendar = device
        calendar.firstWeekday = weeks.firstWeekday
        calendar.minimumDaysInFirstWeek = weeks.minimumDaysInFirstWeek
        return calendar
    }

    /// Calendar weeks from the one holding the season's first day (`Season.containing`) to the one holding
    /// `now`, at least one: the Trends range "Season".
    public static func seasonWeeks(now: Date, calendar: Calendar = Trends.weekCalendar()) -> Int {
        let season = Season.containing(now, calendar: calendar)
        guard let first = calendar.dateInterval(of: .weekOfYear, for: season.start),
              let current = calendar.dateInterval(of: .weekOfYear, for: now) else { return 1 }
        return max(1, (calendar.dateComponents([.weekOfYear], from: first.start, to: current.start).weekOfYear ?? 0) + 1)
    }

    /// The last `weeks` calendar weeks up to the one containing `now`, oldest first.
    public static func weekly(
        _ summaries: [SessionSummary],
        weeks: Int,
        now: Date,
        calendar: Calendar = Trends.weekCalendar(),
        runs: [GuidedRunRecord] = [],
        runValue: (GuidedRunRecord) -> Double? = { _ in nil },
        value: (SessionSummary) -> Double?
    ) -> [WeekTotal] {
        guard weeks > 0, let current = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        return (0..<weeks).compactMap { offset -> WeekTotal? in
            guard let start = calendar.date(byAdding: .weekOfYear, value: offset - (weeks - 1), to: current.start),
                  let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
            var total = WeekTotal(start: start, training: 0, match: 0)
            for summary in summaries where summary.startDate >= start && summary.startDate < end {
                guard let v = value(summary) else { continue }
                switch summary.kind {
                case .training: total.training += v
                case .match: total.match += v
                }
            }
            for run in runs where run.start >= start && run.start < end {
                if let v = runValue(run) { total.run += v }
            }
            return total
        }
    }

    /// The guided runs add three records (design choices, docs/RUN_LOG.md): the longest run, the fastest 1 km inside a run, and
    /// their top speed (2 s held, like a match's) when it beats the football best. Run distance stays out of "Longest distance":
    /// a 15 km run would bury every match there. The runs never move the personal sprint speed (`PersonalSpeeds`).
    public static func records(_ summaries: [SessionSummary], runs: [GuidedRunRecord] = [],
                               calendar: Calendar = Trends.weekCalendar()) -> [PersonalRecord] {
        func best(_ id: String, _ title: String, _ unit: String, _ digits: Int,
                  _ value: (SessionSummary) -> Double?) -> PersonalRecord? {
            let candidates = summaries.compactMap { s in value(s).map { (s, $0) } }.filter { $0.1 > 0 }
            guard let (summary, v) = candidates.max(by: { $0.1 < $1.1 }) else { return nil }
            return PersonalRecord(id: id, title: title, value: v, unit: unit, digits: digits,
                                  date: summary.startDate, sessionID: summary.id, detail: summary.kind.title)
        }

        var result = [
            best("topSpeed", L10n.s.recordTopSpeed, "km/h", 1) { $0.robustTopSpeed * 3.6 },
            best("distance", L10n.s.recordLongestDistance, "km", 2) { $0.meters / 1000 },
            best("sprints", L10n.s.recordMostSprints, "", 0) { Double($0.sprints) },
            best("highSpeed", L10n.s.recordMostHighSpeed, "km", 2) { $0.highSpeedMeters / 1000 },
            best("longestSprint", L10n.s.recordLongestSprint, "m", 0) { $0.longestSprintMeters },
        ].compactMap { $0 }

        let strings = RunStrings.current
        if let run = runs.filter({ ($0.topSpeedKmh ?? 0) > 0 }).max(by: { ($0.topSpeedKmh ?? 0) < ($1.topSpeedKmh ?? 0) }),
           let speed = run.topSpeedKmh {
            let record = PersonalRecord(id: "topSpeed", title: L10n.s.recordTopSpeed, value: speed, unit: "km/h", digits: 1,
                                        date: run.start, sessionID: run.id, detail: run.title)
            if let index = result.firstIndex(where: { $0.id == "topSpeed" }) {
                if speed > result[index].value { result[index] = record }
            } else {
                result.append(record)
            }
        }
        if let run = runs.filter({ ($0.meters ?? 0) > 0 }).max(by: { ($0.meters ?? 0) < ($1.meters ?? 0) }), let meters = run.meters {
            result.append(PersonalRecord(id: "longestRun", title: strings.recordLongestRun, value: meters / 1000, unit: "km", digits: 2,
                                         date: run.start, sessionID: run.id, detail: run.title))
        }
        if let run = runs.filter({ ($0.fastestKilometerKmh ?? 0) > 0 }).max(by: { ($0.fastestKilometerKmh ?? 0) < ($1.fastestKilometerKmh ?? 0) }),
           let kmh = run.fastestKilometerKmh, let pace = RunFormat.paceSeconds(kmh: kmh) {
            result.append(PersonalRecord(id: "fastestKilometer", title: strings.recordFastestKilometer, value: kmh, unit: "km/h", digits: 1,
                                         date: run.start, sessionID: run.id,
                                         detail: RunFormat.pace(secondsPerKilometer: pace) + " /km"))
        }

        var weeklyLoad: [Date: (load: Double, sessions: Int)] = [:]
        for summary in summaries {
            guard let load = summary.load, let week = calendar.dateInterval(of: .weekOfYear, for: summary.startDate) else { continue }
            let entry = weeklyLoad[week.start] ?? (0, 0)
            weeklyLoad[week.start] = (entry.load + load, entry.sessions + 1)
        }
        if let (week, entry) = weeklyLoad.max(by: { $0.value.load < $1.value.load }) {
            result.append(PersonalRecord(id: "weeklyLoad", title: L10n.s.recordHighestWeeklyLoad, value: entry.load, unit: "",
                                         digits: 0, date: week, sessionID: nil,
                                         detail: L10n.s.sessionsCount(entry.sessions)))
        }
        return result
    }

    public static func compare(_ a: SessionSummary, _ b: SessionSummary) -> [ComparisonRow] {
        var rows = [
            ComparisonRow(title: L10n.s.compareDistance, a: a.meters / 1000, b: b.meters / 1000, unit: "km", digits: 2),
            ComparisonRow(title: L10n.s.compareHighSpeed, a: a.highSpeedMeters / 1000, b: b.highSpeedMeters / 1000, unit: "km", digits: 2),
            ComparisonRow(title: L10n.s.compareSprints, a: Double(a.sprints), b: Double(b.sprints), unit: "", digits: 0),
            ComparisonRow(title: L10n.s.compareTopSpeed, a: a.robustTopSpeed * 3.6, b: b.robustTopSpeed * 3.6, unit: "km/h", digits: 1),
        ]
        if let ha = a.averageHeartRate, let hb = b.averageHeartRate {
            rows.append(ComparisonRow(title: L10n.s.compareAverageHeartRate, a: ha, b: hb, unit: "bpm", digits: 0))
        }
        if let ea = a.effort, let eb = b.effort {
            rows.append(ComparisonRow(title: L10n.s.compareEffort, a: Double(ea), b: Double(eb), unit: "", digits: 0))
        }
        return rows
    }
}
