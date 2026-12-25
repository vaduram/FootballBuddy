import Foundation

/// The part of the day Today is ordered for (navigation design C, 21 Dec 2026): the same cards all day, what matters now on
/// top. Morning: how the night went and today's plan. Day: the plan. Evening: the bedtime and how the day went.
public enum DayPart: String, Sendable, CaseIterable {
    case morning, day, evening

    /// Our choice, from the design: morning 5–11, day 11–18, evening from 18 until 5.
    public static let morningFromHour = 5
    public static let dayFromHour = 11
    public static let eveningFromHour = 18

    public init(hour: Int) {
        switch hour {
        case Self.morningFromHour..<Self.dayFromHour: self = .morning
        case Self.dayFromHour..<Self.eveningFromHour: self = .day
        default: self = .evening
        }
    }

    /// The part of the day at `now`. An evening team training or match that has not ended yet keeps the day's order, so
    /// the plan stays on top until then; `busyUntil` are the ends of today's training and match.
    public static func at(_ now: Date, calendar: Calendar, busyUntil: [Date] = []) -> DayPart {
        let part = DayPart(hour: calendar.component(.hour, from: now))
        guard part == .evening, calendar.component(.hour, from: now) >= eveningFromHour else { return part }
        return busyUntil.contains { $0 > now && calendar.isDate($0, inSameDayAs: now) } ? .day : .evening
    }
}

/// Today's cards, by what they show.
public enum TodayCardID: String, Sendable, CaseIterable {
    case welcomeBack, illnessStopped, illnessReturn, pain
    case checkIn, readiness
    case advice, planToday, homeStrength, fitnessInvite, teamWeek, scheduleSuggestion, addTraining
    case afterTraining, weekReview
    case nextMatch, load, body, bedtime, supplements
}

public enum TodayLayout {
    /// The return after a break or an illness and a logged pain come first at any hour; the rest by the part of the day.
    /// With nothing in the pain log its card (the button to log one) goes down next to the body note. Every card is in
    /// every order: a card the player does not need now is lower, never gone. `beforeMatch`: until today's kickoff the night
    /// comes right above the match-day steps, at any hour.
    public static func order(_ part: DayPart, painLogged: Bool = true, beforeMatch: Bool = false) -> [TodayCardID] {
        var order = partOrder(part)
        if beforeMatch {
            order.removeAll { $0 == .readiness }
            if let advice = order.firstIndex(of: .advice) { order.insert(.readiness, at: advice) }
        }
        guard !painLogged, let body = order.firstIndex(of: .body) else { return order }
        var moved = order.filter { $0 != .pain }
        moved.insert(.pain, at: body - 1)
        return moved
    }

    private static func partOrder(_ part: DayPart) -> [TodayCardID] {
        let first: [TodayCardID] = [.welcomeBack, .illnessStopped, .illnessReturn, .pain]
        switch part {
        case .morning:
            return first + [.checkIn, .readiness, .advice, .planToday, .supplements, .homeStrength, .fitnessInvite, .teamWeek,
                            .scheduleSuggestion, .nextMatch,
                            .afterTraining, .weekReview, .load, .body, .addTraining, .bedtime]
        case .day:
            return first + [.advice, .planToday, .supplements, .homeStrength, .fitnessInvite, .teamWeek, .scheduleSuggestion,
                            .afterTraining, .checkIn, .nextMatch,
                            .readiness, .load, .weekReview, .body, .addTraining, .bedtime]
        case .evening:
            return first + [.bedtime, .afterTraining, .supplements, .weekReview, .advice, .planToday, .homeStrength, .fitnessInvite, .nextMatch, .teamWeek,
                            .readiness, .load, .checkIn, .scheduleSuggestion, .body, .addTraining]
        }
    }

    /// On the wide display Today keeps two columns: what to do on the left, how the player is on the right.
    public static func isLeading(_ card: TodayCardID) -> Bool {
        switch card {
        case .advice, .welcomeBack, .afterTraining, .weekReview, .teamWeek, .addTraining, .planToday, .supplements, .homeStrength, .fitnessInvite,
             .scheduleSuggestion, .readiness:
            true
        case .checkIn, .illnessStopped, .illnessReturn, .pain, .load, .nextMatch, .body, .bedtime:
            false
        }
    }
}
