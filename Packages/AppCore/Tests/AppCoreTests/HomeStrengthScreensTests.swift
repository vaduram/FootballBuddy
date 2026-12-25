@testable import AppCore
import Foundation
import Testing

/// What the home strength screens and the reminder read. Day 0 is Monday 1 June 2026; the next match is Saturday, day 5.
struct HomeStrengthScreensTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)

    func day(_ offset: Int, hour: Int = 0, minute: Int = 0) -> Date {
        let monday = calendar.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: hour, minute: minute))!
        return calendar.date(byAdding: .day, value: offset, to: monday)!
    }

    func planner(_ today: Int = 0, hour: Int = 9, log: [ActivityLogEntry] = [], pain: [BodyRegion: Int] = [:]) -> WorkoutPlanner {
        WorkoutPlanner(today: day(today, hour: hour), calendar: calendar, matchDays: Set([-2, 5, 12, 19].map { day($0) }),
                       schedule: WeeklySchedule(sessions: []), readiness: .green, pain: pain, log: log, redMornings: [])
    }

    func done(_ offset: Int, areas: [BodyRegion] = [.ankle], partial: Bool? = nil, fromWatch: Bool? = nil,
              effort: Int? = 4) -> ActivityLogEntry {
        ActivityLogEntry(day: day(offset, hour: 8), kind: .gymUpperCore, done: true, workout: .homeRoutine, minutes: 17,
                         effort: effort, partial: partial, fromWatch: fromWatch,
                         home: HomeStrengthTag(areas: areas, levels: areas.map { _ in 1 }))
    }

    let ankle = HomeStrengthSettings(areas: [.ankle], reminder: true, reminderMinutes: 17 * 60 + 30)

    @Test func remindersComeOnTheNextDaysASessionFits() {
        let dates = HomeReminder.dates(planner: planner(), settings: ankle, kickoffs: [])
        #expect(dates == [0, 1, 2].map { day($0, hour: 17, minute: 30) })
        // Friday is the day before the match and Saturday the match: the next one after Thursday is after it.
        let later = HomeReminder.dates(planner: planner(3), settings: ankle, kickoffs: [])
        #expect(later.first == day(3, hour: 17, minute: 30))
        let none: [Date] = [day(4, hour: 17, minute: 30), day(5, hour: 17, minute: 30)]
        #expect(later.allSatisfy { !none.contains($0) })
    }

    @Test func noReminderOnceDoneTodayNorForATimeThatHasPassed() {
        let finished = HomeReminder.dates(planner: planner(log: [done(0)]), settings: ankle, kickoffs: [])
        let today = day(0, hour: 17, minute: 30)
        #expect(!finished.contains(today))
        let evening = HomeReminder.dates(planner: planner(hour: 20), settings: ankle, kickoffs: [])
        #expect(evening.first == day(1, hour: 17, minute: 30))
    }

    @Test func noReminderInTheQuietHourBeforeAKickoff() {
        let dates = HomeReminder.dates(planner: planner(), settings: ankle, kickoffs: [day(1, hour: 18)])
        let quiet = day(1, hour: 17, minute: 30)
        #expect(!dates.contains(quiet) && dates.count == PhoneReminder.homeStrengthLimit)
    }

    @Test func remindersAreOffByDefaultAndNeedAnArea() {
        #expect(!HomeStrengthSettings().reminder)
        #expect(HomeReminder.dates(planner: planner(), settings: HomeStrengthSettings(areas: [.ankle]), kickoffs: []).isEmpty)
        #expect(HomeReminder.dates(planner: planner(), settings: HomeStrengthSettings(reminder: true), kickoffs: []).isEmpty)
    }

    @Test func theReminderTimeSurvivesTheSettingsAndABadOneFallsBack() throws {
        let back = try JSONDecoder().decode(HomeStrengthSettings.self, from: JSONEncoder().encode(ankle))
        #expect(back == ankle)
        let bad = try JSONDecoder().decode(HomeStrengthSettings.self, from: Data(#"{"reminderMinutes":9999}"#.utf8))
        let fallback = HomeStrengthSettings.defaultReminderMinutes
        #expect(bad.reminderMinutes == fallback)
    }

    @Test func theReminderIsRecognisedAndCounted() {
        let id = PhoneReminder.identifier(PhoneReminder.homeStrengthPrefix, at: day(0))
        #expect(PhoneReminder(identifier: id) == .homeStrength)
        #expect(ReminderKind(identifier: id) == .homeStrength)
        let action = QuietBeforeKickoff.action(for: .homeStrength)
        #expect(action == .drop)
    }

    @Test func todayHasASessionUntilItIsDone() {
        #expect(planner().homeFitsToday(ankle))
        #expect(!planner().homeFitsToday(HomeStrengthSettings()))
        #expect(!planner(log: [done(0)]).homeFitsToday(HomeStrengthSettings(areas: [.ankle, .knee, .hip])))
        #expect(!planner(5).homeFitsToday(ankle))
        // An attempt the watch broke off and nobody rated leaves the day open.
        let broken = done(0, partial: true, fromWatch: true, effort: nil)
        #expect(planner(log: [broken]).homeDoneToday == nil)
        #expect(planner().homeIsNew && !planner(log: [done(-3)]).homeIsNew)
    }

    @Test func everyExerciseOfEveryRoutineHasItsTextInEveryLanguage() throws {
        let equipment: Set<HomeEquipment> = [.longBand, .miniBand, .household]
        for language in AppLanguage.allCases {
            for area in HomeStrength.areas {
                for level in 1...3 {
                    for owned in [equipment, []] {
                        let routine = try #require(HomeStrength.routine([area], equipment: owned, levels: [area: level]))
                        for line in HomeStrength.lines(routine, language: language) {
                            #expect(!line.name.isEmpty && !line.dose.isEmpty && !line.instruction.isEmpty && !line.form.isEmpty,
                                    "\(line.exercise) \(language)")
                        }
                        for item in routine.items {
                            for other in item.alternatives {
                                let text = HomeStrengthStrings.strings(language).exercise(other.dose.exercise)
                                #expect(text != nil, "\(other.dose.exercise) \(language)")
                            }
                        }
                    }
                }
            }
        }
    }

    @Test func aLineShowsTheLoadTheTempoAndTheOtherWays() throws {
        let routine = try #require(HomeStrength.routine([.knee], equipment: [.longBand, .household], levels: [.knee: 2]))
        let lines = HomeStrength.lines(routine, language: .en)
        let squat = try #require(lines.first { $0.slot == .kneeSquat })
        #expect(squat.loadNote == "Long loop under your front foot and over your shoulders.")
        #expect(squat.tempo == ["lower in 3 s"])
        #expect(squat.swaps.map(\.equipment) == ["Own weight", "Things at home (wall, step, chair, backpack, towel)"])
        #expect(lines.first { $0.slot == .kneeBridge }?.swaps.isEmpty == true)
    }

    @Test func safetyFollowsWhatThePlayerHas() {
        let s = HomeStrengthStrings.strings(.en)
        #expect(HomeStrength.safety([], language: .en).isEmpty)
        #expect(HomeStrength.safety([.miniBand], language: .en) == [s.bandSafety])
        #expect(HomeStrength.safety([.longBand, .household], language: .en) == [s.bandSafety, s.anchorSafety, s.householdSafety])
    }

    @Test func theLogAndTheWatchNameTheAreasAndTheMarching() throws {
        #expect(HomeStrength.title([.ankle, .knee], language: .en) == "Home strength · Ankle, Knee")
        let entry = OtherActivity(id: UUID(), entry: done(0, areas: [.hip]))
        #expect(entry.title == HomeStrength.title([.hip]))
        let plan = try #require(HomeStrength.routine([.ankle])).guidedPlan(created: .distantPast)
        #expect(GuidedFormat.lines(plan, language: .en).first?.title == "Marching on the spot")
    }
}
