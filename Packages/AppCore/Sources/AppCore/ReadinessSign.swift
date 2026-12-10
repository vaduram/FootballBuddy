import Foundation

/// The signs the readiness light and score are made of. The raw values are the `ReadinessComponent.id`s the stored
/// snapshots and the widgets carry. "ill" is not a sign: it is a pseudo-contribution to the score.
public enum ReadinessSign: String, CaseIterable, Sendable {
    case wellness, sleep, restingHR, hrv

    /// Decision 3: check-in, sleep and the heart one third each; resting HR and HRV split the heart's third.
    public var weight: Double {
        switch self {
        case .wellness, .sleep: 1.0 / 3
        case .restingHR, .hrv: 1.0 / 6
        }
    }

    /// The `PersonalInsight.id` and `MetricExplanation.id` of the same sign.
    public var insightID: String {
        switch self {
        case .wellness: "checkIn"
        case .sleep: "sleep"
        case .restingHR: "restingHeartRate"
        case .hrv: "hrv"
        }
    }
}
