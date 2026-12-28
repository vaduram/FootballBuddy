import Foundation

// The gym session on the Apple Watch (docs/research/algorithms/GYM_IMPLEMENTED.md, "On the watch"): what the iPhone sends
// the watch, what the watch sends back, and the rules for counting reps in a set. Everything travels over the existing
// WatchConnectivity queue (`transferUserInfo`); nothing goes anywhere else.

/// A set for the watch: the session state and what the watch cannot work out alone (it has no diary), so it can suggest every
/// weight of the session by itself.
public struct GymWatchPlan: Codable, Sendable, Equatable {
    public var state: GymSessionState
    /// The first set of each exercise from the diary (`GymLoadEngine.nextSession`); later sets follow the last set.
    public var first: [GymSuggestion?]
    /// The exercise's first session with a weight: "hard" drops the weight by 10 %.
    public var calibration: [Bool]
    /// The best weight in the diary per exercise, for the big-jump line.
    public var best: [Double?]
    public var sent: Date
    /// Without Plus the watch suggests no heavier weight either (`GymSuggestion.withoutRaise`).
    public var plain: Bool?

    /// A plan sent ahead stays useful for the rest of the day (the player may start on the watch alone).
    public static let freshHours = 12.0

    public init(state: GymSessionState, first: [GymSuggestion?], calibration: [Bool], best: [Double?], sent: Date) {
        self.state = state
        self.first = first
        self.calibration = calibration
        self.best = best
        self.sent = sent
    }

    /// From the phone's diary at `sent`.
    public init(_ state: GymSessionState, log: GymLog, sent: Date, plain: Bool = false, calendar: Calendar = .current) {
        var first: [GymSuggestion?] = []
        var calibration: [Bool] = []
        var best: [Double?] = []
        for index in state.logs.indices {
            let item = state.logs[index]
            let past = log.past(item.exercise, before: state.started)
            first.append(GymCatalog.info(item.exercise).map {
                GymLoadEngine.nextSession($0, prescription: item.prescription, history: past, today: state.started, calendar: calendar)
            })
            calibration.append(GymLoadEngine.isCalibration(item.prescription, history: past))
            best.append(past.flatMap { $0.sets.compactMap(\.load) }.max())
        }
        self.init(state: state, first: first, calibration: calibration, best: best, sent: sent)
        if plain { self.plain = true }
    }

    public func isFresh(now: Date) -> Bool {
        now >= sent && now.timeIntervalSince(sent) < Self.freshHours * 3600
    }

    /// The same plan with another copy of the state (after a merge).
    public func with(_ state: GymSessionState) -> GymWatchPlan {
        var copy = self
        copy.state = state
        return copy
    }

    /// What the next set of exercise `index` should be, as on the phone (`GymSessionState.suggestion`).
    public func suggestion(_ index: Int) -> GymSuggestion? {
        plain == true ? adapted(index)?.withoutRaise : adapted(index)
    }

    private func adapted(_ index: Int) -> GymSuggestion? {
        guard state.logs.indices.contains(index), let info = GymCatalog.info(state.logs[index].exercise) else { return nil }
        let item = state.logs[index]
        if let last = item.sets.last {
            return GymLoadEngine.nextSet(after: last, prescription: item.prescription, info: info,
                                         calibration: calibration.indices.contains(index) ? calibration[index] : false)
        }
        return first.indices.contains(index) ? first[index] : nil
    }

    /// The best weight so far (diary and this session).
    public func bestLoad(_ index: Int) -> Double? {
        guard state.logs.indices.contains(index) else { return nil }
        let earlier = best.indices.contains(index) ? best[index] : nil
        return (state.logs[index].sets.compactMap(\.load) + [earlier].compactMap { $0 }).max()
    }
}

/// One message between the phone and the watch.
public struct GymWatchMessage: Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable {
        /// Today's set, sent ahead so the watch can start it alone. Nothing is running.
        case ahead
        /// The session in progress: sent at the start and after every set, by whichever side logged it.
        case live
        /// The session ended, with its minutes and effort; the receiver ends it too.
        case finished
        /// The session was thrown away (the phone's Discard), or the watch left it.
        case closed
    }

    public var kind: Kind
    public var id: UUID
    public var plan: GymWatchPlan?
    public var minutes: Int?
    public var effort: Int?
    /// The watch's estimate when the player skipped the question (`EffortEstimate.gym`).
    public var estimatedEffort: Int?
    public var ended: Date?

    public static let userInfoKey = "gymWatch"

    public init(kind: Kind, id: UUID, plan: GymWatchPlan? = nil, minutes: Int? = nil, effort: Int? = nil,
                estimatedEffort: Int? = nil, ended: Date? = nil) {
        self.kind = kind
        self.id = id
        self.plan = plan
        self.minutes = minutes
        self.effort = effort
        self.estimatedEffort = estimatedEffort
        self.ended = ended
    }

    public func userInfo() throws -> [String: Any] { [Self.userInfoKey: try JSONEncoder().encode(self)] }

    /// `nil` for a userInfo of another kind, or one from a newer app this one cannot read.
    public init?(userInfo: [String: Any]) {
        guard let data = userInfo[Self.userInfoKey] as? Data, let message = try? JSONDecoder().decode(Self.self, from: data) else { return nil }
        self = message
    }
}

/// What the watch keeps between launches: today's set sent ahead, the session in progress, and the sessions that ended so a late
/// message cannot bring one back.
public struct GymWatchStore: Codable, Sendable, Equatable {
    public static let storageKey = "gymWatchStore"
    static let closedLimit = 20

    public var ahead: GymWatchPlan?
    public var live: GymWatchPlan?
    public var closed: [UUID] = []
    /// The phone finished the session the watch had open; the watch shows that instead of the step (until it closes it).
    public var finishedOnPhone: UUID?

    public init(ahead: GymWatchPlan? = nil, live: GymWatchPlan? = nil) {
        self.ahead = ahead
        self.live = live
    }

    public mutating func receive(_ message: GymWatchMessage, now: Date) {
        switch message.kind {
        case .ahead:
            guard let plan = message.plan, !closed.contains(plan.state.id), plan.isFresh(now: now) else { return }
            // A newer set ahead replaces an older one; a running session is not touched.
            if let ahead, ahead.sent > plan.sent { return }
            ahead = plan
        case .live:
            guard let plan = message.plan, !closed.contains(plan.state.id) else { return }
            if let current = live {
                guard current.state.id == plan.state.id else {
                    // Another session: take it over only while nothing was logged in the running one.
                    if current.state.setsDone == 0 { live = plan }
                    return
                }
                live = current.with(GymSessionState.merged(local: current.state, remote: plan.state))
            } else {
                live = plan
            }
            if ahead?.state.id == live?.state.id { ahead = nil }
        case .finished:
            if live?.state.id == message.id { finishedOnPhone = message.id }
            end(message.id)
        case .closed:
            end(message.id)
        }
    }

    /// The watch's own start of a session: from today's set sent ahead, with its id, so the phone knows it.
    public mutating func start(_ plan: GymWatchPlan) {
        live = plan
        if ahead?.state.id == plan.state.id { ahead = nil }
    }

    /// The state after a set was logged or taken back on the watch.
    public mutating func update(_ state: GymSessionState) {
        guard let live, live.state.id == state.id else { return }
        self.live = live.with(state)
    }

    public mutating func end(_ id: UUID) {
        if live?.state.id == id { live = nil }
        if ahead?.state.id == id { ahead = nil }
        if !closed.contains(id) { closed.append(id) }
        closed = Array(closed.suffix(Self.closedLimit))
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(self) }

    public static func decode(_ data: Data?) -> GymWatchStore {
        data.flatMap { try? JSONDecoder().decode(GymWatchStore.self, from: $0) } ?? GymWatchStore()
    }
}

/// Counting reps in a gym set. The same rule as the guided workouts: only exercises `RepCountingCatalog` rates countable whose
/// movement class passed the benchmark, only for a set measured in reps. Everything else is set with the Digital Crown.
public enum GymWatchRules {
    /// The profile to count this exercise's set with, or `nil` when the player sets the reps.
    public static func countProfile(_ item: GymExerciseLog) -> RepProfile? {
        let p = item.prescription
        guard p.reps != nil, p.seconds == nil, p.meters == nil else { return nil }
        return RepCountingCatalog.profile(for: item.exercise)
    }

    /// The reps the watch counts in one set: both sides of a one-sided set together (it counts the whole block).
    public static func countTarget(_ prescription: GymPrescription) -> Int? {
        prescription.reps.map { $0 * (prescription.perSide ? 2 : 1) }
    }

    /// The reps the diary stores for a counted or confirmed total: per side for a one-sided set, rounded down (the
    /// weaker side decides what was done).
    public static func loggedReps(total: Int, _ prescription: GymPrescription) -> Int {
        prescription.perSide ? total / 2 : total
    }

    /// The crown's start value for the reps of a set not counted: the suggestion, else the prescription.
    public static func startReps(_ item: GymExerciseLog, suggestion: GymSuggestion?) -> Int? {
        suggestion?.reps ?? item.prescription.reps
    }

    public static let repsRange = 0...50
    public static let secondsRange = 1...180

    /// The step of the seconds crown: single seconds for a maximal push, 5 s otherwise, as on the phone.
    public static func secondsStep(_ prescription: GymPrescription) -> Int { prescription.role == .maxPush ? 1 : 5 }

    /// The set as the diary keeps it: what the phone's rating button logs.
    public static func logged(_ item: GymExerciseLog, suggestion: GymSuggestion?, load: Double?, reps: Int?, seconds: Int?,
                              rating: SetRating, time: Date) -> GymSetLog {
        let p = item.prescription
        let timed = p.reps == nil && seconds != nil
        let target = p.reps == nil ? (suggestion?.seconds ?? p.seconds) : (suggestion?.reps ?? p.reps)
        return GymSetLog(load: p.usesLoad ? load : nil, reps: timed ? nil : reps, seconds: timed ? seconds : nil, rating: rating,
                         suggested: suggestion?.load, target: target, time: time)
    }
}
