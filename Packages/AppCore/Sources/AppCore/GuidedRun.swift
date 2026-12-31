import Foundation

// Running a guided plan on the watch: the block timeline, the haptic cues it calls for, the heart-rate
// and pace guidance, and the result that goes back to the phone as a logged extra.

public enum GuidedEvent: Sendable, Equatable {
    /// 3, 2, 1 before work starts (the countdown, or the end of a rest).
    case countdown(Int)
    case started(GuidedBlock.Kind)
    case finished
}

/// Where the player is in the plan. Times are active seconds since Start (pauses excluded); the first
/// block begins after the countdown.
public struct GuidedRun: Codable, Sendable {
    public static let countdownSeconds = 5.0
    public static let countdownClicks = 3

    public private(set) var blocks: [GuidedBlock]
    public private(set) var index = 0
    /// When the current block began.
    public private(set) var blockStart: Double = GuidedRun.countdownSeconds
    public private(set) var isFinished: Bool
    /// Work blocks that ran out or got their Done.
    public private(set) var completedWork = 0
    public private(set) var skippedWork = 0
    /// The blocks whose work was done, for the parts of a combined session.
    public private(set) var doneBlocks: Set<Int> = []
    private var lastTick: Double?
    /// The current block ends here instead of after its `seconds` (a heart-rate rest that is done).
    private var endOverride: Double?
    /// The workout's running totals (`measure`) and what they were when the current block began.
    private var totalMeters = 0.0
    private var totalKcal: Double?
    private var startMeters = 0.0
    private var startKcal = 0.0

    public init(blocks: [GuidedBlock]) {
        self.blocks = blocks
        isFinished = blocks.isEmpty
    }

    /// More blocks behind a finished plan (a part added at the open end), starting at `now`.
    public mutating func append(_ more: [GuidedBlock], at now: Double) -> [GuidedEvent] {
        guard isFinished, !more.isEmpty, !blocks.isEmpty else { return [] }
        index = blocks.count
        blocks += more
        blockStart = now
        lastTick = now
        endOverride = nil
        isFinished = false
        return [.started(more[0].kind)]
    }

    /// The GPS metres and the active energy of the workout so far, for blocks that end on them; before `tick`.
    public mutating func measure(meters: Double, kcal: Double?) {
        totalMeters = meters
        totalKcal = kcal
    }

    public var blockMeters: Double { max(0, totalMeters - startMeters) }
    /// `nil` while Health has given no energy.
    public var blockKcal: Double? { totalKcal.map { max(0, $0 - startKcal) } }

    public var current: GuidedBlock? { isFinished ? nil : blocks[index] }
    public var next: GuidedBlock? { !isFinished && index + 1 < blocks.count ? blocks[index + 1] : nil }
    public var totalWork: Int { blocks.filter { $0.kind == .work }.count }

    public func isCountingDown(at now: Double) -> Bool { index == 0 && !isFinished && now < blockStart }

    public func elapsed(at now: Double) -> Double { max(0, now - blockStart) }

    /// Length of the current block: its `seconds`, or shorter once `endEarly` moved its end; `nil` for a tap-to-finish one.
    public var currentSeconds: Double? {
        guard let seconds = current?.seconds else { return nil }
        return endOverride.map { $0 - blockStart } ?? Double(seconds)
    }

    /// The current block's end was moved by `endEarly`.
    public var endsEarly: Bool { endOverride != nil }

    /// Seconds left of a timed block; `nil` for a tap-to-finish one.
    public func remaining(at now: Double) -> Double? {
        guard let seconds = currentSeconds else { return nil }
        if isCountingDown(at: now) { return seconds }
        return max(0, seconds - elapsed(at: now))
    }

    /// Seconds to the first block while counting down.
    public func countdownRemaining(at now: Double) -> Double { max(0, blockStart - now) }

    /// Advances timed blocks that ran out and returns the cues for the haptics.
    public mutating func tick(at now: Double) -> [GuidedEvent] {
        defer { lastTick = now }
        guard !isFinished else { return [] }
        var events: [GuidedEvent] = []
        let last = lastTick ?? -Double.infinity
        if index == 0 && now < blockStart {
            events += clicks(before: blockStart, from: last, to: now)
            return events
        }
        if index == 0 && last < blockStart {
            events.append(.started(blocks[0].kind))
        }
        while let seconds = currentSeconds, now >= blockStart + seconds {
            events += advance(at: blockStart + seconds, completed: true)
        }
        while let block = current {
            if let goal = block.meters, blockMeters >= Double(goal) {
                // The next block starts where the goal was, not where the tick came.
                let next = startMeters + Double(goal)
                events += advance(at: now, completed: true)
                startMeters = next
            } else if let goal = block.kcal, let done = blockKcal, done >= Double(goal) {
                events += advance(at: now, completed: true)
            } else {
                break
            }
        }
        if let block = current, block.kind == .rest, let seconds = currentSeconds, next?.kind == .work {
            events += clicks(before: blockStart + seconds, from: max(last, blockStart), to: now)
        }
        return events
    }

    /// Moves the end of the current timed block to `end`: only earlier than planned and not before `now`.
    public mutating func endEarly(at end: Double, now: Double) {
        guard !isFinished, !isCountingDown(at: now), let seconds = currentSeconds else { return }
        let target = max(end, now)
        guard target < blockStart + seconds else { return }
        endOverride = target
    }

    /// Done on a tap-to-finish block, or the end of a timed one reached early.
    public mutating func complete(at now: Double) -> [GuidedEvent] {
        guard !isFinished, !isCountingDown(at: now) else { return [] }
        return advance(at: now, completed: true)
    }

    /// Skips the countdown, a rest or a block of work.
    public mutating func skip(at now: Double) -> [GuidedEvent] {
        guard !isFinished else { return [] }
        if isCountingDown(at: now) {
            blockStart = now
            lastTick = now
            return [.started(blocks[0].kind)]
        }
        return advance(at: now, completed: false)
    }

    private mutating func advance(at time: Double, completed: Bool) -> [GuidedEvent] {
        if blocks[index].kind == .work {
            if completed {
                completedWork += 1
                doneBlocks.insert(index)
            } else {
                skippedWork += 1
            }
        }
        endOverride = nil
        startMeters = totalMeters
        startKcal = totalKcal ?? 0
        guard index + 1 < blocks.count else {
            isFinished = true
            return [.finished]
        }
        index += 1
        blockStart = time
        return [.started(blocks[index].kind)]
    }

    private func clicks(before start: Double, from last: Double, to now: Double) -> [GuidedEvent] {
        (1...Self.countdownClicks).reversed().compactMap { n in
            let at = start - Double(n)
            return last < at && now >= at ? .countdown(n) : nil
        }
    }
}

public enum GuidedHeartStatus: Sendable, Equatable {
    case noSignal, below, inRange, above
}

/// A heart-rate tap: which side of the band, and how far beyond its edge (`PaceHaptics.level(bpmBeyondBand:)`).
public struct HeartTap: Sendable, Equatable {
    public var status: GuidedHeartStatus
    public var level: Int

    public init(status: GuidedHeartStatus, level: Int) {
        self.status = status
        self.level = level
    }

    /// A heart rate above the band says slow down, below it speed up: the same two taps as for a pace.
    public var cue: PaceCue? {
        switch status {
        case .above: .slowDown
        case .below: .speedUp
        case .inRange, .noSignal: nil
        }
    }
}

/// Heart rate and pace against the step's target.
public enum GuidedGuide {
    /// Heart rate lags: a bout of 3 min or more is judged in its last 2 min (WORKOUTS.md R3), a long
    /// continuous run after 3 min. Shorter bouts get colour only, no haptics (app default).
    public static func settleSeconds(blockSeconds: Int?) -> Double? {
        guard let seconds = blockSeconds, seconds >= 180 else { return nil }
        return seconds >= 600 ? 180 : Double(seconds - 120)
    }

    public static func heart(_ bpm: Double?, target: ClosedRange<Int>?) -> GuidedHeartStatus {
        guard let bpm, let target else { return .noSignal }
        if target.lowerBound > 0 && bpm < Double(target.lowerBound) { return .below }
        if bpm > Double(target.upperBound) { return .above }
        return .inRange
    }

    /// GPS speed is noisy, so the band is the target ± 5 %, at least ± 0.5 km/h: about the distance error of a watch
    /// over a whole run (Gilgen-Ammann 2020, WORKOUTS.md §5.4).
    public static func paceBand(_ target: ClosedRange<Double>) -> ClosedRange<Double> {
        let tolerance = max(PaceGuide.toleranceKmh, target.upperBound * 0.05)
        return (target.lowerBound - tolerance)...(target.upperBound + tolerance)
    }

    public static func pace(_ speedKmh: Double?, target: ClosedRange<Double>) -> PaceGuidance {
        guard let speedKmh else { return .noSignal }
        let band = paceBand(target)
        if speedKmh < band.lowerBound { return .tooSlow }
        if speedKmh > band.upperBound { return .tooFast }
        return .onPace
    }

    /// The speed window for a bout: half of it, 4–10 s.
    public static func paceWindow(blockSeconds: Int?) -> Double {
        min(PaceGuide.windowSeconds, max(4, Double(blockSeconds ?? 20) / 2))
    }

    /// Metres covered between two session times, from the GPS track.
    public static func meters(_ samples: [LocationSample], from start: Double, to end: Double) -> Double? {
        let inside = samples.filter { $0.time >= start - 1 && $0.time <= end + 1 }
        let segments = MovementAnalyzer.segments(inside)
        guard !segments.isEmpty else { return nil }
        return segments.reduce(0) { total, segment in
            let overlap = min(segment.end, end) - max(segment.start, start)
            guard overlap > 0, segment.duration > 0 else { return total }
            return total + segment.meters * overlap / segment.duration
        }
    }
}

/// Decides when the wrist gets a tap for a heart rate off the band. A wrist reading scatters about ±7 bpm around
/// a chest strap (95 % limits of agreement −7.19 to 6.64 bpm; Lambe 2026, npj Digit Med, 82 studies), so one
/// reading just past the edge says little. The numbers below are design choices, not study results (WORKOUTS.md §5.2):
/// - no tap before the heart rate had time to rise (`GuidedGuide.settleSeconds`, from R3);
/// - off the band means at least `marginBpm` past its edge, held for `holdSeconds`; back on it means inside the
///   band again (hysteresis), so a reading wobbling at the edge never taps;
/// - while off the band one tap every `repeatSeconds` (Martin, 22 Dec 2026), two taps at least `minimumGapSeconds` apart,
///   and the same direction again needs `repeatSeconds` unless the heart rate came back onto the band in between.
/// A tap says what to do (above the band: slow down, below: speed up) and how far off the runner is, the way a pace tap does.
public struct GuidedNudger: Sendable {
    public static let marginBpm = 3.0
    public static let holdSeconds = 15.0
    public static let minimumGapSeconds = 60.0
    public static let repeatSeconds = 60.0

    private var lastNudge = -Double.infinity
    /// The direction of the last tap until the heart rate is back on the band.
    private var nudged: GuidedHeartStatus?
    /// The excursion in progress: which way and since when.
    private var off: (status: GuidedHeartStatus, since: Double)?

    public init() {}

    /// A new block: its own excursion and settling; the time of the last tap still counts for the gap.
    public mutating func reset() {
        nudged = nil
        off = nil
    }

    /// The tap to play now, if any; called on every tick of a work block with a heart-rate target.
    public mutating func check(_ bpm: Double?, target: ClosedRange<Int>?, elapsedInBlock: Double, blockSeconds: Int?,
                               now: Double) -> HeartTap? {
        guard let target, let bpm, let settle = GuidedGuide.settleSeconds(blockSeconds: blockSeconds) else {
            off = nil
            return nil
        }
        let side = GuidedGuide.heart(bpm, target: target)
        if side == .inRange {
            off = nil
            nudged = nil
        } else if off?.status != side {
            let beyond = side == .above ? bpm > Double(target.upperBound) + Self.marginBpm
                                        : bpm < Double(target.lowerBound) - Self.marginBpm
            off = beyond ? (side, now) : nil
        }
        guard elapsedInBlock >= settle, let off, now - off.since >= Self.holdSeconds,
              now - lastNudge >= (nudged == off.status ? Self.repeatSeconds : Self.minimumGapSeconds) else { return nil }
        lastNudge = now
        nudged = off.status
        let beyond = off.status == .above ? bpm - Double(target.upperBound) : Double(target.lowerBound) - bpm
        return HeartTap(status: off.status, level: PaceHaptics.level(bpmBeyondBand: beyond))
    }
}

/// What the watch sends back: logged on the phone exactly like "Done" in the library.
public struct GuidedResult: Codable, Sendable, Hashable {
    public static let userInfoKey = "guidedResult"

    public var planID: UUID
    public var workout: WorkoutID
    public var end: Date
    public var minutes: Int
    /// Session effort 1–10; `nil` when the player skipped the question (never for a mobility set).
    public var effort: Int?
    public var completedWork: Int
    public var totalWork: Int
    /// The mobility or yoga set of the plan; `workout` is then `.mobility`.
    public var mobility: MobilitySetKey?
    /// What the watch filled in from the data when the player skipped the question (`EffortEstimate`). Kept apart from
    /// `effort`, so it is never taken for a rating. Absent from a recovered checkpoint: that attempt stays unrated.
    public var estimatedEffort: Int?
    /// What each workout of a combined session did; `nil` for a plain one.
    public var parts: [GuidedResultPart]?
    /// Started on the watch after the same workout was already done that day: logged beside the first one.
    public var again: Bool?

    public init(planID: UUID, workout: WorkoutID, end: Date, minutes: Int, effort: Int?, completedWork: Int, totalWork: Int,
                mobility: MobilitySetKey? = nil, estimatedEffort: Int? = nil, parts: [GuidedResultPart]? = nil) {
        self.planID = planID
        self.workout = workout
        self.end = end
        self.minutes = minutes
        self.effort = Self.effort(effort, mobility: mobility)
        self.completedWork = completedWork
        self.totalWork = totalWork
        self.mobility = mobility
        self.estimatedEffort = estimatedEffort
        self.parts = parts
    }

    /// The effort 1–10 to send. A mobility set's effort is fixed (2, breathing 1; MOBILITY.md decision 10), so a skipped
    /// question, the wrist going down or a recovered checkpoint still count it in the load.
    public static func effort(_ value: Int?, mobility: MobilitySetKey?) -> Int? {
        (value ?? mobility.map { MobilityCatalog.set($0).targetEffort.upperBound }).map { min(10, max(1, $0)) }
    }

    /// The seconds of the whole recorded workout, the player's pauses included (decisions P13 and Q1), to whole minutes,
    /// at least one.
    public static func minutes(activeSeconds: Double) -> Int { max(1, Int((activeSeconds / 60).rounded())) }

    /// A mobility set is logged as mobility without a library workout, so it never counts as M1.
    public var logEntry: ActivityLogEntry {
        let rating = Self.effort(effort, mobility: mobility)
        let estimate = rating == nil ? estimatedEffort.map { EffortEstimate.clamped($0) } : nil
        // The player's own run is as long as they made it: ended early it is still a whole run, never a broken attempt.
        let own = workout == .ownRun
        return ActivityLogEntry(day: end, kind: workout.workout.logKind, done: true, workout: mobility == nil ? workout : nil,
                                minutes: minutes, effort: rating ?? estimate,
                                partial: !own && completedWork < totalWork ? true : nil, mobility: mobility, fromWatch: true,
                                effortEstimated: estimate == nil ? nil : true,
                                workShare: own ? nil : Self.share(completedWork, of: totalWork))
    }

    static func share(_ done: Int, of total: Int) -> Double? { done < total ? Double(done) / Double(total) : nil }

    /// What goes to the log: one entry, or one per part of a combined session, each with its own minutes, so the plan and
    /// the rules count every workout. The minutes add up to the session's and they share its one effort, so the load is the
    /// session's effort × minutes once. The parts carry the session's id: rating one rates them all.
    public var logEntries: [ActivityLogEntry] {
        guard let parts, !parts.isEmpty else { return [logEntry] }
        let rating = Self.effort(effort, mobility: nil)
        let estimate = rating == nil ? estimatedEffort.map { EffortEstimate.clamped($0) } : nil
        var later = parts.reduce(0) { $0 + $1.minutes }
        return parts.map { part in
            later -= part.minutes
            return ActivityLogEntry(day: end.addingTimeInterval(-Double(later) * 60), kind: part.workout.workout.logKind, done: true,
                                    workout: part.workout, minutes: part.minutes, effort: rating ?? estimate,
                                    partial: part.completedWork < part.totalWork ? true : nil, fromWatch: true,
                                    effortEstimated: estimate == nil ? nil : true, session: parts.count > 1 ? planID : nil,
                                    workShare: Self.share(part.completedWork, of: part.totalWork), home: part.home)
        }
    }

    /// The log with this result in it. A second delivery changes nothing, and neither does a result for a workout
    /// already logged as done that day ("Done" on the phone, a complete rated watch result): the rules allow each workout
    /// and each set once a day. A partial or unrated watch entry of that day (a crashed or abandoned attempt) is not such a
    /// log: the better of the two stays (`ActivityLogEntry.isBetterAttempt`), keeping an effort the attempt was rated with.
    /// `again`: the player started a workout already done that day on purpose, so it is logged beside the first one; only a
    /// second delivery of the same result is left out.
    public func adding(to log: [ActivityLogEntry], calendar: Calendar = .current, again: Bool = false) -> [ActivityLogEntry] {
        logEntries.reduce(log) { log, entry in
            // Own runs are each their own: two a day are two runs.
            guard again || entry.workout == .ownRun else { return entry.addingAttempt(to: log, calendar: calendar) }
            return log.contains { $0.workout == entry.workout && abs($0.day.timeIntervalSince(entry.day)) < 1 } ? log : log + [entry]
        }
    }

    /// The phone counts it in load and fatigue only with an effort (`WorkoutLoad`). A skipped effort question or the
    /// wrist going down on it saves the watch's estimate, flagged; a dead battery or a crash leave a library workout
    /// unrated; a mobility set always carries its fixed effort.
    /// An unrated library workout can still be rated on the iPhone afterwards (`ActivityLogEntry.awaitsEffort`, H10).
    public var countsInLoad: Bool { !WorkoutLoad.sessionLoads(logEntries).isEmpty }

    public func userInfo() throws -> [String: Any] { [Self.userInfoKey: try JSONEncoder().encode(self)] }

    public init?(userInfo: [String: Any]) {
        guard let data = userInfo[Self.userInfoKey] as? Data,
              let result = try? JSONDecoder().decode(GuidedResult.self, from: data) else { return nil }
        self = result
    }
}

/// Written while a guided workout runs, so a crash or a dead battery still logs what was done.
public struct GuidedCheckpoint: Codable, Sendable, Hashable {
    public var planID: UUID
    public var workout: WorkoutID
    /// Seconds from the start of the workout to the checkpoint, the player's pauses included. The name is from before
    /// decisions P13 and Q1 made the whole recorded workout the duration; it stays so checkpoints already written decode.
    public var activeSeconds: Double
    public var completedWork: Int
    public var totalWork: Int
    public var savedAt: Date
    public var mobility: MobilitySetKey?
    public var parts: [GuidedResultPart]?

    public init(planID: UUID, workout: WorkoutID, activeSeconds: Double, completedWork: Int, totalWork: Int, savedAt: Date,
                mobility: MobilitySetKey? = nil, parts: [GuidedResultPart]? = nil) {
        self.planID = planID
        self.workout = workout
        self.activeSeconds = activeSeconds
        self.completedWork = completedWork
        self.totalWork = totalWork
        self.savedAt = savedAt
        self.mobility = mobility
        self.parts = parts
    }

    /// Without an effort: the phone keeps it out of the load, as an unrated session. A mobility set takes its fixed one.
    public var result: GuidedResult {
        GuidedResult(planID: planID, workout: workout, end: savedAt, minutes: GuidedResult.minutes(activeSeconds: activeSeconds),
                     effort: nil, completedWork: completedWork, totalWork: totalWork, mobility: mobility, parts: parts)
    }
}

extension ActivityLogEntry {
    /// The same library workout, or the same mobility set in any length, is already done that day: the rules allow
    /// each once a day, so "Done" on the phone and the watch's result never log it twice.
    public func isAlreadyLogged(in log: [ActivityLogEntry], calendar: Calendar = .current) -> Bool {
        log.contains { isSameDone(as: $0, calendar: calendar) }
    }

    /// "Done" on a library workout's page. The watch's result for it may have come in while the Done sheet was open:
    /// the day keeps that one entry, so the workout counts once, and takes the effort given here when the watch sent
    /// no rating (a skipped question: none, or an estimate from the data), so it counts at all. A partial watch entry with an
    /// effort of its own (a rated attempt, a mobility set) gives way to it: the player did the workout without the watch.
    public func addingDone(to log: [ActivityLogEntry], calendar: Calendar = .current) -> [ActivityLogEntry] {
        guard let index = indexOfSameDone(in: log, calendar: calendar) else { return log + [self] }
        if log[index].isWatchAttempt && log[index].partial == true && log[index].isRated {
            var updated = log
            updated[index] = self
            return updated
        }
        guard !log[index].isRated, let effort else { return log }
        var updated = log
        updated[index].effort = effort
        updated[index].effortEstimated = effortEstimated
        if let session = log[index].session {
            for other in updated.indices where updated[other].session == session && updated[other].awaitsRating {
                updated[other].effort = effort
                updated[other].effortEstimated = effortEstimated
            }
        }
        return updated
    }

    /// A library workout the watch logged without an effort (Skip, wrist down, dead battery, crash): the iPhone asks for one
    /// afterwards, like after a match (decision H10, 4 Dec 2026). Only such a watch result (or a run from
    /// Apple Health without a usable heart rate) has minutes without an effort: "Done" on the phone always carries an effort, a ticked suggestion has no minutes, a mobility set always has its fixed
    /// effort, and gym sets are left out.
    public var awaitsEffort: Bool {
        done && effort == nil && minutes != nil && (workout != nil || healthRun != nil) && gym == nil && mobility == nil
    }

    /// The player can still rate it: no effort at all, or one filled in from the data (a skipped question on the watch,
    /// guided workouts and gym sessions).
    public var awaitsRating: Bool { awaitsEffort || (done && effortEstimated == true && minutes != nil) }

    /// The entries of the same combined session, this one included; just this one for anything else.
    public func sessionEntries(in log: [ActivityLogEntry]) -> [ActivityLogEntry] {
        guard let session else { return [self] }
        return log.filter { $0.session == session }.sorted { $0.day < $1.day }
    }

    /// The log with this entry rated: `effort` (0–10) and the `minutes` the player confirmed. Unchanged when the entry is no
    /// longer in the log as it was (rated meanwhile with Done, undone) or does not await a rating. For a part of a combined
    /// session the minutes are the whole session's: every part gets the effort and its share of them.
    public func rated(effort: Int, minutes: Int, in log: [ActivityLogEntry]) -> [ActivityLogEntry] {
        guard awaitsRating, let index = log.firstIndex(of: self) else { return log }
        var updated = log
        let group = session.map { session in log.indices.filter { log[$0].session == session && log[$0].awaitsRating } } ?? [index]
        let recorded = group.reduce(0) { $0 + (log[$1].minutes ?? 0) }
        var left = max(1, minutes), recordedLeft = recorded
        for (n, i) in group.enumerated() {
            let own = log[i].minutes ?? 0
            let share = n == group.count - 1 || recordedLeft <= 0 ? left
                : Int((Double(left) * Double(own) / Double(recordedLeft)).rounded())
            updated[i].effort = min(10, max(0, effort))
            updated[i].minutes = max(1, share)
            updated[i].effortEstimated = nil
            left -= share
            recordedLeft -= own
        }
        return updated
    }

    /// A watch entry that is partial or unrated: a crashed, abandoned or unrated attempt. It counts in the load when it has an
    /// effort, but it neither blocks the same workout later that day (`WorkoutRules`) nor keeps a better result out.
    public var isWatchAttempt: Bool { done && fromWatch == true && (partial == true || effort == nil) }

    /// The effort is the player's own (or a mobility set's fixed one), not an estimate from the data.
    var isRated: Bool { effort != nil && effortEstimated != true }

    /// An attempt broken off and never rated by the player (the watch crashed or restarted, the question was skipped): it is
    /// not done for the plan, the suggestions or Today. An estimate still counts in the load. A part the player did rate
    /// counts as done, unless it was only a short try (`isShortTry`).
    public var isAbortedAttempt: Bool { (isWatchAttempt && partial == true && !isRated) || (fromWatch == true && isShortTry) }

    /// The log with this watch entry in it: added, in place of a worse attempt of the day, or not at all (`GuidedResult.adding`).
    /// It keeps the rating the player gave the attempt; an estimate for the shorter attempt does not carry over.
    func addingAttempt(to log: [ActivityLogEntry], calendar: Calendar) -> [ActivityLogEntry] {
        guard let index = indexOfSameDone(in: log, calendar: calendar) else { return log + [self] }
        let attempt = log[index]
        guard attempt.isWatchAttempt, isBetterAttempt(than: attempt) else { return log }
        var entry = self
        if !entry.isRated && attempt.isRated {
            entry.effort = attempt.effort
            entry.effortEstimated = nil
        }
        var updated = log
        updated[index] = entry
        return updated
    }

    /// More of the workout done: a whole one over a partial one, then more minutes, then a rating over an estimate over none.
    func isBetterAttempt(than other: ActivityLogEntry) -> Bool {
        let whole = partial != true, otherWhole = other.partial != true
        if whole != otherWhole { return whole }
        let minutes = minutes ?? 0, otherMinutes = other.minutes ?? 0
        if minutes != otherMinutes { return minutes > otherMinutes }
        func rank(_ entry: ActivityLogEntry) -> Int { entry.isRated ? 2 : entry.effort != nil ? 1 : 0 }
        return rank(self) > rank(other)
    }

    func indexOfSameDone(in log: [ActivityLogEntry], calendar: Calendar) -> Int? {
        log.firstIndex { isSameDone(as: $0, calendar: calendar) }
    }

    private func isSameDone(as logged: ActivityLogEntry, calendar: Calendar) -> Bool {
        logged.done && calendar.isDate(logged.day(in: calendar), inSameDayAs: day)
            && (mobility.map { logged.mobility?.set == $0.set } ?? (logged.workout == workout && logged.home?.areas == home?.areas))
    }
}
