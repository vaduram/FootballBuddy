@testable import AppCore
import Foundation
import Testing

/// "Start on watch": which plan a launch opens on the watch, and what the phone says (`GuidedLaunch`).
struct GuidedLaunchTests {
    let created = Date(timeIntervalSince1970: 1_796_000_000)

    func plan(_ id: WorkoutID) -> GuidedPlan {
        GuidedPlanner.plan(id.workout, progress: .fresh, permit: nil, anchors: WorkoutAnchors(maxHeartRate: 190), created: created)
    }

    /// The watch app wakes before or after the plan lands; it opens the plan sent with the launch, never an older one.
    @Test func aLaunchOpensThePlanSentWithItOrWaitsForIt() {
        let requested = created.addingTimeInterval(30)
        var yesterday = plan(.heavyLegs)
        yesterday.created = created.addingTimeInterval(-26 * 3600)
        var sent = plan(.fourByFour)
        sent.created = created
        #expect(GuidedLaunch.action(requested: requested, plans: [yesterday, sent], lastStarted: nil, busy: false) == .open(sent))
        #expect(GuidedLaunch.action(requested: requested, plans: [yesterday], lastStarted: nil, busy: false) == .wait)
        // Once started, the same plan does not open again on a second launch.
        #expect(GuidedLaunch.action(requested: requested, plans: [sent], lastStarted: sent.id, busy: false) == .wait)
        // A watch clock a minute behind the phone's still matches.
        var ahead = plan(.nordic)
        ahead.created = requested.addingTimeInterval(60)
        #expect(GuidedLaunch.action(requested: requested, plans: [sent, ahead], lastStarted: nil, busy: false) == .open(ahead))
        // A match, a fitness test or a guided workout is open: the launch is ignored, its session stays.
        #expect(GuidedLaunch.action(requested: requested, plans: [sent], lastStarted: nil, busy: true) == .ignore)
    }

    /// "Start on watch" on one workout, then on another a few minutes later: the second launch can land before its
    /// plan, so the watch opens the first, still unstarted plan. When the second plan lands it takes over.
    @Test func aPlanLandingAfterItsLaunchReplacesTheOlderOneOpened() throws {
        var first = plan(.fourByFour)
        first.created = created
        let requested = created.addingTimeInterval(4 * 60)
        #expect(GuidedLaunch.action(requested: requested, plans: [first], lastStarted: nil, busy: false) == .open(first))
        var second = plan(.heavyLegs)
        second.created = requested.addingTimeInterval(-2)
        let replacement = try #require(GuidedLaunch.replacement(for: first, requested: requested, in: [second, first], lastStarted: nil))
        #expect(replacement.id == second.id)
        // The plan the launch was for is open: an older one landing late changes nothing.
        let afterSecond = GuidedLaunch.replacement(for: second, requested: requested, in: [second, first], lastStarted: nil)
        #expect(afterSecond == nil)
        // A plan from before the launch's window never takes over.
        var old = plan(.nordic)
        old.created = requested.addingTimeInterval(-GuidedLaunch.planWindow - 60)
        var older = plan(.fourByFour)
        older.created = old.created.addingTimeInterval(-60)
        let outside = GuidedLaunch.replacement(for: older, requested: requested, in: [old, older], lastStarted: nil)
        #expect(outside == nil)
    }

    @Test func thePhoneSaysWhatTheLaunchDid() {
        for language in AppLanguage.allCases {
            let messages = GuidedLaunchOutcome.allCases.map { $0.message(language) }
            #expect(Set(messages).count == messages.count && !messages.contains(""), "\(language)")
        }
        #expect(GuidedLaunchOutcome.opened.planQueued && GuidedLaunchOutcome.notReached.planQueued)
        #expect(!GuidedLaunchOutcome.notPaired.planQueued && !GuidedLaunchOutcome.appMissing.planQueued)
        #expect(GuidedLaunchOutcome.appMissing.message(.en) == "Football Buddy isn't on your Apple Watch.")
    }

    /// H17: a plan the watch cannot read is told apart from no plan at all, so the watch can ask to be updated.
    @Test func aPlanFromANewerPhoneIsUnreadableNotLost() throws {
        let sent = plan(.fourByFour)
        let readable = try #require(GuidedPlanDelivery(userInfo: try sent.userInfo()))
        #expect(readable == .plan(sent))
        var json = try #require(try JSONSerialization.jsonObject(with: try sent.encoded()) as? [String: Any])
        json["w"] = "futureWorkout"
        let newer = try JSONSerialization.data(withJSONObject: json)
        let unreadable = try #require(GuidedPlanDelivery(userInfo: [GuidedPlan.userInfoKey: newer]))
        #expect(unreadable == .unreadable)
        let notData = try #require(GuidedPlanDelivery(userInfo: [GuidedPlan.userInfoKey: "not data"]))
        #expect(notData == .unreadable)
        // A guided result or anything else: not a plan.
        let result = GuidedResult(planID: UUID(), workout: .fourByFour, end: created, minutes: 30, effort: 7, completedWork: 4,
                                  totalWork: 4)
        let none: GuidedPlanDelivery? = nil
        #expect(GuidedPlanDelivery(userInfo: try result.userInfo()) == none)
        #expect(GuidedPlanDelivery(userInfo: ["other": 1]) == none)
    }

    /// The "update the watch app" note lasts 12 h and only in the build that could not read the plan.
    @Test func theUpdateNoteLastsTwelveHoursInTheSameBuild() throws {
        let note = GuidedPlanUpdateNote(received: created, build: "42")
        #expect(note.applies(now: created, build: "42"))
        #expect(note.applies(now: created.addingTimeInterval(12 * 3600 - 1), build: "42"))
        #expect(!note.applies(now: created.addingTimeInterval(12 * 3600), build: "42"))
        #expect(!note.applies(now: created.addingTimeInterval(60), build: "43"))
        #expect(!note.applies(now: created.addingTimeInterval(-60), build: "42"))
        let back = GuidedPlanUpdateNote.decode(note.encoded())
        let expected: GuidedPlanUpdateNote? = note
        #expect(back == expected)
        let none: GuidedPlanUpdateNote? = nil
        #expect(GuidedPlanUpdateNote.decode(nil) == none)
        #expect(GuidedPlanUpdateNote.decode(Data("{".utf8)) == none)
    }
}
