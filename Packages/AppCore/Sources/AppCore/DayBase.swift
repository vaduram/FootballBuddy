import Foundation

/// The planner's schedule base for days at least three days from both matches (PLANNING.md R1 step 1):
/// the team's hardest training is the main day, other team days are normal sessions, free days are
/// optional. During a running off-season plan its day decides instead (L20). Without a known fixture, days are no longer
/// all "main".
enum DayBase {
    struct Result {
        var type: TrainingType
        var reasons: [String]
    }

    static func ordinary(_ c: DayContext, today: Date, toMatch: Int?, calendar: Calendar, language: AppLanguage) -> Result {
        let l = L10n.load(language)
        let weekday = calendar.component(.weekday, from: today)
        if let day = c.breakDay {
            let b = BreakStrings.strings(language)
            switch day {
            case .demanding: return Result(type: .main, reasons: [b.reasonDayDemanding])
            case .other: return Result(type: .moderate, reasons: [b.reasonDayOther])
            case .free: return Result(type: .light, reasons: [b.reasonDayFree])
            case .restWeek: return Result(type: .light, reasons: [b.reasonDayRestWeek])
            }
        }
        if c.teamSession != nil {
            return isHardTeamDay(c, today: today, toMatch: toMatch, calendar: calendar)
                ? Result(type: .main, reasons: [l.reasonTeamHardDay])
                : Result(type: .moderate, reasons: [l.reasonTeamNormalDay])
        }
        if let schedule = c.schedule, !schedule.sessions.isEmpty {
            return Result(type: .moderate, reasons: [l.reasonFreeDay])
        }
        // No team schedule known: a match three or more days away still leaves room for the main day.
        if toMatch != nil { return Result(type: .main, reasons: []) }
        if let hard = c.memory?.hardWeekday, hard == weekday {
            return Result(type: .main, reasons: [l.reasonUsualHardWeekday])
        }
        return Result(type: .moderate, reasons: [l.reasonNoPlanKnown])
    }

    /// The team day closest to MD-4/MD-3 in the match week; without a match within a week, the weekday
    /// the player's own sessions show as hardest, else the first, third … team day of the week.
    static func isHardTeamDay(_ c: DayContext, today: Date, toMatch: Int?, calendar: Calendar) -> Bool {
        guard let schedule = c.schedule, !schedule.sessions.isEmpty else { return true }
        let weekday = calendar.component(.weekday, from: today)
        if let toMatch, toMatch <= 7 {
            let since = c.lastMatch.flatMap {
                calendar.dateComponents([.day], from: calendar.startOfDay(for: $0), to: today).day
            }
            var best: (offset: Int, score: Double)?
            for to in stride(from: 7, through: 3, by: -1) {
                let offset = toMatch - to
                guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                      !schedule.sessions(on: day, calendar: calendar).isEmpty else { continue }
                if let since, since + offset <= 2 { continue }
                let score = abs(Double(to) - 3.5)
                if best.map({ score < $0.score }) ?? true { best = (offset, score) }
            }
            return best?.offset == 0
        }
        if let hard = c.memory?.hardWeekday, schedule.weekdays.contains(hard) {
            return weekday == hard
        }
        var ordered: [Int] = []
        for session in schedule.ordered where !ordered.contains(session.weekday) { ordered.append(session.weekday) }
        return (ordered.firstIndex(of: weekday) ?? 0) % 2 == 0
    }
}

extension DayContext {
    /// The same context with the planner's memory of the last days.
    public func with(memory: TrainingMemory?) -> DayContext {
        var copy = self
        copy.memory = memory
        return copy
    }
}
