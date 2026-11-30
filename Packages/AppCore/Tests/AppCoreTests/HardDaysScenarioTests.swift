@testable import AppCore
import Foundation
import Testing

/// Hard days, the streak, the rest-day rule and the ledger lines on Today (PLANNING.md B2, R1–R4;
/// IMPLEMENTED_LOAD.md 4, 6) across random histories: the counts follow their definitions, more hard
/// work never shortens a streak, and every sentence says what its numbers are.
struct HardDaysScenarioTests {
    let calendar = LoadScenario.calendar()
    let now = LoadScenario.now
    let calibration = LoadCalibration(restingHeartRate: 60, restingIsDefault: false, maxHeartRate: 190)

    /// Saturday 2026-11-28 00:00 UTC. Days are counted in seconds here: calendar calls are slow on Windows.
    let today = Date(timeIntervalSince1970: 1_795_824_000)

    func day(_ offset: Int, hour: Int = 0) -> Date {
        today.addingTimeInterval(Double(offset) * 86_400 + Double(hour) * 3600)
    }

    func offset(of date: Date) -> Int {
        Int((date.timeIntervalSince(today) / 86_400).rounded(.down))
    }

    /// One random session: a match, a rated training, or an unrated one with or without (hard) heart rate.
    func randomSession(_ r: inout LoadScenarioRandom, at start: Date) -> SessionSummary {
        let kind: SessionKind = r.chance(0.15) ? .match : .training
        let minutes = r.chance(0.1) ? r.double(5...44) : r.double(30...110)
        let effort: Int? = r.chance(0.75) ? r.int(2...9) : nil
        let profile: HeartRateProfile? = r.chance(0.5)
            ? HeartRateProfile(firstBpm: 120, seconds: [Int(minutes * 30)] + Array(repeating: 0, count: 49) + [r.int(0...Int(minutes * 30))],
                               gapSeconds: 0, sensor: .optical)
            : nil
        return LoadScenario.summary(start: start, kind: kind, effort: effort, minutes: minutes,
                                    meters: r.chance(0.6) ? 6000 : 0, highSpeed: r.double(0...700), profile: profile)
    }

    /// About 60 days of training, sometimes two sessions a day, sometimes a week off.
    func randomHistory(_ r: inout LoadScenarioRandom, days: Int = 60) -> [SessionSummary] {
        var sessions: [SessionSummary] = []
        var offset = -days
        while offset <= 0 {
            if r.chance(0.05) { offset += r.int(3...9); continue }
            if r.chance(0.55) {
                let hour = offset == 0 ? r.int(6...9) : r.int(7...20)
                sessions.append(randomSession(&r, at: day(offset, hour: hour)))
                if r.chance(0.1) { sessions.append(randomSession(&r, at: day(offset, hour: min(hour + 2, 23)))) }
            }
            offset += 1
        }
        return sessions
    }

    func memory(_ sessions: [SessionSummary], at time: Date? = nil) -> TrainingMemory {
        TrainingMemory.build(sessions: sessions, calibration: calibration, now: time ?? now, calendar: calendar)
    }

    func byDay(_ memory: TrainingMemory) -> [Int: [SessionLoad]] {
        Dictionary(grouping: memory.loads) { offset(of: $0.start) }
    }

    // MARK: The hard-day rule (B2)

    /// The reason is the first rule that applies, in the documented order, and nothing else makes a day hard.
    @Test func hardReasonFollowsItsDefinition() {
        var r = LoadScenarioRandom(2001)
        for _ in 0..<500 {
            let loads = (0..<r.int(0...3)).map { _ in calibration.load(randomSession(&r, at: day(-1, hour: r.int(8...20)))) }
            let matchLoad = r.double(300...1000)
            let match = loads.contains { $0.kind == .match && $0.activeMinutes >= 45 }
            let effort = loads.contains { $0.source == .rated && ($0.effort ?? 0) >= 7 && $0.activeMinutes >= 20 }
            let total = loads.reduce(0) { $0 + $1.load } >= 0.65 * matchLoad
            let heartRate = loads.contains { $0.source != .rated && ($0.heartRate?.hardMinutes ?? 0) >= 15 }
            let expected: HardDayReason? = match ? .match : effort ? .effort : total ? .load : heartRate ? .heartRate : nil
            let reason = HardDays.hardReason(loads, matchLoad: matchLoad)
            #expect(reason == expected)
        }
    }

    /// Another session or more load on a day never makes it less hard.
    @Test func moreWorkNeverUndoesAHardDay() {
        var r = LoadScenarioRandom(2002)
        for _ in 0..<500 {
            var loads = (0..<r.int(1...3)).map { _ in calibration.load(randomSession(&r, at: day(-1, hour: r.int(8...20)))) }
            let matchLoad = r.double(300...1000)
            let before = HardDays.hardReason(loads, matchLoad: matchLoad) != nil
            if r.chance(0.5) {
                loads.append(calibration.load(randomSession(&r, at: day(-1, hour: 21))))
            } else {
                loads[r.int(0...(loads.count - 1))].load += r.double(1...400)
            }
            let after = HardDays.hardReason(loads, matchLoad: matchLoad) != nil
            #expect(!before || after)
        }
    }

    // MARK: The ledger

    @Test func ledgerFollowsItsDefinitions() {
        var r = LoadScenarioRandom(2003)
        for _ in 0..<100 {
            let m = memory(randomHistory(&r))
            let ledger = m.hardDays
            let days = byDay(m)
            func hard(_ offset: Int) -> Bool { HardDays.hardReason(days[offset] ?? [], matchLoad: calibration.match.load) != nil }

            var streak = 0
            while hard(-1 - streak) { streak += 1 }
            #expect(ledger.streak == streak)
            #expect(ledger.streakDays.count == streak)
            for (i, hardDay) in ledger.streakDays.enumerated() {
                #expect(hardDay.day == day(-streak + i))
            }
            let week = (-6...0).filter(hard).count
            #expect(ledger.lastSevenDays == week)
            #expect(ledger.todayIsHard == hard(0))
            #expect(ledger.lastSevenDays >= min(streak, 6) + (ledger.todayIsHard ? 1 : 0))
            let weekLoads = (-6...0).flatMap { days[$0] ?? [] }
            #expect(abs(ledger.weekLoad - weekLoads.reduce(0) { $0 + $1.load }) < 1e-6)
            #expect(ledger.weekLoad >= 0)
            #expect(ledger.estimatedSessions == weekLoads.filter(\.isEstimated).count)
            if let usual = ledger.usualPerWeek {
                #expect(usual >= 0 && usual <= 7)
                #expect((usual * 2).rounded() == usual * 2)
            }
            // Usual: the median count of the six 7-day windows before, those starting on or after the first session; four needed.
            let first = days.keys.min() ?? 0
            let counts = (1...6).compactMap { w -> Double? in
                let start = -(7 * w + 6)
                return start >= first ? Double((start...(-7 * w)).filter(hard).count) : nil
            }
            let usual = counts.count >= 4 ? Stats.median(counts) : nil
            #expect(ledger.usualPerWeek == usual)
        }
    }

    /// A hard session yesterday never shortens the streak or lowers the week's count.
    @Test func aHardDayYesterdayExtendsTheStreak() {
        var r = LoadScenarioRandom(2004)
        for _ in 0..<40 {
            let history = randomHistory(&r).filter { $0.startDate < day(-1) || $0.startDate >= day(0) }
            let before = memory(history).hardDays
            let after = memory(history + [LoadScenario.summary(start: day(-1, hour: 18), effort: 8, minutes: 70)]).hardDays
            #expect(after.streak >= before.streak + 1)
            #expect(after.lastSevenDays == before.lastSevenDays + 1)
            let lastReason = after.streakDays.last?.reason
            let effort: HardDayReason? = .effort
            #expect(lastReason == effort)
        }
    }

    // MARK: Advice vs data: the ledger lines

    /// Each line on Today's load card states what the ledger holds, with the same numbers in all languages.
    @Test func ledgerLinesSayWhatTheLedgerHolds() {
        var r = LoadScenarioRandom(2005)
        var seen: [String: Int] = [:]
        for _ in 0..<60 {
            let m = memory(randomHistory(&r, days: r.int(10...60)))
            let ledger = m.hardDays
            let l = L10n.load(.en)
            let lines = m.ledgerLines(language: .en)
            let usualText = ledger.usualPerWeek.map { $0 == $0.rounded() ? "\(Int($0))" : Format.number($0, digits: 1, language: .en) }
            #expect(lines.first == (usualText.map { l.hardDaysWeek(ledger.lastSevenDays) + " · " + l.hardDaysUsual($0) }
                                    ?? l.hardDaysWeek(ledger.lastSevenDays)))
            #expect(lines.contains(l.hardDaysStreak(ledger.streak)) == (ledger.streak >= 2))
            let many = ledger.usualPerWeek.map { Double(ledger.lastSevenDays) >= $0 + 2 } ?? false
            #expect(lines.contains { $0.hasPrefix("More hard days than usual") } == many)
            if many, let usualText { #expect(lines.contains(l.manyHardDaysPlain(ledger.lastSevenDays, usualText))) }
            let none = lines.contains(l.noHardDays)
            #expect(none == (ledger.lastSevenDays == 0 && !m.loads.isEmpty))
            #expect(!(none && many))
            if ledger.streak >= 2 { seen["streak", default: 0] += 1 }
            if many { seen["many", default: 0] += 1 }
            if none { seen["none", default: 0] += 1 }
            if ledger.usualPerWeek != nil { seen["usual", default: 0] += 1 }
            let fresh = lines.last == l.freshnessLow
            seen[fresh ? "fresh" : "tired", default: 0] += 1
            #expect(fresh == (m.fatigue.level == .none && m.fatigue.index < 0.5))
            if !fresh { #expect(lines.last == l.freshnessLine(m.fatigue.percent)) }
            for language in AppLanguage.allCases {
                let other = m.ledgerLines(language: language)
                #expect(other.count == lines.count)
                for (a, b) in zip(lines, other) {
                    #expect(LoadScenario.numbers(a).sorted() == LoadScenario.numbers(b).sorted(), "\(language): \(b) vs \(a)")
                }
            }
        }
        // The sweep reaches every kind of line.
        for key in ["streak", "many", "none", "usual", "fresh", "tired"] { #expect((seen[key] ?? 0) > 0, "no case with \(key)") }
    }

    // MARK: The rest-day rule (R3, LOAD.md 3.6 tiers)

    func readiness(normal: Int, off: Int, unknown: Int) -> Readiness {
        let components = (0..<normal).map { ReadinessComponent(id: "n\($0)", title: "", status: .normal, detail: "") }
            + (0..<off).map { ReadinessComponent(id: "o\($0)", title: "", status: .deviation, detail: "") }
            + (0..<unknown).map { ReadinessComponent(id: "u\($0)", title: "", status: .insufficientData, detail: "") }
        return ReadinessCalculator.readiness(components)
    }

    func fixedMemory(streak: Int, index: Double, legs: Bool, limits: StreakLimits) -> TrainingMemory {
        let streakDays = (0..<streak).map { HardDay(day: day(-streak + $0), reason: $0 % 3 == 1 ? .match : .effort) }
        let ledger = HardDayLedger(streak: streak, streakDays: streakDays, lastSevenDays: min(streak, 7), usualPerWeek: nil,
                                   weekLoad: 0, estimatedSessions: 0, todayIsHard: false)
        let fatigue = FatigueState(at: day(0, hour: 7), internalResidual: legs ? 0 : index * 527, internalReference: 527,
                                   mechanicalResidual: legs ? index * 0.78 : 0, mechanicalReference: 0.78, parameters: .typical,
                                   typicalMatch: true)
        return TrainingMemory(hardDays: ledger, fatigue: fatigue, limits: limits, lastMatch: nil, hardWeekday: nil, loads: [],
                              hasHeartRate: false, hasMatchReference: false)
    }

    /// Every streak, fatigue level and readiness: the call follows the documented tiers, more readiness
    /// signs off or a longer streak never allow a harder day, and the reasons quote the numbers behind them.
    @Test func restDayCallSweep() {
        let limitsSet = [StreakLimits.typical, StreakLimits(light: 3, recovery: 4), StreakLimits(light: 2, recovery: 2)]
        let indexes = [0.4, 0.9, 1.19, 1.2, 2.0]
        for limits in limitsSet {
            for legs in [false, true] {
                for index in indexes {
                    var previousCeiling = Int.max
                    for streak in 0...6 {
                        let memory = fixedMemory(streak: streak, index: index, legs: legs, limits: limits)
                        var previousForSigns = Int.max
                        for off in 0...2 {
                            for normal in 0...3 {
                                for unknown in 0...1 {
                                    check(memory, readiness: readiness(normal: normal, off: off, unknown: unknown), limits: limits,
                                          texts: unknown == 0 && normal == 2 - min(off, 1), languages: off == 0 && normal == 2)
                                }
                            }
                            let ceiling = RestDayCall.decide(memory, readiness: readiness(normal: 2, off: off, unknown: 0))?.ceiling.intensity ?? 9
                            #expect(ceiling <= previousForSigns, "a sign off allowed a harder day")
                            previousForSigns = ceiling
                        }
                        let ceiling = RestDayCall.decide(memory, readiness: readiness(normal: 1, off: 1, unknown: 0))?.ceiling.intensity ?? 9
                        #expect(ceiling <= previousCeiling, "streak \(streak) allowed a harder day")
                        previousCeiling = ceiling
                    }
                }
            }
        }
    }

    func check(_ memory: TrainingMemory, readiness: Readiness, limits: StreakLimits, texts: Bool, languages: Bool) {
        let streak = memory.hardDays.streak
        let streakLevel: FatigueLevel = streak >= limits.recovery ? .recovery : streak >= limits.light ? .light : .none
        let level = max(streakLevel, memory.fatigue.level)
        let call = RestDayCall.decide(memory, readiness: readiness)
        guard let call else {
            #expect(level == .none)
            return
        }
        #expect(call.level == level)
        let known = readiness.components.filter { $0.status != .insufficientData }
        let off = known.filter { $0.status == .deviation }.count
        let coping = level == .recovery && off == 0 && known.count >= 2
        let signOff = level == .light && off >= 1
        #expect(call.ceiling == (coping ? .light : signOff ? .recovery : level == .recovery ? .recovery : .light))
        #expect(call.adjustment == (coping ? .coping : signOff ? .signOff : nil))
        if off > 0 { #expect(call.ceiling == .recovery) }
        guard texts else { return }

        let l = L10n.load(.en)
        let lines = call.reasons(memory, calendar: calendar, language: .en)
        #expect(lines.count == (call.adjustment == nil ? 1 : 2))
        let first = lines.first ?? ""
        #expect(first.hasPrefix("Rest day due") == (level == .recovery))
        #expect(first.hasSuffix("keep today light.") == (level == .light))
        switch call.source {
        case .streak:
            #expect(streakLevel >= memory.fatigue.level)
            #expect(first.contains("\(streak) hard day"))
            let days = first.split(separator: "(").last?.split(separator: ")").first.map(String.init) ?? ""
            #expect(days.split(separator: ",").count == streak, "\(first)")
        case .fatigue:
            #expect(memory.fatigue.level > streakLevel)
            #expect(LoadScenario.numbers(first) == ["\(memory.fatigue.percent)"])
            #expect(first.contains("legs") == memory.fatigue.isMechanical)
        }
        if call.adjustment == .coping { #expect(lines.last == l.reasonCoping) }
        if call.adjustment == .signOff { #expect(lines.last == l.reasonSignOff) }
        if languages {
            LoadScenario.sameNumbers({ call.reasons(memory, calendar: calendar, language: $0).joined(separator: " | ") }, "rest-day reasons")
        }
    }

    // MARK: The day advice with memory

    /// Random histories, readiness and matches: the suggestion never goes above the rest-day ceiling, a red
    /// morning never gets more than a light day, an ill one is a recovery day, and no rest-day sentence ever
    /// comes with a moderate or main day.
    @Test func dayAdviceRespectsTheRestDayCeiling() {
        var r = LoadScenarioRandom(2006)
        let tueThu = WeeklySchedule(sessions: [TeamSession(weekday: 3, startMinutes: 18 * 60), TeamSession(weekday: 5, startMinutes: 18 * 60)])
        let restWords = ["Rest day due", "keep today light", "Your legs still carry"]
        var calls = 0, lowered = 0
        for _ in 0..<150 {
            let m = memory(randomHistory(&r, days: 20))
            let level = r.int(0...4)
            var signs = switch level {
            case 0: readiness(normal: 3, off: 0, unknown: 0)
            case 1: readiness(normal: 2, off: 1, unknown: 0)
            case 2: readiness(normal: 1, off: 2, unknown: 0)
            default: readiness(normal: 0, off: 0, unknown: 3)
            }
            if level == 4 { signs.ill = true }
            let last: Date? = r.chance(0.5) ? day(-r.int(1...6), hour: 15) : nil
            let next: Date? = r.chance(0.5) ? day(r.int(1...6), hour: 15) : nil
            var context = DayContext(today: now, lastMatch: last, nextMatch: next, readiness: signs, lastNightHours: r.double(5...9),
                                     load: ReadinessCalculator.loadTrend([], now: now))
            if r.chance(0.5) {
                context.schedule = tueThu
                context.teamSession = tueThu.sessions(on: now, calendar: calendar).first
            }
            let advice = DayPlanner.advise(context.with(memory: m), calendar: calendar, language: .en)
            if signs.ill {
                #expect(advice.type == .recovery)
                continue
            }
            if let call = RestDayCall.decide(m, readiness: signs) {
                calls += 1
                #expect(advice.type.intensity <= call.ceiling.intensity, "\(advice.type) above the \(call.ceiling) ceiling")
            }
            if signs.level == .red { #expect(advice.type.intensity <= TrainingType.light.intensity) }
            let restSentence = advice.reasons.contains { reason in restWords.contains { reason.contains($0) } }
            if restSentence {
                lowered += 1
                #expect(advice.type.intensity <= TrainingType.light.intensity, "\(advice.reasons)")
            }
        }
        #expect(calls > 20)
        #expect(lowered > 10)
    }

    // MARK: Daylight saving time in Europe/Prague

    @Test func streakAcrossDaylightSavingDays() throws {
        let prague = LoadScenario.calendar("Europe/Prague")
        func local(_ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
            prague.date(from: DateComponents(year: 2026, month: m, day: d, hour: h, minute: min))!
        }
        // Saturday, the DST Sunday (an early session just after midnight and a late one), Monday; read Tuesday.
        for (month, saturday) in [(3, 28), (10, 24)] {
            let sessions = [
                LoadScenario.summary(start: local(month, saturday, 18), effort: 7, minutes: 75),
                LoadScenario.summary(start: local(month, saturday + 1, 0, 30), effort: 3, minutes: 30),
                LoadScenario.summary(start: local(month, saturday + 1, 22, 30), effort: 7, minutes: 60),
                LoadScenario.summary(start: local(month, saturday + 2, 18), effort: 7, minutes: 75),
            ]
            let m = TrainingMemory.build(sessions: sessions, calibration: calibration, now: local(month, saturday + 3, 9), calendar: prague)
            #expect(m.hardDays.streak == 3)
            #expect(m.hardDays.lastSevenDays == 3)
            #expect(LoadText.days(m.hardDays.streakDays, calendar: prague, language: .en) == "Sat, Sun, Mon")
            let sunday = m.loads.filter { prague.isDate($0.start, inSameDayAs: local(month, saturday + 1, 12)) }
            #expect(sunday.count == 2)
            #expect(abs(m.hardDays.weekLoad - (525 + 90 + 420 + 525)) < 1e-6)
        }
    }

    // MARK: The usual hard weekday

    @Test func hardWeekdayIsClearlyTheHardest() {
        var r = LoadScenarioRandom(2007)
        for _ in 0..<80 {
            let loads = randomHistory(&r, days: 42).map(calibration.load).filter { $0.kind == .training }
            guard let weekday = TrainingMemory.hardWeekday(loads, calendar: calendar) else { continue }
            let medians = Dictionary(grouping: loads) { calendar.component(.weekday, from: $0.start) }
                .filter { $0.value.count >= 2 }
                .compactMapValues { Stats.median($0.map(\.load)) }
            let best = medians[weekday] ?? 0
            #expect(medians.count >= 2)
            #expect(medians.filter { $0.key != weekday }.values.allSatisfy { best >= $0 * 1.1 })
        }
    }
}
