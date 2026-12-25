import Foundation

/// The iPhone's local notifications (iOSApp/Reminders.swift, iOSApp/EffortReminder.swift): their request identifiers and
/// the screen a tap opens (`AppModel.openNotification`). See docs/AUTOMATION.md §6.
public enum PhoneReminder: Equatable, Sendable {
    /// Repeats daily at the chosen hour; opens the check-in.
    case checkIn
    /// Before a team training, the evening before one at 09:00 or earlier (L13); opens the FIFA 11+ warm-up on a day with
    /// team training, Today otherwise.
    case warmUp
    /// Half an hour before the suggested bedtime; opens Tonight.
    case bedtime
    /// Sunday evening; opens Your week.
    case weeklyReview
    /// The one weekly reminder of the "when and where" plan (P52); opens Your week, where the plan is.
    case plan
    /// The strict nudges of the break plan: an evening one when a planned session is open, a morning one after a missed day;
    /// opens the plan.
    case missedDay
    /// What to take now (Supplements.swift); opens the card on Today.
    case supplements
    /// Today's home strength session fits; opens the routine.
    case homeStrength
    /// "How hard was it?" for this session; opens its details, where the effort is rated.
    case effort(UUID)
    /// "How hard was it?" for a guided workout the watch logged without an effort (H10); opens its rating sheet.
    case guidedEffort(WorkoutID, end: Date)
    /// The rest between two gym sets is over; opens the session in progress.
    case gymRest

    public static let checkInIdentifier = "morning-check-in"
    /// One-off check-in reminders, used while the daily one is thinned (P36).
    public static let checkInOneOffPrefix = "morning-check-in-"
    public static let warmUpPrefix = "warm-up-"
    public static let bedtimePrefix = "bedtime-"
    public static let weeklyReviewPrefix = "weekly-review-"
    public static let planPrefix = "plan-"
    public static let missedDayPrefix = "missed-day-"
    public static let supplementPrefix = "supplement-"
    public static let homeStrengthPrefix = "home-strength-"
    public static let effortPrefix = "effort-"
    /// Starts with `effortPrefix`, so `effortChange` keeps one effort reminder across sessions and guided workouts.
    public static let guidedEffortPrefix = "effort-guided-"
    /// One at a time: the next rest takes its place.
    public static let gymRestIdentifier = "gym-rest"

    /// iOS keeps an app's 64 soonest pending requests and drops the rest: Apple's UILocalNotification reference, confirmed
    /// for `UNNotificationRequest` by an Apple engineer (developer forums thread 811171, January 2026).
    public static let systemLimit = 64

    /// The most missed-day nudges waiting at once (`MissedDayReminder`): about six days of an evening and a morning one.
    public static let missedDayLimit = 12

    /// The most home strength reminders waiting at once: the next days a session is expected to fit.
    public static let homeStrengthLimit = 3

    /// A one-off reminder at `date`: the same kind and minute give the same identifier, so a rebuild replaces the request
    /// instead of adding a second one.
    public static func identifier(_ prefix: String, at date: Date) -> String {
        prefix + String(Int(date.timeIntervalSince1970))
    }

    /// `kind` ("evening" or "morning") and the minute: a rebuild replaces the request.
    public static func missedDayIdentifier(_ kind: String, at date: Date) -> String {
        missedDayPrefix + kind + "-" + String(Int(date.timeIntervalSince1970))
    }

    public static func effortIdentifier(_ session: UUID) -> String {
        effortPrefix + session.uuidString
    }

    /// The workout and its end to the second: the log keeps each workout once a day, so the two find its entry.
    public static func guidedEffortIdentifier(_ workout: WorkoutID, end: Date) -> String {
        guidedEffortPrefix + workout.rawValue + "-" + String(Int(end.timeIntervalSince1970))
    }

    /// `nil` for anything the iPhone did not schedule (a watch prompt, an unknown or older identifier).
    public init?(identifier: String) {
        if identifier == Self.checkInIdentifier || identifier.dropping(Self.checkInOneOffPrefix).flatMap({ Int($0) }) != nil {
            self = .checkIn
        } else if identifier == Self.gymRestIdentifier {
            self = .gymRest
        } else if let rest = identifier.dropping(Self.guidedEffortPrefix), let dash = rest.lastIndex(of: "-"),
                  let workout = WorkoutID(rawValue: String(rest[..<dash])),
                  let seconds = Int(rest[rest.index(after: dash)...]) {
            self = .guidedEffort(workout, end: Date(timeIntervalSince1970: TimeInterval(seconds)))
        } else if let id = identifier.dropping(Self.effortPrefix).flatMap({ UUID(uuidString: String($0)) }) {
            self = .effort(id)
        } else if identifier.dropping(Self.warmUpPrefix).flatMap({ Int($0) }) != nil {
            self = .warmUp
        } else if identifier.dropping(Self.bedtimePrefix).flatMap({ Int($0) }) != nil {
            self = .bedtime
        } else if identifier.dropping(Self.weeklyReviewPrefix).flatMap({ Int($0) }) != nil {
            self = .weeklyReview
        } else if identifier.dropping(Self.supplementPrefix).flatMap({ Int($0) }) != nil {
            self = .supplements
        } else if identifier.dropping(Self.homeStrengthPrefix).flatMap({ Int($0) }) != nil {
            self = .homeStrength
        } else if identifier.hasPrefix(Self.missedDayPrefix) {
            self = .missedDay
        } else if identifier.dropping(Self.planPrefix).flatMap({ Int($0) }) != nil {
            self = .plan
        } else {
            return nil
        }
    }

    /// "Rate the effort of your last session" stays one notification: a new session without an effort takes the place of
    /// the pending reminders of sessions that started before it, and gets none when a later session already has one (a
    /// tournament day's sessions arrive together; an old one can arrive after a newer one). `pending` holds the pending
    /// requests with the start of the session an effort reminder is for (`nil` when unknown); other kinds stay.
    public static func effortChange(pending: [(identifier: String, start: Date?)], session: UUID,
                                    start: Date) -> (add: Bool, remove: [String]) {
        effortChange(pending: pending, own: effortIdentifier(session), start: start)
    }

    /// The same rule for any effort reminder, a session's or a guided workout's (`own` is its identifier).
    public static func effortChange(pending: [(identifier: String, start: Date?)], own: String,
                                    start: Date) -> (add: Bool, remove: [String]) {
        let efforts = pending.filter { $0.identifier.hasPrefix(effortPrefix) && $0.identifier != own }
        if efforts.contains(where: { ($0.start ?? .distantPast) > start }) { return (false, []) }
        return (true, efforts.map(\.identifier))
    }
}

private extension String {
    func dropping(_ prefix: String) -> Substring? {
        hasPrefix(prefix) ? dropFirst(prefix.count) : nil
    }
}
