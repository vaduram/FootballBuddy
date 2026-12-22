@testable import AppCore
import Foundation
import Testing

/// The gym session on the watch: the messages, the merge of the two copies of a session, what the watch counts.
struct GymWatchTests {
    let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func state(_ part: GymPart = .legs, id: UUID = UUID()) -> GymSessionState {
        let plan = GymGenerator.generate(GymSetRequest(part: part, variant: .strength, mechanics: .mix, place: .gym), disliked: [], recent: [:])
        return GymSessionState(plan: plan, started: start, id: id)
    }

    func watchPlan(_ state: GymSessionState, sent: Date? = nil) -> GymWatchPlan {
        GymWatchPlan(state, log: GymLog(), sent: sent ?? start, calendar: calendar)
    }

    func set(_ load: Double? = 40, reps: Int = 5, at seconds: Double = 60) -> GymSetLog {
        GymSetLog(load: load, reps: reps, rating: .right, target: reps, time: start.addingTimeInterval(seconds))
    }

    // MARK: Messages

    @Test func aMessageSurvivesTheUserInfoRoundTripWithItsPlan() throws {
        var running = state()
        running.log(set(), at: 0)
        let message = GymWatchMessage(kind: .live, id: running.id, plan: watchPlan(running), minutes: 41, effort: 7, ended: start)
        let back = try #require(GymWatchMessage(userInfo: try message.userInfo()))
        #expect(back == message)
        #expect(back.plan?.state.logs[0].sets.count == 1)
        #expect(GymWatchMessage(userInfo: ["guidedPlan": Data()]) == nil)
        #expect(GymWatchMessage(userInfo: [GymWatchMessage.userInfoKey: Data([1, 2, 3])]) == nil)
    }

    @Test func theWatchSuggestsEverySetLikeThePhone() throws {
        var running = state()
        let plan = watchPlan(running)
        let log = GymLog()
        for index in running.logs.indices {
            #expect(plan.suggestion(index) == running.suggestion(index, log: log, calendar: calendar))
        }
        running.log(GymSetLog(load: 40, reps: 4, rating: .easy, suggested: 40, target: 4, time: start), at: 0)
        #expect(plan.with(running).suggestion(0) == running.suggestion(0, log: log, calendar: calendar))
    }

    // MARK: Merge

    @Test func theCopyWithMoreLoggedSetsWinsAndNoSetAppearsTwice() {
        let local = state()
        var phone = local
        var watch = local
        phone.log(set(at: 10), at: 0)
        watch.log(set(at: 10), at: 0)
        watch.log(set(at: 90), at: 0)
        let merged = GymSessionState.merged(local: phone, remote: watch)
        #expect(merged.logs[0].sets.count == 2)
        #expect(GymSessionState.merged(local: watch, remote: phone) == merged)
        #expect(merged.setsDone == 2)
    }

    @Test func aTakenBackSetStaysTakenBack() {
        var phone = state()
        phone.log(set(at: 10), at: 0)
        var watch = phone
        watch.log(set(at: 90), at: 0)
        phone = watch
        phone.removeLastSet(at: 0)
        // The watch still has two sets, the phone one set at a higher revision.
        let merged = GymSessionState.merged(local: watch, remote: phone)
        #expect(merged.logs[0].sets.count == 1)
    }

    @Test func bothSidesPickTheSameCopyWhenTheyLoggedAtOnce() {
        let base = state()
        var phone = base
        var watch = base
        phone.log(set(40, at: 10), at: 0)
        watch.log(set(45, at: 12), at: 0)
        #expect(GymSessionState.merged(local: phone, remote: watch) == GymSessionState.merged(local: watch, remote: phone))
    }

    @Test func aStateFromBeforeTheWatchStillDecodes() throws {
        var running = state()
        running.log(set(), at: 0)
        var json = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(running)) as? [String: Any])
        json.removeValue(forKey: "revision")
        let old = try JSONDecoder().decode(GymSessionState.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.revision == nil)
        #expect(old.setsDone == 1)
    }

    // MARK: Store

    @Test func aSetSentAheadIsStartedOnTheWatchAndKeepsItsId() {
        let ahead = watchPlan(state())
        var store = GymWatchStore()
        store.receive(GymWatchMessage(kind: .ahead, id: ahead.state.id, plan: ahead), now: start)
        #expect(store.ahead?.state.id == ahead.state.id)
        store.start(ahead)
        #expect(store.live?.state.id == ahead.state.id)
        #expect(store.ahead == nil)
    }

    @Test func aStaleSetSentAheadIsNotKept() {
        let ahead = watchPlan(state(), sent: start)
        var store = GymWatchStore()
        store.receive(GymWatchMessage(kind: .ahead, id: ahead.state.id, plan: ahead), now: start.addingTimeInterval(13 * 3600))
        #expect(store.ahead == nil)
    }

    @Test func aLiveMessageMergesIntoTheRunningSession() {
        var running = state()
        let plan = watchPlan(running)
        var store = GymWatchStore(live: plan)
        running.log(set(), at: 0)
        store.receive(GymWatchMessage(kind: .live, id: running.id, plan: watchPlan(running)), now: start)
        #expect(store.live?.state.setsDone == 1)
        // An older copy arriving late does not undo it.
        store.receive(GymWatchMessage(kind: .live, id: plan.state.id, plan: plan), now: start)
        #expect(store.live?.state.setsDone == 1)
    }

    @Test func anotherSessionDoesNotReplaceOneWithSets() {
        var running = state()
        running.log(set(), at: 0)
        var store = GymWatchStore(live: watchPlan(running))
        let other = watchPlan(state())
        store.receive(GymWatchMessage(kind: .live, id: other.state.id, plan: other), now: start)
        #expect(store.live?.state.id == running.id)
    }

    @Test func anEndedSessionDoesNotComeBackFromALateMessage() {
        let running = state()
        let plan = watchPlan(running)
        var store = GymWatchStore(live: plan)
        store.receive(GymWatchMessage(kind: .finished, id: running.id, plan: plan, minutes: 40, effort: 6), now: start)
        #expect(store.live == nil)
        #expect(store.finishedOnPhone == running.id)
        store.receive(GymWatchMessage(kind: .live, id: running.id, plan: plan), now: start)
        store.receive(GymWatchMessage(kind: .ahead, id: running.id, plan: plan), now: start)
        #expect(store.live == nil && store.ahead == nil)
    }

    @Test func theStoreSurvivesEncoding() {
        let store = GymWatchStore(ahead: watchPlan(state()), live: watchPlan(state(.core)))
        #expect(GymWatchStore.decode(store.encoded()) == store)
        #expect(GymWatchStore.decode(nil) == GymWatchStore())
    }

    // MARK: Results in the diary

    @Test func theWatchsSessionGoesIntoTheDiaryOnceWhateverTheSideThatFinishes() {
        var running = state()
        running.log(set(at: 100), at: 0)
        running.log(set(at: 200), at: 0)
        let first = running.finished(minutes: 38, effort: 7, at: start.addingTimeInterval(300))
        var log = GymLog()
        log.add(first)
        log.add(running.finished(minutes: 38, effort: 7, at: start.addingTimeInterval(900)))
        #expect(log.sessions.count == 1)
        #expect(log.sessions[0].setCount == 2)
        #expect(log.sessions[0].id == running.id)
    }

    // MARK: Counting

    func item(_ exercise: Exercise, _ prescription: GymPrescription) -> GymExerciseLog {
        GymExerciseLog(exercise: exercise, prescription: prescription)
    }

    @Test func onlyValidatedCountableExercisesInRepsAreCounted() throws {
        let reps = GymPrescription.secondary
        // Overhead press: armsUp, countable and validated.
        #expect(GymWatchRules.countProfile(item(.overheadPress, reps)) != nil)
        // The barbell squat is "maybe", the bench press too, pogo hops and the palloff press are not validated.
        #expect(GymWatchRules.countProfile(item(.squat, reps)) == nil)
        #expect(GymWatchRules.countProfile(item(.benchPress, reps)) == nil)
        #expect(GymWatchRules.countProfile(item(.pogoHops, reps)) == nil)
        #expect(GymWatchRules.countProfile(item(.pallofPress, reps)) == nil)
        #expect(GymWatchRules.countProfile(item(.row, reps)) == nil)
        // A hold or a carry is not counted even for a counted exercise.
        #expect(GymWatchRules.countProfile(item(.overheadPress, .hold)) == nil)
        #expect(GymWatchRules.countProfile(item(.overheadPress, .carry)) == nil)
    }

    @Test func everyCountedExerciseInTheCatalogueIsInTheCatalogueOfTheGuidedWorkouts() {
        for info in GymCatalog.all {
            let entry = RepCountingCatalog.entry(info.exercise)
            let counted = GymWatchRules.countProfile(item(info.exercise, .secondary)) != nil
            if counted {
                #expect(entry?.countability == .countable)
                #expect(RepCountingCatalog.validated.contains(entry!.profile))
            }
        }
    }

    @Test func aOneSidedSetCountsBothSidesAndLogsTheRepsPerSide() {
        var one = GymPrescription.secondary
        one.perSide = true
        one.reps = 6
        #expect(GymWatchRules.countTarget(one) == 12)
        #expect(GymWatchRules.loggedReps(total: 12, one) == 6)
        #expect(GymWatchRules.loggedReps(total: 11, one) == 5)
        var both = GymPrescription.secondary
        both.reps = 6
        #expect(GymWatchRules.countTarget(both) == 6)
        #expect(GymWatchRules.loggedReps(total: 6, both) == 6)
        #expect(GymWatchRules.countTarget(.hold) == nil)
    }

    @Test func theLoggedSetIsTheOnePhoneButtonsLog() {
        let squat = item(.squat, .primary)
        let suggestion = GymSuggestion(load: 60, reps: 4, reason: .fromEstimate)
        let logged = GymWatchRules.logged(squat, suggestion: suggestion, load: 62.5, reps: 4, seconds: nil, rating: .hard, time: start)
        #expect(logged.load == 62.5 && logged.suggested == 60 && logged.reps == 4 && logged.target == 4 && logged.rating == .hard)
        let hold = GymWatchRules.logged(item(.frontPlank, .hold), suggestion: nil, load: nil, reps: nil, seconds: 30, rating: .right, time: start)
        #expect(hold.reps == nil && hold.seconds == 30 && hold.load == nil && hold.target == 30)
    }
}
