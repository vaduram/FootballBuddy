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

    @Test func thePhoneSaysWhatTheLaunchDid() {
        for language in AppLanguage.allCases {
            let messages = GuidedLaunchOutcome.allCases.map { $0.message(language) }
            #expect(Set(messages).count == messages.count && !messages.contains(""), "\(language)")
        }
        #expect(GuidedLaunchOutcome.opened.planQueued && GuidedLaunchOutcome.notReached.planQueued)
        #expect(!GuidedLaunchOutcome.notPaired.planQueued && !GuidedLaunchOutcome.appMissing.planQueued)
        #expect(GuidedLaunchOutcome.appMissing.message(.en) == "Football Buddy isn't on your Apple Watch.")
    }
}
