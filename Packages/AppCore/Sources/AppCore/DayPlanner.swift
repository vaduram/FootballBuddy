import Foundation

public enum TrainingType: String, Sendable, Equatable, CaseIterable {
    case matchDay
    case recovery
    case activation
    case light
    case moderate
    case main

    public var title: String {
        switch self {
        case .matchDay: "Match day"
        case .recovery: "Recovery"
        case .activation: "Activation"
        case .light: "Light session"
        case .moderate: "Moderate session"
        case .main: "Main training day"
        }
    }

    public var detail: String {
        switch self {
        case .matchDay: "Warm up well and play."
        case .recovery: "Rest, or 20–30 minutes of easy movement."
        case .activation: "Short and sharp: a few quick runs, low volume."
        case .light: "Easy session, technique and ball work."
        case .moderate: "Normal session with a shorter volume."
        case .main: "Hardest day of the week: intervals, sprints, games on a big pitch."
        }
    }

    var intensity: Int {
        switch self {
        case .matchDay: 4
        case .recovery: 0
        case .activation, .light: 1
        case .moderate: 2
        case .main: 3
        }
    }

    var oneStepDown: TrainingType {
        switch self {
        case .main: .moderate
        case .moderate: .light
        case .light: .recovery
        case .matchDay, .recovery, .activation: self
        }
    }
}

public struct TrainingAdvice: Sendable, Equatable {
    public var type: TrainingType
    /// Why, in plain words, so the player can judge and ignore it.
    public var reasons: [String]
    public var tip: String
}

public struct DayContext: Sendable {
    public var today: Date
    public var lastMatch: Date?
    public var nextMatch: Date?
    public var readiness: Readiness
    public var lastNightHours: Double?
    public var load: LoadTrend
    /// "vs FK Dubina" when the next match is a known fixture; named in the reasons.
    public var nextMatchLabel: String?

    public init(today: Date, lastMatch: Date?, nextMatch: Date?, readiness: Readiness, lastNightHours: Double?, load: LoadTrend,
                nextMatchLabel: String? = nil) {
        self.today = today
        self.lastMatch = lastMatch
        self.nextMatch = nextMatch
        self.readiness = readiness
        self.lastNightHours = lastNightHours
        self.load = load
        self.nextMatchLabel = nextMatchLabel
    }
}

/// Transparent rules from docs/research/SPORTS_SCIENCE.md, table 6.2. No validated model for
/// amateurs exists, so every rule says why it applied.
public enum DayPlanner {
    public static let veryShortNightHours = 6.0
    public static let congestedMatchDays = 4

    public static func advise(_ c: DayContext, calendar: Calendar) -> TrainingAdvice {
        let today = calendar.startOfDay(for: c.today)
        let sinceMatch = c.lastMatch.flatMap { days(from: $0, to: today, calendar) }
        let toMatch = c.nextMatch.flatMap { days(from: today, to: $0, calendar) }
        var reasons: [String] = []
        var type: TrainingType
        let opponent = c.nextMatchLabel.map { " (\($0))" } ?? ""

        // Schedule around matches. A match recorded today wins over today's planned date,
        // which stays set after the final whistle.
        if sinceMatch == 0 {
            type = .recovery
            reasons.append("You played a match today.")
        } else if toMatch == 0 {
            return TrainingAdvice(type: .matchDay, reasons: ["Match today\(opponent)."], tip: tip)
        } else if sinceMatch == 1 {
            type = .recovery
            reasons.append("Day after a match: recovery is still under way.")
        } else if toMatch == 1 {
            type = .activation
            reasons.append("Match tomorrow\(opponent).")
        } else if sinceMatch == 2 {
            type = .light
            reasons.append("Two days after a match.")
        } else if toMatch == 2 {
            type = .moderate
            reasons.append("Match in two days\(opponent).")
        } else {
            type = .main
            if let toMatch {
                reasons.append("Match in \(toMatch) days\(opponent): room for your hardest session.")
            } else {
                reasons.append("No match planned soon.")
            }
        }

        if let last = c.lastMatch, let next = c.nextMatch, let since = sinceMatch, let to = toMatch,
           since >= 1, to >= 1, let gap = days(from: last, to: next, calendar), gap <= congestedMatchDays {
            type = to == 1 ? .activation : .recovery
            reasons.append("Two matches within \(gap) days: only recovery and activation in between.")
        }

        // Readiness
        switch c.readiness.level {
        case .orange:
            let lowered = type.oneStepDown
            if lowered != type {
                type = lowered
                reasons.append("One readiness sign is off, so one step easier.")
            }
        case .red:
            if type.intensity > TrainingType.light.intensity {
                type = .light
            }
            reasons.append("Several readiness signs are off: keep it easy or rest.")
        case .unknown:
            reasons.append("Not enough data for readiness yet.")
        case .green:
            break
        }

        if let hours = c.lastNightHours, hours < veryShortNightHours, type.intensity > TrainingType.light.intensity {
            type = .light
            reasons.append("Short night (\(ReadinessCalculator.hoursText(hours))): keep it shorter and easier.")
        }

        if c.load.isWellAbove, type.intensity > TrainingType.moderate.intensity {
            type = .moderate
            reasons.append("This week's load is well above your usual week: no extra hard session.")
        }

        return TrainingAdvice(type: type, reasons: reasons, tip: tip)
    }

    public static let tip = "Warm up with the FIFA 11+ programme; Nordic hamstring curls belong in your week."

    private static func days(from: Date, to: Date, _ calendar: Calendar) -> Int? {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day
    }
}
