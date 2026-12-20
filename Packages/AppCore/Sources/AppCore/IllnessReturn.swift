import Foundation

// Illness in two levels and the test session after it (docs/research/SAFETY_CARDS.md, part 1). The levels and the test
// session follow the IOC consensus on acute respiratory infections (Schwellnus 2022): expert consensus, not validated. The
// consensus describes the self-test for light infections; for whole-body symptoms it puts the return under a doctor's care,
// and the offer text says so. The app never says "you can train"; the player may decline.

/// What the player picks when "I feel ill" is on.
public enum IllnessLevel: String, Codable, Sendable, CaseIterable {
    /// Only nose and throat: blocked or runny nose, sneezing, sore throat.
    case cold
    /// Fever, chills, muscle aches, shortness of breath, chest pressure, a pounding heart at rest, a strong cough.
    case wholeBody
}

public enum IllnessCheck: String, Codable, Sendable {
    case clear
    case symptoms
}

/// The last illness and what the player did about the test session after it. Kept in `AppSettings`, so backups carry it.
public struct IllnessReturn: Codable, Sendable, Hashable {
    /// The stored day of the last day marked ill.
    public var lastIllDay: Date
    public var level: IllnessLevel?
    /// The player chose not to do a test session.
    public var declined: Bool?
    /// When the player said the test session was done.
    public var testDone: Date?
    /// The check after 10–20 minutes.
    public var shortCheck: IllnessCheck?
    /// The check after 24 hours.
    public var dayCheck: IllnessCheck?
    /// The day a check named symptoms: that day stays a rest day.
    public var stoppedOn: Date?

    public init(lastIllDay: Date, level: IllnessLevel? = nil) {
        self.lastIllDay = lastIllDay
        self.level = level
    }

    /// Days after the last ill day when an unanswered offer lapses, so that a player who never answers is not held back for good.
    /// A design choice, not from the consensus.
    public static let offerLapsesAfterDays = 14
    /// The test session: 60–70 % of the usual intensity (IOC 2022, checklist 1).
    public static let testIntensityPercent = 60...70
    /// The first check, minutes after the start.
    public static let shortCheckMinutes = 10...20
    public static let dayCheckHours = 24

    public enum Stage: Sendable, Equatable {
        case none
        /// Today is marked ill.
        case ill(IllnessLevel?)
        /// A check named symptoms today.
        case stoppedToday
        /// Not ill any more; the test session is offered.
        case offered
        /// The test session is done; the check after 10–20 minutes is due.
        case shortCheckDue
        /// The first check is clear; the check after 24 hours is not due yet.
        case waitingForDayCheck
        case dayCheckDue

        /// The plan stays at light at most until the test session and its checks are done or declined.
        public var holdsBack: Bool {
            switch self {
            case .offered, .shortCheckDue, .waitingForDayCheck, .dayCheckDue: true
            case .none, .ill, .stoppedToday: false
            }
        }

        /// A rest day.
        public var rests: Bool {
            switch self {
            case .ill, .stoppedToday: true
            default: false
            }
        }
    }

    /// The record after a check-in is saved. A day marked ill starts (or keeps) the record; a day saved without it removes a
    /// record made the same day, so a slip of the switch leaves nothing behind.
    public static func updated(_ record: IllnessReturn?, with entry: WellnessEntry, calendar: Calendar) -> IllnessReturn? {
        if entry.ill == true {
            if var record, Days.stampDay(record.lastIllDay, calendar) == Days.stampDay(entry.day, calendar) {
                record.level = entry.illness
                return record
            }
            return IllnessReturn(lastIllDay: entry.day, level: entry.illness)
        }
        if let record, Days.stampDay(record.lastIllDay, calendar) == Days.stampDay(entry.day, calendar) { return nil }
        return record
    }

    public static func stage(_ record: IllnessReturn?, todayIll: Bool, now: Date, calendar: Calendar) -> Stage {
        let today = Days.day(now, calendar)
        if todayIll { return .ill(record?.level) }
        guard let record else { return .none }
        let since = today - Days.stampDay(record.lastIllDay, calendar)
        guard since >= 1, since <= offerLapsesAfterDays else { return .none }
        if record.declined == true { return .none }
        if let stopped = record.stoppedOn, Days.day(stopped, calendar) == today { return .stoppedToday }
        guard let done = record.testDone else { return .offered }
        guard let short = record.shortCheck else { return .shortCheckDue }
        if short == .symptoms { return .offered }
        guard let day = record.dayCheck else {
            return now.timeIntervalSince(done) >= Double(dayCheckHours) * 3600 ? .dayCheckDue : .waitingForDayCheck
        }
        return day == .symptoms ? .offered : .none
    }

    public func stage(todayIll: Bool, now: Date, calendar: Calendar) -> Stage {
        Self.stage(self, todayIll: todayIll, now: now, calendar: calendar)
    }

    // MARK: The player's answers

    public func declining() -> IllnessReturn {
        var copy = self
        copy.declined = true
        return copy
    }

    public func testSessionDone(at date: Date) -> IllnessReturn {
        var copy = self
        copy.testDone = date
        copy.shortCheck = nil
        copy.dayCheck = nil
        return copy
    }

    /// A check that names symptoms ends the test: today rests and the test session is offered again later.
    public func answeringShortCheck(_ answer: IllnessCheck, now: Date) -> IllnessReturn {
        var copy = self
        copy.shortCheck = answer
        if answer == .symptoms { copy.stop(now) }
        return copy
    }

    public func answeringDayCheck(_ answer: IllnessCheck, now: Date) -> IllnessReturn {
        var copy = self
        copy.dayCheck = answer
        if answer == .symptoms { copy.stop(now) }
        return copy
    }

    private mutating func stop(_ now: Date) {
        stoppedOn = now
        testDone = nil
    }

    // MARK: Ceilings

    /// The day type the plan, the week plan and the library may not exceed: `existing` or light, whichever is lower.
    public static func ceiling(_ stage: Stage, existing: TrainingType?) -> TrainingType? {
        guard stage.holdsBack else { return existing }
        guard let existing else { return .light }
        return existing.intensity <= TrainingType.light.intensity ? existing : .light
    }
}

extension SafetyStrings {
    /// The text of the offer after an illness. The consensus describes the self-test for a light infection only, so only a cold
    /// gets it; whole-body symptoms, and an illness saved without a level, get the sentence about a doctor's care.
    public func offerText(after level: IllnessLevel?) -> String {
        level == .cold ? offerBody : offerBodyWholeBody
    }
}

extension WellnessEntry {
    /// The level the player picked with "I feel ill"; `nil` for days saved before there were two levels.
    public var illnessLevel: IllnessLevel? { ill == true ? illness : nil }
}
