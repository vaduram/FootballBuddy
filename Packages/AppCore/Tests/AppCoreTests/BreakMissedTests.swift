@testable import AppCore
import Foundation
import Testing

/// A missed day of the break plan moves the plan on at once and the reminders say so (BreakMissed.swift). Wednesday
/// 2 December 2026, 10:00 UTC (`AdviceWorld`); the week of Monday 30 November is the first block week: Monday and
/// Wednesday intense, Friday strength, Saturday easy.
struct BreakMissedTests {
    let calendar = AdviceWorld.calendar
    let now = AdviceWorld.now

    func day(_ offset: Int, hour: Int = 0) -> Date { AdviceWorld.day(offset, hour: hour) }

    var setup: BreakPlanSetup {
        var setup = BreakPlanSetup()
        setup.lastMatch = day(-24, hour: 15)
        setup.teamStart = day(40, hour: 18)
        setup.firstMatch = day(102, hour: 15)
        setup.daysPerWeek = 4
        setup.weekdays = [2, 4, 6, 7]
        setup.places = Set(BreakPlace.allCases)
        return setup
    }

    var plan: TrainingPlan { BreakPlanner.plan(setup, today: day(-23), calendar: calendar) }
    var monday: Date { day(-2) }

    /// The week's days as the plan lays them out, before anything is adapted.
    var base: [BreakDay] {
        BreakPlanner.timeline(plan, setup: setup, calendar: calendar).first { $0.start == monday }!.days
    }

    func entry(_ offset: Int, _ session: BreakSession) -> ActivityLogEntry {
        let id = session.workout!
        return ActivityLogEntry(day: day(offset, hour: 12), kind: id.workout.logKind, done: true, workout: id, minutes: 30)
    }

    func adapt(_ days: [BreakDay]? = nil, log: [ActivityLogEntry] = [], matches: [Date] = [], today: Date? = nil,
               eligibleFrom: Date? = nil) -> [BreakDay] {
        BreakMissed.adapt(days ?? base, weekStart: monday, today: today ?? day(0, hour: 12), eligibleFrom: eligibleFrom ?? day(-23),
                          log: log, matchDays: matches, focus: nil, calendar: calendar)
    }

    func sessions(_ days: [BreakDay], _ weekday: Int) -> [BreakSession] { days.first { $0.weekday == weekday }?.sessions ?? [] }

    @Test func theWeekIsWhatTheTestsAssume() {
        let layout = base.map { ($0.weekday, $0.sessions.map(\.slot)) }
        #expect(layout.map(\.0) == [2, 4, 6, 7])
        #expect(layout.map(\.1) == [[.intense], [.intense], [.strength], [.easy]])
    }

    @Test func aDayThatPassedWithNothingLoggedIsMissedAndMovesOn() {
        let days = adapt()
        let monday = sessions(days, 2)
        #expect(monday.count == 1 && monday[0].missed && monday[0].movedFrom == nil)
        // Wednesday and Friday are hard days: the nearest day without a hard one beside it is Sunday.
        let moved = days.flatMap { day in day.sessions.filter { $0.movedFrom == 2 }.map { (day.weekday, $0) } }
        #expect(moved.count == 1)
        #expect(moved[0].0 == 1)
        #expect(moved[0].1.slot == .intense && !moved[0].1.missed && !moved[0].1.dropped)
    }

    @Test func aLoggedSessionIsNotMissed() {
        let days = adapt(log: [entry(-2, base[0].sessions[0])])
        #expect(days == base)
    }

    @Test func aBrokenOffUnratedAttemptLeavesTheDayMissedARatedPartDoesNot() {
        var part = entry(-2, base[0].sessions[0])
        part.fromWatch = true
        part.partial = true
        #expect(sessions(adapt(log: [part]), 2)[0].missed)
        part.effort = 6
        #expect(adapt(log: [part]) == base)
    }

    @Test func aSessionDoneLateOnALaterDayCountsAsDone() {
        let logged = entry(-1, base[0].sessions[0])
        #expect(adapt(log: [logged]) == base)
    }

    @Test func todaysOwnSessionIsNotMissedBeforeTheDayIsOver() {
        let days = adapt(log: [entry(-2, base[0].sessions[0])], today: day(0, hour: 23))
        let wednesday = sessions(days, 4)
        #expect(wednesday.count == 1 && !wednesday[0].missed)
        #expect(days == base)
    }

    @Test func aSessionOfTheOneDayLoggedOnlyCountsOnce() {
        // Two missed sessions of one kind and one entry: one is made up, one is missed.
        let one = base[0].sessions[0]
        let log = [entry(-1, one)]
        let days = adapt(log: log, today: day(3, hour: 12))
        #expect(sessions(days, 2)[0].missed == false)
        #expect(sessions(days, 4)[0].missed)
    }

    @Test func daysBeforeThePlanWasMadeAreNeverMissed() {
        let days = adapt(eligibleFrom: day(0))
        #expect(sessions(days, 2)[0].missed == false)
        let all = days.flatMap(\.sessions)
        #expect(!all.contains { $0.missed || $0.movedFrom != nil })
    }

    @Test func aSavedPlanWithoutACreationDayIsNotJudgedInItsFirstWeek() {
        var old = plan
        #expect(old.created != nil)
        old.created = nil
        #expect(BreakMissed.eligibleFrom(old, weekIndex: 0) == Date.distantFuture)
        #expect(BreakMissed.eligibleFrom(old, weekIndex: 1) == nil)
        #expect(BreakMissed.eligibleFrom(plan, weekIndex: 0) == plan.created)
    }

    @Test func theSnapshotShowsTheMissedDayAndTheMove() {
        let snapshot = TrainingPlanner.snapshot(plan, today: day(0, hour: 12), teamPerWeek: 3, readiness: .green, loadWellAbove: false,
                                                log: [], calendar: calendar, language: .en)
        let all = snapshot.target.layout?.flatMap(\.sessions) ?? []
        #expect(all.contains { $0.missed })
        #expect(all.contains { $0.movedFrom == 2 })
    }

    @Test func aMovedHardSessionNeverSitsNextToAnotherHardOne() {
        for missed in 0..<2 {
            let log = missed == 1 ? [entry(-2, base[0].sessions[0])] : []
            let days = adapt(log: log, today: day(3, hour: 12))
            var hard = Set<Int>()
            for d in days {
                for s in d.sessions where s.isOpenPlan && s.slot.isHard { hard.insert(calendar.component(.weekday, from: monday) == d.weekday ? 0 : (BreakPlanner.mondayFirst(d.weekday))) }
            }
            // Only the moved copy was placed; the plan's own days were hard-spaced already.
            for d in days {
                for s in d.sessions where s.movedFrom != nil && s.slot.isHard {
                    let me = BreakPlanner.mondayFirst(d.weekday)
                    let neighbours = days.filter { abs(BreakPlanner.mondayFirst($0.weekday) - me) == 1 }
                    #expect(!neighbours.contains { $0.sessions.contains { $0.isOpenPlan && $0.slot.isHard } })
                }
            }
        }
    }

    @Test func aMatchOnTheCalendarKeepsItsDays() {
        // A match on Sunday: nothing on that day, nothing hard the day before; the move has no room and is dropped.
        let sunday = day(4)
        let days = adapt(matches: [sunday])
        let all = days.flatMap { d in d.sessions.map { (d.weekday, $0) } }
        #expect(all.allSatisfy { $0.1.movedFrom == nil || $0.0 != 1 })
        let first = sessions(days, 2)[0]
        #expect(first.missed && first.dropped)
    }

    @Test func withoutRoomTheLowestRankedSessionGoesFirst() {
        func session(_ slot: BreakSlot) -> BreakSession {
            BreakSession(slot: slot, workout: BreakPlanner.candidates(slot, focus: nil, phase: .block, minutes: 30).first, minutes: 30)
        }
        // Monday's intense session is missed; Tuesday (today) and Wednesday are full, and matches on Friday and Sunday leave
        // only Tuesday three days from a match, which hard work needs.
        let week: [BreakDay] = [
            BreakDay(weekday: 2, sessions: [session(.intense)]),
            BreakDay(weekday: 3, sessions: [session(.easy), session(.mobility)]),
            BreakDay(weekday: 4, sessions: [session(.easy), session(.upperCore)])
        ]
        let days = BreakMissed.adapt(week, weekStart: monday, today: day(-1, hour: 12), eligibleFrom: day(-23), log: [],
                                     matchDays: [day(2), day(4)], focus: nil, calendar: calendar)
        // Mobility ranks lowest, so Tuesday's mobility goes and the missed session takes its place, today.
        let tuesday = sessions(days, 3)
        #expect(tuesday.contains { $0.slot == .mobility && $0.dropped })
        #expect(tuesday.contains { $0.slot == .intense && $0.movedFrom == 2 && !$0.dropped })
        #expect(sessions(days, 4).allSatisfy { !$0.dropped })
        #expect(BreakMissed.rank(.intense, focus: .strength) < BreakMissed.rank(.strength, focus: .strength))
        #expect(BreakMissed.rank(.upperCore, focus: nil) < BreakMissed.rank(.easy, focus: nil))
        #expect(BreakMissed.rank(.ball, focus: nil) < BreakMissed.rank(.mobility, focus: nil))
    }

    // MARK: Reminders

    func reminders(log: [ActivityLogEntry] = [], at time: Date? = nil, language: AppLanguage = .en) -> [MissedDayReminder] {
        BreakMissed.reminders(weeks: [(start: monday, days: base, scale: 1)], now: time ?? day(0, hour: 10), eligibleFrom: day(-23),
                              log: log, matchDays: [], focus: nil, calendar: calendar, language: language)
    }

    @Test func eachPlannedDayGetsAnEveningReminderAndTheMorningAfter() {
        let items = reminders()
        let evenings = items.filter { $0.kind == .evening }.map(\.date)
        // Wednesday, Friday, Saturday and Monday's session made up on Sunday at 18:00, and the morning after each of the first
        // three (Thursday, Saturday, Sunday at 08:00; a Sunday miss does not carry into next week).
        #expect(evenings == [day(0, hour: 18), day(2, hour: 18), day(3, hour: 18), day(4, hour: 18)])
        #expect(items.filter { $0.kind == .morning }.map(\.date) == [day(1, hour: 8), day(3, hour: 8), day(4, hour: 8)])
        #expect(items.map(\.date) == items.map(\.date).sorted())
    }

    @Test func theMorningAfterAMissedDayNamesTheAdaptedPlan() {
        let s = MissedDayStrings.strings(.en)
        let items = reminders()
        let thursday = items.first { $0.kind == .morning && $0.date == day(1, hour: 8) }!
        #expect(thursday.title == s.morningTitle)
        // Wednesday and Monday's make-up are both missed by then; the plan has them on the next days that fit.
        #expect(thursday.body.contains("min") || thursday.body.contains(s.morningDropped))
    }

    @Test func loggingTheSessionCancelsItsReminders() {
        let all = reminders(at: day(0, hour: 8))
        let wednesday = base[1].sessions[0]
        let done = reminders(log: [entry(-2, base[0].sessions[0]), entry(0, wednesday)], at: day(0, hour: 8))
        #expect(all.contains { $0.date == day(0, hour: 18) })
        #expect(!done.contains { $0.date == day(0, hour: 18) })
        #expect(!done.contains { $0.date == day(1, hour: 8) })
    }

    @Test func nothingIsScheduledInThePast() {
        let late = reminders(at: day(0, hour: 19))
        #expect(late.allSatisfy { $0.date > day(0, hour: 19) })
    }

    @Test func aMissedMondayShowsInTodaysEveningReminder() {
        let items = reminders()
        let evening = items.first { $0.kind == .evening && $0.date == day(0, hour: 18) }!
        #expect(evening.body.contains("min"))
    }

    @Test func identifiersAreOneKindAndRoundTrip() {
        let items = reminders()
        #expect(Set(items.map(\.identifier)).count == items.count)
        #expect(items.allSatisfy { PhoneReminder(identifier: $0.identifier) == .missedDay })
        #expect(ReminderKind(identifier: items[0].identifier) == nil)
    }

    // MARK: Text

    @Test func everyLanguageHasEveryText() {
        for language in AppLanguage.allCases {
            let s = MissedDayStrings.strings(language)
            let all = [s.settingTitle, s.settingFooter, s.eveningTitle, s.eveningBody("X, 20"), s.morningTitle,
                       s.morningToday("X, 20"), s.morningLater("Y"), s.morningDropped, s.session("X", 20), s.missedMark,
                       s.movedFrom("Y"), s.droppedMark]
            #expect(all.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }, "\(language)")
            #expect(s.eveningBody("QQQ").contains("QQQ") && s.morningToday("QQQ").contains("QQQ"), "\(language)")
            #expect(s.morningLater("QQQ").contains("QQQ") && s.movedFrom("QQQ").contains("QQQ"), "\(language)")
            #expect(s.session("QQQ", 77).contains("QQQ") && s.session("QQQ", 77).contains("77"), "\(language)")
        }
    }

    @Test func theTextsNeverUseAGenderedPastTenseAboutThePlayer() {
        // Czech and Polish past tense, German and French participles with the player as subject.
        let gendered = ["vynechal", "zameškal", "nestihl", "nezvládl", "zapomněl", "opuścił", "zrobiłeś", "zrobiłaś", "pominąłeś",
                        "pominęłaś", "verpasst hast", "gemacht hast", "as manqué", "es raté", "no has ido", "jsi "]
        let forbidden = ["kg", "weight", "váh", "tlust", "fat", "injur", "zraně", "Verletz", "blessé", "lesión", "kontuz"]
        for language in AppLanguage.allCases {
            let s = MissedDayStrings.strings(language)
            let all = [s.settingFooter, s.eveningTitle, s.eveningBody("X"), s.morningTitle, s.morningToday("X"), s.morningLater("Y"),
                       s.morningDropped].joined(separator: " ").lowercased()
            for word in gendered + forbidden { #expect(!all.contains(word.lowercased()), "\(language): \(word)") }
        }
        #expect(MissedDayStrings.strings(.cs).morningTitle == "Včerejší trénink chybí")
        #expect(MissedDayStrings.strings(.fr).eveningBody("X").contains("Ne laisse"))
    }

    @Test func theSettingIsOnByDefaultAndSurvivesAnOldFile() throws {
        #expect(AppSettings().missedDayReminder)
        let old = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        #expect(old.missedDayReminder)
        var off = AppSettings()
        off.missedDayReminder = false
        let back = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(off))
        #expect(!back.missedDayReminder)
    }
}
