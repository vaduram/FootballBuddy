import AppCore
import Testing

struct CapabilitiesTests {
    @Test func watchWithoutHighRateMotionGetsEverythingButKicks() {
        let watch = DeviceCapabilities(heartRate: true, gps: true, highRateMotion: false)

        #expect(watch.features == [.distance, .speedZones, .sprints, .heatmap, .heartRate, .heartRateZones])
    }

    @Test func allSensorsEnableEveryFeature() {
        let watch = DeviceCapabilities(heartRate: true, gps: true, highRateMotion: true)

        #expect(watch.features == Feature.allCases)
    }

    @Test func noHeartRateSensorHidesHeartRateFeatures() {
        let watch = DeviceCapabilities(heartRate: false, gps: true, highRateMotion: false)

        #expect(!watch.supports(.heartRate) && !watch.supports(.heartRateZones))
        #expect(watch.supports(.distance))
    }
}
