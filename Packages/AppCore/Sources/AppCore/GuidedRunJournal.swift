import Foundation

// A guided workout on the watch, kept on disk while it runs, so a crash neither loses it nor ends it. Two files: the state
// (small, replaced as a whole) and the samples (appended, one JSON line a write).

/// Everything the watch needs to go on with the workout, apart from the samples.
public struct GuidedRunState: Codable, Sendable {
    public var savedAt: Date
    public var plan: GuidedPlan
    public var run: GuidedRun
    public var runID: UUID
    public var sessionStart: Date
    public var pausedTotal: Double
    public var pausedAt: Date?
    /// GPS metres of the pauses so far, and at the start of the open one.
    public var pausedMeters: Double
    public var pauseStartMeters: Double
    /// Active seconds at which the plan ended; `nil` while it runs.
    public var freeStart: Double?
    public var metersAtPlanEnd: Double
    public var blockWallStart: Double
    public var segmentStarts: [Int: Double]
    public var splits: RunSplitTracker
    public var halfwayCued: Bool
    /// The same workout was already done today.
    public var isRepeat: Bool
    public var steps: Int?
    public var kcal: Double?
    /// The part of them from Health workouts that ended before the present one.
    public var stepBase: Int
    public var kcalBase: Double
    public var strapSamples: Int
    public var watchSamples: Int
    /// The workout ended; only sending it is left.
    public var result: GuidedResult?

    public init(savedAt: Date, plan: GuidedPlan, run: GuidedRun, runID: UUID, sessionStart: Date, pausedTotal: Double = 0,
                pausedAt: Date? = nil, pausedMeters: Double = 0, pauseStartMeters: Double = 0, freeStart: Double? = nil,
                metersAtPlanEnd: Double = 0, blockWallStart: Double = 0, segmentStarts: [Int: Double] = [:],
                splits: RunSplitTracker = RunSplitTracker(), halfwayCued: Bool = false, isRepeat: Bool = false, steps: Int? = nil,
                kcal: Double? = nil, stepBase: Int = 0, kcalBase: Double = 0, strapSamples: Int = 0, watchSamples: Int = 0, result: GuidedResult? = nil) {
        self.savedAt = savedAt
        self.plan = plan
        self.run = run
        self.runID = runID
        self.sessionStart = sessionStart
        self.pausedTotal = pausedTotal
        self.pausedAt = pausedAt
        self.pausedMeters = pausedMeters
        self.pauseStartMeters = pauseStartMeters
        self.freeStart = freeStart
        self.metersAtPlanEnd = metersAtPlanEnd
        self.blockWallStart = blockWallStart
        self.segmentStarts = segmentStarts
        self.splits = splits
        self.halfwayCued = halfwayCued
        self.isRepeat = isRepeat
        self.steps = steps
        self.kcal = kcal
        self.stepBase = stepBase
        self.kcalBase = kcalBase
        self.strapSamples = strapSamples
        self.watchSamples = watchSamples
        self.result = result
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    /// `nil` also for a state another version of the app wrote.
    public static func decode(_ data: Data?) -> GuidedRunState? {
        guard let state = data.flatMap({ try? JSONDecoder().decode(GuidedRunState.self, from: $0) }),
              state.run.isFinished || state.run.blocks.indices.contains(state.run.index) else { return nil }
        return state
    }

    public enum Recovery: Equatable, Sendable {
        /// The app was away for a moment.
        case carryOn
        /// The watch was off: the workout ends where the state was saved, not hours later.
        case end
        /// It had ended already.
        case send
    }

    public func recovery(now: Date) -> Recovery {
        if result != nil { return .send }
        let away = now.timeIntervalSince(savedAt)
        return away >= 0 && away <= InterruptedSession.resumeGapSeconds ? .carryOn : .end
    }
}

/// The samples of a guided workout.
public struct GuidedRunSamples: Codable, Sendable, Equatable {
    public var locations: [LocationSample]
    public var heartRates: [HeartRateSample]
    public var blocks: [GuidedBlockMark]

    public init(locations: [LocationSample] = [], heartRates: [HeartRateSample] = [], blocks: [GuidedBlockMark] = []) {
        self.locations = locations
        self.heartRates = heartRates
        self.blocks = blocks
    }

    /// Without what was written after the state: a block marked there is still running in it.
    public func upTo(_ time: Double) -> GuidedRunSamples {
        GuidedRunSamples(locations: locations.filter { $0.time <= time }, heartRates: heartRates.filter { $0.time <= time },
                         blocks: blocks.filter { $0.end <= time })
    }

    public var isEmpty: Bool { locations.isEmpty && heartRates.isEmpty && blocks.isEmpty }

    /// One line of the journal.
    public func line() throws -> Data { try JSONEncoder().encode(self) + Data([0x0A]) }

    /// All lines together. A line cut short by a power cut is left out; the ones around it stay.
    public static func replay(_ data: Data) -> GuidedRunSamples {
        let decoder = JSONDecoder()
        return data.split(separator: 0x0A).reduce(into: GuidedRunSamples()) { all, line in
            guard let part = try? decoder.decode(GuidedRunSamples.self, from: Data(line)) else { return }
            all.locations += part.locations
            all.heartRates += part.heartRates
            all.blocks += part.blocks
        }
    }
}
