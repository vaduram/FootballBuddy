@testable import AppCore
import Foundation
import Testing

@Suite struct FitnessBaselineTests {
    let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()
    let start = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ n: Int) -> Date { start.addingTimeInterval(Double(n) * 86_400 + 64_800) }

    func test(_ n: Int, bpm: Double, source: FitnessHeartRateSource? = nil) -> DatedFitnessTest {
        let stages = [10.0, 11, 12].map { SubmaxStageResult(targetKmh: $0, heartRate: bpm + 6 * ($0 - 11), speedKmh: $0) }
        return DatedFitnessTest(date: day(n), outcome: FitnessTestOutcome(kind: .submax, stages: stages, complete: true, heartRateSource: source))
    }

    func invite(_ tests: [DatedFitnessTest] = [], closed: [Int] = [], matches: [Int] = [], limited: Bool = false, on n: Int) -> FitnessInvite? {
        FitnessInvite.make(tests: tests, closed: closed.map(day), matchDays: matches.map(day), limited: limited, now: day(n), calendar: utc)
    }

    @Test func aNewPlayerIsInvitedAtOnce() {
        #expect(invite(on: 0) == .first)
    }

    @Test func aTestWithoutAResultIsNoStartingPoint() {
        let failed = DatedFitnessTest(date: day(0), outcome: FitnessTestOutcome(kind: .submax, complete: false))
        #expect(invite([failed], on: 1) == .first)
        #expect(FitnessBaseline.make([failed], calendar: utc) == nil)
    }

    @Test func theNextTestComesAfterFourWeeks() {
        #expect(invite([test(0, bpm: 160)], on: 27) == nil)
        #expect(invite([test(0, bpm: 160)], on: 28) == .again(days: 28))
        let ift = DatedFitnessTest(date: day(0), outcome: FitnessTestOutcome(kind: .ift3015, viftKmh: 16, complete: true))
        #expect(invite([ift], on: 5) == nil)
    }

    @Test func notNowMeansTwoWeeksAndThreeTimesMeansNever() {
        #expect(invite(closed: [0], on: 13) == nil)
        #expect(invite(closed: [0], on: 14) == .first)
        #expect(invite(closed: [0, 14, 28], on: 200) == nil)
        // A test starts the count again.
        #expect(invite([test(40, bpm: 160)], closed: [0, 14, 28], on: 68) == .again(days: 28))
    }

    @Test func notAroundAMatchNorWhenLimited() {
        #expect(invite(matches: [10], on: 8) == .first)
        for n in 9...12 { #expect(invite(matches: [10], on: n) == nil, "\(n)") }
        #expect(invite(matches: [10], on: 13) == .first)
        #expect(invite(limited: true, on: 0) == nil)
    }

    @Test func theFirstTestStaysTheStartingPoint() throws {
        let only = try #require(FitnessBaseline.make([test(0, bpm: 160)], calendar: utc))
        #expect(only.date == day(0) && abs(only.heartRate - 160) < 0.01 && only.change == nil)
        // Beyond the trend's 12 weeks too.
        let later = try #require(FitnessBaseline.make([test(0, bpm: 160), test(120, bpm: 155), test(150, bpm: 150)], calendar: utc))
        let change = try #require(later.change)
        #expect(change.days == 150 && change.verdict == .fitter)
        #expect(abs(change.earlierBpm - 160) < 0.01 && abs(change.laterBpm - 150) < 0.01)
    }

    @Test func strapAndWatchAreNotCompared() throws {
        let mixed = try #require(FitnessBaseline.make([test(0, bpm: 170, source: .watch), test(30, bpm: 160, source: .strap)], calendar: utc))
        #expect(mixed.date == day(30) && mixed.change == nil)
    }

    @Test func closedDatesSurviveAndOldSettingsLoad() throws {
        var settings = AppSettings()
        settings.fitnessInviteClosed = [day(0)]
        #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings)).fitnessInviteClosed == [day(0)])
        #expect(try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8)).fitnessInviteClosed.isEmpty)
        #expect(try JSONDecoder().decode(AppSettings.self, from: Data(#"{"fitnessInviteClosed":"x"}"#.utf8)).fitnessInviteClosed.isEmpty)
    }

    @Test func everyLanguageHasItsOwnWords() {
        func all(_ l: AppLanguage) -> [String] {
            let s = FitnessBaselineStrings.strings(l)
            return [s.firstTitle, s.firstBody, s.againTitle, s.againBody("X"), s.effort, s.health, s.whereToStart, s.how, s.close,
                    s.baselineTitle, s.baselineOnly, s.sinceFirst]
        }
        let en = all(.en)
        for l in AppLanguage.allCases {
            #expect(FitnessBaselineStrings.strings(l).againBody("X").contains("X"))
            // The path on the watch uses the names the watch shows.
            let f = L10n.fitness(l)
            #expect(FitnessBaselineStrings.strings(l).whereToStart.contains(f.title) && FitnessBaselineStrings.strings(l).whereToStart.contains(f.submaxName))
            if l != .en { #expect(zip(en, all(l)).allSatisfy { $0 != $1 }, "\(l)") }
        }
    }
}
