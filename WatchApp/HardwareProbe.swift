import AppCore
import CoreMotion
import HealthKit

enum HardwareProbe {
    /// The hardware identifier of this watch (`hw.machine`, e.g. "Watch7,5"); "arm64" or similar in the simulator.
    static func model() -> String? {
        var size = 0
        guard sysctlbyname("hw.machine", nil, &size, nil, 0) == 0, size > 1 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.machine", &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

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
