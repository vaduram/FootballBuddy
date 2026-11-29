import Foundation

// The last four weeks against the four before, in words. Descriptive only: no acute:chronic ratio and
// no risk zones (docs/research/SPORTS_SCIENCE.md 3.2, docs/research/DAY_PLANNING.md section 3).

public struct TrainingStatus: Sendable, Equatable {
    public enum Direction: Sendable, Equatable {
        case rising, steady, falling
    }

    /// `nil` until there are sessions in both four-week windows.
    public var load: Direction?
    public var weeklyLoad: Double
    public var previousWeeklyLoad: Double?
    /// Heart rate at the reference speed; `falling` means lower, which usually means fitter.
    public var fitness: Direction?
    public var fitnessBefore: Double?
    public var fitnessNow: Double?
    public var sessionsPerWeek: Double

    public static let windowDays = 28
    static let risingRatio = 1.2
    static let fallingRatio = 0.8
    /// Changes under ~2 % of a running heart rate are inside the test noise (SPORTS_SCIENCE.md 4.2, R28).
    static let fitnessChangeBpm = 3.0
    static let minimumFitnessValues = 2
    static let minimumPreviousSessions = 2

    public static func compute(sessions: [SessionSummary], now: Date) -> TrainingStatus {
        let window = Double(windowDays) * 86_400
        let recentStart = now.addingTimeInterval(-window)
        let previousStart = now.addingTimeInterval(-2 * window)
        let recent = sessions.filter { $0.startDate > recentStart && $0.startDate <= now }
        let previous = sessions.filter { $0.startDate > previousStart && $0.startDate <= recentStart }
        let weeks = Double(windowDays) / 7

        let weekly = recent.compactMap(\.load).reduce(0, +) / weeks
        var load: Direction?
        var previousWeekly: Double?
        // The earlier window only counts when the history reaches back to its start.
        if let first = sessions.map(\.startDate).min(), first <= previousStart.addingTimeInterval(4 * 86_400),
           previous.filter({ $0.load != nil }).count >= minimumPreviousSessions {
            let before = previous.compactMap(\.load).reduce(0, +) / weeks
            if before > 0 {
                previousWeekly = before
                let ratio = weekly / before
                load = ratio > risingRatio ? .rising : ratio < fallingRatio ? .falling : .steady
            }
        }

        let fitnessBefore = Stats.median(previous.compactMap(\.heartRateAtReferenceSpeed))
        let fitnessNow = Stats.median(recent.compactMap(\.heartRateAtReferenceSpeed))
        var fitness: Direction?
        if previous.compactMap(\.heartRateAtReferenceSpeed).count >= minimumFitnessValues,
           recent.compactMap(\.heartRateAtReferenceSpeed).count >= minimumFitnessValues,
           let fitnessBefore, let fitnessNow {
            let change = fitnessNow - fitnessBefore
            fitness = change <= -fitnessChangeBpm ? .falling : change >= fitnessChangeBpm ? .rising : .steady
        }

        return TrainingStatus(load: load, weeklyLoad: weekly, previousWeeklyLoad: previousWeekly, fitness: fitness,
                              fitnessBefore: fitness == nil ? nil : fitnessBefore, fitnessNow: fitness == nil ? nil : fitnessNow,
                              sessionsPerWeek: Double(recent.count) / weeks)
    }

    /// One sentence: load, fitness marker, sessions per week.
    public func headline(language: AppLanguage = .current) -> String {
        let s = L10n.plan(language)
        let speed = Int(FitnessAnalyzer.referenceSpeedKmh)
        var parts: [String] = []
        switch load {
        case .rising: parts.append(s.fragLoadRising)
        case .steady: parts.append(s.fragLoadSteady)
        case .falling: parts.append(s.fragLoadFalling)
        case nil: break
        }
        switch fitness {
        case .falling: parts.append(s.fragFitnessLower(speed))
        case .rising: parts.append(s.fragFitnessHigher(speed))
        case .steady: parts.append(s.fragFitnessSame(speed))
        case nil: break
        }
        parts.append(s.fragSessions(Format.number(sessionsPerWeek, digits: 1, language: language)))
        if load == nil { parts.append(s.fragLearning) }
        return s.statusHeadline(parts.joined(separator: ", "))
    }

    public func details(language: AppLanguage = .current) -> [String] {
        let s = L10n.plan(language)
        var lines = [previousWeeklyLoad.map { s.detailLoad(Int(weeklyLoad.rounded()), Int($0.rounded())) }
            ?? s.detailLoadNoHistory(Int(weeklyLoad.rounded()))]
        if let fitnessBefore, let fitnessNow {
            lines.append(s.detailFitness(Int(FitnessAnalyzer.referenceSpeedKmh), Int(fitnessBefore.rounded()),
                                         Int(fitnessNow.rounded())))
        }
        return lines
    }
}
