/// The best top speed and longest sprint of the sessions the phone knows, for the praise on the watch's summary. Each is
/// there only with the history a personal best needs (`Achievements.personalBest`).
public struct FootballBests: Codable, Sendable, Equatable {
    /// m/s.
    public var topSpeed: Double?
    public var longestSprintMeters: Double?

    public init(topSpeed: Double? = nil, longestSprintMeters: Double? = nil) {
        self.topSpeed = topSpeed
        self.longestSprintMeters = longestSprintMeters
    }

    public init(_ summaries: [SessionSummary]) {
        let sorted = summaries.sorted { $0.startDate < $1.startDate }
        func best(_ margin: Double, _ value: (SessionSummary) -> Double) -> Double? {
            let found = Achievements.personalBest(sorted, margin: margin, value: value)
            return found.count >= Achievements.personalBestHistory ? found.best : nil
        }
        self.init(topSpeed: best(Achievements.topSpeedMargin) { $0.robustTopSpeed },
                  longestSprintMeters: best(Achievements.sprintMargin) { $0.longestSprintMeters })
    }
}

/// The one summary after a match, a training, a run or a planned workout: one big number, up to two under it, and praise
/// only when an existing rule says so.
public struct SavedSummary: Sendable, Equatable {
    public enum Figure: Sendable, Equatable {
        case distance(meters: Double)
        case time(seconds: Double)
        case minutes(Int)
        case sprints(Int)
        /// m/s.
        case topSpeed(Double)
        case heartRate(Double)
        case pace(secondsPerKilometer: Double)
        case blocks(done: Int, total: Int)
        case effort(Int)
    }

    public enum Praise: Sendable, Equatable {
        case topSpeed, longestSprint, goalReached, planDone
    }

    public var big: Figure
    public var pair: [Figure]
    public var praise: Praise?

    public init(big: Figure, pair: [Figure] = [], praise: Praise? = nil) {
        self.big = big
        self.pair = pair
        self.praise = praise
    }

    /// A match or a training. Without a GPS track the played time is the big number.
    public static func session(seconds: Double, meters: Double, sprints: Int, topSpeed: Double, heartRate: Double?,
                               praise: Praise?) -> SavedSummary {
        guard meters > 0 else {
            return SavedSummary(big: .time(seconds: seconds), pair: heartRate.map { [.heartRate($0)] } ?? [])
        }
        return SavedSummary(big: .distance(meters: meters), pair: [.sprints(sprints), .topSpeed(topSpeed)], praise: praise)
    }

    /// The same rule as the phone's personal best badges: better than all earlier sessions by the badge's margin.
    public static func praise(topSpeed: Double, longestSprintMeters: Double, bests: FootballBests?) -> Praise? {
        if let best = bests?.topSpeed, topSpeed >= best + Achievements.topSpeedMargin { return .topSpeed }
        if let best = bests?.longestSprintMeters, longestSprintMeters >= best + Achievements.sprintMargin { return .longestSprint }
        return nil
    }

    /// A run or a planned workout. `run` is there once the watch has put the GPS numbers together.
    public static func workout(_ result: GuidedResult, run: GuidedRunRecord?, own: MyRun?) -> SavedSummary {
        let praise = praise(result, own: own)
        if let run, let meters = run.meters, meters > 0 {
            let pace: [Figure] = run.averagePaceSeconds.map { [.pace(secondsPerKilometer: $0)] } ?? []
            return SavedSummary(big: .distance(meters: meters), pair: [.time(seconds: run.seconds)] + pace, praise: praise)
        }
        var pair: [Figure] = []
        if own == nil, result.totalWork > 0 { pair.append(.blocks(done: result.completedWork, total: result.totalWork)) }
        // A mobility set's effort is fixed, not the player's rating.
        if result.mobility == nil, let effort = result.effort { pair.append(.effort(effort)) }
        return SavedSummary(big: .minutes(result.minutes), pair: pair, praise: praise)
    }

    /// Skipped blocks are not completed ones. An open run ends whenever the player likes, and a pacer's time is not judged.
    static func praise(_ result: GuidedResult, own: MyRun?) -> Praise? {
        guard result.totalWork > 0, result.completedWork >= result.totalWork else { return nil }
        guard let own else { return .planDone }
        switch own.quickGoal {
        case .time, .distance, .energy: return .goalReached
        case .open, .pacer, nil: return nil
        }
    }
}
