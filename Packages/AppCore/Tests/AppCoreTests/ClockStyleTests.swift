import Foundation
import Testing
@testable import AppCore

/// P8: clock times follow the iPhone's region and 24-hour switch, with the app language's words. Every test passes its
/// style or uses `ClockStyle.language`; none reads the machine's locale.
struct ClockStyleTests {
    /// `ClockStyle.language` writes exactly what the formatter with each language's fixed region wrote before P8.
    @Test func eachLanguagesOwnStyleIsTheOneBeforeP8() {
        let identifiers: [AppLanguage: String] = [.en: "en_US", .cs: "cs_CZ", .de: "de_DE", .fr: "fr_FR", .es: "es_ES", .pl: "pl_PL"]
        for language in AppLanguage.allCases {
            let old = DateFormatter()
            old.locale = Locale(identifier: identifiers[language]!)
            old.timeZone = TimeZone(secondsFromGMT: 0)
            old.dateStyle = .none
            old.timeStyle = .short
            for minutes in [0, 7 * 60, 12 * 60 + 30, 18 * 60 + 5, 23 * 60 + 59] {
                let before = old.string(from: Date(timeIntervalSince1970: TimeInterval(minutes * 60)))
                #expect(ScheduleFormat.time(minutes: minutes, language: language, clock: .language) == before, "\(language) \(minutes)")
            }
        }
        #expect(ScheduleFormat.time(minutes: 18 * 60 + 5, language: .cs, clock: .language) == "18:05")
        #expect(ScheduleFormat.time(minutes: 7 * 60, language: .de, clock: .language) == "07:00")
    }

    @Test func theIPhonesSettingsDecideTwelveOrTwentyFourHours() {
        #expect(ScheduleFormat.time(minutes: 7 * 60, language: .en, clock: ClockStyle(region: "GB", uses24Hour: true)) == "07:00")
        #expect(ScheduleFormat.time(minutes: 18 * 60 + 5, language: .en, clock: ClockStyle(region: "US", uses24Hour: true)) == "18:05")
        #expect(ScheduleFormat.time(minutes: 18 * 60 + 5, language: .cs, clock: ClockStyle(region: "CZ", uses24Hour: true)) == "18:05")
        // Czech words on a 12-hour iPhone.
        let evening = ScheduleFormat.time(minutes: 18 * 60 + 5, language: .cs, clock: ClockStyle(region: "US", uses24Hour: false))
        #expect(evening.hasPrefix("6:05") && evening.hasSuffix("odp."), "\(evening)")
        let morning = ScheduleFormat.time(minutes: 7 * 60, language: .cs, clock: ClockStyle(region: "CZ", uses24Hour: false))
        #expect(morning.hasPrefix("7:00") && morning.hasSuffix("dop."), "\(morning)")
    }

    @Test func aLocaleGivesItsRegionAndHourCycle() {
        #expect(ClockStyle(locale: Locale(identifier: "en_GB")) == ClockStyle(region: "GB", uses24Hour: true))
        #expect(ClockStyle(locale: Locale(identifier: "en_US")) == ClockStyle(region: "US", uses24Hour: false))
        #expect(ClockStyle(locale: Locale(identifier: "cs_CZ")) == ClockStyle(region: "CZ", uses24Hour: true))
    }

    @Test func testsGetEachLanguagesOwnStyle() {
        #expect(!ClockStyle.followsDevice)
        #expect(ClockStyle.current == .language)
    }

    @Test func theSleepPlanWritesTimesLikeTheSchedule() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let bedtime = utc.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: 22, minute: 45))!
        for language in AppLanguage.allCases {
            #expect(SleepPlanner.clock(bedtime, calendar: utc, language: language)
                == ScheduleFormat.time(minutes: 22 * 60 + 45, language: language), "\(language)")
        }
    }
}
