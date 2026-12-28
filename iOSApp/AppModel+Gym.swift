import AppCore
import Foundation

/// The gym section (docs/research/GYM.md, docs/research/algorithms/GYM_IMPLEMENTED.md): the builder's set, the set
/// in progress and the diary. The rules, the generator and the load engine live in AppCore.
extension AppModel {
    static let gymDemoScreens: Set<String> = ["gym", "gymswap", "gymsession", "gymrest", "gymdone", "gymfinish", "gymsummary", "gymhistory", "gymparts",
                                              "gympartsset"]

    func saveGymLog(_ log: GymLog) {
        gymLog = log
        guard savesEntries else { return }
        state.saveGymLog(log)
    }

    /// The set in progress is stored after every change, so a closed or killed app does not lose it.
    func saveGymSession(_ session: GymSessionState?) {
        // A set logged or taken back here or on the watch, or the end of the session: the rest that was running is over.
        if savesEntries, session?.setsDone != gymSession?.setsDone { GymRestReminder.cancel() }
        gymSession = session
        guard savesEntries else { return }
        state.saveGymSession(session)
    }

    /// The Nordic and Copenhagen levels, for their card doses inside a set.
    var gymProgress: [WorkoutID: WorkoutProgress] {
        let planner = workoutPlanner
        return Dictionary(uniqueKeysWithValues: [WorkoutID.nordic, .copenhagen].map { ($0, planner.progress(WorkoutCatalog.workout($0))) })
    }

    /// The set the builder shows: the player's edited one for this choice, or a fresh one.
    var gymPlan: GymSetPlan {
        if let gymDraft, gymDraft.request == gymRequest { return gymDraft }
        return GymGenerator.generate(gymRequest, disliked: gymLog.dislikedSet, recent: gymLog.lastDone, progress: gymProgress,
                                     jumpFirst: workoutPlanner.history(0).strengthBlock)
    }

    var gymVerdict: GymVerdict { GymRules.evaluate(gymPlan, planner: workoutPlanner) }

    var gymNextDay: Date? { GymRules.nextDay(gymPlan, planner: workoutPlanner) }

    func setGymRequest(_ request: GymSetRequest) {
        var request = request
        let variants = GymGenerator.variants(for: request.parts, place: request.place)
        if !variants.contains(request.variant), let first = variants.first { request.variant = first }
        gymRequest = request
        gymDraft = nil
        if request.place != gymLog.place {
            var log = gymLog
            log.place = request.place
            saveGymLog(log)
        }
    }

    func swapGymExercise(_ old: Exercise, with new: Exercise) {
        gymDraft = GymGenerator.swap(gymPlan, replacing: old, with: new, progress: gymProgress)
    }

    /// The set is only a draft, so it changes at once and "Undo" puts the exercise back in its place.
    func removeGymExercise(_ exercise: Exercise) {
        let plan = gymPlan
        guard let index = plan.exercises.firstIndex(where: { $0.exercise == exercise }) else { return }
        let removed = plan.exercises[index]
        gymDraft = GymGenerator.remove(plan, exercise)
        delete(.init(message: UndoStrings.current.exerciseRemoved, undo: { [weak self] in
            guard let self, var draft = gymDraft, !draft.exercises.contains(where: { $0.exercise == exercise }) else { return }
            Reinsert.element(removed, at: index, in: &draft.exercises)
            gymDraft = draft
        }), key: "exercise:\(exercise)")
    }

    /// "Don't suggest this exercise again": marked, and replaced in today's set by the first alternative.
    func dislikeGymExercise(_ exercise: Exercise) {
        // The set on screen: after the dislike the generator would fill the slot by its own order, not the swap list's.
        let plan = gymPlan
        let options = GymGenerator.swaps(for: exercise, in: plan, disliked: gymLog.dislikedSet.union([exercise]),
                                         timesDone: gymLog.timesDone)
        var log = gymLog
        log.setDisliked(exercise, true)
        saveGymLog(log)
        if let replacement = options.samePattern.first ?? options.samePart.first {
            gymDraft = GymGenerator.swap(plan, replacing: exercise, with: replacement, progress: gymProgress)
        } else {
            gymDraft = GymGenerator.remove(plan, exercise)
        }
    }

    func undislikeGymExercise(_ exercise: Exercise) {
        var log = gymLog
        log.setDisliked(exercise, false)
        saveGymLog(log)
    }

    /// The set starts here and on the watch: the one sent ahead keeps its id, so a start on the watch and one here are one session.
    func startGymSession() {
        let plan = gymPlan
        var id: UUID?
        if let ahead = gymAheadSent, ahead.plan == plan, !gymLog.sessions.contains(where: { $0.id == ahead.id }) { id = ahead.id }
        gymAheadSent = nil
        saveGymSession(GymSessionState(plan: plan, started: Date(), id: id ?? UUID()))
        gymWatchLinked = false
        gymWatchOutcome = nil
        if settings.openGymOnWatch { startGymOnWatch() }
    }

    func logGymSet(_ set: GymSetLog, at index: Int) {
        guard var running = gymSession else { return }
        var set = set
        set.time = set.time ?? Date()
        running.log(set, at: index)
        saveGymSession(running)
        sendGymLive()
    }

    func rateGymSet(_ rating: SetRating, at index: Int) {
        guard var running = gymSession else { return }
        running.rateLastSet(rating, at: index)
        saveGymSession(running)
        sendGymLive()
    }

    /// Another exercise in the running set; the builder's set follows when it is the same one.
    func swapGymSessionExercise(at index: Int, with new: Exercise) {
        guard var running = gymSession else { return }
        let sameAsBuilder = running.plan == gymPlan
        running.swap(at: index, to: new, progress: gymProgress)
        if sameAsBuilder { gymDraft = running.plan }
        saveGymSession(running)
        sendGymLive()
    }

    /// The rest after the set just logged: its end also reaches a locked phone, with the set that comes.
    func remindGymRest(ends: Date) {
        guard savesEntries, let running = gymSession, !running.allDone else { return }
        let next = running.logs[running.current]
        GymRestReminder.schedule(ends: ends, body: next.exercise.title() + " · "
            + L10n.gym.setOf(next.sets.count + 1, next.prescription.sets))
    }

    func undoGymSet(at index: Int) {
        guard var running = gymSession else { return }
        running.removeLastSet(at: index)
        saveGymSession(running)
        sendGymLive()
    }

    /// The finished set goes to the diary and to the activity log, where it counts for load, fatigue and the caps.
    /// It is dated at its last set, so a Finish tapped hours later does not move it to another day.
    @discardableResult
    func finishGymSession(minutes: Int, effort: Int) -> UUID? {
        guard let running = gymSession else { return nil }
        saveGymSession(nil)
        let session = running.finished(minutes: minutes, effort: effort, at: Date())
        guard !session.exercises.isEmpty else {
            if gymWatchLinked { _ = receiver.send(GymWatchMessage(kind: .closed, id: running.id)) }
            gymWatchLinked = false
            return nil
        }
        if gymWatchLinked {
            _ = receiver.send(GymWatchMessage(kind: .finished, id: running.id, plan: GymWatchPlan(running, log: gymLog, sent: Date(), plain: !allows(.gymProgress)),
                                              minutes: minutes, effort: effort, ended: session.date))
        }
        gymWatchLinked = false
        keepGymSession(session, plan: running.plan)
        gymDraft = nil
        return session.id
    }

    /// The rating given afterwards for a session saved with an estimate, into the diary.
    func rateGymSession(_ id: UUID, effort: Int, minutes: Int) {
        var log = gymLog
        log.rate(id, effort: effort, minutes: minutes)
        saveGymLog(log)
    }

    /// A finished session goes into the diary and the activity log once, whichever device finished it.
    private func keepGymSession(_ session: GymSessionLog, plan: GymSetPlan) {
        guard !gymLog.sessions.contains(where: { $0.id == session.id }) else { return }
        var log = gymLog
        log.add(session)
        saveGymLog(log)
        logActivity(GymRules.logEntry(session, plan: plan))
    }

    func discardGymSession() {
        if gymWatchLinked, let running = gymSession {
            _ = receiver.send(GymWatchMessage(kind: .closed, id: running.id))
        }
        gymWatchLinked = false
        saveGymSession(nil)
    }

    // MARK: The watch

    /// "Start on watch" for the set just started: the session goes to the watch, then the watch app is woken to show it.
    /// Without a watch (not paired, no app) nothing happens and the phone session goes on alone.
    func startGymOnWatch() {
        guard let running = gymSession else { return }
        if demo {
            if demoScreen != nil { gymWatchOutcome = .opened }
            return
        }
        guard receiver.isPaired else {
            gymWatchOutcome = nil
            return
        }
        guard receiver.send(GymWatchMessage(kind: .live, id: running.id, plan: GymWatchPlan(running, log: gymLog, sent: Date(), plain: !allows(.gymProgress)))) else {
            gymWatchOutcome = nil
            return
        }
        gymWatchLinked = true
        Task { @MainActor [weak self] in
            let outcome = await WatchAppLauncher.open(GymHealthConfiguration.configuration)
            self?.gymWatchOutcome = outcome
        }
    }

    /// The session on screen, after a set was logged or taken back, to the watch.
    private func sendGymLive() {
        guard gymWatchLinked, !demo, let running = gymSession else { return }
        _ = receiver.send(GymWatchMessage(kind: .live, id: running.id, plan: GymWatchPlan(running, log: gymLog, sent: Date(), plain: !allows(.gymProgress))))
    }

    func forgetGymAhead() { gymAheadSent = nil }

    /// The next weight on screen; without Plus it never goes up by itself.
    func shownSuggestion(_ suggestion: GymSuggestion?) -> GymSuggestion? {
        allows(.gymProgress) ? suggestion : suggestion?.withoutRaise
    }

    /// Today's set for the watch, sent ahead so the player can start it there without the phone. Only when it changed.
    func sendGymAhead() {
        guard !demo, gymSession == nil, receiver.isWatchAppInstalled else { return }
        let plan = gymPlan
        guard !plan.isEmpty, gymAheadSent?.plan != plan else { return }
        let state = GymSessionState(plan: plan, started: Date())
        guard receiver.send(GymWatchMessage(kind: .ahead, id: state.id, plan: GymWatchPlan(state, log: gymLog, sent: Date(), plain: !allows(.gymProgress)))) else { return }
        gymAheadSent = state
    }

    /// What the watch sent: a set it logged, the end of a session it ran alone, or its leaving.
    func receiveGym(_ message: GymWatchMessage) {
        switch message.kind {
        case .ahead:
            break
        case .live:
            guard let remote = message.plan?.state else { return }
            if let running = gymSession {
                guard running.id == remote.id else { return }
                gymWatchLinked = true
                let merged = GymSessionState.merged(local: running, remote: remote)
                if merged != running { saveGymSession(merged) }
            } else if !gymLog.sessions.contains(where: { $0.id == remote.id }) {
                // Started on the watch alone: it shows here too, and finishes from either side.
                gymWatchLinked = true
                saveGymSession(remote)
            }
        case .finished:
            guard let remote = message.plan?.state, !gymLog.sessions.contains(where: { $0.id == remote.id }) else { return }
            let state = gymSession.map { $0.id == remote.id ? GymSessionState.merged(local: $0, remote: remote) : remote } ?? remote
            let session = state.finished(minutes: message.minutes ?? state.minutesSoFar(now: message.ended ?? Date()), effort: message.effort,
                                         estimate: message.estimatedEffort, at: message.ended ?? Date())
            guard !session.exercises.isEmpty else { return }
            if gymSession?.id == state.id {
                saveGymSession(nil)
                gymWatchLinked = false
                gymDraft = nil
            }
            keepGymSession(session, plan: state.plan)
        case .closed:
            if gymSession?.id == message.id { gymWatchLinked = false }
            if gymAheadSent?.id == message.id { gymAheadSent = nil }
        }
    }

    // MARK: Demo screens

    func openGymDemo(_ screen: String) {
        todayPath = [.addTraining, .gym]
        switch screen {
        case "gymswap":
            // The research's example: swapping the single-leg exercise (the player dislikes lunges).
            // A sheet asked for while its view is still being pushed is dropped, so wait for the push.
            let target = gymPlan.exercises.first { $0.info?.pattern == .singleLeg }?.exercise
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(800))
                self?.gymSwapping = target
            }
        case "gymsession":
            gymWatchOutcome = .opened
            var running = GymSessionState(plan: gymPlan, started: Date().addingTimeInterval(-22 * 60))
            for rating in [SetRating.right, .easy] {
                guard let suggestion = running.suggestion(0, log: gymLog) else { break }
                running.log(GymSetLog(load: suggestion.load, reps: suggestion.reps, rating: rating, suggested: suggestion.load,
                                      target: suggestion.reps), at: 0)
            }
            gymSession = running
            todayPath.append(.gymSession)
        case "gymrest", "gymdone", "gymfinish":
            // The rest after the first exercise, with a drawn exercise next; or every set logged.
            var plan = gymPlan
            if screen == "gymrest", plan.exercises.count > 1 {
                plan = GymGenerator.swap(plan, replacing: plan.exercises[1].exercise, with: .reverseLunge, progress: gymProgress)
            }
            var running = GymSessionState(plan: plan, started: Date().addingTimeInterval(-(screen == "gymrest" ? 12 : 48) * 60))
            for index in running.logs.indices where index == 0 || screen != "gymrest" {
                while !running.isDone(index) {
                    let suggestion = running.suggestion(index, log: gymLog)
                    let prescription = running.logs[index].prescription
                    let reps = suggestion?.reps ?? prescription.reps
                    let seconds = reps == nil ? suggestion?.seconds ?? prescription.seconds : nil
                    running.log(GymSetLog(load: prescription.usesLoad ? suggestion?.load : nil, reps: reps, seconds: seconds,
                                          rating: .right, suggested: suggestion?.load, target: reps ?? seconds), at: index)
                }
            }
            gymSession = running
            todayPath.append(.gymSession)
        case "gymparts", "gympartsset":
            // Legs, core and arms in 45 minutes: compound lifts cover the three.
            gymRequest = GymSetRequest(part: .legs, place: gymLog.place, moreParts: [.core, .arms], minutes: 45)
            gymDraft = nil
        case "gymsummary":
            if let last = gymLog.sessions.last { todayPath.append(.gymSummary(last.id)) }
        case "gymhistory":
            todayPath = [.addTraining, .gymHistory, .gymExercise(.backSquat)]
        default:
            break
        }
    }
}
