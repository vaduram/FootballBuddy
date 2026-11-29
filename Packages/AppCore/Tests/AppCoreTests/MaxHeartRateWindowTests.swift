import AppCore
import Foundation
import Testing

/// Personal maxima come from the last 12 months; a heart rate above the age estimate needs a second
/// session within 3 bpm.
struct MaxHeartRateWindowTests {
    /// 2026-11-29 12:00 UTC.
    let now = Date(timeIntervalSince1970: 1_795_953_600)
    /// 34 years old: 208 − 0.7 × 34.
    let estimate = 184.2

    func session(daysAgo: Double, heartRate: Double?, topSpeed: Double = 7) -> SessionSummary {
        let record = SessionRecord(kind: .training, startDate: now.addingTimeInterval(-daysAgo * 86_400))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.sustainedMaxHeartRate = heartRate
        s.topSpeed = topSpeed
        s.sustainedTopSpeed = topSpeed
        return s
    }

    @Test func oneHighSessionDoesNotRaiseTheMaximum() {
        let profile = PlayerProfile([session(daysAgo: 3, heartRate: 199), session(daysAgo: 10, heartRate: 180)],
                                    now: now, ageEstimate: estimate)
        #expect(profile.maxHeartRate == 180)
        var settings = AppSettings()
        settings.birthYear = 1992
        #expect(isClose(settings.maxHeartRate(currentYear: 2026, measured: profile.maxHeartRate), estimate))
    }

    @Test func twoSessionsWithinThreeBeatsConfirmIt() {
        let profile = PlayerProfile([session(daysAgo: 3, heartRate: 199), session(daysAgo: 40, heartRate: 197)],
                                    now: now, ageEstimate: estimate)
        #expect(profile.maxHeartRate == 199)
    }

    @Test func twoSessionsFourBeatsApartDoNot() {
        let profile = PlayerProfile([session(daysAgo: 3, heartRate: 199), session(daysAgo: 40, heartRate: 195)],
                                    now: now, ageEstimate: estimate)
        let none: Double? = nil
        #expect(profile.maxHeartRate == none)
    }

    @Test func maximaOlderThanTwelveMonthsExpire() {
        let old = [session(daysAgo: 400, heartRate: 201, topSpeed: 9), session(daysAgo: 390, heartRate: 200, topSpeed: 9)]
        let recent = [session(daysAgo: 20, heartRate: 186, topSpeed: 8), session(daysAgo: 5, heartRate: 187, topSpeed: 7.5)]
        let profile = PlayerProfile(old + recent, now: now, ageEstimate: estimate)
        #expect(profile.maxHeartRate == 187)
        #expect(isClose(profile.topSpeedKmh ?? 0, 8 * 3.6))
        #expect(profile.sessions == 4)
    }

    @Test func libraryContextChecksAgainstTheAgeEstimate() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        var settings = AppSettings()
        settings.birthYear = 1992
        for (offset, bpm) in [(3.0, 199.0), (10.0, 180.0)] {
            let summary = session(daysAgo: offset, heartRate: bpm)
            try library.store.save(SessionRecord(id: summary.id, kind: .training, startDate: summary.startDate), summary: summary)
        }
        let context = try library.context(now: now, settings: settings)
        #expect(context.measuredMaxHeartRate == 180)
    }
}
