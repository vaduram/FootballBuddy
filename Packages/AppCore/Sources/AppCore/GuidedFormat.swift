import Foundation

/// One step of the plan overview on the watch.
public struct GuidedLine: Sendable, Hashable, Identifiable {
    public var part: GuidedPart
    public var title: String
    /// "4 × 4 min", "3 × 6 per leg".
    public var dose: String
    public var details: [String]
    public var index: Int
    /// Which part of a combined session the line is of.
    public var segment: Int?

    public var id: Int { index }
}

/// Every text the watch shows for a guided plan, in the player's language.
public enum GuidedFormat {
    /// The workout's name, or the mobility set with its length as the pain gate left it (the plan's own minutes).
    public static func title(_ plan: GuidedPlan, language: AppLanguage = .current) -> String {
        if let own = plan.own { return MyRunFormat.name(own, language: language) }
        return plan.mobility.map { MobilityFormat.title($0, minutes: plan.plannedMinutes, language: language) }
            ?? GuidedCombo.title(plan.workoutIDs, language: language)
    }

    public static func subtitle(_ plan: GuidedPlan, language: AppLanguage = .current) -> String {
        if let own = plan.own { return MyRunFormat.estimate(own, language: language) }
        var parts: [String] = []
        if let level = plan.level { parts.append(L10n.workouts(language).level(level, plan.levels)) }
        parts.append(L10n.guided(language).aboutMinutes(plan.plannedMinutes))
        return parts.joined(separator: " · ")
    }

    /// G17: "Your 30-15 IFT from September 3, 2026 is older than 12 weeks: repeat the test." for a plan the phone sent with
    /// an old test's distances; `nil` otherwise.
    public static func oldTestNote(_ plan: GuidedPlan, language: AppLanguage = .current, timeZone: TimeZone = .current) -> String? {
        plan.oldTestDate.map { L10n.workouts(language).viftOld(WorkoutFormat.testDay($0, language: language, timeZone: timeZone)) }
    }

    public static func partTitle(_ part: GuidedPart, language: AppLanguage = .current) -> String {
        let w = L10n.workouts(language)
        switch part {
        case .warmUp: return w.warmUp
        case .main: return w.mainSet
        case .coolDown: return w.coolDown
        }
    }

    /// "4 min", "1:30", "15 s".
    public static func time(_ seconds: Int, language: AppLanguage = .current) -> String {
        if seconds >= 60 && seconds % 60 == 0 { return L10n.workouts(language).duration("\(seconds / 60)") }
        return seconds >= 60 ? Format.duration(Double(seconds)) : "\(seconds) s"
    }

    /// "171–181 bpm" or "< 124 bpm".
    public static func heartRate(_ range: ClosedRange<Int>, language: AppLanguage = .current) -> String {
        let w = L10n.workouts(language)
        return range.lowerBound == 0 ? w.bpm("< \(range.upperBound)") : w.bpm(WorkoutFormat.range(range))
    }

    public static func pace(_ range: ClosedRange<Double>, language: AppLanguage = .current) -> String {
        if range.lowerBound == range.upperBound { return FitnessStrings.kmh(range.lowerBound, language: language) }
        let low = Format.number(range.lowerBound, digits: range.lowerBound == range.lowerBound.rounded() ? 0 : 1, language: language)
        return low + "–" + FitnessStrings.kmh(range.upperBound, language: language)
    }

    public static func meters(_ range: ClosedRange<Int>) -> String { WorkoutFormat.range(range) + " m" }

    static func cue(_ cue: GuidedCue, language: AppLanguage) -> String {
        let w = L10n.workouts(language)
        switch cue {
        case .maxIntent: return w.maxIntent
        case .talkTest: return w.talkTest
        case .fastNotSprint: return w.fastNotSprint
        case .shuttle: return w.shuttleNote
        case .lowering(let s): return w.lowering(s)
        case .hold(let s): return w.hold(s)
        case .tempo(let s): return HomeStrengthStrings.strings(language).secondsEach(s)
        case .repsInReserve(let r): return w.repsInReserve(WorkoutFormat.range(r))
        case .percentEffort(let r): return w.percentEffort(WorkoutFormat.range(r))
        case .cadence(let r): return w.cadence(WorkoutFormat.range(r))
        }
    }

    /// A sprint is counted in metres; a timed run shows its distance as a target.
    static func countsMeters(_ step: GuidedStep) -> Bool {
        step.meters != nil && (step.seconds == nil || step.cues.contains(.maxIntent))
    }

    /// Heart rate, pace, distance per bout, effort and how to do it.
    public static func intensity(_ step: GuidedStep, language: AppLanguage = .current) -> [String] {
        let w = L10n.workouts(language)
        var out: [String] = []
        if let range = step.heartRate { out.append(heartRate(range, language: language)) }
        if let meters = step.meters, let seconds = step.seconds, !countsMeters(step) {
            out.append(w.metersIn(WorkoutFormat.range(meters), seconds))
        }
        if let range = step.paceKmh { out.append(pace(range, language: language)) }
        if let effort = step.effort { out.append(w.effort(WorkoutFormat.range(effort))) }
        out += step.cues.map { cue($0, language: language) }
        if let load = step.load {
            let s = HomeStrengthStrings.strings(language)
            out.append(s.loadNote(step.exercise, load) ?? s.load(load))
        }
        return out
    }

    /// "4 × 4 min", "3 × 16 × 15 s", "4 × 4–6", "3 × 6 per leg", "3 × 60 m".
    public static func dose(_ step: GuidedStep, language: AppLanguage = .current) -> String {
        let w = L10n.workouts(language)
        var parts: [String] = []
        if step.sets > 1 { parts.append("\(step.sets)") }
        if step.bouts > 1 { parts.append("\(step.bouts)") }
        if let meters = step.meters, countsMeters(step) {
            parts.append(Self.meters(meters))
        } else if let seconds = step.seconds {
            parts.append(time(seconds, language: language))
        }
        if let reps = step.reps { parts.append(WorkoutFormat.range(reps)) }
        // Warm-up sets without a count of reps: "2 ×".
        if parts.count == 1 && step.sets > 1 && step.reps == nil && step.seconds == nil && step.meters == nil {
            return "\(step.sets) ×"
        }
        var text = parts.joined(separator: " × ")
        if let side = step.side { text += (text.isEmpty ? "" : " ") + (side == .perLeg ? w.perLeg : w.perSide) }
        return text
    }

    static func restText(_ seconds: Int, _ kind: RestKind, heartRate: ClosedRange<Int>?, language: AppLanguage) -> String {
        var text = time(seconds, language: language)
        if kind != .passive { text += ", " + L10n.workouts(language).restKind(kind) }
        if let heartRate { text += " (" + Self.heartRate(heartRate, language: language) + ")" }
        return text
    }

    public static func lines(_ plan: GuidedPlan, language: AppLanguage = .current) -> [GuidedLine] {
        if plan.mobility != nil { return MobilityFormat.lines(plan, language: language) }
        if let own = plan.own { return MyRunFormat.lines(own, language: language) }
        let w = L10n.workouts(language)
        return plan.steps.enumerated().map { index, step in
            var details = intensity(step, language: language)
            // A circuit's rounds are shown once, in the header of the main set.
            let circuit = step.part == .main && (plan.rounds ?? 0) > 1
            if !circuit && !step.grouped {
                if step.bouts > 1, let rest = step.rest {
                    details.append(w.rest(restText(rest, step.restKind, heartRate: step.restHeartRate, language: language)))
                }
                if step.sets > 1, let rest = step.setRest ?? (step.bouts > 1 ? nil : step.rest) {
                    let kind = step.setRest != nil ? step.setRestKind : step.restKind
                    let text = restText(rest, kind, heartRate: step.restHeartRate, language: language)
                    details.append(step.bouts > 1 ? w.betweenSets(text) : w.rest(text))
                }
            }
            var copy = step
            if circuit {
                copy.sets = 1
                copy.bouts = 1
            }
            return GuidedLine(part: step.part, title: title(step.exercise, in: plan, language: language), dose: dose(copy, language: language),
                              details: details, index: index, segment: step.segment)
        }
    }

    // MARK: Live

    public static func name(_ block: GuidedBlock, in plan: GuidedPlan, language: AppLanguage = .current) -> String {
        let g = L10n.guided(language)
        if let own = plan.steps[block.step].own { return MyRunFormat.kind(own, language: language) }
        guard block.kind == .work else { return g.rest }
        if let mobility = plan.steps[block.step].mobility { return mobility.title(in: language) }
        return title(plan.steps[block.step].exercise, in: plan, language: language)
    }

    /// A home strength session's warm-up walk is done on the spot.
    static func title(_ exercise: Exercise, in plan: GuidedPlan, language: AppLanguage) -> String {
        plan.home != nil && exercise == .walk ? HomeStrengthStrings.strings(language).warmUpName
            : L10n.guided(language).shortExercise(exercise)
    }

    /// "walk back", "easy jog" under a rest.
    public static func restKind(_ block: GuidedBlock, language: AppLanguage = .current) -> String? {
        guard block.kind == .rest, let kind = block.restKind, kind != .passive else { return nil }
        return L10n.workouts(language).restKind(kind)
    }

    /// "Round 1 of 3 · Set 2 of 4 · Rep 3 of 6 · Side 1 of 2"; `nil` for a single block.
    public static func counter(_ block: GuidedBlock, language: AppLanguage = .current) -> String? {
        let g = L10n.guided(language)
        var parts: [String] = []
        if let round = block.round, let rounds = block.rounds { parts.append(g.roundOf(round, rounds)) }
        if block.sets > 1 { parts.append(g.setOf(block.set, block.sets)) }
        if block.bouts > 1 { parts.append(g.repOf(block.bout, block.bouts)) }
        if let side = block.side { parts.append(g.sideOf(side, 2)) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The big text of a tap-to-finish block: "4–6", "30 m", "3 × 60 m".
    public static func manualDose(_ block: GuidedBlock, in plan: GuidedPlan, language: AppLanguage = .current) -> String? {
        guard block.kind == .work, block.isManual else { return nil }
        let step = plan.steps[block.step]
        if step.grouped { return dose(step, language: language) }
        if let meters = step.meters { return Self.meters(meters) }
        guard let reps = step.reps else { return nil }
        let w = L10n.workouts(language)
        return WorkoutFormat.range(reps) + (step.side.map { " " + ($0 == .perLeg ? w.perLeg : w.perSide) } ?? "")
    }

    /// "Next: Rest 3 min" or "Next: Squat · Set 3 of 4"; the last block says so.
    public static func next(after index: Int, in blocks: [GuidedBlock], plan: GuidedPlan, language: AppLanguage = .current) -> String {
        let g = L10n.guided(language)
        guard index + 1 < blocks.count else { return g.lastBlock }
        let block = blocks[index + 1]
        var parts = [name(block, in: plan, language: language)]
        let step = plan.steps[block.step]
        if let rest = block.heartRateRest {
            parts[0] = g.restUntil(L10n.workouts(language).bpm("\(rest.targetBpm)"))
        } else if let seconds = block.seconds {
            parts[0] += " " + time(seconds, language: language)
        } else if let meters = block.meters {
            parts[0] += " " + MyRunFormat.distance(meters, language: language)
        } else if let kcal = block.kcal {
            parts[0] += " " + MyRunFormat.kcal(kcal)
        } else if step.meters != nil || step.grouped, let dose = manualDose(block, in: plan, language: language) {
            // Strength reps are on the set's own screen; "8–10" alone would read as a duration.
            parts[0] += " " + dose
        }
        if block.kind == .work || step.own != nil, let counter = counter(block, language: language) { parts.append(counter) }
        return g.next(parts.joined(separator: " · "))
    }

    public static func heartStatus(_ status: GuidedHeartStatus, language: AppLanguage = .current) -> String? {
        let g = L10n.guided(language)
        switch status {
        case .noSignal: return nil
        case .below: return g.heartBelow
        case .inRange: return g.heartInRange
        case .above: return g.heartAbove
        }
    }
}
