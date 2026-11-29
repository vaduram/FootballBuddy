import AppCore
import Foundation
import Testing

/// The demo library feeds the simulator screenshots, so it should look like an amateur player.
struct DemoDataTests {
    let now = Date(timeIntervalSince1970: 1_795_900_000)

    @Test func demoAchievementsShowBothEarnedAndLocked() throws {
        let calendar = Trends.weekCalendar()
        let library = SessionLibrary(store: InMemorySessionStore())
        var settings = AppSettings()
        settings.pitches = [DemoData.pitch]
        for record in DemoData.library(now: now) {
            try library.save(record, settings: settings, now: now)
        }
        let warmUps = DemoData.warmUps(now: now)
        #expect(warmUps.count == 7)
        #expect(warmUps.allSatisfy { $0 < now })

        let report = Achievements.evaluate(AchievementInput(
            today: now, sessions: try library.summaries(), wellness: DemoData.wellness(now: now),
            sleep: DemoData.sleepNights(now: now), morningHRV: DemoData.morningHRV(now: now),
            warmUps: warmUps, hasPitch: true
        ), calendar: calendar)
        let earned = report.achievements.filter(\.isEarned).map(\.kind)
        #expect(earned.contains(.checkIn30) && earned.contains(.firstMatch) && earned.contains(.firstPitch))
        #expect(!earned.contains(.sessions10) && !earned.contains(.distance500))
    }

    @Test func demoSessionsLookLikeAnAmateur() throws {
        var settings = AppSettings()
        settings.birthYear = 1992
        settings.pitches = [DemoData.pitch]
        let library = SessionLibrary(store: InMemorySessionStore())
        for record in DemoData.library(now: now) {
            try library.save(record, settings: settings, now: now)
        }

        for summary in try library.summaries() {
            let km = summary.meters / 1000
            let topSpeed = summary.topSpeed * 3.6
            let heartRate = summary.averageHeartRate ?? 0
            let sprints = summary.sprints
            let perHour = Double(sprints) / (summary.activeSeconds / 3600)
            #expect(km / (summary.activeSeconds / 3600) > 5.5 && km / (summary.activeSeconds / 3600) < 8.5,
                    "\(summary.kind) \(km) km in \(summary.activeSeconds / 60) min")
            #expect(topSpeed > 25.2 && topSpeed < 31.5, "top speed \(topSpeed)")
            #expect(perHour > 4 && perHour < 22, "\(sprints) sprints")
            let hours = summary.activeSeconds / 3600
            let accelerationsPerHour = Double(summary.accelerations ?? 0) / hours
            let decelerationsPerHour = Double(summary.decelerations ?? 0) / hours
            #expect(accelerationsPerHour > 5 && accelerationsPerHour < 40, "\(summary.accelerations ?? 0) accelerations")
            #expect(decelerationsPerHour > 5 && decelerationsPerHour < 40, "\(summary.decelerations ?? 0) decelerations")
            #expect(heartRate > 140 && heartRate < 172, "average heart rate \(heartRate)")
            let fitness = summary.heartRateAtReferenceSpeed ?? 0
            #expect(fitness > 130 && fitness < 185, "heart rate at 8 km/h \(fitness)")
        }
    }
}
