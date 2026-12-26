import Foundation
import Testing
@testable import AppCore

struct NotationTests {
    @Test func scoreAndPaceHaveOneNotation() {
        #expect(Format.score(3, 1) == "3 : 1")
        #expect(RunFormat.paceWithUnit(secondsPerKilometer: 338) == "5:38 /km")
    }

    @Test func percentIsSetApartInEveryLanguage() {
        for language in AppLanguage.allCases {
            #expect(L10n.body(language).value(.fatPercentage, 17, language: language).hasSuffix(" %"), "\(language)")
            #expect(BloodOxygenStrings.strings(language).percent(96) == "96 %", "\(language)")
        }
    }

    @Test func shortDateNamesTheWeekdayAndUsesNumbers() {
        let friday = Date(timeIntervalSince1970: 1_798_200_000)
        let utc = TimeZone(secondsFromGMT: 0)!
        for identifier in ["en_US", "cs_CZ", "de_DE", "fr_FR", "es_ES", "pl_PL"] {
            let locale = Locale(identifier: identifier)
            let day = Format.day(friday, locale: locale, timeZone: utc)
            let short = Format.dayMonth(friday, locale: locale, timeZone: utc)
            #expect(day.contains("25") && day.contains("12"), "\(identifier): \(day)")
            #expect(short.contains("25") && short.contains("12"), "\(identifier): \(short)")
            #expect(day.count > short.count, "\(identifier): \(day) has no weekday")
        }
    }
}
