import Foundation

/// What the player sets on the watch's plan screen, kept on the watch: a target pace per workout for its steady runs,
/// whether pace taps are on (they are by default), and whether rests end on the heart rate (WORKOUTS.md §5.4–5.5).
public struct GuidedOptions: Codable, Sendable, Equatable {
    public static let storageKey = "guidedOptions"
    /// The pace picker, in half km/h. From 6 km/h (decision H9, 4 Dec 2026): below 4 km/h counts as stopped
    /// (`PaceNudger.stoppedKmh`), so a 5 km/h target would hardly ever get "speed up".
    public static let paceRange = 6.0...16.0
    public static let paceStep = 0.5
    /// The rest target picker, bpm.
    public static let restTargetRange = 90...160
    public static let restTargetStep = 5
    /// The default rest target as a share of max heart rate: the heart-rate return used by Laursen 2002 (§5.5).
    public static let restTargetPercent = 65.0

    /// km/h by `WorkoutID.rawValue`.
    public var paceKmh: [String: Double]
    public var paceHaptics: PaceHapticStyle
    public var restByHeartRate: Bool
    /// `nil`: `restTargetPercent` of the max heart rate.
    public var restTargetBpm: Int?

    public init(paceKmh: [String: Double] = [:], paceHaptics: PaceHapticStyle = .taps, restByHeartRate: Bool = false,
                restTargetBpm: Int? = nil) {
        self.paceKmh = paceKmh
        self.paceHaptics = paceHaptics
        self.restByHeartRate = restByHeartRate
        self.restTargetBpm = restTargetBpm.map(Self.clampedRestTarget)
    }

    enum CodingKeys: String, CodingKey {
        case paceKmh = "p", paceHaptics = "h3", restByHeartRate = "r", restTargetBpm = "t"
    }

    /// A field this version does not know (from a newer app) is dropped, not fatal.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // A pace kept from before H9 (5 or 5.5 km/h) reads as the lowest one offered now.
        paceKmh = ((try? c.decodeIfPresent([String: Double].self, forKey: .paceKmh)) ?? [:])
            .compactMapValues { $0.isFinite ? Self.clampedPace($0) : nil }
        // Martin, 22 Dec 2026: taps are on by default. Most watches had saved "off" under "h2", which was the old default and
        // not a choice, so "h3" replaced it (as "h2" replaced "h"). A style from a newer app: on.
        paceHaptics = (try? c.decodeIfPresent(PaceHapticStyle.self, forKey: .paceHaptics)) ?? .taps
        restByHeartRate = (try? c.decodeIfPresent(Bool.self, forKey: .restByHeartRate)) ?? false
        let target: Int? = (try? c.decodeIfPresent(Int.self, forKey: .restTargetBpm)) ?? nil
        restTargetBpm = target.map(Self.clampedRestTarget)
    }

    public func pace(for workout: WorkoutID) -> Double? { paceKmh[workout.rawValue] }

    /// Rounded to the picker's step and kept in its range; `nil` removes the target.
    public mutating func setPace(_ kmh: Double?, for workout: WorkoutID) {
        guard let kmh, kmh.isFinite else {
            paceKmh[workout.rawValue] = nil
            return
        }
        paceKmh[workout.rawValue] = Self.clampedPace(kmh)
    }

    /// Rounded to the picker's step and kept in its range.
    public static func clampedPace(_ kmh: Double) -> Double {
        let stepped = (kmh / paceStep).rounded() * paceStep
        return min(paceRange.upperBound, max(paceRange.lowerBound, stepped))
    }

    public static func clampedRestTarget(_ bpm: Int) -> Int {
        let stepped = Int((Double(bpm) / Double(restTargetStep)).rounded()) * restTargetStep
        return min(restTargetRange.upperBound, max(restTargetRange.lowerBound, stepped))
    }

    /// 65 % of the max heart rate on the picker's step; the app's fallback max without one.
    public static func defaultRestTarget(maxHeartRate: Double?) -> Int {
        let max = maxHeartRate.flatMap { $0 > 0 ? $0 : nil } ?? AppSettings.fallbackMaxHeartRate
        return clampedRestTarget(Int((max * restTargetPercent / 100).rounded()))
    }

    public func restTarget(maxHeartRate: Double?) -> Int { restTargetBpm ?? Self.defaultRestTarget(maxHeartRate: maxHeartRate) }

    /// The bpm the rests of `plan` end at, or `nil` for rests on the clock.
    public func restUntil(_ plan: GuidedPlan, fallbackMaxHeartRate: Double? = nil) -> Int? {
        guard restByHeartRate, plan.takesHeartRateRest else { return nil }
        return restTarget(maxHeartRate: plan.maxHeartRate ?? fallbackMaxHeartRate)
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(self) }

    public static func decode(_ data: Data?) -> GuidedOptions {
        guard let data, let options = try? JSONDecoder().decode(GuidedOptions.self, from: data) else { return GuidedOptions() }
        return options
    }
}

extension Exercise {
    /// Runs the player may give a target pace: continuous or long bouts at an even speed.
    public var isSteadyRun: Bool { self == .easyRun || self == .recoveryJog || self == .hardRun }
}

extension GuidedPlan {
    /// The plan has a main-set steady run without a pace of its own, long enough for pace taps.
    public var takesPaceTarget: Bool {
        usesGPS && steps.contains { step in
            step.own == nil && step.part == .main && step.exercise.isSteadyRun && step.paceKmh == nil && PaceNudger.guides(blockSeconds: step.seconds)
        }
    }

    /// The pace a work block is run at: the plan's own (from VIFT) or the player's for a steady run of the main set.
    public func paceTarget(_ block: GuidedBlock, custom: Double?) -> ClosedRange<Double>? {
        guard usesGPS, block.kind == .work, steps.indices.contains(block.step) else { return nil }
        let step = steps[block.step]
        if let pace = step.paceKmh { return pace }
        guard let custom, step.own == nil, step.part == .main, step.exercise.isSteadyRun else { return nil }
        return custom...custom
    }
}
