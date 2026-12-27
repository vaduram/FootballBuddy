import Foundation

// The gym diary on the iPhone (docs/research/GYM.md §6.1): every set with weight, reps and rating, the
// exercises the player does not want offered again, and the place last used. It stays on the phone and in
// backups; the activity log gets one entry per session so load and fatigue count it (GymRules.logEntry).

public struct GymExerciseLog: Codable, Sendable, Hashable, Identifiable {
    public var exercise: Exercise
    public var prescription: GymPrescription
    public var sets: [GymSetLog]

    public init(exercise: Exercise, prescription: GymPrescription, sets: [GymSetLog] = []) {
        self.exercise = exercise
        self.prescription = prescription
        self.sets = sets
    }

    public var id: Exercise { exercise }
}

public struct GymSessionLog: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var date: Date
    public var request: GymSetRequest
    public var exercises: [GymExerciseLog]
    public var minutes: Int?
    public var effort: Int?
    /// `effort` was filled in from the data (`EffortEstimate.gym`), not given by the player.
    public var effortEstimated: Bool?

    public init(id: UUID = UUID(), date: Date, request: GymSetRequest, exercises: [GymExerciseLog], minutes: Int? = nil,
                effort: Int? = nil, effortEstimated: Bool? = nil) {
        self.id = id
        self.date = date
        self.request = request
        self.exercises = exercises
        self.minutes = minutes
        self.effort = effort
        self.effortEstimated = effortEstimated
    }

    public var setCount: Int { exercises.reduce(0) { $0 + $1.sets.count } }

    private enum CodingKeys: String, CodingKey { case id, date, request, exercises, minutes, effort, effortEstimated }

    /// An exercise this version does not know is left out; the rest of the session stays.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        date = try c.decode(Date.self, forKey: .date)
        request = try c.decode(GymSetRequest.self, forKey: .request)
        exercises = c.decodeLenientList(GymExerciseLog.self, forKey: .exercises, in: decoder)
        minutes = try? c.decodeIfPresent(Int.self, forKey: .minutes)
        effort = try? c.decodeIfPresent(Int.self, forKey: .effort)
        effortEstimated = try? c.decodeIfPresent(Bool.self, forKey: .effortEstimated)
    }
}

/// One session of one exercise, for the history screen.
public struct GymExercisePoint: Sendable, Hashable, Identifiable {
    public var date: Date
    public var sets: [GymSetLog]
    /// The heaviest weight that day.
    public var topLoad: Double?
    /// The estimated maximum (only sets with reps + RIR ≤ 12), shown as a range.
    public var estimate: Double?
    public var estimateRange: ClosedRange<Double>?
    public var bestReps: Int?
    public var bestSeconds: Int?

    public var id: Date { date }
}

public struct GymLog: Codable, Sendable, Hashable {
    public var sessions: [GymSessionLog]
    /// "Don't suggest again" (GYM.md §2.4 step 5).
    public var disliked: [Exercise]
    public var place: GymPlace

    public init(sessions: [GymSessionLog] = [], disliked: [Exercise] = [], place: GymPlace = .gym) {
        self.sessions = sessions
        self.disliked = disliked
        self.place = place
    }

    private enum CodingKeys: String, CodingKey { case sessions, disliked, place }

    /// A session or an exercise this version cannot read is left out; the rest of the diary stays.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sessions = c.decodeLenientList(GymSessionLog.self, forKey: .sessions, in: decoder)
        disliked = c.decodeLenientList(Exercise.self, forKey: .disliked, in: decoder)
        place = (try? c.decodeIfPresent(GymPlace.self, forKey: .place)) ?? .gym
    }

    public var isEmpty: Bool { sessions.isEmpty && disliked.isEmpty }

    public var dislikedSet: Set<Exercise> { Set(disliked) }

    public mutating func add(_ session: GymSessionLog) {
        sessions.removeAll { $0.id == session.id }
        sessions.append(session)
        sessions.sort { $0.date < $1.date }
    }

    public mutating func remove(_ id: UUID) { sessions.removeAll { $0.id == id } }

    /// The player's rating given afterwards for a session saved with an estimate.
    public mutating func rate(_ id: UUID, effort: Int, minutes: Int) {
        guard let index = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[index].effort = effort
        sessions[index].minutes = minutes
        sessions[index].effortEstimated = nil
    }

    public mutating func setDisliked(_ exercise: Exercise, _ disliked: Bool) {
        self.disliked.removeAll { $0 == exercise }
        if disliked { self.disliked.append(exercise) }
    }

    /// Exercise → when it was last done, so the generator keeps the usual ones.
    public var lastDone: [Exercise: Date] {
        var result: [Exercise: Date] = [:]
        for session in sessions {
            for item in session.exercises where !item.sets.isEmpty {
                result[item.exercise] = max(result[item.exercise] ?? .distantPast, session.date)
            }
        }
        return result
    }

    public var timesDone: [Exercise: Int] {
        var result: [Exercise: Int] = [:]
        for session in sessions {
            for item in session.exercises where !item.sets.isEmpty { result[item.exercise, default: 0] += 1 }
        }
        return result
    }

    /// The earlier sessions of an exercise, oldest first, for the load engine.
    public func past(_ exercise: Exercise, before date: Date = .distantFuture) -> [GymLoadEngine.Past] {
        sessions.filter { $0.date < date }.compactMap { session in
            let sets = session.exercises.filter { $0.exercise == exercise }.flatMap(\.sets)
            return sets.isEmpty ? nil : GymLoadEngine.Past(date: session.date, sets: sets)
        }
    }

    /// The first set of the next session for a planned exercise (the builder's "4 × 4 · 72.5 kg").
    public func suggestion(_ item: GymPlannedExercise, today: Date, calendar: Calendar = .current) -> GymSuggestion? {
        guard let info = item.info else { return nil }
        return GymLoadEngine.nextSession(info, prescription: item.prescription, history: past(item.exercise, before: today),
                                         today: today, calendar: calendar)
    }

    /// The history screen of one exercise (GYM.md §6.2 screen 7), oldest first.
    public func history(_ exercise: Exercise) -> [GymExercisePoint] {
        past(exercise).map { past in
            GymExercisePoint(date: past.date, sets: past.sets, topLoad: past.sets.compactMap(\.load).max(),
                             estimate: past.estimatedMax, estimateRange: past.estimateSet.flatMap(GymLoadEngine.estimateRange),
                             bestReps: past.sets.compactMap(\.reps).max(), bestSeconds: past.sets.compactMap(\.seconds).max())
        }
    }

    /// Exercises with any logged set, the most recent first.
    public var exercisesDone: [Exercise] {
        lastDone.sorted { $0.value > $1.value }.map(\.key)
    }

    /// Backup restore: sessions by id, the other device's dislikes added.
    public static func merged(phone: GymLog, other: GymLog) -> GymLog {
        var result = phone
        for session in other.sessions where !phone.sessions.contains(where: { $0.id == session.id }) { result.add(session) }
        for exercise in other.disliked where !result.disliked.contains(exercise) { result.disliked.append(exercise) }
        return result
    }
}

/// A set in progress on the iPhone (GYM.md §6.2 screen 5): what was logged, and what comes next.
public struct GymSessionState: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var started: Date
    public var plan: GymSetPlan
    public var logs: [GymExerciseLog]
    /// The exercise on screen.
    public var current: Int
    /// Counts every logged or taken-back set, so the iPhone and the watch can tell which copy is newer (`merged`).
    /// `nil` in sets stored before the watch took part.
    public var revision: Int?

    public init(plan: GymSetPlan, started: Date, id: UUID = UUID()) {
        self.id = id
        self.started = started
        self.plan = plan
        self.logs = plan.exercises.map { GymExerciseLog(exercise: $0.exercise, prescription: $0.prescription) }
        self.current = 0
    }

    public var setsDone: Int { logs.reduce(0) { $0 + $1.sets.count } }

    public func isDone(_ index: Int) -> Bool {
        logs.indices.contains(index) && logs[index].sets.count >= logs[index].prescription.sets
    }

    public var allDone: Bool { logs.indices.allSatisfy(isDone) }

    /// What the next set of exercise `index` should be: the first one from the history, later ones from the last set.
    public func suggestion(_ index: Int, log: GymLog, calendar: Calendar = .current) -> GymSuggestion? {
        guard logs.indices.contains(index), let info = GymCatalog.info(logs[index].exercise) else { return nil }
        let item = logs[index]
        let past = log.past(item.exercise, before: started)
        if let last = item.sets.last {
            return GymLoadEngine.nextSet(after: last, prescription: item.prescription, info: info,
                                         calibration: GymLoadEngine.isCalibration(item.prescription, history: past))
        }
        return GymLoadEngine.nextSession(info, prescription: item.prescription, history: past, today: started, calendar: calendar)
    }

    /// The best weight so far (this session or the last), for the big-jump line.
    public func bestLoad(_ index: Int, log: GymLog) -> Double? {
        guard logs.indices.contains(index) else { return nil }
        let item = logs[index]
        return (item.sets.compactMap(\.load) + log.past(item.exercise, before: started).flatMap { $0.sets.compactMap(\.load) }).max()
    }

    public mutating func log(_ set: GymSetLog, at index: Int) {
        guard logs.indices.contains(index) else { return }
        logs[index].sets.append(set)
        revision = (revision ?? 0) + 1
        if isDone(index), let next = logs.indices.first(where: { !isDone($0) && $0 > index }) ?? logs.indices.first(where: { !isDone($0) }) {
            current = next
        }
    }

    /// How the last set of an exercise felt, given while resting.
    public mutating func rateLastSet(_ rating: SetRating, at index: Int) {
        guard logs.indices.contains(index), !logs[index].sets.isEmpty else { return }
        logs[index].sets[logs[index].sets.count - 1].rating = rating
        revision = (revision ?? 0) + 1
    }

    /// Another exercise in the place of one without a logged set; the rest of the session stays as it is.
    public mutating func swap(at index: Int, to new: Exercise, progress: [WorkoutID: WorkoutProgress] = [:]) {
        guard logs.indices.contains(index), plan.exercises.indices.contains(index), logs[index].sets.isEmpty else { return }
        let swapped = GymGenerator.swap(plan, replacing: logs[index].exercise, with: new, progress: progress).exercises[index]
        guard swapped.exercise == new else { return }
        plan.exercises[index] = swapped
        logs[index] = GymExerciseLog(exercise: new, prescription: swapped.prescription)
        revision = (revision ?? 0) + 1
    }

    public mutating func removeLastSet(at index: Int) {
        guard logs.indices.contains(index), !logs[index].sets.isEmpty else { return }
        logs[index].sets.removeLast()
        revision = (revision ?? 0) + 1
        // Taking a set back returns to its exercise, even after the session moved on.
        current = index
    }

    /// The newer of two copies of one session (the iPhone's and the watch's): the higher revision, then the one with more sets,
    /// then the one with the later last set, then `local`. Both sides pick the same copy, so they converge; a set logged on both
    /// at the same moment is kept from one only. Sets are never merged one by one, so a set cannot appear twice.
    public static func merged(local: GymSessionState, remote: GymSessionState) -> GymSessionState {
        guard local.id == remote.id else { return local }
        let (l, r) = (local.revision ?? 0, remote.revision ?? 0)
        if l != r { return l > r ? local : remote }
        if remote.setsDone != local.setsDone { return remote.setsDone > local.setsDone ? remote : local }
        let (lt, rt) = (local.lastSetTime ?? .distantPast, remote.lastSetTime ?? .distantPast)
        return rt > lt ? remote : local
    }

    /// When the last set was logged: the session's end, even when Finish comes hours later.
    public var lastSetTime: Date? { logs.flatMap(\.sets).compactMap(\.time).max() }

    /// The plan with only the exercises that have a set: what the rules and the activity log see.
    public var performedPlan: GymSetPlan { plan.keeping(Set(logs.filter { !$0.sets.isEmpty }.map(\.exercise))) }

    /// The finished session for the diary, dated at its last set (`now` when the sets carry no time); exercises
    /// without a set are left out.
    /// Without a rating (`effort` nil) the watch's `estimate` is saved, flagged.
    public func finished(minutes: Int?, effort: Int?, estimate: Int? = nil, at now: Date) -> GymSessionLog {
        GymSessionLog(id: id, date: lastSetTime ?? now, request: plan.request, exercises: logs.filter { !$0.sets.isEmpty },
                      minutes: minutes, effort: effort ?? estimate, effortEstimated: effort == nil && estimate != nil ? true : nil)
    }

    /// Minutes from the start to the last set (or `now`), rounded, within what the finish sheet offers.
    public func minutesSoFar(now: Date) -> Int {
        let minutes = Int(((lastSetTime ?? now).timeIntervalSince(started) / 60).rounded())
        return min(Self.minutesRange.upperBound, max(Self.minutesRange.lowerBound, minutes))
    }

    /// The finish sheet's range of minutes.
    public static let minutesRange = 5...180
}
