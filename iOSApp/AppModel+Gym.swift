import AppCore
import Foundation

/// The gym section (docs/research/GYM.md, docs/research/algorithms/GYM_IMPLEMENTED.md): the builder's set, the set
/// in progress and the diary. The rules, the generator and the load engine live in AppCore.
extension AppModel {
    static let gymDemoScreens: Set<String> = ["gym", "gymswap", "gymsession", "gymrest", "gymdone", "gymsummary", "gymhistory", "gymparts",
                                              "gympartsset"]

    func saveGymLog(_ log: GymLog) {
        gymLog = log
        guard !demo else { return }
        state.saveGymLog(log)
    }

    /// The set in progress is stored after every change, so a closed or killed app does not lose it.
    func saveGymSession(_ session: GymSessionState?) {
        gymSession = session
        guard !demo else { return }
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

    func removeGymExercise(_ exercise: Exercise) {
        gymDraft = GymGenerator.remove(gymPlan, exercise)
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

    func startGymSession() {
        saveGymSession(GymSessionState(plan: gymPlan, started: Date()))
    }

    func logGymSet(_ set: GymSetLog, at index: Int) {
        guard var running = gymSession else { return }
        var set = set
        set.time = set.time ?? Date()
        running.log(set, at: index)
        saveGymSession(running)
    }

    func undoGymSet(at index: Int) {
        guard var running = gymSession else { return }
        running.removeLastSet(at: index)
        saveGymSession(running)
    }

    /// The finished set goes to the diary and to the activity log, where it counts for load, fatigue and the caps.
    /// It is dated at its last set, so a Finish tapped hours later does not move it to another day.
    @discardableResult
    func finishGymSession(minutes: Int, effort: Int) -> UUID? {
        guard let running = gymSession else { return nil }
        saveGymSession(nil)
        let session = running.finished(minutes: minutes, effort: effort, at: Date())
        guard !session.exercises.isEmpty else { return nil }
        var log = gymLog
        log.add(session)
        saveGymLog(log)
        logActivity(GymRules.logEntry(session, plan: running.plan))
        gymDraft = nil
        return session.id
    }

    func discardGymSession() {
        saveGymSession(nil)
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
            var running = GymSessionState(plan: gymPlan, started: Date().addingTimeInterval(-22 * 60))
            for rating in [SetRating.right, .easy] {
                guard let suggestion = running.suggestion(0, log: gymLog) else { break }
                running.log(GymSetLog(load: suggestion.load, reps: suggestion.reps, rating: rating, suggested: suggestion.load,
                                      target: suggestion.reps), at: 0)
            }
            gymSession = running
            todayPath.append(.gymSession)
        case "gymrest", "gymdone":
            // The rest after the first exercise, with a drawn exercise next; or every set logged.
            var plan = gymPlan
            if screen == "gymrest", plan.exercises.count > 1 {
                plan = GymGenerator.swap(plan, replacing: plan.exercises[1].exercise, with: .reverseLunge, progress: gymProgress)
            }
            var running = GymSessionState(plan: plan, started: Date().addingTimeInterval(-(screen == "gymdone" ? 48 : 12) * 60))
            for index in running.logs.indices where index == 0 || screen == "gymdone" {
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
