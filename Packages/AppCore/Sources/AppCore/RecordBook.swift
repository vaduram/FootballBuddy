import Foundation

/// The parts of the Personal records screen (Martin, 23 Dec 2026).
public enum RecordArea: String, CaseIterable, Sendable, Identifiable {
    case match, training, run, gym, sleep

    public var id: String { rawValue }
}

public struct RecordGroup: Sendable, Hashable, Identifiable {
    public var area: RecordArea
    public var records: [PersonalRecord]

    public var id: RecordArea { area }
}

/// The best values per area, each with the one it replaced. Descriptions of what was measured, no targets: which numbers are
/// listed is a design choice, not research. `Trends.records` stays the short list across football and runs for the Form tab.
public enum RecordBook {
    /// The shortest run whose average pace counts, so a short fast interval run does not hold it (design choice).
    public static let paceMinimumMeters = 5000.0
    /// Sleep is read this far back; Health keeps years, but every night has to be put together from its samples.
    public static let sleepDays = 365
    /// Fewer steps than this draw no staircase (design choice).
    public static let minimumSteps = 3
    /// The staircase keeps the newest steps only (design choice).
    public static let maxSteps = 6
    /// Exercises listed under Gym, the most often done first.
    public static let maxExercises = 12
    static let weekNights = 7

    /// One measured value that may be a record.
    struct Entry {
        var date: Date
        var value: Double
        var detail: String
        var sessionID: UUID?
        var text: String?
    }

    public static func groups(summaries: [SessionSummary], runs: [GuidedRunRecord], gym: GymLog, nights: [SleepNight],
                              calendar: Calendar = Trends.weekCalendar(), language: AppLanguage = .current) -> [RecordGroup] {
        [
            RecordGroup(area: .match, records: football(summaries.filter { $0.kind == .match }, kind: .match, all: summaries,
                                                        calendar: calendar, language: language)),
            RecordGroup(area: .training, records: football(summaries.filter { $0.kind == .training }, kind: .training, all: summaries,
                                                           calendar: calendar, language: language)),
            RecordGroup(area: .run, records: running(runs, calendar: calendar, language: language)),
            RecordGroup(area: .gym, records: lifting(gym, calendar: calendar, language: language)),
            RecordGroup(area: .sleep, records: sleeping(nights, calendar: calendar, language: language)),
        ]
    }

    /// The highest value above zero; an equal one later does not replace it. `previous` is the record it replaced, left out
    /// when both read the same at the shown precision. `gain` words the difference of two records written as text.
    static func best(_ id: String, _ title: String, unit: String = "", digits: Int = 0,
                     gain: ((_ old: Double, _ new: Double) -> String?)? = nil, _ entries: [Entry]) -> PersonalRecord? {
        var history: [Entry] = []
        for entry in entries.sorted(by: { $0.date < $1.date }) where entry.value.isFinite && entry.value > 0 {
            if let current = history.last, entry.value <= current.value { continue }
            history.append(entry)
        }
        guard let holder = history.last else { return nil }
        func shown(_ entry: Entry) -> String { entry.text ?? String(format: "%.\(digits)f", entry.value) }
        var steps: [Entry] = []
        for entry in history {
            if let last = steps.last, shown(last) == shown(entry) { steps.removeLast() }
            steps.append(entry)
        }
        let before = history.dropLast().last.flatMap { shown($0) == shown(holder) ? nil : $0 }
        var record = PersonalRecord(id: id, title: title, value: holder.value, unit: unit, digits: digits, date: holder.date,
                                    sessionID: holder.sessionID, detail: holder.detail)
        record.text = holder.text
        record.previous = before.map { PreviousRecord(value: $0.value, text: $0.text, date: $0.date) }
        record.steps = steps.suffix(maxSteps).map { PreviousRecord(value: $0.value, text: $0.text, date: $0.date) }
        if holder.text != nil, steps.count > 1 { record.gain = gain?(steps[steps.count - 2].value, holder.value) }
        return record
    }

    // MARK: Football

    private static func football(_ sessions: [SessionSummary], kind: SessionKind, all: [SessionSummary], calendar: Calendar,
                                 language: AppLanguage) -> [PersonalRecord] {
        let s = L10n.strings(language), t = RecordStrings.strings(language)
        func top(_ id: String, _ title: String, _ unit: String = "", _ digits: Int = 0, text: ((Double) -> String)? = nil,
                 gain: ((Double, Double) -> String?)? = nil, _ value: (SessionSummary) -> Double?) -> PersonalRecord? {
            best(id, title, unit: unit, digits: digits, gain: gain, sessions.compactMap { session in
                value(session).map {
                    Entry(date: session.startDate, value: $0, detail: session.opponent ?? "", sessionID: session.id, text: text?($0))
                }
            })
        }
        var result = [
            top("topSpeed", s.recordTopSpeed, "km/h", 1) { $0.robustTopSpeed * 3.6 },
            top("distance", s.recordLongestDistance, "km", 2) { $0.meters / 1000 },
            top("sprints", s.recordMostSprints) { Double($0.sprints) },
            top("longestSprint", s.recordLongestSprint, "m") { $0.longestSprintMeters },
            top("highSpeed", s.recordMostHighSpeed, "km", 2) { $0.highSpeedMeters / 1000 },
            top("accelerations", t.mostAccelerations) { $0.accelerations.map(Double.init) },
            top("time", kind == .match ? t.longestPlayed : t.longestTraining, text: { time($0, language) },
                gain: { timeGain($0, $1, language) }) { $0.activeSeconds },
            top("load", t.highestLoad) { $0.load },
            top("heartRate", t.highestHeartRate, "bpm") { $0.sustainedMaxHeartRate ?? $0.maxHeartRate },
        ]
        switch kind {
        case .match:
            result.append(top("goals", t.mostGoals) { $0.diary.map { Double($0.goals) } })
            result.append(top("assists", t.mostAssists) { $0.diary.map { Double($0.assists) } })
        case .training:
            result.append(best("weekSessions", t.mostInWeek, weeks(sessions.map { ($0.startDate, 1) }, calendar).map {
                Entry(date: $0.week, value: $0.total, detail: t.week)
            }))
            result.append(best("weeklyLoad", s.recordHighestWeeklyLoad, weeks(all.compactMap { session in
                session.load.map { (session.startDate, $0) }
            }, calendar).map { Entry(date: $0.week, value: $0.total, detail: t.matchesIncluded) }))
        }
        return result.compactMap { $0 }
    }

    // MARK: Runs

    private static func running(_ runs: [GuidedRunRecord], calendar: Calendar, language: AppLanguage) -> [PersonalRecord] {
        let s = L10n.strings(language), t = RecordStrings.strings(language), r = RunStrings.strings(language)
        func top(_ id: String, _ title: String, _ unit: String = "", _ digits: Int = 0, text: ((Double) -> String)? = nil,
                 gain: ((Double, Double) -> String?)? = nil, _ value: (GuidedRunRecord) -> Double?) -> PersonalRecord? {
            best(id, title, unit: unit, digits: digits, gain: gain, runs.compactMap { run in
                value(run).map { Entry(date: run.start, value: $0, detail: run.title, sessionID: run.id, text: text?($0)) }
            })
        }
        func pace(_ kmh: Double) -> String { RunFormat.paceSeconds(kmh: kmh).map { RunFormat.pace(secondsPerKilometer: $0) + " /km" } ?? "" }
        /// Seconds per kilometre saved, from the two paces as they are written.
        func paceGain(_ old: Double, _ new: Double) -> String? {
            guard let slow = RunFormat.paceSeconds(kmh: old), let fast = RunFormat.paceSeconds(kmh: new) else { return nil }
            return "−" + RunFormat.pace(secondsPerKilometer: slow.rounded() - fast.rounded()) + " /km"
        }
        return [
            top("longestRun", r.recordLongestRun, "km", 2) { $0.meters.map { $0 / 1000 } },
            top("runTime", t.longestRunTime, text: { time($0, language) },
                gain: { timeGain($0, $1, language) }) { $0.seconds },
            top("fastestKilometer", r.recordFastestKilometer, text: pace, gain: paceGain) { $0.fastestKilometerKmh },
            top("runPace", t.bestPace, text: pace, gain: paceGain) { ($0.meters ?? 0) >= paceMinimumMeters ? $0.averageSpeedKmh : nil },
            top("runTopSpeed", s.recordTopSpeed, "km/h", 1) { $0.topSpeedKmh },
            top("runHeartRate", t.highestHeartRate, "bpm") { $0.maxHeartRate },
            best("runWeek", t.mostKilometersInWeek, unit: "km", digits: 1, weeks(runs.compactMap { run in
                run.meters.map { (run.start, $0 / 1000) }
            }, calendar).map { Entry(date: $0.week, value: $0.total, detail: t.week) }),
        ].compactMap { $0 }
    }

    // MARK: Gym

    private static func lifting(_ log: GymLog, calendar: Calendar, language: AppLanguage) -> [PersonalRecord] {
        let t = RecordStrings.strings(language)
        var result = [
            best("gymSets", t.mostSets, log.sessions.map { Entry(date: $0.date, value: Double($0.setCount), detail: "") }),
            best("gymTime", t.longestGym, gain: { timeGain($0 * 60, $1 * 60, language) }, log.sessions.compactMap { session in
                session.minutes.map { Entry(date: session.date, value: Double($0), detail: "", text: time(Double($0) * 60, language)) }
            }),
            best("gymWeek", t.mostInWeek, weeks(log.sessions.map { ($0.date, 1) }, calendar).map {
                Entry(date: $0.week, value: $0.total, detail: t.week)
            }),
        ].compactMap { $0 }
        let last = log.lastDone
        let exercises = log.timesDone.sorted {
            ($0.value, last[$0.key] ?? .distantPast, $1.key.rawValue) > ($1.value, last[$1.key] ?? .distantPast, $0.key.rawValue)
        }
        result += exercises.prefix(maxExercises).compactMap { exercise(log, $0.key, t, language) }
        return result
    }

    /// The heaviest weight, else the most reps, else the longest hold. Reps of a weighted set go to the detail.
    private static func exercise(_ log: GymLog, _ exercise: Exercise, _ t: RecordStrings, _ language: AppLanguage) -> PersonalRecord? {
        let title = exercise.title(in: language)
        let sets = log.sessions.flatMap { session in
            session.exercises.filter { $0.exercise == exercise }.flatMap(\.sets).filter { !$0.isMissed }.map { (session.date, $0) }
        }
        let id = "gym." + exercise.rawValue
        let loads = sets.compactMap { date, set in
            // At the same weight more reps come first, so the detail names the best set of the day.
            set.load.map { (date, $0, set.reps) }
        }.sorted { ($0.0, $0.2 ?? 0) < ($1.0, $1.2 ?? 0) }
        var record = best(id, title, unit: "kg", digits: loads.contains { $0.1 != $0.1.rounded() } ? 1 : 0, loads.map { date, load, reps in
            let most = loads.filter { $0.0 == date && $0.1 == load }.compactMap(\.2).max() ?? reps
            return Entry(date: date, value: load, detail: most.map(t.reps) ?? "")
        }) ?? best(id, title, gain: { "+" + t.reps(Int($1 - $0)) }, sets.compactMap { date, set in
            set.reps.map { Entry(date: date, value: Double($0), detail: "", text: t.reps($0)) }
        }) ?? best(id, title, unit: "s", sets.compactMap { date, set in
            set.seconds.map { Entry(date: date, value: Double($0), detail: "") }
        })
        record?.exercise = exercise
        return record
    }

    // MARK: Sleep

    private static func sleeping(_ all: [SleepNight], calendar: Calendar, language: AppLanguage) -> [PersonalRecord] {
        let t = RecordStrings.strings(language)
        let nights = all.filter(\.countsAsNight).map { (day: calendar.storedDay($0.day), night: $0) }.sorted { $0.day < $1.day }
        func top(_ id: String, _ title: String, _ seconds: (SleepNight) -> Double?) -> PersonalRecord? {
            best(id, title, gain: { timeGain($0, $1, language) }, nights.compactMap { item in
                seconds(item.night).map { Entry(date: item.day, value: $0, detail: "", text: time($0, language)) }
            })
        }
        /// Nights in a row, a missing night ends the row.
        var row = 0, previous: Date?
        var rows: [Entry] = [], weeks: [Entry] = [], window: [Double] = []
        for item in nights {
            let follows = previous.flatMap { calendar.date(byAdding: .day, value: 1, to: $0) }.map { calendar.isDate($0, inSameDayAs: item.day) } ?? false
            if !follows { row = 0; window = [] }
            row = item.night.hours >= ReadinessCalculator.shortNightHours ? row + 1 : 0
            window = Array((window + [item.night.asleepSeconds]).suffix(weekNights))
            if row > 0 { rows.append(Entry(date: item.day, value: Double(row), detail: "", text: t.nights(row))) }
            if window.count == weekNights {
                let mean = window.reduce(0, +) / Double(weekNights)
                weeks.append(Entry(date: item.day, value: mean, detail: "", text: time(mean, language)))
            }
            previous = item.day
        }
        // A row that grows by a night is one row, not a new record each morning: only its last night counts.
        let ends = rows.enumerated().filter { $0.offset + 1 == rows.count || rows[$0.offset + 1].value <= $0.element.value }.map(\.element)
        return [
            top("sleepLongest", t.longestSleep) { $0.asleepSeconds },
            best("sleepWeek", t.bestSleepWeek, gain: { timeGain($0, $1, language) }, weeks),
            best("sleepRow", t.nightsInRow, gain: { "+" + t.nights(Int($1 - $0)) }, ends),
            top("sleepDeep", t.mostDeep) { $0.stages?.deepSeconds },
            top("sleepREM", t.mostREM) { $0.stages?.remSeconds },
        ].compactMap { $0 }
    }

    // MARK: Helpers

    private static func weeks(_ values: [(Date, Double)], _ calendar: Calendar) -> [(week: Date, total: Double)] {
        var totals: [Date: Double] = [:]
        for (date, value) in values {
            if let week = calendar.dateInterval(of: .weekOfYear, for: date)?.start { totals[week, default: 0] += value }
        }
        return totals.map { (week: $0.key, total: $0.value) }
    }

    /// The difference of two times as `time` writes them, so it matches the numbers on the screen.
    static func timeGain(_ old: Double, _ new: Double, _ language: AppLanguage) -> String {
        "+" + time(((new / 60).rounded() - (old / 60).rounded()) * 60, language)
    }

    /// "1 h 25 min", "45 min".
    static func time(_ seconds: Double, _ language: AppLanguage) -> String {
        let minutes = Int((seconds / 60).rounded())
        return minutes >= 60 ? L10n.strings(language).hours(minutes) : L10n.sleepStages(language).minutes(minutes)
    }
}
