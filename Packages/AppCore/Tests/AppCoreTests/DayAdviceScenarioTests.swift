@testable import AppCore
import Foundation
import Testing

/// Deterministic generator for the scenario sweeps (SplitMix64), so a failing cell can be replayed.
struct AdviceRNG {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func int(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.upperBound - range.lowerBound + 1))
    }

    mutating func double(_ range: ClosedRange<Double>) -> Double {
        range.lowerBound + Double(next() >> 11) / Double(UInt64(1) << 53) * (range.upperBound - range.lowerBound)
    }

    mutating func bool() -> Bool { next() & 1 == 1 }

    mutating func pick<T>(_ items: [T]) -> T { items[int(0...(items.count - 1))] }
}

/// Shared inputs for the advice scenarios: Wednesday 2 December 2026 at 10:00. The big matrices run in UTC
/// (calendar arithmetic in a named zone costs about 0.1 ms a call on Windows); the clock-change tests use Prague.
enum AdviceWorld {
    static let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    static let prague = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)
    static let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 10))!

    static func day(_ offset: Int, hour: Int = 0, from base: Date = now, in calendar: Calendar = calendar) -> Date {
        let start = calendar.startOfDay(for: base)
        let day = calendar.date(byAdding: .day, value: offset, to: start)!
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    static func readiness(_ level: ReadinessLevel, ill: Bool = false) -> Readiness {
        func component(_ i: Int, _ status: ComponentStatus) -> ReadinessComponent {
            ReadinessComponent(id: "c\(i)", title: "Sign \(i)", status: status, detail: "")
        }
        let statuses: [ComponentStatus] = switch level {
        case .green: [.normal, .normal, .normal]
        case .orange: [.deviation, .normal, .normal]
        case .red: [.deviation, .deviation, .normal]
        case .unknown: [.insufficientData, .insufficientData, .insufficientData]
        }
        var result = ReadinessCalculator.readiness(statuses.enumerated().map { component($0.offset, $0.element) })
        if ill {
            result.ill = true
            result.level = .red
        }
        return result
    }

    /// The planner's memory with a hard-day streak ending yesterday and a leftover-fatigue index.
    static func memory(streak: Int, fatigueIndex: Double, lastMatch: MatchExposure? = nil, today: Date = now) -> TrainingMemory {
        let days = (0..<streak).map { HardDay(day: day(-(streak - $0), from: today), reason: .effort) }
        let ledger = HardDayLedger(streak: streak, streakDays: days, lastSevenDays: min(7, streak), usualPerWeek: 2,
                                   weekLoad: 1200, estimatedSessions: 0, todayIsHard: false)
        let reference = 527.0
        let fatigue = FatigueState(at: today, internalResidual: fatigueIndex * reference, internalReference: reference,
                                   mechanicalResidual: 0, mechanicalReference: 0, parameters: .typical, typicalMatch: true)
        return TrainingMemory(hardDays: ledger, fatigue: fatigue, limits: .typical, lastMatch: lastMatch, hardWeekday: nil,
                              loads: [], hasHeartRate: false, hasMatchReference: false)
    }

    /// One hamstring entry at `level` (gradual, two days old, no yes answers); `nil` for no pain.
    static func pain(_ level: Int, today: Date = now) -> PainLog {
        guard level > 0 else { return PainLog() }
        let entry = PainEntry(region: .hamstring, level: level, onset: .gradual, since: day(-2, from: today),
                              recordedAt: day(0, hour: 8, from: today), asked: true)
        return PainLog(entries: [entry])
    }

    /// Every run of ASCII digits, in order: the numbers a sentence quotes.
    static func numbers(_ text: String) -> [Int] {
        var result: [Int] = []
        var current = ""
        for character in text {
            if character.isASCII, character.isNumber {
                current.append(character)
            } else if !current.isEmpty {
                result.append(Int(current) ?? -1)
                current = ""
            }
        }
        if !current.isEmpty { result.append(Int(current) ?? -1) }
        return result
    }
}

/// DayPlanner + PainLog.adjust over a matrix of match offsets, team schedule, readiness, illness, fatigue,
/// pain, sleep, load and the readiness trend: the advice must be safe in every cell and every reason must
/// match the inputs it names.
struct DayAdviceScenarioTests {
    static let calendar = AdviceWorld.calendar
    static let now = AdviceWorld.now

    enum Team: CaseIterable { case today, otherDays, unknown }
    enum Fatigue: CaseIterable { case fresh, lightStreak, recoveryStreak, recoveryFatigue }
    enum Trend: CaseIterable { case quiet, offMornings, redYesterday, underLoaded }

    struct Cell: CustomStringConvertible {
        var since: Int?
        var to: Int?
        var team: Team
        var level: ReadinessLevel
        var ill: Bool
        var fatigue: Fatigue
        var pain: Int
        var night: Double?
        var loadHigh: Bool
        var trend: Trend
        var important: Bool
        var shortAppearance: Bool

        var description: String {
            "since \(since.map(String.init) ?? "-") to \(to.map(String.init) ?? "-") team \(team) \(level)\(ill ? " ill" : "") "
                + "fatigue \(fatigue) pain \(pain) night \(night.map { String($0) } ?? "-") load \(loadHigh ? "high" : "ok") "
                + "trend \(trend) important \(important) short \(shortAppearance)"
        }

        var todayLevel: ReadinessLevel { ill ? .red : level }
        var isMatchDay: Bool { to == 0 && since != 0 }
    }

    // Wednesday plus Friday, or Tuesday plus Thursday.
    static let withToday = WeeklySchedule(sessions: [TeamSession(weekday: 4, startMinutes: 18 * 60), TeamSession(weekday: 6, startMinutes: 18 * 60)])
    static let otherDays = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])

    static func memory(_ cell: Cell) -> TrainingMemory {
        let last = cell.since.map { since in
            MatchExposure(day: AdviceWorld.day(-since), minutes: cell.shortAppearance ? 30 : 90, load: nil, typicalLoad: 720)
        }
        switch cell.fatigue {
        case .fresh: return AdviceWorld.memory(streak: 0, fatigueIndex: 0.3, lastMatch: last)
        case .lightStreak: return AdviceWorld.memory(streak: 2, fatigueIndex: 0.6, lastMatch: last)
        case .recoveryStreak: return AdviceWorld.memory(streak: 3, fatigueIndex: 0.7, lastMatch: last)
        case .recoveryFatigue: return AdviceWorld.memory(streak: 1, fatigueIndex: 1.35, lastMatch: last)
        }
    }

    static func adjustment(_ cell: Cell) -> TrainingAdjustment {
        let today = cell.todayLevel
        let mornings: [ReadinessLevel] = switch cell.trend {
        case .quiet, .underLoaded: [.green, .green, .green, .green, today]
        case .offMornings: [.orange, .green, .orange, .orange, today]
        case .redYesterday: [.green, .green, .green, .red, today]
        }
        return TrainingAdjustment.decide(readiness: today, trend: ReadinessTrend(mornings: mornings), loadWellAbove: cell.loadHigh,
                                         underLoaded: cell.trend == .underLoaded)
    }

    static func context(_ cell: Cell) -> DayContext {
        let last = cell.since.map { AdviceWorld.day(-$0, hour: $0 == 0 ? 8 : 15) }
        let next = cell.to.map { AdviceWorld.day($0, hour: 15) }
        var c = DayContext(today: now, lastMatch: last, nextMatch: next, readiness: AdviceWorld.readiness(cell.level, ill: cell.ill),
                           lastNightHours: cell.night, load: LoadTrend(lastSevenDays: cell.loadHigh ? 1500 : 900, usual: 1000))
        switch cell.team {
        case .today:
            c.schedule = withToday
            c.teamSession = withToday.sessions(on: now, calendar: calendar).first
        case .otherDays:
            c.schedule = otherDays
        case .unknown:
            break
        }
        c.memory = memory(cell)
        c.nextMatchImportant = cell.important
        c.adjustment = adjustment(cell)
        return c
    }

    /// The planner's advice before the pain log, and after it (what Today shows).
    static func advise(_ cell: Cell, language: AppLanguage = .en) -> (planned: TrainingAdvice, shown: TrainingAdvice) {
        let planned = DayPlanner.advise(context(cell), calendar: calendar, language: language)
        return (planned, AdviceWorld.pain(cell.pain).adjust(planned, now: now, calendar: calendar, language: language))
    }

    static let offsets: [(since: Int?, to: Int?)] = {
        var pairs: [(Int?, Int?)] = []
        for since in [nil, 0, 1, 2, 3, 4, 6] as [Int?] {
            for to in [nil, 0, 1, 2, 3, 4, 5, 6] as [Int?] { pairs.append((since, to)) }
        }
        return pairs
    }()

    /// Every match offset × readiness level (illness included), the rest drawn from a fixed seed; the advice is
    /// worked out once for all tests.
    static let cases: [(cell: Cell, planned: TrainingAdvice, shown: TrainingAdvice)] = {
        var rng = AdviceRNG(seed: 0xADB1CE)
        var out: [(Cell, TrainingAdvice, TrainingAdvice)] = []
        let levels: [(ReadinessLevel, Bool)] = [(.green, false), (.orange, false), (.red, false), (.unknown, false), (.green, true)]
        for (since, to) in offsets {
            for (level, ill) in levels {
                do {
                    let cell = Cell(since: since, to: to, team: rng.pick(Team.allCases), level: level, ill: ill,
                                    fatigue: rng.pick(Fatigue.allCases), pain: rng.pick([0, 0, 3, 5]),
                                    night: rng.pick([nil, 7.4, 5.5, 6.0, 4.0]), loadHigh: rng.int(0...3) == 0,
                                    trend: rng.pick(Trend.allCases), important: rng.int(0...3) == 0, shortAppearance: rng.int(0...2) == 0)
                    let (planned, shown) = advise(cell)
                    out.append((cell, planned, shown))
                }
            }
        }
        return out
    }()

    // MARK: Safety

    @Test func everyCellIsSafe() {
        let s = L10n.strings(.en)
        var failures: [String] = []
        func fail(_ cell: Cell, _ advice: TrainingAdvice, _ message: String) {
            if failures.count < 12 { failures.append("\(message) — \(advice.type) — \(cell)") }
        }
        for (cell, _, advice) in Self.cases {
            let c = Self.context(cell)
            let painStop = cell.pain >= PainLog.recoveryLevel

            if advice.type == .matchDay && !cell.isMatchDay { fail(cell, advice, "match day without a match") }
            if cell.ill && advice.type != .recovery { fail(cell, advice, "ill but not recovery") }
            if cell.ill && !advice.reasons.contains(L10n.readiness(.en).reasonIll) { fail(cell, advice, "ill reason missing") }
            if painStop && advice.type != .recovery { fail(cell, advice, "pain 5/10 but not recovery") }
            if cell.isMatchDay && !cell.ill && !painStop && advice.type != .matchDay { fail(cell, advice, "match day lost") }
            if cell.since == 0 && advice.type != .recovery { fail(cell, advice, "played today but not recovery") }
            if !cell.isMatchDay {
                if cell.to == 1 && advice.type.intensity > TrainingType.activation.intensity {
                    fail(cell, advice, "harder than activation the day before a match")
                }
                if cell.since == 1 && advice.type.intensity > TrainingType.moderate.intensity {
                    fail(cell, advice, "harder than moderate the day after a match")
                }
                if cell.since == 1 && !cell.shortAppearance && advice.type.intensity > TrainingType.light.intensity {
                    fail(cell, advice, "more than easy the day after a full match")
                }
                if cell.todayLevel == .red && advice.type.intensity > TrainingType.light.intensity {
                    fail(cell, advice, "red readiness above light")
                }
                if let hours = cell.night, ReadinessCalculator.isShortNight(hours), advice.type.intensity > TrainingType.light.intensity {
                    fail(cell, advice, "short night above light")
                }
                if cell.loadHigh && advice.type.intensity > TrainingType.moderate.intensity {
                    fail(cell, advice, "load well above but main")
                }
                if let call = RestDayCall.decide(c.memory!, readiness: c.readiness), advice.type.intensity > call.ceiling.intensity {
                    fail(cell, advice, "above the rest-day ceiling \(call.ceiling)")
                }
                if cell.pain > 0 && advice.type == .main { fail(cell, advice, "main day with logged pain") }
            }
            if advice.type == .main {
                if (cell.to ?? 99) < 3 || (cell.since ?? 99) < 3 { fail(cell, advice, "main day within two days of a match") }
                if cell.todayLevel == .orange || cell.todayLevel == .red { fail(cell, advice, "main day on an orange or red morning") }
                if cell.trend == .offMornings { fail(cell, advice, "main day in a run of off mornings") }
            }
            if cell.trend == .redYesterday && cell.todayLevel == .red && !cell.isMatchDay && advice.type != .recovery {
                fail(cell, advice, "two red mornings but not recovery")
            }
            // The app never tells the player to skip the team session.
            if advice.reasons.contains(where: { $0.lowercased().contains("skip team") || $0.lowercased().contains("skip the team") }) {
                fail(cell, advice, "tells the player to skip the team session")
            }
            if advice.reasons.isEmpty { fail(cell, advice, "no reason given") }
            if cell.pain > 0, advice.tip != L10n.pain(.en).footer { fail(cell, advice, "pain day without the not-medical-advice line") }
            if cell.pain == 0, advice.tip != s.warmUpTip { fail(cell, advice, "tip changed without pain") }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(Self.cases.count > 100, "the cell table shrank")
    }

    /// Worse inputs never give a harder day: readiness, illness, fatigue, pain, sleep and load, one at a time.
    @Test func worseInputsNeverGiveAHarderDay() {
        var failures: [String] = []
        var compared = 0
        func check(_ base: Cell, _ variants: [Cell], _ label: String) {
            let types = variants.map { Self.advise($0).shown.type }
            compared += types.count - 1
            for (a, b) in zip(types, types.dropFirst()) where b.intensity > a.intensity && failures.count < 12 {
                failures.append("\(label): \(types) — \(base)")
                break
            }
        }
        var rng = AdviceRNG(seed: 0x0DE7)
        for (since, to) in Self.offsets where rng.bool() || to == 1 || since == 2 {
            var base = Self.cases.first { $0.cell.since == since && $0.cell.to == to }!.cell
            base.level = .green
            base.ill = false
            base.pain = 0
            base.fatigue = .fresh
            base.night = 7.4
            base.loadHigh = false
            base.trend = rng.pick([Trend.quiet, .underLoaded])
            base.team = rng.pick(Team.allCases)
            var levels = [base]
            for (level, ill) in [(ReadinessLevel.orange, false), (.red, false), (.green, true)] {
                var v = base
                v.level = level
                v.ill = ill
                levels.append(v)
            }
            check(base, levels, "readiness")
            check(base, [Fatigue.fresh, .lightStreak, .recoveryStreak].map { f in var v = base; v.fatigue = f; return v }, "streak")
            check(base, [Fatigue.fresh, .recoveryFatigue].map { f in var v = base; v.fatigue = f; return v }, "fatigue")
            check(base, [0, 3, 5].map { p in var v = base; v.pain = p; return v }, "pain")
            check(base, [7.4, 5.5, 4.0].map { h in var v = base; v.night = h; return v }, "sleep")
            check(base, [false, true].map { high in var v = base; v.loadHigh = high; return v }, "load")
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(compared > 100, "too few pairs compared: \(compared)")
    }

    // MARK: Advice matches the data

    @Test func everyReasonMatchesTheInputs() {
        let s = L10n.strings(.en), l = L10n.load(.en), p = L10n.planning(.en)
        let teamLine = L10n.schedule(.en).reasonTeamTrainingToday(Self.withToday.sessions[0].timeText(in: .en))
        var failures: [String] = []
        func fail(_ cell: Cell, _ message: String) {
            if failures.count < 12 { failures.append("\(message) — \(cell)") }
        }
        var reached: [String: Int] = [:]
        func reach(_ what: String) { reached[what, default: 0] += 1 }
        for (cell, planned, shown) in Self.cases {
            // The planner's own reasons; with pain at 4/10 or more the pain log's replace them (checked below).
            let reasons = planned.reasons
            let has = { (text: String) in reasons.contains(text) }
            let returnedEarly = cell.ill || cell.isMatchDay

            if has(s.reasonSeveralSignsOff) && cell.todayLevel != .red { fail(cell, "'several signs off' without red") }
            if has(s.reasonOneSignOff) && cell.todayLevel != .orange { fail(cell, "'one sign off' without orange") }
            if has(s.reasonNotEnoughData) && cell.todayLevel != .unknown { fail(cell, "'not enough data' with a known level") }
            if !returnedEarly && cell.todayLevel == .red && !has(s.reasonSeveralSignsOff) { fail(cell, "red without its reason") }
            if !returnedEarly && cell.todayLevel == .unknown && !has(s.reasonNotEnoughData) { fail(cell, "unknown without its reason") }
            if has(s.reasonLoadWellAbove) && !cell.loadHigh { fail(cell, "'load well above' with a usual load") }
            if has(p.reasonAddBack) && cell.trend != .underLoaded { fail(cell, "'add back' without under-load") }
            if has(p.reasonRedTwoMornings) && !(cell.trend == .redYesterday && cell.todayLevel == .red) {
                fail(cell, "'two red mornings' without them")
            }
            if reasons.contains(where: { $0.hasPrefix("Short night") }) {
                reach("short night")
                if let hours = cell.night, ReadinessCalculator.isShortNight(hours) {
                    if !has(s.reasonShortNight(ReadinessCalculator.hoursText(hours, language: .en))) { fail(cell, "short night quotes other hours") }
                } else {
                    fail(cell, "short night without one")
                }
            }
            if let gapLine = reasons.first(where: { $0.hasPrefix("Two matches within") }) {
                reach("congestion")
                let gap = (cell.since ?? 99) + (cell.to ?? 99)
                if gap > DayPlanner.congestedMatchDays || !gapLine.contains("within \(gap) days") { fail(cell, "congestion quotes another gap") }
            }
            if let to = cell.to, to >= 3, !returnedEarly, cell.since != 0, (cell.since ?? 99) > 2 {
                reach("match in days")
                if !has(s.reasonMatchInDays(to, "")) && !has(l.reasonMatchInDaysPlain(to, "")) { fail(cell, "match in \(to) days not named") }
            }
            if reasons.contains(where: { $0.hasPrefix("Important match") }) {
                reach("taper")
                if let to = cell.to, cell.important, (1...MatchTaper.windowDays).contains(to) {
                    if !has(p.reasonTaper(to, "")) { fail(cell, "taper quotes another day count") }
                } else {
                    fail(cell, "taper without an important match")
                }
            }
            if cell.team == .today && !returnedEarly && cell.since != 0 {
                reach("team today")
                if !has(teamLine) { fail(cell, "team training not named") }
            } else if has(teamLine) {
                fail(cell, "team training named on a day without one")
            }
            if let line = reasons.first(where: { $0.hasPrefix("At team training keep your own effort") }) {
                reach("team effort")
                if let band = TargetLoad.band(planned.type)?.effort {
                    if line != l.reasonTeamOwnEffort(band.lowerBound, band.upperBound) { fail(cell, "effort band \(line) for \(planned.type)") }
                } else {
                    fail(cell, "effort line without a band")
                }
            }
            if let line = reasons.first(where: { $0.contains("hard days in a row") || $0.contains("hard day in a row") }) {
                reach("streak")
                let streak = Self.memory(cell).hardDays.streak
                if streak < StreakLimits.typical.light || AdviceWorld.numbers(line).first != streak {
                    fail(cell, "streak line \(line) with streak \(streak)")
                }
            }
            if let line = reasons.first(where: { $0.contains("% of the fatigue") || $0.contains("as tired as the morning after") }) {
                reach("fatigue")
                if !AdviceWorld.numbers(line).contains(Self.memory(cell).fatigue.percent) { fail(cell, "fatigue line quotes another %") }
            }
            if reasons.contains(where: { $0.hasPrefix("You played") && $0.contains("top-up") }) {
                reach("top-up")
                if !(cell.since == 1 && cell.shortAppearance) { fail(cell, "top-up without a short appearance yesterday") }
            }

            // What Today shows: pain first, quoting the logged level; at 4/10 or more only the pain log's lines.
            if cell.pain > 0 {
                reach("pain")
                let region = BodyRegion.hamstring.title(in: .en)
                if !(shown.reasons.first ?? "").hasPrefix("Pain log, \(region) \(cell.pain)/10") { fail(cell, "pain reason not first or another level") }
                if cell.pain >= PainLog.recoveryLevel && planned.type.intensity > TrainingType.recovery.intensity
                    && shown.reasons.contains(where: { reasons.contains($0) }) {
                    fail(cell, "lowered by pain but the schedule's reasons stay")
                }
            } else if shown != planned {
                fail(cell, "the pain log changed a day without pain")
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        for what in ["short night", "congestion", "match in days", "taper", "team effort", "streak", "fatigue", "top-up", "pain", "team today"] {
            #expect(reached[what, default: 0] > 0, "no cell reaches the \(what) check")
        }
    }

    /// The same cell in all six languages: the same type, as many reasons, and the same numbers in each
    /// reason (the team training's clock time is formatted per language and left out).
    @Test func allLanguagesQuoteTheSameNumbers() {
        var rng = AdviceRNG(seed: 6)
        var failures: [String] = []
        var comparedReasons = 0
        for _ in 0..<24 {
            let (cell, _, english) = Self.cases[rng.int(0...(Self.cases.count - 1))]
            for language in AppLanguage.allCases where language != .en {
                let other = Self.advise(cell, language: language).shown
                guard other.type == english.type, other.reasons.count == english.reasons.count else {
                    failures.append("\(language): \(other.type) \(other.reasons.count) vs \(english.type) \(english.reasons.count) — \(cell)")
                    continue
                }
                let teamLine = L10n.schedule(language).reasonTeamTrainingToday(Self.withToday.sessions[0].timeText(in: language))
                for (a, b) in zip(english.reasons, other.reasons) where b != teamLine {
                    comparedReasons += 1
                    if AdviceWorld.numbers(a).sorted() != AdviceWorld.numbers(b).sorted() && failures.count < 12 {
                        failures.append("\(language): '\(b)' vs '\(a)'")
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(comparedReasons > 50, "too few reasons compared: \(comparedReasons)")
    }

    // MARK: Calendar edge cases

    /// Around both 2026 clock changes in Prague (and on month starts): a match tomorrow means activation,
    /// yesterday's match recovery, a match today the match day, at the edges of the day.
    @Test func matchOffsetsHoldAcrossClockChanges() {
        let prague = AdviceWorld.prague
        var failures: [String] = []
        var days: [DateComponents] = []
        for (month, day) in [(3, 29), (10, 25)] {
            for shift in -2...2 { days.append(DateComponents(year: 2026, month: month, day: day + shift)) }
        }
        for month in [1, 4, 11] { days.append(DateComponents(year: 2026, month: month, day: 1)) }
        var checkedDays = 0
        for components in days {
            checkedDays += 1
            let midnight = prague.date(from: components)!
            for hour in [0, 23] {
                let today = AdviceWorld.day(0, hour: hour, from: midnight, in: prague).addingTimeInterval(hour == 0 ? 60 : 59 * 60)
                let base = DayContext(today: today, lastMatch: nil, nextMatch: nil, readiness: AdviceWorld.readiness(.green), lastNightHours: 8,
                                      load: LoadTrend(lastSevenDays: 0, usual: nil))
                var tomorrow = base
                tomorrow.nextMatch = AdviceWorld.day(1, hour: 0, from: today, in: prague).addingTimeInterval(15 * 60)
                var yesterday = base
                yesterday.lastMatch = AdviceWorld.day(-1, hour: 23, from: today, in: prague).addingTimeInterval(45 * 60)
                var matchToday = base
                matchToday.nextMatch = AdviceWorld.day(0, hour: 23, from: today, in: prague)
                let types = [tomorrow, yesterday, matchToday].map { DayPlanner.advise($0, calendar: prague, language: .en).type }
                if types != [.activation, .recovery, .matchDay] && failures.count < 8 {
                    failures.append("\(today): \(types)")
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedDays == 13)
    }

    /// No match, no schedule, no history: a plain moderate day that says why, never "main" by default.
    @Test func emptyHistoryGivesAModerateDayWithItsReason() {
        let c = DayContext(today: Self.now, lastMatch: nil, nextMatch: nil, readiness: AdviceWorld.readiness(.unknown), lastNightHours: nil,
                           load: LoadTrend(lastSevenDays: 0, usual: nil))
        for language in AppLanguage.allCases {
            let advice = DayPlanner.advise(c, calendar: Self.calendar, language: language)
            #expect(advice.type == .moderate)
            #expect(advice.reasons.contains(L10n.load(language).reasonNoPlanKnown))
            #expect(advice.reasons.contains(L10n.strings(language).reasonNotEnoughData))
        }
    }

    /// Several readiness signs off is never an easier day than one sign off, even when the schedule already
    /// says "light" (MD+2 without team training): orange takes one step down, so red must too.
    @Test func redIsNeverEasierThanOrangeOnALightDay() {
        var base = DayContext(today: Self.now, lastMatch: AdviceWorld.day(-2, hour: 15), nextMatch: nil,
                              readiness: AdviceWorld.readiness(.green), lastNightHours: 8, load: LoadTrend(lastSevenDays: 900, usual: 1000))
        #expect(DayPlanner.advise(base, calendar: Self.calendar, language: .en).type == .light)
        base.readiness = AdviceWorld.readiness(.orange)
        let orange = DayPlanner.advise(base, calendar: Self.calendar, language: .en)
        base.readiness = AdviceWorld.readiness(.red)
        let red = DayPlanner.advise(base, calendar: Self.calendar, language: .en)
        #expect(orange.type == .recovery)
        #expect(red.type.intensity <= orange.type.intensity)
        #expect(red.reasons.contains(L10n.strings(.en).reasonSeveralSignsOff))
    }
}
