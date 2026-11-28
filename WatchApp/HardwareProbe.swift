import AppCore
import CoreMotion
import HealthKit

enum HardwareProbe {
    static func current() -> DeviceCapabilities {
        DeviceCapabilities(
            heartRate: HKHealthStore.isHealthDataAvailable(),
            // Every watch that runs watchOS 10 has GPS.
            gps: true,
            highRateMotion: CMBatchedSensorManager.isAccelerometerSupported
                && CMBatchedSensorManager.isDeviceMotionSupported
        )
    }
}
