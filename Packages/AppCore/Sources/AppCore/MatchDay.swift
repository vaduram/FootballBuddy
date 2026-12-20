import Foundation

// The match-day card on Today (package D3a, decisions C20 and C25; docs/research/DAY_PLANNING.md "Match-day card").
// Which steps it shows is a pure function of the time to kickoff, the card's settings and what the player filled in.
// Nothing here reads a number about the player's readiness and nothing leaves the iPhone.

/// The match-day card's switch and the player's own words. The routine, the goal and the cue word stay on the iPhone and in
/// the player's own backup (they are part of the settings); no export, no sharing and nothing for the watch carries them.
/// "Delete all data" removes them (`clearWords`).
public struct MatchDaySettings: Codable, Sendable, Hashable {
    /// Our choices: a few lines for the routine, one line each for the goal and the cue word.
    public static let routineLimit = 300
    public static let goalLimit = 80
    public static let cueLimit = 24

    /// Off by default.
    public var enabled = false
    /// The player turned the offer on the first match day down for good.
    public var offerDismissed = false
    public var routine = ""
    public var processGoal = ""
    public var cueWord = ""

    public init() {}

    /// Every key is optional, so settings saved before the card existed still load; a text over its limit (an edited file) is cut.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = (try? c.decodeIfPresent(Bool.self, forKey: .enabled)) ?? false
        offerDismissed = (try? c.decodeIfPresent(Bool.self, forKey: .offerDismissed)) ?? false
        routine = Self.clipped((try? c.decodeIfPresent(String.self, forKey: .routine)) ?? "", limit: Self.routineLimit)
        processGoal = Self.clipped((try? c.decodeIfPresent(String.self, forKey: .processGoal)) ?? "", limit: Self.goalLimit)
        cueWord = Self.clipped((try? c.decodeIfPresent(String.self, forKey: .cueWord)) ?? "", limit: Self.cueLimit)
    }

    public static func clipped(_ text: String, limit: Int) -> String {
        text.count <= limit ? text : String(text.prefix(limit))
    }

    public static func filled(_ text: String) -> Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var hasRoutine: Bool { Self.filled(routine) }
    public var hasGoalOrCue: Bool { Self.filled(processGoal) || Self.filled(cueWord) }

    /// "Delete all data" takes the player's own words; the switch and the turned-down offer are settings and stay.
    public mutating func clearWords() {
        routine = ""
        processGoal = ""
        cueWord = ""
    }
}

/// One step of the card, each one sentence in `MatchDayStrings`.
public enum MatchDayStep: String, CaseIterable, Sendable {
    /// The evening before: a bigger portion of the side dish at dinner.
    case eveningBefore
    /// The check-in first, before anything about the day.
    case checkIn
    case meal
    case drink
    case tried
    case watchRules
    /// The player's own text.
    case routine
    /// The two optional fields; the card shows them back, or asks for them.
    case goalAndCue
    case breathing
    case warmUp
    case afterMatch
    /// After a late kickoff: the neutral sentence about the night.
    case eveningAfter
}

/// What the card shows for one match.
public struct MatchDayPlan: Sendable, Equatable {
    public var fixture: Fixture
    public var steps: [MatchDayStep]
    public var competitive: Bool
}

public enum MatchDayCard {
    /// The card shows three to five steps at most.
    public static let maxSteps = 5
    /// Our choice: from this hour on, a fixture tomorrow puts the dinner step on Today.
    public static let eveningFromHour = 17
    /// The routine shows from 90 minutes before kickoff (our choice).
    public static let routineFromMinutes = 90
    /// Meal 3–4 hours before kickoff (UEFA 2021 via NUTRITION.md section 1.2); the step shows from the morning until the meal
    /// window is over, 3 hours before kickoff.
    public static let mealOverMinutes = 180
    /// The drink step runs while the hours before are not over (the grams and millilitres are not in the app text).
    public static let drinkOverMinutes = 120
    /// The goal and the cue word show back this long before kickoff (our choice).
    public static let goalFromMinutes = 240
    /// The warm-up step runs from 90 minutes before kickoff until 10 minutes before it (our choice).
    public static let warmUpFromMinutes = 90
    public static let warmUpOverMinutes = 10
    /// The check-in step goes when the routine's hour starts: Today's check-in card stays.
    public static let checkInOverMinutes = 90
    /// The watch rules step, early enough to ask the referee (our choice).
    public static let watchRulesFromMinutes = 120

    /// The match the card is about: today's first one that is not over, else the last of today's (after the match), else
    /// tomorrow's first one (the evening before). `nil` without a match today or tomorrow.
    public static func focus(fixtures: [Fixture], now: Date, calendar: Calendar) -> Fixture? {
        let today = fixtures.filter { calendar.isDate($0.kickoff(in: calendar), inSameDayAs: now) }.sorted { $0.kickoff < $1.kickoff }
        if let open = today.first(where: { !isOver($0, now: now) }) { return open }
        if let last = today.last { return last }
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) else { return nil }
        return fixtures.filter { calendar.isDate($0.kickoff(in: calendar), inSameDayAs: tomorrow) }.min { $0.kickoff < $1.kickoff }
    }

    private static func isOver(_ fixture: Fixture, now: Date) -> Bool {
        fixture.assumedEnd.map { $0 <= now } ?? false
    }

    /// The card for `fixtures` now; `nil` while it is off or has nothing to show.
    public static func plan(now: Date, fixtures: [Fixture], settings: MatchDaySettings, checkInDone: Bool,
                            warmUpAllowed: Bool = true, competitive: (Fixture) -> Bool, calendar: Calendar) -> MatchDayPlan? {
        guard settings.enabled, let fixture = focus(fixtures: fixtures, now: now, calendar: calendar) else { return nil }
        let isCompetitive = competitive(fixture)
        let steps = steps(now: now, kickoff: fixture.kickoff(in: calendar), hasKickoffTime: fixture.hasKickoffTime,
                          competitive: isCompetitive, checkInDone: checkInDone, warmUpAllowed: warmUpAllowed, settings: settings,
                          calendar: calendar)
        return steps.isEmpty ? nil : MatchDayPlan(fixture: fixture, steps: steps, competitive: isCompetitive)
    }

    /// The ordered steps for one match: the time to `kickoff`, the settings and what the player filled in (the check-in, the
    /// routine, the goal and the cue word) decide. Steps that are over are gone; a day without a kickoff time (`hasKickoffTime`
    /// false) keeps the steps that need no clock. Empty while the card is off and during the match. `warmUpAllowed` is false on a
    /// day without training suggestions (marked ill, a pain-log emergency or head knock): no warm-up step then.
    public static func steps(now: Date, kickoff: Date, hasKickoffTime: Bool, competitive: Bool, checkInDone: Bool,
                             warmUpAllowed: Bool = true, settings: MatchDaySettings, calendar: Calendar) -> [MatchDayStep] {
        guard settings.enabled else { return [] }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: kickoff)).day ?? 0
        let steps: [MatchDayStep]
        switch days {
        case 1:
            steps = calendar.component(.hour, from: now) >= eveningFromHour ? [.eveningBefore] : []
        case 0:
            steps = hasKickoffTime
                ? timedSteps(now: now, kickoff: kickoff, competitive: competitive, checkInDone: checkInDone, settings: settings,
                             calendar: calendar)
                : untimedSteps(competitive: competitive, checkInDone: checkInDone)
        default:
            steps = []
        }
        return Array(steps.filter { warmUpAllowed || $0 != .warmUp }.prefix(maxSteps))
    }

    private static func untimedSteps(competitive: Bool, checkInDone: Bool) -> [MatchDayStep] {
        var steps: [MatchDayStep] = []
        if !checkInDone { steps.append(.checkIn) }
        steps += [.tried, .goalAndCue, .breathing]
        if competitive { steps.append(.watchRules) }
        return steps
    }

    private static func timedSteps(now: Date, kickoff: Date, competitive: Bool, checkInDone: Bool, settings: MatchDaySettings,
                                   calendar: Calendar) -> [MatchDayStep] {
        let minutes = kickoff.timeIntervalSince(now) / 60
        if minutes <= 0 {
            guard now >= kickoff.addingTimeInterval(MatchSchedule.assumedMatchLength) else { return [] }
            let late = calendar.component(.hour, from: kickoff) >= ReadinessContext.eveningKickoffHour
            return late ? [.afterMatch, .eveningAfter] : [.afterMatch]
        }
        var steps: [MatchDayStep] = []
        if !checkInDone && minutes > Double(checkInOverMinutes) { steps.append(.checkIn) }
        if minutes >= Double(mealOverMinutes) { steps.append(.meal) }
        if minutes >= Double(drinkOverMinutes) { steps.append(.drink) }
        if steps.contains(.meal) || steps.contains(.drink) { steps.append(.tried) }
        if competitive && minutes <= Double(watchRulesFromMinutes) { steps.append(.watchRules) }
        if settings.hasRoutine && minutes <= Double(routineFromMinutes) { steps.append(.routine) }
        if minutes <= Double(goalFromMinutes) { steps.append(.goalAndCue) }
        if minutes <= Double(warmUpFromMinutes) { steps.append(.breathing) }
        if minutes <= Double(warmUpFromMinutes) && minutes > Double(warmUpOverMinutes) { steps.append(.warmUp) }
        return steps
    }

    /// The one line on Today that offers the card: while it is off and not turned down for good, on a day with a match that is
    /// not over (a fixture, with or without a kickoff time).
    public static func offers(now: Date, fixtures: [Fixture], settings: MatchDaySettings, calendar: Calendar) -> Bool {
        guard !settings.enabled, !settings.offerDismissed else { return false }
        return fixtures.contains { fixture in
            calendar.isDate(fixture.kickoff(in: calendar), inSameDayAs: now) && !isOver(fixture, now: now)
        }
    }
}
