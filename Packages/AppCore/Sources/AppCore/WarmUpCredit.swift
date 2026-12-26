import Foundation

// FIFA 11+ around the team's week (docs/research/algorithms/PLANNING.md R12). The dose stays two full
// sessions a week (Steib 2017, youth; Silvers-Granelli 2015, college men; teams managed 1.3 a week in
// Soligard 2010). A warm-up the team leads counts. A 10-minute part 2 after training follows the one
// adult male amateur trial that added it (Al Attar 2017). Split over one training day, parts 1 and 3 before
// and part 2 after count as one full session (Whalan 2019, 25 semi-professional clubs: 11.8 against 12.3 injuries
// per 1000 h, more doses; decision C15, Dec 2026); part 2 alone and a pre-match warm-up never count as full.

/// Which version of the warm-up the player does.
public enum WarmUpMode: String, Sendable, CaseIterable {
    /// All three parts before training (20 min).
    case training
    /// Parts 1 and 3 before a match.
    case beforeMatch
    /// Parts 1 and 3 before training, the first half of a split session (part 2 follows after training).
    case beforeTrainingSplit
    /// Part 2 after training (10 min).
    case afterTraining
}

extension FIFA11Plus {
    public static let postTrainingMinutes = 10
    /// R12: reminders stop on a weekday when the team led the warm-up on ≥ 3 of its last 4 occasions.
    public static let teamLedOccasions = 4
    public static let teamLedMinimum = 3
    /// R12 (app default; the manual's own criteria were not checked): offer the next part 2 level after
    /// this many full sessions at the current one.
    public static let sessionsPerLevel = 6
    /// R12: below the dose this many weeks in a row, the sheet offers ways to fit it in.
    public static let lowAdherenceWeeks = 3

    public static func exercises(mode: WarmUpMode, in language: AppLanguage = .current) -> [WarmUpExercise] {
        let all = exercises(in: language)
        switch mode {
        case .training: return all
        case .beforeMatch, .beforeTrainingSplit: return all.filter { $0.part != 2 }
        case .afterTraining: return all.filter { $0.part == 2 }
        }
    }

    public static func parts(mode: WarmUpMode, in language: AppLanguage = .current) -> [WarmUpPart] {
        let all = parts(in: language)
        switch mode {
        case .training: return all
        case .beforeMatch, .beforeTrainingSplit: return all.filter { $0.id != 2 }
        case .afterTraining: return all.filter { $0.id == 2 }.map { WarmUpPart(id: $0.id, title: $0.title, minutes: postTrainingMinutes) }
        }
    }

    public static func minutes(mode: WarmUpMode) -> Int {
        parts(mode: mode, in: .en).reduce(0) { $0 + $1.minutes }
    }

    /// Both halves of a split session were logged on `day`: parts 1 and 3 before training and part 2 after it.
    public static func splitSessionDone(before: [Date], after: [Date], on day: Date, calendar: Calendar = Trends.weekCalendar()) -> Bool {
        before.contains { calendar.isDate($0, inSameDayAs: day) } && after.contains { calendar.isDate($0, inSameDayAs: day) }
    }

    /// Weekdays (1 = Sunday) whose team training led the warm-up on at least 3 of its last 4 occasions
    /// before today. Match days are not occasions.
    public static func teamLedWeekdays(schedule: WeeklySchedule, teamDays: [Date], matchDays: [Date] = [], now: Date,
                                       calendar: Calendar) -> Set<Int> {
        let today = calendar.startOfDay(for: now)
        let led = Set(teamDays.map { calendar.storedDay($0) })
        let matches = Set(matchDays.map { calendar.startOfDay(for: $0) })
        return Set(schedule.weekdays.filter { weekday in
            var occasions: [Date] = []
            var back = 1
            while occasions.count < teamLedOccasions && back <= 7 * (teamLedOccasions + 4) {
                if let day = calendar.date(byAdding: .day, value: -back, to: today),
                   calendar.component(.weekday, from: day) == weekday, !matches.contains(day) {
                    occasions.append(day)
                }
                back += 1
            }
            return occasions.count == teamLedOccasions && occasions.filter(led.contains).count >= teamLedMinimum
        })
    }

    /// `warmUpReminders(…)` as dates.
    public static func reminderDates(now: Date, schedule: WeeklySchedule, defaultHour: Int, completions: [Date],
                                     matchDays: [Date], teamDays: [Date], plan: TrainingPlan? = nil, restDays: [Date] = [],
                                     calendar: Calendar = Trends.weekCalendar(), horizonDays: Int = 14) -> [Date] {
        warmUpReminders(now: now, schedule: schedule, defaultHour: defaultHour, completions: completions, matchDays: matchDays,
                        teamDays: teamDays, plan: plan, restDays: restDays, calendar: calendar, horizonDays: horizonDays).map(\.date)
    }

    /// `reminders(now:schedule:…)` without the trainings on weekdays the team already leads, on days a break `plan` pauses
    /// the team (`TrainingPlanner.pausesTeam`, day by day: a break that starts next week or ends in a few days covers only
    /// its own days) and on `restDays`, days without any training suggestion (marked ill, a pain-log emergency or head
    /// knock); one per minute. Each rule reads the training's day, not the reminder's (L13).
    public static func warmUpReminders(now: Date, schedule: WeeklySchedule, defaultHour: Int, completions: [Date],
                                       matchDays: [Date], teamDays: [Date], plan: TrainingPlan? = nil, restDays: [Date] = [],
                                       calendar: Calendar = Trends.weekCalendar(), horizonDays: Int = 14) -> [WarmUpReminder] {
        let teamLed = teamLedWeekdays(schedule: schedule, teamDays: teamDays, matchDays: matchDays, now: now, calendar: calendar)
        let rest = Set(restDays.map { calendar.startOfDay(for: $0) })
        let kept = reminders(now: now, schedule: schedule, defaultHour: defaultHour, completions: completions, matchDays: matchDays,
                             calendar: calendar, horizonDays: horizonDays)
            .filter { reminder in
                !teamLed.contains(calendar.component(.weekday, from: reminder.trainingDay)) && !rest.contains(reminder.trainingDay)
                    && !TrainingPlanner.pausesTeam(plan, today: reminder.trainingDay, calendar: calendar)
            }
        return oncePerMinute(kept)
    }

    /// Hours between the reminder and a training it can precede by the full lead.
    public static var reminderLeadHours: Int { reminderLeadMinutes / 60 }

    /// The part 2 level to offer: one up after `sessionsPerLevel` full sessions since the current level was chosen.
    /// Like the weekly dose, a day counts once (the team's warm-up and the player's own on one day are one session).
    public static func suggestedLevel(current: Int, since: Date?, completions: [Date], calendar: Calendar = Trends.weekCalendar()) -> Int? {
        guard current < 3 else { return nil }
        let days = Set(completions.filter { date in since.map { date >= $0 } ?? true }.map { calendar.startOfDay(for: $0) })
        return days.count >= sessionsPerLevel ? current + 1 : nil
    }

    /// Fewer than two full sessions (days) in each of the last three finished weeks, after at least one session ever.
    public static func lowAdherence(_ completions: [Date], now: Date, calendar: Calendar = Trends.weekCalendar()) -> Bool {
        guard let first = completions.min(), let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return false }
        return (1...lowAdherenceWeeks).allSatisfy { back in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -back, to: thisWeek), first < start else { return false }
            return completionsThisWeek(completions, now: start, calendar: calendar) < sessionsPerWeek
        }
    }
}
