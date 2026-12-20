import AppCore
import Foundation
import Testing

/// The demo library feeds the simulator screenshots, so it should look like an amateur player.
struct DemoDataTests {
    let now = Date(timeIntervalSince1970: 1_795_900_000)
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "Europe/Prague")!)

    /// The same instant (Saturday 28 Nov 2026, 22:06 in Prague, Sunday 06:06 on Kiritimati) in four zones: the demo's counts must not
    /// depend on where the machine is.
    @Test(arguments: ["Europe/Prague", "UTC", "America/Los_Angeles", "Pacific/Kiritimati"])
    func demoAchievementsShowBothEarnedAndLocked(_ zone: String) throws {
        let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: zone)!)
        let library = SessionLibrary(store: InMemorySessionStore())
        var settings = AppSettings()
        settings.pitches = [DemoData.pitch]
        for record in DemoData.library(now: now, calendar: calendar) {
            try library.save(record, settings: settings, now: now)
        }
        let warmUps = DemoData.warmUps(now: now, calendar: calendar)
        #expect(warmUps.count == 30)
        #expect(warmUps.allSatisfy { $0 < now })

        let report = Achievements.evaluate(AchievementInput(
            today: now, sessions: try library.summaries(), wellness: DemoData.wellness(now: now, calendar: calendar),
            sleep: DemoData.sleepNights(now: now, calendar: calendar), morningHRV: DemoData.morningHRV(now: now, calendar: calendar),
            warmUps: warmUps, hasPitch: true, ledger: DemoData.achievementLedger(now: now, calendar: calendar)
        ), calendar: calendar)
        let earned = report.achievements.filter(\.isEarned).map(\.kind)
        #expect(earned.contains(.checkIn4Weeks) && earned.contains(.firstMatch) && earned.contains(.firstPitch))
        #expect(earned.contains(.fullMonth), "\(earned)")
        // Levels at several heights, with one still to start, and a history of three months.
        let levels = Set(report.ladders.map(\.level))
        #expect(levels.contains(0) && levels.contains { $0 >= 4 } && levels.contains(1))
        #expect(try #require(report.ladder(.sessions)).level >= 1)
        #expect(report.challengeHistory.count == 3)
        #expect((2...3).contains(report.challenges.challenges.count))
        #expect(report.challenges.challenges.contains { $0.progress > 0 })
    }

    @Test func demoSessionsLookLikeAnAmateur() throws {
        var settings = AppSettings()
        settings.birthYear = 1992
        settings.pitches = [DemoData.pitch]
        let library = SessionLibrary(store: InMemorySessionStore())
        for record in DemoData.library(now: now, calendar: calendar) {
            try library.save(record, settings: settings, now: now)
        }

        for summary in try library.summaries() {
            // The one match that lost its GPS for a third of the time (`DemoData.weakGPSDaysAgo`) covers less ground by design.
            guard (summary.gpsShare ?? 1) >= SeasonCalculator.minimumGPSShare else { continue }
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
            // Demo sessions never hold a steady pace for 3 minutes.
            #expect(summary.steadyRuns == [])
        }
    }
}
