@testable import AppCore
import Foundation
import Testing

struct ReadinessSnapshotTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    /// 07:00 UTC.
    private let morning = Date(timeIntervalSince1970: 1_796_022_000)

    private func readiness() -> Readiness {
        Readiness(level: .orange, components: [
            ReadinessComponent(id: "wellness", title: "Check-in", status: .normal, detail: ""),
            ReadinessComponent(id: "sleep", title: "Sleep", status: .deviation, detail: ""),
            ReadinessComponent(id: "restingHR", title: "Resting heart rate", status: .normal, detail: ""),
            ReadinessComponent(id: "hrv", title: "HRV", status: .insufficientData, detail: ""),
        ])
    }

    private func snapshot(checkInDone: Bool = true, matchInDays: Int? = 2, at now: Date? = nil) -> ReadinessSnapshot {
        let now = now ?? morning
        let match = matchInDays.map {
            ReadinessSnapshot.NextMatch(date: now.addingTimeInterval(Double($0) * 86_400), hasKickoffTime: true,
                                        opponent: "FK Dubina", isHome: true)
        }
        return ReadinessSnapshot(readiness: readiness(), advice: TrainingAdvice(type: .light, reasons: [], tip: ""),
                                 nextMatch: match, load: LoadTrend(lastSevenDays: 1210, usual: 1350),
                                 checkInDone: checkInDone, now: now)
    }

    @Test func mirrorsTheTodayCalculators() {
        let s = snapshot()
        #expect(s.level == .orange)
        #expect(s.signsOff == 1)
        #expect(s.signsCounted == 3)
        #expect(s.adviceType == TrainingType.light.rawValue)
        let ratio = s.loadRatio ?? 0
        #expect(abs(ratio - 1210.0 / 1350.0) < 1e-9)
    }

    @Test func roundTripsThroughData() throws {
        let s = snapshot()
        let decoded = try #require(ReadinessSnapshot.decode(try s.encoded()))
        #expect(decoded == s)
        let garbageRejected = ReadinessSnapshot.decode(Data("nope".utf8)) == nil
        #expect(garbageRejected)
    }

    @Test func yesterdaysSnapshotIsStale() {
        let s = snapshot()
        let laterToday = morning.addingTimeInterval(10 * 3600)
        let tomorrow = morning.addingTimeInterval(20 * 3600)
        #expect(!s.isStale(now: laterToday, calendar: calendar))
        #expect(s.isStale(now: tomorrow, calendar: calendar))
    }

    @Test func sameContentIgnoresTheTimestampWithinADay() {
        let a = snapshot()
        var later = a
        later.generatedAt = morning.addingTimeInterval(3600)
        var nextDay = a
        nextDay.generatedAt = morning.addingTimeInterval(86_400)
        var noCheckIn = later
        noCheckIn.checkInDone = false
        #expect(later.hasSameContent(as: a, calendar: calendar))
        #expect(!nextDay.hasSameContent(as: a, calendar: calendar))
        #expect(!noCheckIn.hasSameContent(as: a, calendar: calendar))
    }

    @Test func daysToTheNextMatch() {
        let inTwo = snapshot(matchInDays: 2).daysToNextMatch(now: morning, calendar: calendar)
        let none = snapshot(matchInDays: nil).daysToNextMatch(now: morning, calendar: calendar)
        let twoDays = 2
        #expect(inTwo == twoDays)
        let noneIsNil = none == nil
        #expect(noneIsNil)
    }

    @Test func smartStackRelevanceFollowsTheDay() {
        let matchDay = snapshot(matchInDays: 0).relevance(now: morning, calendar: calendar)
        let noCheckIn = snapshot(checkInDone: false).relevance(now: morning, calendar: calendar)
        let afternoon = snapshot().relevance(now: morning.addingTimeInterval(8 * 3600), calendar: calendar)
        let stale = snapshot().relevance(now: morning.addingTimeInterval(30 * 3600), calendar: calendar)
        #expect(matchDay > noCheckIn)
        #expect(noCheckIn > afternoon)
        #expect(stale < afternoon || stale == 5)
    }

    @Test func widgetTextsExistInEveryLanguage() {
        for language in AppLanguage.allCases {
            let w = WidgetStrings.strings(language)
            let texts = [w.readiness, w.levelReady, w.levelGoEasier, w.levelEasyDay, w.levelLearning, w.today,
                         w.nextMatch, w.noMatchPlanned, w.checkInPrompt, w.checkInAction, w.openToUpdate,
                         w.signCheckIn, w.signSleep, w.signRestingHR, w.signHRV, w.home, w.away,
                         w.signsOff(1, 4), w.inDays(3), w.versus("X"), w.loadOfUsual(90)]
            #expect(texts.allSatisfy { !$0.isEmpty }, "\(language) has an empty widget text")
        }
    }

    @Test func czechDaysAndMatchLine() {
        let cs = WidgetStrings.strings(.cs)
        #expect(cs.inDays(0) == "dnes")
        #expect(cs.inDays(3) == "za 3 dny")
        #expect(cs.inDays(5) == "za 5 dní")
        let match = ReadinessSnapshot.NextMatch(date: morning, hasKickoffTime: true, opponent: "FK Dubina", isHome: false)
        #expect(cs.matchLine(match, days: 2) == "proti FK Dubina · venku · za 2 dny")
        let en = WidgetStrings.strings(.en)
        #expect(en.level(.red) == "Easy day")
        #expect(en.sign("restingHR") == "Resting HR")
    }
}
