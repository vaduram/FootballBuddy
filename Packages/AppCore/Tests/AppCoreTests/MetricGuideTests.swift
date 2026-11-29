import AppCore
import Foundation
import Testing

struct MetricGuideTests {
    @Test func everyReadinessSignHasAnExplanation() {
        let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let now = Date(timeIntervalSince1970: 1_795_608_000)
        let ids = [
            ReadinessCalculator.wellness(today: now, entries: [], calendar: calendar).id,
            "sleep", "restingHR",
            ReadinessCalculator.hrv(today: now, values: [DailyValue(day: now, value: 4)], calendar: calendar)?.id ?? "",
        ]

        for id in ids {
            let found = MetricGuide.explanation(forComponent: id) != nil
            #expect(found, "no explanation for \(id)")
        }
    }

    @Test func explanationsAreCompleteAndUnique() {
        let ids = MetricGuide.all.map(\.id)
        #expect(Set(ids).count == ids.count)
        for e in MetricGuide.all {
            let parts = [e.title, e.summary, e.what, e.why, e.howItWorks, e.whatToDo, e.limits, e.evidence]
            #expect(parts.allSatisfy { !$0.isEmpty }, "\(e.id) has an empty part")
        }
    }

    /// docs/research/SPORTS_SCIENCE.md 3.4 and 9.1: describe, never claim to predict or prevent injuries.
    @Test func noInjuryPredictionClaims() {
        let forbidden = ["injury risk", "risk of injury", "prevents injur", "will prevent", "danger zone", "red zone", "won't get injured"]
        for e in MetricGuide.all {
            let text = [e.summary, e.what, e.why, e.howItWorks, e.whatToDo, e.limits, e.evidence].joined(separator: " ").lowercased()
            for phrase in forbidden {
                #expect(!text.contains(phrase), "\(e.id) says \"\(phrase)\"")
            }
        }
    }

    @Test func thresholdsInTheTextComeFromTheCalculation() {
        #expect(MetricGuide.sleep.howItWorks.contains("after 6 hours or less"))
        #expect(MetricGuide.hrv.howItWorks.contains("at least 14 measurements over 21 days"))
        #expect(MetricGuide.restingHeartRate.howItWorks.contains("days 8 to 37"))
        #expect(MetricGuide.checkIn.howItWorks.contains("\(ReadinessCalculator.wellnessMinEntries) check-ins"))
        #expect(MetricGuide.load.howItWorks.contains("130 %"))
    }
}
