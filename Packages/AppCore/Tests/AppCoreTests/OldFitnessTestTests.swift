@testable import AppCore
import Foundation
import Testing

/// G17 (decided 4 Dec 2026): a 30-15 IFT older than 12 weeks still sets the 15/15 and 30/30 distances; the page and the
/// watch name its date and ask for a new test.
struct OldFitnessTestTests {
    let utc = TimeZone(identifier: "UTC")!
    /// Thursday 3 September 2026, 18:00 UTC.
    let testStart = Date(timeIntervalSince1970: 1_788_458_400)

    var old: WorkoutAnchors { WorkoutAnchors(maxHeartRate: 190, viftKmh: 19.5, viftDate: testStart, viftOld: true) }
    var recent: WorkoutAnchors { WorkoutAnchors(maxHeartRate: 190, viftKmh: 19.5, viftDate: testStart, viftOld: false) }

    func summary(_ start: Date, vift: Double?) -> SessionSummary {
        let record = SessionRecord(kind: .training, startDate: start)
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.fitnessTest = FitnessTestOutcome(kind: .ift3015, viftKmh: vift, complete: true)
        return s
    }

    func page(_ id: WorkoutID, _ anchors: WorkoutAnchors, language: AppLanguage = .en) -> WorkoutDetail {
        WorkoutFormat.detail(id.workout, permit: WorkoutPermit(), progress: .fresh, anchors: anchors, language: language, timeZone: utc)
    }

    func watchPlan(_ id: WorkoutID, _ anchors: WorkoutAnchors) -> GuidedPlan {
        GuidedPlanner.plan(id.workout, progress: .fresh, permit: WorkoutPermit(), anchors: anchors,
                           id: UUID(uuidString: "00000000-0000-0000-0000-000000000017")!, created: testStart)
    }

    static let english = "Your 30-15 IFT from September 3, 2026 is older than 12 weeks: repeat the test."

    @Test func theLatestTestKeepsItsDateAndAge() throws {
        let summaries = [summary(testStart.addingTimeInterval(-30 * 86_400), vift: 18), summary(testStart, vift: 19.5),
                         summary(testStart.addingTimeInterval(86_400), vift: 10.5)]
        let test = try #require(WorkoutAnchors.latestVIFTTest(summaries))
        #expect(test.kmh == 19.5 && test.date == testStart)
        let same = WorkoutAnchors.latestVIFT(summaries) == 19.5
        #expect(same)
        #expect(PersonalSpeeds.masMaximumAgeDays == 84)
        #expect(!WorkoutAnchors.isOld(testStart, now: testStart.addingTimeInterval(84 * 86_400)))
        #expect(WorkoutAnchors.isOld(testStart, now: testStart.addingTimeInterval(84 * 86_400 + 1)))
    }

    @Test func thePageNamesAnOldTestAndLinksTheFitnessTest() {
        #expect(WorkoutFormat.testDay(testStart, language: .en, timeZone: utc) == "September 3, 2026")
        let detail = page(.fifteenFifteen, old)
        #expect(detail.anchorNotes.contains(Self.english))
        #expect(detail.anchorNotes.contains(L10n.workouts(.en).viftBasis(FitnessStrings.kmh(19.5, language: .en))))
        #expect(detail.suggestsFitnessTest)
        let fresh = page(.fifteenFifteen, recent)
        #expect(!fresh.anchorNotes.contains { $0.contains("12 weeks") })
        #expect(!fresh.suggestsFitnessTest)
        #expect(page(.thirtyThirty, old).anchorNotes.contains(Self.english))
        let run = page(.fourByFour, old)
        #expect(!run.anchorNotes.contains(Self.english) && !run.suggestsFitnessTest)
        for language in AppLanguage.allCases {
            let line = L10n.workouts(language).viftOld(WorkoutFormat.testDay(testStart, language: language, timeZone: utc))
            #expect(page(.fifteenFifteen, old, language: language).anchorNotes.contains(line), "\(language)")
            #expect(line.contains("2026") && line.contains("12"), "\(language)")
        }
    }

    @Test func theWatchPlanCarriesTheOldTestsDate() throws {
        let plan = watchPlan(.fifteenFifteen, old)
        let dated = plan.oldTestDate == testStart
        #expect(dated)
        let note = GuidedFormat.oldTestNote(plan, language: .en, timeZone: utc) == Self.english
        #expect(note)
        let data = try plan.encoded()
        let decoded = try #require(GuidedPlan.decode(data))
        let kept = decoded.oldTestDate == testStart
        #expect(kept)
        #expect(decoded == plan)
        let parsed = try JSONSerialization.jsonObject(with: data)
        var object = try #require(parsed as? [String: Any])
        let hasKey = object["ot"] != nil
        #expect(hasKey)
        object.removeValue(forKey: "ot")
        let olderData = try JSONSerialization.data(withJSONObject: object)
        let older = try #require(GuidedPlan.decode(olderData))
        let noDate = older.oldTestDate == nil
        #expect(noDate)
        #expect(older.steps == plan.steps)
        let recentPlan = watchPlan(.fifteenFifteen, recent).oldTestDate == nil
        let noVIFT = watchPlan(.fourByFour, old).oldTestDate == nil
        let noText = GuidedFormat.oldTestNote(watchPlan(.fourByFour, old)) == nil
        #expect(recentPlan)
        #expect(noVIFT)
        #expect(noText)
    }
}
