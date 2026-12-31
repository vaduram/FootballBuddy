import Foundation
import Testing
@testable import AppCore

struct EmergencyNumbersTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
        return calendar
    }()
    private let now = Date(timeIntervalSince1970: 1_795_600_000)

    @Test func theRegionChoosesTheNumbers() {
        let expected = ["CZ": ["155", "112"], "DE": ["112"], "FR": ["112"], "IS": ["112"], "LI": ["112"], "NO": ["113", "112"],
                        "CH": ["144", "112"], "GB": ["999", "112"], "US": ["911"], "CA": ["911"], "AU": ["000"], "NZ": ["111"]]
        for (country, numbers) in expected {
            #expect(EmergencyNumbers.numbers(country: country) == numbers, "\(country)")
        }
        for country in [nil, "JP", "BR", "001"] {
            #expect(EmergencyNumbers.numbers(country: country) == ["112"])
        }
    }

    @Test func anUnlistedRegionIsToldTheLocalNumberToo() {
        #expect(EmergencyNumbers.phrase(country: "JP", language: .en) == "112 (or your local emergency number)")
        #expect(EmergencyNumbers.phrase(country: "GB", language: .en) == "999 or 112")
        #expect(EmergencyNumbers.phrase(country: "CZ", language: .cs) == "155 nebo 112")
        #expect(EmergencyNumbers.phrase(country: "US", language: .cs) == "911")
    }

    @Test func everyTextThatNamesANumberFollowsTheRegion() {
        for language in AppLanguage.allCases {
            let first = SafetyCards.card(.collapse, language, country: "US").sections.first?.lines.first
            #expect(first?.contains("911") == true && first?.contains("112") == false, "\(language)")
            #expect(SafetyCards.card(.collapse, language, country: "US").emergencyNumbers == ["911"])
            let chest = PainWarning(.chestPain, language: language, country: "AU")
            #expect(chest.lines.joined().contains("000") && !chest.lines.joined().contains("112"), "\(language)")
            #expect(chest.emergencyNumbers == ["000"])
            let head = PainWarning(.headKnock, language: language, country: "NZ")
            #expect(head.lines.joined().contains("111"), "\(language)")
        }
    }

    @Test func aRecordedWarningStopsSuggestions() {
        for question in PainWarning.questions {
            var log = PainLog()
            log.add(log.warningEntry(question, now: now, calendar: calendar), now: now, calendar: calendar)
            #expect(log.assessments(now: now, calendar: calendar).contains { $0.blocksAllSuggestions }, "\(question)")
        }
    }

    @Test func aRecordedWarningKeepsWhatTheOtherAreaAlreadySays() {
        var log = PainLog()
        log.add(PainEntry(region: .other, level: 5, onset: .gradual, since: now, recordedAt: now, note: "n", flags: [.headKnock],
                          asked: true), now: now, calendar: calendar)
        let entry = log.warningEntry(.chestPain, now: now.addingTimeInterval(60), calendar: calendar)
        #expect(entry.flags == [.headKnock, .chestPain])
        #expect(entry.level == 5)
        #expect(entry.note == "n")
    }
}
