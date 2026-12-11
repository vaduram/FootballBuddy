@testable import AppCore
import Foundation
import Testing

/// FIFA 11+ reminders and credit (PLANNING.md R12) over seeded team schedules, start times, completions,
/// team-led days and match days in Europe/Prague, both 2026 clock changes included; trainings at 09:00 or earlier are
/// reminded the evening before (L13).
struct WarmUpScenarioTests {
    static let calendar = AdviceWorld.prague

    static func at(_ components: DateComponents) -> Date { calendar.date(from: components)! }

    /// Mornings and evenings around the year, the weeks of the clock changes included.
    static let nows: [Date] = {
        var out: [Date] = []
        for (month, day) in [(3, 23), (3, 27), (3, 29), (6, 10), (10, 21), (10, 25), (12, 2), (12, 31)] {
            for hour in [0, 6, 9, 17, 23] { out.append(at(DateComponents(year: 2026, month: month, day: day, hour: hour, minute: 30))) }
        }
        return out
    }()

    /// When the reminder for a training on `day` rings (L13): 20:00 the evening before for a start at 09:00 or earlier, else
    /// two hours before, not before 07:00; 09:00 on the day when the time is unknown.
    static func expectedReminder(_ session: TeamSession, on day: Date) -> Date {
        guard let start = session.startMinutes else { return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day)! }
        if start <= 9 * 60 {
            let evening = calendar.date(byAdding: .day, value: -1, to: day)!
            return calendar.date(bySettingHour: 20, minute: 0, second: 0, of: evening)!
        }
        let minutes = max(start - 120, 7 * 60)
        return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)!
    }

    @Test func remindersComeOnTeamDaysAtTheRightTime() {
        var rng = AdviceRNG(seed: 0x11F)
        var failures: [String] = []
        func fail(_ message: String) { if failures.count < 12 { failures.append(message) } }
        var checkedReminders = 0
        var checkedTeamDays = 0
        for now in Self.nows {
            for _ in 0..<2 {
                let starts: [Int?] = [nil, 7 * 60, 8 * 60 + 30, 9 * 60, 17 * 60 + 30, 18 * 60, 20 * 60 + 15, 23 * 60]
                let sessions = (0..<rng.int(0...3)).map { _ in TeamSession(weekday: rng.int(1...7), startMinutes: rng.pick(starts)) }
                let schedule = WeeklySchedule(sessions: sessions)
                let thisWeek = Self.calendar.dateInterval(of: .weekOfYear, for: now)!
                let completions = (0..<rng.int(0...3)).map { _ in thisWeek.start.addingTimeInterval(rng.double(0...(now.timeIntervalSince(thisWeek.start)))) }
                let matches = (0..<rng.int(0...2)).map { _ in AdviceWorld.day(rng.int(0...13), hour: 15, from: now, in: Self.calendar) }
                let reminders = FIFA11Plus.reminders(now: now, schedule: schedule, defaultHour: 9, completions: completions, matchDays: matches,
                                                     calendar: Self.calendar)
                let label = "\(now) sessions \(sessions.map { "\($0.weekday)@\($0.startMinutes.map(String.init) ?? "-")" }) done \(completions.count)"
                let weekDone = FIFA11Plus.completionsThisWeek(completions, now: now, calendar: Self.calendar) >= FIFA11Plus.sessionsPerWeek
                let horizon = AdviceWorld.day(14, from: now, in: Self.calendar)
                let matchDays = Set(matches.map { Self.calendar.startOfDay(for: $0) })
                func inThisWeek(_ day: Date) -> Bool { day >= thisWeek.start && day < thisWeek.end }
                var seenDays = Set<Date>()
                checkedReminders += reminders.count
                for reminder in reminders {
                    let day = reminder.trainingDay, date = reminder.date
                    guard let session = schedule.sessions(on: day, calendar: Self.calendar).first else { fail("\(label): \(day) not a team day"); continue }
                    if date <= now || day >= horizon { fail("\(label): \(date) for \(day) outside now…14 days") }
                    if matchDays.contains(day) { fail("\(label): a reminder for the match day \(day)") }
                    if weekDone && inThisWeek(day) { fail("\(label): \(day) after two warm-ups this week") }
                    if !seenDays.insert(day).inserted { fail("\(label): two reminders for \(day)") }
                    let expected = Self.expectedReminder(session, on: day)
                    if date != expected { fail("\(label): \(date) instead of \(expected)") }
                    if reminder.eveningBefore == Self.calendar.isDate(date, inSameDayAs: day) { fail("\(label): evening flag at \(date)") }
                    // L13 ends the clash of the two rules: every reminder comes before its training.
                    if let start = session.startMinutes,
                       date >= Self.calendar.date(bySettingHour: start / 60, minute: start % 60, second: 0, of: day)! {
                        fail("\(label): reminder not before the session")
                    }
                }
                // Every team day still ahead in the horizon gets its reminder unless the week is done or a match replaces it.
                // No start above rings at 20:00 on its own day, so no two reminders share a minute here.
                for offset in 0..<14 {
                    let day = AdviceWorld.day(offset, from: now, in: Self.calendar)
                    guard let session = schedule.sessions(on: day, calendar: Self.calendar).first, !matchDays.contains(day) else { continue }
                    guard Self.expectedReminder(session, on: day) > now, !(weekDone && inThisWeek(day)) else { continue }
                    checkedTeamDays += 1
                    if !reminders.contains(where: { $0.trainingDay == day }) { fail("\(label): no reminder for \(day)") }
                }
            }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(checkedReminders > 100 && checkedTeamDays > 100, "nothing to check: \(checkedReminders) reminders, \(checkedTeamDays) team days")
    }

    /// Team-led weekdays: the team led the warm-up on at least 3 of that weekday's last 4 occasions before today,
    /// match days not counted as occasions; their reminders stop and the rest stay.
    @Test func teamLedWeekdaysFollowTheirLastFourOccasions() {
        var rng = AdviceRNG(seed: 0x11E)
        var failures: [String] = []
        var teamLedCount = 0
        for _ in 0..<25 {
            let now = rng.pick(Self.nows)
            let weekdays = Array(Set((0..<rng.int(1...3)).map { _ in rng.int(1...7) }))
            let schedule = WeeklySchedule(sessions: weekdays.map { TeamSession(weekday: $0, startMinutes: 18 * 60) })
            var led: [Date] = []
            var matches: [Date] = []
            for back in 1...42 {
                let day = AdviceWorld.day(-back, from: now, in: Self.calendar)
                guard weekdays.contains(Self.calendar.component(.weekday, from: day)) else { continue }
                if rng.int(0...6) == 0 { matches.append(day.addingTimeInterval(15 * 3600)) } else if rng.int(0...3) > 0 { led.append(day) }
            }
            let teamLed = FIFA11Plus.teamLedWeekdays(schedule: schedule, teamDays: led, matchDays: matches, now: now, calendar: Self.calendar)
            let matchDays = Set(matches.map { Self.calendar.startOfDay(for: $0) })
            teamLedCount += teamLed.count
            for weekday in weekdays {
                var occasions: [Date] = []
                var back = 1
                while occasions.count < 4 && back <= 56 {
                    let day = AdviceWorld.day(-back, from: now, in: Self.calendar)
                    if Self.calendar.component(.weekday, from: day) == weekday && !matchDays.contains(day) { occasions.append(day) }
                    back += 1
                }
                let expected = occasions.count == 4 && occasions.filter { o in led.contains { Self.calendar.isDate($0, inSameDayAs: o) } }.count >= 3
                if teamLed.contains(weekday) != expected && failures.count < 12 { failures.append("\(now) weekday \(weekday): \(teamLed.contains(weekday))") }
            }
            let dates = FIFA11Plus.reminderDates(now: now, schedule: schedule, defaultHour: 9, completions: [], matchDays: matches, teamDays: led,
                                                 calendar: Self.calendar)
            if dates.contains(where: { teamLed.contains(Self.calendar.component(.weekday, from: $0)) }) { failures.append("\(now): reminder on a team-led weekday") }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(teamLedCount > 0, "no weekday was team-led, so the stop was never tested")
    }

    /// The weekly dose, the level offer and the adherence note count warm-ups the same way: one per day.
    @Test func doseLevelAndAdherenceCountDaysAlike() {
        var rng = AdviceRNG(seed: 0x11D)
        var failures: [String] = []
        let week = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)
        var offers = 0
        for _ in 0..<60 {
            let now = rng.pick(Self.nows)
            var completions: [Date] = []
            for back in 0..<42 where rng.int(0...4) == 0 {
                let day = AdviceWorld.day(-back, hour: 18, from: now, in: Self.calendar)
                guard day < now else { continue }
                completions.append(day)
                if rng.int(0...3) == 0 { completions.append(day.addingTimeInterval(1800)) }
            }
            let days = Set(completions.map { week.startOfDay(for: $0) })
            let thisWeek = week.dateInterval(of: .weekOfYear, for: now)!
            let dose = FIFA11Plus.completionsThisWeek(completions, now: now, calendar: week)
            func inside(_ interval: DateInterval, _ day: Date) -> Bool { interval.start <= day && day < interval.end }
            if dose != days.filter({ inside(thisWeek, $0) }).count { failures.append("\(now): dose \(dose)") }

            var expectedLow = !completions.isEmpty
            for back in 1...FIFA11Plus.lowAdherenceWeeks {
                let start = week.date(byAdding: .weekOfYear, value: -back, to: thisWeek.start)!
                let interval = week.dateInterval(of: .weekOfYear, for: start)!
                if !(completions.min()! < start) || days.filter({ inside(interval, $0) }).count >= FIFA11Plus.sessionsPerWeek { expectedLow = false }
                if completions.isEmpty { break }
            }
            if FIFA11Plus.lowAdherence(completions, now: now, calendar: week) != expectedLow && failures.count < 12 {
                failures.append("\(now): low adherence \(!expectedLow) with \(days.count) days in \(completions.count) entries")
            }

            let current = rng.int(1...3)
            let since: Date? = rng.bool() ? nil : AdviceWorld.day(-rng.int(0...41), from: now, in: Self.calendar)
            let counted = Set(completions.filter { date in since.map { date >= $0 } ?? true }.map { week.startOfDay(for: $0) }).count
            let offer = FIFA11Plus.suggestedLevel(current: current, since: since, completions: completions, calendar: week)
            let expectedOffer: Int? = current < 3 && counted >= FIFA11Plus.sessionsPerLevel ? current + 1 : nil
            if offer != nil { offers += 1 }
            if offer != expectedOffer && failures.count < 12 { failures.append("\(now): level offer \(offer ?? 0) vs \(expectedOffer ?? 0) from \(counted) days") }
        }
        #expect(failures.isEmpty, "\(failures.joined(separator: "\n"))")
        #expect(offers > 0, "no history ever earned a level offer")
    }

    /// The three versions: full 20 min before training, parts 1 and 3 before a match, part 2 for 10 min after
    /// training; the after-training text quotes the same 10 minutes in every language.
    @Test func warmUpModesKeepTheirParts() {
        #expect(FIFA11Plus.minutes(mode: .training) == 20)
        #expect(FIFA11Plus.minutes(mode: .beforeMatch) == 10)
        #expect(FIFA11Plus.minutes(mode: .afterTraining) == FIFA11Plus.postTrainingMinutes)
        for language in AppLanguage.allCases {
            #expect(FIFA11Plus.exercises(mode: .beforeMatch, in: language).allSatisfy { $0.part != 2 })
            #expect(FIFA11Plus.exercises(mode: .afterTraining, in: language).allSatisfy { $0.part == 2 })
            #expect(FIFA11Plus.exercises(mode: .training, in: language).count
                    == FIFA11Plus.exercises(mode: .beforeMatch, in: language).count + FIFA11Plus.exercises(mode: .afterTraining, in: language).count)
            #expect(AdviceWorld.numbers(L10n.planning(language).warmUpAfterNote).contains(FIFA11Plus.postTrainingMinutes), "\(language)")
        }
    }
}
