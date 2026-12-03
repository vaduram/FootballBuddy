@testable import AppCore
import Foundation
import Testing

/// German durations end on their own abbreviation stop ("8 Std. 12 Min."); a sentence that ends on one keeps a single
/// full stop.
struct FullStopTests {
    @Test func twoStopsBecomeOneAndAnEllipsisStays() {
        #expect("8 Std. 12 Min..".singleFullStops == "8 Std. 12 Min.")
        #expect("Letzte Nacht 6 Std. 0 Min.. In".singleFullStops == "Letzte Nacht 6 Std. 0 Min. In")
        #expect("Warte...".singleFullStops == "Warte...")
        #expect("Fertig.".singleFullStops == "Fertig.")
        #expect("7.5 h".singleFullStops == "7.5 h")
    }

    @Test func theSleepPlanEndsEverySentenceWithOneStopInEveryLanguage() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Prague"))
        let night = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 2)))
        let bedtime = try #require(calendar.date(bySettingHour: 23, minute: 5, second: 0, of: night))
        let wake = try #require(calendar.date(byAdding: .minute, value: 7 * 60 + 45, to: bedtime))
        let need = SleepNeed(hours: 8.2, basis: .goodNights(15), raisedToFloor: false, goodRange: 7.2...8.2)
        let plan = BedtimePlan(night: night, bedtime: bedtime, wake: wake, need: need, wakeBasis: .usual(mornings: 20),
                               match: nil, wakeFromKickoff: false, shortfallHours: 2.2, weekShortfallHours: 4.2)
        for language in AppLanguage.allCases {
            let text = plan.lines(calendar: calendar, language: language) + plan.basisLines(language: language)
                + [plan.reminderBody(calendar: calendar, language: language)]
            for line in text {
                let doubled = line.replacingOccurrences(of: "...", with: "").contains("..")
                #expect(!doubled, "\(language): \(line)")
            }
        }
    }
}
