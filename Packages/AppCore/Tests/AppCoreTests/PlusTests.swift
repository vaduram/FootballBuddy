@testable import AppCore
import Foundation
import Testing

/// Football Buddy Plus: off by default, and what closes once it is sold.
struct PlusTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    @Test func nothingIsSoldYetAndEverythingIsOpen() {
        #expect(!PlusAccess.isSelling)
        #expect(PlusAccess().hasPlus && PlusAccess().locked.isEmpty)
        #expect(PlusFeature.allCases.allSatisfy(PlusAccess().allows))
    }

    @Test func sellingClosesItForNewPlayersOnly() {
        #expect(PlusAccess(selling: true).locked == PlusFeature.allCases)
        #expect(PlusAccess(selling: true, subscribed: true).locked.isEmpty)
        #expect(PlusAccess(selling: true, early: true).locked.isEmpty)
    }

    @Test func aTesterSeesTheAppWithoutPlusUntilTheyBuyIt() {
        func locked(subscribed: Bool, testing: Bool) -> [PlusFeature] {
            PlusAccess.access(selling: false, subscribed: subscribed, early: true, testingWithoutPlus: testing).locked
        }
        #expect(locked(subscribed: false, testing: false).isEmpty)
        #expect(locked(subscribed: false, testing: true) == PlusFeature.allCases)
        #expect(locked(subscribed: true, testing: true).isEmpty)
        #expect(PlusAccess.access(selling: true, subscribed: false, early: true, testingWithoutPlus: false).locked.isEmpty)
    }

    @Test func whoeverIsPastTheOnboardingKeepsEverything() throws {
        var settings = AppSettings()
        settings.onboardingDone = true
        #expect(settings.keepsPlus)
        #expect(!settings.markPlusEarly() && settings.plusEarly == nil)
        #expect(settings.markPlusEarly(selling: true) && settings.plusEarly == true)
        let restored = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(restored.plusEarly == true)

        var new = AppSettings()
        #expect(new.markPlusEarly(selling: true) && new.plusEarly == false)
        new.onboardingDone = true
        #expect(!new.markPlusEarly(selling: true) && !new.keepsPlus)
    }

    @Test func anUnknownFeatureFromANewerPhoneLocksNothingOnTheWatch() throws {
        var watch = WatchSettings(maxHeartRate: 190, halfMinutes: 45)
        #expect(watch.allows(.ownRuns))
        watch.plusLocked = [.ownRuns]
        let data = try JSONEncoder().encode(watch)
        let same = try JSONDecoder().decode(WatchSettings.self, from: data)
        #expect(!same.allows(.ownRuns) && same.allows(.gymProgress))
        let newer = Data(String(decoding: data, as: UTF8.self).replacingOccurrences(of: "ownRuns", with: "somethingNew").utf8)
        #expect(try JSONDecoder().decode(WatchSettings.self, from: newer).allows(.ownRuns))
    }

    @Test func withoutPlusAWeightNeverGoesUpButStillGoesDown() {
        let raise = GymSuggestion(load: 72.5, reps: 4, reason: .topOfRange, change: 2.5, estimate: 90).withoutRaise
        #expect(raise == GymSuggestion(load: 70, reps: 4, reason: .noLoad))
        for kept in [GymSuggestion(load: 63, reps: 4, reason: .restart, change: -7),
                     GymSuggestion(load: 70, reps: 4, reason: .fromEstimate, change: 0),
                     GymSuggestion(load: 20, reps: 4, reason: .calibration), GymSuggestion(reps: 12, reason: .noLoad)] {
            #expect(kept.withoutRaise == kept)
        }
    }

    @Test func theWatchKeepsTheWeightTooWithoutPlus() throws {
        let set = GymGenerator.generate(GymSetRequest(part: .legs, variant: .strength, mechanics: .mix, place: .gym), disliked: [], recent: [:])
        var state = GymSessionState(plan: set, started: start)
        let index = try #require(state.logs.firstIndex { $0.prescription.usesLoad && $0.prescription.reps != nil })
        let reps = try #require(state.logs[index].prescription.reps)
        state.log(GymSetLog(load: 40, reps: reps, rating: .easy, suggested: 40, target: reps, time: start), at: index)
        let full = GymWatchPlan(state, log: GymLog(), sent: start, calendar: calendar)
        let plain = GymWatchPlan(state, log: GymLog(), sent: start, plain: true, calendar: calendar)
        let raised = try #require(full.suggestion(index)?.load), kept = plain.suggestion(index)?.load
        #expect(raised > 40)
        #expect(kept == 40)
        #expect(plain.with(state).plain == true && full.plain == nil)
    }

    @Test func theFreeMealCardKeepsTheDrinksAndDropsTheAmounts() {
        func row(_ kind: RecoveryCardText.Row.Kind) -> RecoveryCardText.Row { .init(kind: kind, label: "l", lines: [kind.rawValue]) }
        let all: [RecoveryCardText.Row.Kind] = [.refuel, .now, .later, .last, .carbs, .meal, .breakfast, .protein, .examples, .fluid, .salt,
                                                .alcohol, .sleep]
        let card = RecoveryCardText(title: "t", rows: all.map(row), footer: "f").withoutAmounts
        #expect(card.rows.map(\.kind) == [.protein, .fluid, .salt, .alcohol, .sleep])
        let general = RecoveryCardText(title: "t", rows: [row(.carbs), row(.meal), row(.fluid)], footer: "f").withoutAmounts
        #expect(general.rows.map(\.kind) == [.meal, .fluid])
        #expect(card.plates.isEmpty && card.summaryLines == ["fluid"])
    }

    @Test func everyMobilitySetHasAShortLength() {
        let sets = MobilitySetID.areaSets + MobilitySetID.wholeSets
        #expect(sets.allSatisfy { $0.lengths.contains(.short) })
    }
}
