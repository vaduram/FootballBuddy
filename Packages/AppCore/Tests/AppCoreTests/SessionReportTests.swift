import AppCore
import Testing

struct SessionReportTests {
    @Test func demoSessionIsPlausible() throws {
        let report = DemoData.report

        #expect(report.duration == Double(DemoData.durationSeconds))
        // ~9 km/h average over ten minutes plus six 5 s sprints
        #expect(report.movement.meters > 1300 && report.movement.meters < 1800)
        #expect(report.movement.sprints.count >= 3)
        #expect(isClose(report.movement.topSpeed * 3.6, 27, tolerance: 0.5))
        let heartRate = try #require(report.heartRate)
        #expect(heartRate.maximum < DemoData.maxHeartRate)
    }
}

struct FormatTests {
    @Test func kilometers() {
        #expect(Format.kilometers(1234) == "1.23 km")
    }

    @Test func speed() {
        #expect(Format.speedKmh(7.5) == "27.0 km/h")
    }

    @Test func bpm() {
        #expect(Format.bpm(151.6) == "152 bpm")
    }

    @Test(arguments: [(0.0, "0:00"), (309.0, "5:09"), (3600.0, "1:00:00"), (3909.4, "1:05:09")])
    func duration(seconds: Double, expected: String) {
        #expect(Format.duration(seconds) == expected)
    }
}
