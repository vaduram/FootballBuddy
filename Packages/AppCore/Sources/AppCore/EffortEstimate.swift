import Foundation

// The effort the app fills in from the data (docs/research/algorithms/IMPLEMENTED_LOAD.md, "Effort filled in from the
// data"): the effort pickers open on it, and a skipped question after a guided or gym session saves it, flagged
// (`ActivityLogEntry.effortEstimated`). It is never the player's rating, so nothing learns from a flagged one.

/// What the watch needs to work out the effort the iPhone would estimate from the same heart rate. The maximum heart
/// rate is `WatchSettings.maxHeartRate`.
public struct EffortScale: Codable, Sendable, Equatable {
    public var restingHeartRate: Double
    /// `LoadCalibration.ratio`: effort × minutes per TRIMP unit.
    public var ratio: Double
    /// The women's TRIMP weighting; absent means the men's.
    public var womenWeighting: Bool?

    public init(restingHeartRate: Double = LoadCalibration.defaultRestingHeartRate, ratio: Double = LoadCalibration.defaultRatio,
                womenWeighting: Bool? = nil) {
        self.restingHeartRate = restingHeartRate
        self.ratio = ratio
        self.womenWeighting = womenWeighting
    }

    public init(_ calibration: LoadCalibration) {
        self.init(restingHeartRate: calibration.restingHeartRate, ratio: calibration.ratio,
                  womenWeighting: calibration.weighting == .women ? true : nil)
    }

    public var weighting: TRIMPWeighting { womenWeighting == true ? .women : .men }
}

public enum EffortEstimate {
    /// What the pickers open on without any data.
    public static let fallback = 5
    public static let range = 1...10

    static func clamped(_ value: Int) -> Int { min(range.upperBound, max(range.lowerBound, value)) }

    /// The inverse of the heart-rate load: `ratio × TRIMP` is effort × minutes, `minutes` the whole recorded session.
    public static func fromHeartRate(trimp: Double, minutes: Double, ratio: Double) -> Int? {
        guard trimp > 0, minutes > 0, ratio > 0 else { return nil }
        return clamped(Int((ratio * trimp / minutes).rounded()))
    }

    /// `nil` when the heart rate fails the quality gate of `BanisterTRIMP`.
    public static func fromHeartRate(_ profile: HeartRateProfile, minutes: Double, maxHeartRate: Double, scale: EffortScale) -> Int? {
        BanisterTRIMP.load(profile, restingHeartRate: scale.restingHeartRate, maxHeartRate: maxHeartRate, weighting: scale.weighting)
            .flatMap { fromHeartRate(trimp: $0.trimp, minutes: minutes, ratio: scale.ratio) }
    }

    /// From samples of any source. `seconds` is the whole recording; without `intervals` all of it is active, so a heart
    /// rate missing for part of it counts as a gap.
    public static func fromHeartRate(samples: [HeartRateSample], intervals: [ActiveInterval] = [], seconds: Double,
                                     maxHeartRate: Double, scale: EffortScale) -> Int? {
        let active = intervals.isEmpty ? [ActiveInterval(period: 0, start: 0, end: seconds)] : intervals
        return HeartRateProfile.build(samples: samples, intervals: active)
            .flatMap { fromHeartRate($0, minutes: seconds / 60, maxHeartRate: maxHeartRate, scale: scale) }
    }

    /// A gym or strength session (design choice D): the upper end of the set's target effort, one more when most rated
    /// sets were hard, one less when most were easy. Heart rate is not used: it says little about heavy sets.
    public static func gym(target: ClosedRange<Int>, ratings: [SetRating]) -> Int {
        let hard = ratings.filter { $0 == .hard }.count, easy = ratings.filter { $0 == .easy }.count
        let step = 2 * hard > ratings.count ? 1 : 2 * easy > ratings.count ? -1 : 0
        return clamped(target.upperBound + step)
    }

    public static func gym(_ state: GymSessionState) -> Int {
        gym(target: GymRules.classify(state.performedPlan).targetEffort, ratings: state.logs.flatMap(\.sets).compactMap(\.rating))
    }
}

extension GuidedPlan {
    /// Cardio only: in strength and core blocks and mobility sets heart rate says little about how hard it was.
    public var estimatesEffortFromHeartRate: Bool {
        mobility == nil && (activity == .running || activity == .cycling || activity == .swimming)
    }

    /// Repeated bouts with a rest between them in the main part.
    var hasIntervals: Bool {
        steps.contains { $0.part == .main && ($0.bouts > 1 && $0.rest != nil || $0.sets > 1 && $0.setRest != nil) }
    }

    /// The heart-rate estimate for this plan. Warm-up and rests pull the average of an interval session down, so when
    /// its work was done (at most as many blocks missing as the cool-down has) it reads at least the lower end of the plan's
    /// target effort (design choice D).
    public func effortEstimate(heartRate estimate: Int, completedWork: Int, totalWork: Int) -> Int {
        let coolDown = blocks.filter { $0.part == .coolDown && $0.kind == .work }.count
        guard hasIntervals, completedWork > 0, completedWork >= totalWork - coolDown else { return estimate }
        return max(estimate, EffortEstimate.clamped(targetEffort.lowerBound))
    }
}
