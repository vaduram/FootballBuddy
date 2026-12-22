import AppCore
import HealthKit

extension WorkoutActivity {
    /// The HealthKit workout of a guided workout, on the watch and in "Start on watch" on the phone: running
    /// outdoors with GPS, the rest without a location, so Health does not expect a route.
    var healthConfiguration: HKWorkoutConfiguration {
        let configuration = HKWorkoutConfiguration()
        switch self {
        case .running:
            configuration.activityType = .running
            configuration.locationType = .outdoor
        case .gym:
            configuration.activityType = .functionalStrengthTraining
            configuration.locationType = .indoor
        case .core:
            configuration.activityType = .coreTraining
            configuration.locationType = .indoor
        case .cycling:
            configuration.activityType = .cycling
            configuration.locationType = .unknown
        case .swimming:
            configuration.activityType = .swimming
            configuration.locationType = .unknown
        case .mobility:
            configuration.activityType = .flexibility
            configuration.locationType = .indoor
        }
        return configuration
    }
}

/// The HealthKit workout of a gym session on the watch. Apple's type for lifting weights; the guided library workouts keep
/// functional strength training, so the watch can tell a gym launch from the phone from a guided one by the type.
enum GymHealthConfiguration {
    static var configuration: HKWorkoutConfiguration {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        return configuration
    }
}
