import Foundation

// Rests that end on the heart rate (WORKOUTS.md §5.5): "next rep when the heart rate is down to X, but not
// before the shortest rest and at the latest after the longest". Only where the research leaves the rest open:
// - all-out work (sprints counted in metres, max intent, effort 10): the planned rest is the shortest, so the heart
//   rate can only lengthen it. Sprint power comes back with phosphocreatine, which takes minutes (Bogdanis 1995:
//   65 % after 1.5 min, 86 % after 6 min after a 30-s sprint), while a 5-s sprint hardly lifts the heart rate;
// - the rest between series of intervals (15/15, 30/30): at least half the planned rest;
// - never the short rests that are the stimulus (15/15, 30/30, the repeated-sprint set, the 1:1 minutes), the active
//   jog of the 4×4 or the small-sided game, strength, mobility or circuits, and never a fitness test.

public struct HeartRateRest: Sendable, Hashable {
    /// The next rep starts once the heart rate is at or below this.
    public var targetBpm: Int
    public var minSeconds: Int
    public var maxSeconds: Int
    /// The rest of the plan; used when there is no heart rate.
    public var plannedSeconds: Int

    public init(targetBpm: Int, minSeconds: Int, maxSeconds: Int, plannedSeconds: Int) {
        self.targetBpm = targetBpm
        self.minSeconds = minSeconds
        self.maxSeconds = maxSeconds
        self.plannedSeconds = plannedSeconds
    }

    /// For the heart-rate row: at or below the target is "on target".
    public var band: ClosedRange<Int> { 0...targetBpm }
}

extension GuidedPlan {
    /// Shorter rests are part of the stimulus and stay on the clock.
    public static let heartRateRestMinimumSeconds = 60
    /// A rest between series of intervals that are not all-out needs at least this to be worth timing by heart rate.
    public static let heartRateRestSeriesSeconds = 120

    /// A sprint counted in metres, a max-intent bout or effort 10.
    static func isAllOut(_ step: GuidedStep) -> Bool {
        step.cues.contains(.maxIntent) || (step.meters != nil && step.seconds == nil) || (step.effort?.upperBound ?? 0) >= 10
    }

    /// The rest may end on the heart rate (the rule at the top of this file).
    public func allowsHeartRateRest(_ block: GuidedBlock) -> Bool {
        guard block.kind == .rest, block.part == .main, activity == .running || activity == .cycling,
              let seconds = block.seconds, seconds >= Self.heartRateRestMinimumSeconds, block.restHeartRate == nil,
              let role = block.restRole, role != .circuit else { return false }
        if Self.isAllOut(steps[block.step]) { return true }
        return role == .sets && seconds >= Self.heartRateRestSeriesSeconds
    }

    /// At least one rest of this plan can end on the heart rate.
    public var takesHeartRateRest: Bool { blocks.contains { allowsHeartRateRest($0) } }

    /// The shortest and longest rest around a planned one (D): all-out work never below the plan, the series rests not
    /// below half of it (at least 1 min); the longest is the plan plus half of it (at least 1 min), on a 15-s step.
    public static func heartRateRest(planned: Int, allOut: Bool, targetBpm: Int) -> HeartRateRest {
        let shortest = allOut ? planned : max(heartRateRestMinimumSeconds, Int((Double(planned) / 2 / 5).rounded()) * 5)
        let longest = Int((Double(planned + max(60, planned / 2)) / 15).rounded(.up)) * 15
        return HeartRateRest(targetBpm: targetBpm, minSeconds: shortest, maxSeconds: max(longest, shortest), plannedSeconds: planned)
    }

    /// The timeline with every allowed rest ending on the heart rate; `seconds` of such a rest is its longest.
    /// `nil`: the plan's own timeline.
    public func blocks(restUntil targetBpm: Int?) -> [GuidedBlock] {
        let timeline = blocks
        guard let targetBpm else { return timeline }
        return timeline.map { block in
            guard allowsHeartRateRest(block), let planned = block.seconds else { return block }
            let rest = Self.heartRateRest(planned: planned, allOut: Self.isAllOut(steps[block.step]), targetBpm: targetBpm)
            var copy = block
            copy.heartRateRest = rest
            copy.seconds = rest.maxSeconds
            return copy
        }
    }
}

/// Decides when a heart-rate rest is over. The heart rate must stay at or below the target for `holdSeconds`, so
/// one low reading does not start the rep (D). Without a heart rate the rest keeps its planned length; a heart rate
/// that never came down and is lost after that length ends the rest as soon as the countdown allows. The rep never
/// starts before the shortest rest, and the countdown always begins `leadSeconds` before it, so the clicks and Start
/// fit in.
public struct HeartRateRestMonitor: Sendable {
    public static let holdSeconds = 5.0
    public static let leadSeconds = 5.0

    private var belowSince: Double?
    private var done = false

    public init() {}

    public mutating func reset() {
        belowSince = nil
        done = false
    }

    /// Once: the rest's new length (seconds into the block) when its countdown should start now; `nil` otherwise.
    /// `bpm` is `nil` when there is no fresh reading.
    public mutating func check(_ bpm: Double?, rest: HeartRateRest, elapsedInBlock elapsed: Double) -> Double? {
        guard !done else { return nil }
        if let bpm, bpm <= Double(rest.targetBpm) {
            if belowSince == nil { belowSince = elapsed }
        } else {
            belowSince = nil
        }
        var end: Double?
        if bpm != nil {
            if let since = belowSince, elapsed - since >= Self.holdSeconds, elapsed >= Double(rest.minSeconds) - Self.leadSeconds {
                end = max(elapsed + Self.leadSeconds, Double(rest.minSeconds))
            }
        } else if elapsed >= Double(rest.plannedSeconds) - Self.leadSeconds {
            end = max(Double(rest.plannedSeconds), elapsed + Self.leadSeconds)
        }
        guard let end, end < Double(rest.maxSeconds) else { return nil }
        done = true
        return end
    }
}
