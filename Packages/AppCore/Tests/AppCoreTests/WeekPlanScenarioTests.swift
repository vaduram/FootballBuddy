@testable import AppCore
import Foundation
import Testing

/// ActivitySuggester (the week plan's extras) over seeded weeks: match layouts, team schedules of 0–3
/// sessions, today's readiness, sleep, load, the rest-day call, plans and logged extras. Every suggestion
/// must respect the match-day windows, today's state and the weekly caps, and every note and reason must
/// match the day it is on.
struct WeekPlanScenarioTests {
    static let calendar = AdviceWorld.calendar
    static let now = AdviceWorld.now
    static let weekCalendar = Trends.weekCalendar(timeZone: calendar.timeZone)

    struct Week: CustomStringConvertible {
        var matchOffsets: [Int]
        var teamWeekdays: [Int]
        var readiness: ReadinessLevel
        var night: Double?
        var loadHigh: Bool
        var restDay: TrainingType?
        var plan: PlanWeekTarget?
        var planName: String
        var log: [(offset: Int, kind: ActivityKind, done: Bool)]
        var available: Set<ActivityKind>

        var description: String {
            "matches \(matchOffsets) team \(teamWeekdays) \(readiness) night \(night.map { String($0) } ?? "-") load \(loadHigh ? "high" : "ok") "
                + "rest \(restDay.map { "\($0)" } ?? "-") plan \(planName) log \(log.map { "\($0.offset)\($0.kind.rawValue.prefix(4))\($0.done ? "+" : "-")" }) "
                + "available \(available.count)"
        }
    }

    static func context(_ w: Week) -> ActivityPlanContext {
        let past = w.matchOffsets.filter { $0 < 0 }.map { AdviceWorld.day($0, hour: 15) }
        let fixtures = w.matchOffsets.filter { $0 >= 0 }.map { AppCore.Fixture(kickoff: AdviceWorld.day($0, hour: 15), opponent: "FK Test", isHome: true) }
        let schedule = WeeklySchedule(sessions: w.teamWeekdays.map { TeamSession(weekday: $0, startMinutes: 18 * 60) })
        let log = w.log.map { ActivityLogEntry(day: AdviceWorld.day($0.offset), kind: $0.kind, done: $0.done) }
        var c = ActivityPlanContext(today: now, schedule: schedule, fixtures: fixtures, recordedMatches: past, manualNextMatch: nil,
                                    available: w.available, readiness: w.readiness, lastNightHours: w.night, loadWellAbove: w.loadHigh,
                                    log: log, plan: w.plan)
        c.restDay = w.restDay
        return c
    }

    static func plan(_ w: Week, language: AppLanguage = .en) -> [PlannedDay] {
        ActivitySuggester.week(context(w), calendar: calendar, language: language)
    }

    static func randomPlan(_ rng: inout AdviceRNG, team: Int) -> (PlanWeekTarget?, String) {
        switch rng.int(0...5) {
        case 0, 1: return (nil, "none")
        case 2:
            let kind = rng.pick(TrainingPlanKind.allCases)
            let total = kind.defaultWeeks.map { _ in rng.int(2...6) }
            let index = rng.int(0...((total ?? 4) - 1))
            return (TrainingPlanner.week(kind, index: index, of: total, teamPerWeek: team).target, "\(kind) \(index + 1)/\(total.map(String.init) ?? "-")")
        case 3:
            let step = rng.pick([TrainingAdjustment.Cause.orangeToday, .redToday, .redTwoMornings, .offMornings(3)])
            let adjustment = TrainingAdjustment(step: step.step, causes: [step], addBack: false)
            return (adjustment.apply(PlanWeekTarget.unplanned(teamPerWeek: team)), "unplanned eased \(step)")
        case 4:
            return (MatchTaper.ease(PlanWeekTarget.unplanned(teamPerWeek: team)), "taper")
        default:
            let addBack = TrainingAdjustment(step: .none, causes: [], addBack: true)
            return (addBack.apply(PlanWeekTarget.unplanned(teamPerWeek: team)), "add back")
        }
    }

    static let weeks: [Week] = {
        var rng = AdviceRNG(seed: 0x77EE_C0DE)
        let layouts: [[Int]] = [[], [0], [1], [2], [3], [4], [5], [6], [-1], [-2], [-3], [-1, 3], [-2, 2], [-1, 5], [1, 4], [2, 6],
                                [-3, 4], [0, 3], [-1, 1], [3, 6]]
        let schedules: [[Int]] = [[], [5], [3, 5], [2, 4, 6], [4], [4, 7], [1, 2, 3]]
        var out: [Week] = []
        for layout in layouts {
            for _ in 0..<7 {
                let team = rng.pick(schedules)
                let (plan, name) = randomPlan(&rng, team: team.count)
                var log: [(Int, ActivityKind, Bool)] = []
                for _ in 0..<rng.int(0...3) { log.append((rng.int(-2...1), rng.pick(ActivityKind.allCases), rng.int(0...3) > 0)) }
                let available: Set<ActivityKind> = rng.int(0...3) == 0
                    ? Set(ActivityKind.allCases.filter { _ in rng.bool() }) : Set(ActivityKind.allCases)
                out.append(Week(matchOffsets: layout, teamWeekdays: team, readiness: rng.pick([.green, .green, .orange, .red, .unknown]),
                                night: rng.pick([nil, 7.5, 5.0]), loadHigh: rng.int(0...4) == 0,
                                restDay: rng.pick([nil, nil, nil, .light, .recovery]), plan: plan, planName: name, log: log, available: available))
            }
        }
        return out
    }()

    static let planned: [(week: Week, days: [PlannedDay])] = weeks.map { ($0, plan($0)) }

    static func days(_ from: Date, _ to: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day!
    }

    /// Days to the next match and since the last one, the same way the suggester counts them.
    static func offsets(_ w: Week, day i: Int) -> (to: Int?, since: Int?) {
        let next = w.matchOffsets.filter { $0 >= i }.min()
        let last = w.matchOffsets.filter { $0 < i }.max()
        return (next.map { $0 - i }, last.map { i - $0 })
    }

    static let hardKinds: Set<ActivityKind> = [.gymStrength, .intervals]
    static let conditioningKinds: Set<ActivityKind> = [.intervals, .easyRun, .cycling, .swimming]

    // MARK: Safety

    @Test func everySuggestionFitsItsDay() {
        let s = L10n.schedule(.en)
        var failures: [String] = []
        var checkedSuggestions = 0
        func fail(_ w: Week, _ i: Int, _ message: String) {
            if failures.count < 12 { failures.append("day \(i): \(message) — \(w)") }
        }
        for (w, days) in Self.planned {
            #expect(days.count == 7)
            let teamPerWeek = w.plan?.teamPaused == true ? 0 : w.teamWeekdays.count
            for (i, day) in days.enumerated() {
                let (to, since) = Self.offsets(w, day: i)
                let isMatch = to == 0
                if day.isMatchDay != isMatch { fail(w, i, "match day flag") }
                if isMatch && !day.teamSessions.isEmpty { fail(w, i, "team session kept on a match day") }
                for suggestion in day.suggestions {
                    checkedSuggestions += 1
                    let kind = suggestion.kind
                    if suggestion.minutes <= 0 { fail(w, i, "\(kind) with \(suggestion.minutes) min") }
                    if isMatch { fail(w, i, "\(kind) on a match day") }
                    if to == 1 && (kind != .mobility || suggestion.minutes > 15 || !day.teamSessions.isEmpty) {
                        fail(w, i, "\(kind) \(suggestion.minutes) min the day before a match")
                    }
                    if Self.hardKinds.contains(kind) && ((to ?? 99) < 3 || (since ?? 99) < 3) { fail(w, i, "\(kind) within 2 days of a match") }
                    if kind == .intervals && !day.teamSessions.isEmpty { fail(w, i, "intervals on a team day") }
                    if kind == .intervals && !(w.plan?.intervals ?? (teamPerWeek <= 1)) { fail(w, i, "intervals not allowed this week") }
                    if Self.conditioningKinds.contains(kind) {
                        let recoveryMove = since == 1 && suggestion.reason == s.reasonRecovery && suggestion.minutes <= 25 && kind != .intervals
                        if !recoveryMove && (!day.teamSessions.isEmpty || (to ?? 99) < 2 || (since ?? 99) < 3) {
                            fail(w, i, "\(kind) too close to a match or on a team day")
                        }
                    }
                    if kind == .gymUpperCore && ((to ?? 99) < 2 || since == 2 || !day.teamSessions.isEmpty) { fail(w, i, "upper body on a wrong day") }
                    // On a red morning or a rest day, "mobility at most" is the cap, also on a team day.
                    let todayCap = i == 0 && (w.readiness == .red || w.restDay == .recovery) && kind == .mobility
                    if since == 2 && !day.teamSessions.isEmpty && !todayCap { fail(w, i, "\(kind) on a team day two days after a match") }
                    if !w.available.contains(kind) { fail(w, i, "\(kind) not available to the player") }
                    // Today's state, and tomorrow's for the rest-day call.
                    if i == 0 && w.readiness == .red && kind != .mobility { fail(w, i, "\(kind) on a red morning") }
                    if i == 0 && w.restDay == .recovery && kind != .mobility { fail(w, i, "\(kind) on a rest day") }
                    if i <= 1 && w.restDay != nil && Self.hardKinds.contains(kind) { fail(w, i, "\(kind) while the hard days settle") }
                    let shortNight = ReadinessCalculator.isShortNight(w.night ?? 8)
                    if i == 0 && (w.readiness == .orange || shortNight) && [.gymStrength, .intervals, .easyRun, .gymUpperCore].contains(kind) {
                        fail(w, i, "\(kind) on an orange morning or after a short night")
                    }
                    if w.loadHigh && Self.hardKinds.contains(kind) { fail(w, i, "\(kind) with the load well above usual") }
                    if i == 0 && (w.readiness == .red || w.restDay == .recovery) && suggestion.minutes > 15 { fail(w, i, "long mobility on a red day") }
                }
                if day.suggestions.count > 1 { fail(w, i, "\(day.suggestions.count) suggestions on one day") }
            }
            #expect(days.flatMap(\.suggestions).filter { $0.kind == .intervals }.count <= 1)
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedSuggestions > 406, "the loops reached their check only \(checkedSuggestions) times")
    }

    /// Done extras and suggestions together stay within each calendar week's caps (the optional easy
    /// movement the day after a match is outside them), and strength days are at least two days apart.
    @Test func weeklyCapsAndStrengthSpacingHold() {
        let s = L10n.schedule(.en)
        var failures: [String] = []
        var checkedWeeks = 0
        for (w, days) in Self.planned {
            checkedWeeks += 1
            let context = Self.context(w)
            let team = w.plan?.teamPaused == true ? 0 : w.teamWeekdays.count
            let caps = w.plan ?? PlanWeekTarget.unplanned(teamPerWeek: team)
            var perWeek: [Date: [ActivitySlot: Int]] = [:]
            for entry in context.log where entry.done {
                let key = Self.weekCalendar.dateInterval(of: .weekOfYear, for: entry.day)!.start
                perWeek[key, default: [:]][entry.kind.slot, default: 0] += 1
            }
            for day in days {
                for suggestion in day.suggestions where suggestion.reason != s.reasonRecovery {
                    let key = Self.weekCalendar.dateInterval(of: .weekOfYear, for: day.day)!.start
                    perWeek[key, default: [:]][suggestion.kind.slot, default: 0] += 1
                }
            }
            let suggestedSlots = Set(days.flatMap(\.suggestions).filter { $0.reason != s.reasonRecovery }.map(\.kind.slot))
            // Two team sessions and a strength block under way (a session logged in the last six weeks): two a week, as the
            // library's cap (`StrengthBlock`).
            func cap(_ slot: ActivitySlot, week: Date) -> Int {
                if slot == .strength, w.plan == nil, team == 2,
                   StrengthBlock.isActive(log: context.log, on: week.addingTimeInterval(7 * 86_400), calendar: Self.calendar, startedOnly: true) { return 2 }
                return caps.count(slot)
            }
            for (week, slots) in perWeek {
                for slot in suggestedSlots where (slots[slot] ?? 0) > cap(slot, week: week) {
                    // Done entries alone may already exceed the cap; a suggestion on top of them must not.
                    let suggested = days.filter { Self.weekCalendar.dateInterval(of: .weekOfYear, for: $0.day)!.start == week }
                        .flatMap(\.suggestions).filter { $0.kind.slot == slot && $0.reason != s.reasonRecovery }
                    if !suggested.isEmpty && failures.count < 12 {
                        failures.append("\(slot) \(slots[slot] ?? 0) > cap \(cap(slot, week: week)) — \(w)")
                    }
                }
            }
            let strength = (context.log.filter { $0.done && $0.kind == .gymStrength }.map(\.day)
                + days.flatMap(\.suggestions).filter { $0.kind == .gymStrength }.map(\.day)).map { Self.calendar.startOfDay(for: $0) }
            for (a, b) in zip(strength.sorted(), strength.sorted().dropFirst()) where Self.days(a, b) < 2 {
                if days.flatMap(\.suggestions).contains(where: { $0.kind == .gymStrength && ($0.day == b || $0.day == a) }) && failures.count < 12 {
                    failures.append("strength \(Self.days(a, b)) days apart — \(w)")
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedWeeks > 112, "the loops reached their check only \(checkedWeeks) times")
    }

    /// A worse morning never puts something harder on today: green, orange, red; no rest call, light, recovery.
    @Test func worseMorningsNeverAddHarderWorkToday() {
        func hardness(_ kind: ActivityKind) -> Int {
            switch kind {
            case .gymStrength, .intervals: 2
            case .mobility: 0
            default: 1
            }
        }
        var failures: [String] = []
        var checkedWeeks = 0
        for (w, _) in Self.planned.enumerated().filter({ $0.offset % 11 == 0 }).map(\.element) {
            var base = w
            base.readiness = .green
            base.restDay = nil
            base.night = 7.5
            var variants: [Week] = []
            for level in [ReadinessLevel.green, .orange, .red] {
                checkedWeeks += 1
                var v = base
                v.readiness = level
                variants.append(v)
            }
            let byReadiness = variants.map { (Self.plan($0).first?.suggestions ?? []).map { hardness($0.kind) }.max() ?? 0 }
            var restVariants: [Week] = []
            for rest in [nil, TrainingType.light, .recovery] {
                var v = base
                v.restDay = rest
                restVariants.append(v)
            }
            let byRest = restVariants.map { (Self.plan($0).first?.suggestions ?? []).map { hardness($0.kind) }.max() ?? 0 }
            for series in [byReadiness, byRest] where zip(series, series.dropFirst()).contains(where: { $1 > $0 }) && failures.count < 12 {
                failures.append("\(series) — \(base)")
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedWeeks > 31, "the loops reached their check only \(checkedWeeks) times")
    }

    // MARK: Advice matches the data

    @Test func notesAndReasonsMatchTheDay() {
        let s = L10n.schedule(.en), l = L10n.load(.en), plans = L10n.plans(.en)
        var failures: [String] = []
        var checkedSuggestions = 0
        func fail(_ w: Week, _ i: Int, _ message: String) {
            if failures.count < 12 { failures.append("day \(i): \(message) — \(w)") }
        }
        for (w, days) in Self.planned {
            let teamPerWeek = w.plan?.teamPaused == true ? 0 : w.teamWeekdays.count
            for (i, day) in days.enumerated() {
                let (to, since) = Self.offsets(w, day: i)
                let expectedCode: String? = to == 0 ? "MD"
                    : since.flatMap { $0 <= 2 && $0 < (to ?? 99) ? "MD+\($0)" : nil } ?? to.flatMap { $0 <= 5 ? "MD-\($0)" : nil }
                if day.matchDayCode != expectedCode { fail(w, i, "code \(day.matchDayCode ?? "-") instead of \(expectedCode ?? "-")") }
                if day.isMatchDay && !(day.matchLabel ?? "").contains("FK Test") { fail(w, i, "match without its opponent") }

                if let note = day.note {
                    if note == s.noteMatchDay {
                        if to != 0 { fail(w, i, "'match day' note") }
                    } else if note == s.reasonTodayRed {
                        if i != 0 || w.readiness != .red { fail(w, i, "'today red' note") }
                    } else if note == s.reasonTodayOrange {
                        if i != 0 || w.readiness != .orange { fail(w, i, "'today orange' note") }
                    } else if note == s.reasonShortNight {
                        if i != 0 || !ReadinessCalculator.isShortNight(w.night ?? 8) { fail(w, i, "'short night' note") }
                    } else if note == s.noteLightAfterMatch {
                        if since != 2 || !day.teamSessions.isEmpty { fail(w, i, "'light session after the match' note") }
                    } else if note == s.reasonLoadHigh {
                        if !w.loadHigh { fail(w, i, "'load high' note") }
                    } else if note == l.extrasRestDay {
                        if i != 0 || w.restDay != .recovery { fail(w, i, "'rest day' note") }
                    } else if note == l.extrasNoHard {
                        if i != 0 || w.restDay != .light { fail(w, i, "'no hard' note") }
                    } else if note != s.noteRest {
                        fail(w, i, "unknown note \(note)")
                    }
                }
                if !day.suggestions.isEmpty && day.note != nil { fail(w, i, "a note next to a suggestion") }
                if day.isMatchDay && day.note != s.noteMatchDay { fail(w, i, "match day without its note") }

                for suggestion in day.suggestions {
                    checkedSuggestions += 1
                    let reason = suggestion.reason
                    if reason == s.reasonStrengthNoMatch && [3, 4].contains(to ?? 0) { fail(w, i, "'no match soon' \(to ?? -1) days before one") }
                    if suggestion.kind == .gymStrength, [3, 4].contains(to ?? 0), reason != s.reasonStrengthSlot(to ?? 0) {
                        fail(w, i, "strength reason quotes another day count")
                    }
                    if suggestion.kind == .gymStrength && (suggestion.timing != nil) == day.teamSessions.isEmpty {
                        fail(w, i, "strength timing line does not match the team day")
                    }
                    if reason == s.reasonRecovery && since != 1 { fail(w, i, "'day after the match' reason") }
                    if reason == s.reasonMobilityDayBefore && to != 1 { fail(w, i, "'day before the match' reason") }
                    if reason == s.reasonTodayRed && (i != 0 || w.readiness != .red) { fail(w, i, "'today red' reason") }
                    if reason == l.extrasRestDay && (i != 0 || w.restDay != .recovery) { fail(w, i, "'rest day' reason") }
                    if reason == s.reasonIntervals && (w.plan != nil || teamPerWeek > 1) {
                        fail(w, i, "'at most one team session a week' with \(teamPerWeek) team sessions")
                    }
                    if reason == plans.reasonIntervals && w.plan == nil { fail(w, i, "'your plan has intervals' without a plan") }
                    if reason == s.reasonMobilityFree && (!day.teamSessions.isEmpty || since == 2) { fail(w, i, "'a free day' on a team day") }
                    // The optional easy movement the day after a match keeps its 20–25 minutes; the rest follows the plan's scale.
                    if reason == s.reasonRecovery {
                        if suggestion.minutes != (suggestion.kind == .mobility ? 20 : 25) { fail(w, i, "day-after movement \(suggestion.minutes) min") }
                    } else {
                        let base = [s.reasonMobilityDayBefore, s.reasonTodayRed, l.extrasRestDay].contains(reason) ? 15 : suggestion.kind.defaultMinutes
                        let expected = w.plan?.scaled(base) ?? base
                        if suggestion.minutes != expected { fail(w, i, "\(suggestion.minutes) min instead of \(expected)") }
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedSuggestions > 406, "the loops reached their check only \(checkedSuggestions) times")
    }

    /// Intervals come back for a player with no team training as well as with one; the reason must not claim a
    /// team session the player does not have (it said "With one team session a week" for none).
    @Test func intervalReasonFitsAWeekWithoutTeamTraining() throws {
        let week = Week(matchOffsets: [], teamWeekdays: [], readiness: .green, night: 8, loadHigh: false, restDay: nil, plan: nil,
                        planName: "none", log: [], available: [.intervals])
        let suggestion = try #require(Self.plan(week).flatMap(\.suggestions).first { $0.kind == .intervals })
        #expect(suggestion.reason == L10n.schedule(.en).reasonIntervals)
        #expect(suggestion.reason.contains("at most one team session"))
    }

    /// The same week in all six languages: the same suggestions and notes, quoting the same numbers.
    @Test func allLanguagesPlanTheSameWeek() {
        var failures: [String] = []
        var comparedDays = 0
        for (w, english) in Self.planned.enumerated().filter({ $0.offset % 14 == 0 }).map(\.element) {
            for language in AppLanguage.allCases where language != .en {
                let other = Self.plan(w, language: language)
                for (a, b) in zip(english, other) {
                    comparedDays += 1
                    let kindsA = a.suggestions.map { "\($0.kind)\($0.minutes)" }, kindsB = b.suggestions.map { "\($0.kind)\($0.minutes)" }
                    if kindsA != kindsB || (a.note == nil) != (b.note == nil) || a.matchDayCode != b.matchDayCode {
                        failures.append("\(language) day \(a.day): \(kindsB) vs \(kindsA)")
                        continue
                    }
                    let textA = (a.suggestions.map(\.reason) + [a.note ?? ""]).joined(separator: " ")
                    let textB = (b.suggestions.map(\.reason) + [b.note ?? ""]).joined(separator: " ")
                    if AdviceWorld.numbers(textA).sorted() != AdviceWorld.numbers(textB).sorted() && failures.count < 12 {
                        failures.append("\(language): '\(textB)' vs '\(textA)'")
                    }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(comparedDays > 280, "the loops reached their check only \(comparedDays) times")
    }
}
