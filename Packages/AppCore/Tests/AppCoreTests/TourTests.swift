@testable import AppCore
import Foundation
import Testing

struct TourTests {
    private static func texts(_ s: TourStrings) -> [String] {
        [s.openRow, s.skip, s.back, s.next, s.finish, s.example, s.pageOf(2, 8), s.inTab("X"), s.numbersNote]
            + TourPageID.allCases.flatMap { [s.page($0).title] + s.page($0).points }
            + s.terms.flatMap { [$0.name, $0.meaning] }
    }

    @Test func eightPagesWithAtMostThreePoints() {
        #expect(TourPageID.allCases.count == 8)
        for language in AppLanguage.allCases {
            let strings = TourStrings.strings(language)
            for id in TourPageID.allCases {
                #expect(strings.page(id).points.count == (id == .numbers ? 0 : 3), "\(language) \(id)")
            }
            #expect(strings.terms.count == 6)
        }
    }

    @Test func everyLanguageIsTranslated() {
        let english = Self.texts(.strings(.en))
        // Words some languages share with English.
        let shared: Set = ["HRV", "Sprint"]
        for language in AppLanguage.allCases {
            let texts = Self.texts(.strings(language))
            #expect(texts.count == english.count)
            #expect(texts.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty })
            guard language != .en else { continue }
            for (translated, original) in zip(texts, english) where !shared.contains(original) {
                #expect(translated != original, "\(language): \(original)")
            }
        }
    }

    @Test func pageNumberKeepsBothNumbers() {
        for language in AppLanguage.allCases {
            let text = TourStrings.strings(language).pageOf(3, 8)
            #expect(text.contains("3") && text.contains("8"))
        }
    }

    @Test func seenFlagSurvivesARoundTrip() throws {
        var settings = AppSettings()
        #expect(!settings.tourSeen)
        settings.tourSeen = true
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(decoded.tourSeen)
    }

    @Test func settingsSavedBeforeTheTourStillLoad() throws {
        let old = Data(#"{"onboardingDone": true}"#.utf8)
        let settings = try JSONDecoder().decode(AppSettings.self, from: old)
        #expect(settings.onboardingDone)
        #expect(!settings.tourSeen)
    }

    @Test func samplePicturesHaveSomethingToShow() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Prague"))
        let now = Date(timeIntervalSince1970: 1_797_000_000)
        let recovery = TourSample.recovery(now: now, calendar: calendar)
        #expect(recovery.sleep.points.last?.usual != nil)
        #expect(recovery.restingHeartRate.points.last?.usual != nil)
        #expect(TourSample.week(now: now, calendar: calendar).count == 7)
        #expect(TourSample.weeks(now: now, calendar: calendar).count == 8)
        #expect(TourSample.records(now: now).count == 3)
        #expect(ReadinessScoring.band(.green)?.contains(TourSample.score().value) == true)
    }
}
