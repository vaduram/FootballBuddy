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

/// How a card stands on Today: in full, as a row that opens it, or shrunk to a tick because it is done.
public enum TodayForm: String, Sendable, Equatable {
    case whole, row, tick
}

public struct TodayItem: Sendable, Equatable {
    public var card: TodayCardID
    public var form: TodayForm

    public init(_ card: TodayCardID, _ form: TodayForm) {
        self.card = card
        self.form = form
    }
}

/// Today in three floors: what matters now as one big card, how the player is, and the rest for later.
public struct TodayFloors: Sendable, Equatable {
    /// Above everything, in full.
    public var safety: [TodayCardID]
    /// `nil` before a match: the day then keeps one column of whole cards, in `later`.
    public var now: TodayCardID?
    public var state: [TodayCardID]
    public var later: [TodayItem]
}

public enum TodayLayout {
    /// Cards that may wait as a row. The rest, health and safety among them, are never folded.
    static let rowCards: Set<TodayCardID> = [.advice, .planToday, .homeStrength, .addTraining, .weekReview, .load, .bedtime,
                                             .supplements]
    /// Cards with something to tick off.
    static let tickCards: Set<TodayCardID> = [.checkIn, .supplements, .homeStrength]

    /// `attention`: cards that carry a warning or ask for something, shown in full. `done`: what the player finished today.
    /// The evening is about the bedtime when there is a plan for it, any other time about the day's plan.
    public static func floors(_ part: DayPart, painLogged: Bool = true, beforeMatch: Bool = false, bedtimePlanned: Bool = false,
                              attention: Set<TodayCardID> = [], done: Set<TodayCardID> = []) -> TodayFloors {
        let order = order(part, painLogged: painLogged, beforeMatch: beforeMatch)
        if beforeMatch {
            return TodayFloors(safety: [], now: nil, state: [], later: order.map { TodayItem($0, .whole) })
        }
        var safety: Set<TodayCardID> = [.welcomeBack, .illnessStopped, .illnessReturn]
        if painLogged { safety.insert(.pain) }
        let now: TodayCardID = part == .evening && bedtimePlanned ? .bedtime : .advice
        let state: [TodayCardID] = [.readiness]
        let later = order.filter { !safety.contains($0) && $0 != now && !state.contains($0) }.map { card -> TodayItem in
            if attention.contains(card) { return TodayItem(card, .whole) }
            // The check-in is a row of the day's plan; it needs its own tick only while the plan is folded away.
            if done.contains(card), tickCards.contains(card), card != .checkIn || now != .advice { return TodayItem(card, .tick) }
            return TodayItem(card, rowCards.contains(card) ? .row : .whole)
        }
        return TodayFloors(safety: order.filter(safety.contains), now: now, state: state,
                           later: later.filter { $0.form != .tick } + later.filter { $0.form == .tick })
    }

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
