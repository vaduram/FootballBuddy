import Foundation

// A mobility set on the watch (MOBILITY_YOGA.md §5.2): every block is timed, repetitions run on their tempo, a 5-s
// rest separates the sides and rounds of an exercise and a 15-s rest names the next one, so the watch's timeline is
// exactly the §3.1 formula. The haptics are the guided workouts' own; side, PNF and breath haptics are phase 2.

extension GuidedPlanner {
    /// The set (after the pain gate) as a plan for the watch: one main step per exercise.
    public static func mobilityPlan(_ set: MobilitySet, id: UUID = UUID(), created: Date = Date()) -> GuidedPlan {
        let steps = set.items.map { item -> GuidedStep in
            // Watches without the mobility catalogue show the M1 stretch name.
            var step = GuidedStep(part: .main, exercise: .hipStretches)
            step.mobility = item.exercise
            step.seconds = item.work.seconds
            step.bouts = item.rounds
            step.side = item.sides == .perSide ? .perSide : nil
            if case .reps(let count, _) = item.work { step.reps = count...count }
            return step
        }
        var plan = GuidedPlan(id: id, workout: .mobility, created: created, level: nil, levels: 1, steps: steps)
        plan.mobility = set.key
        return plan
    }
}

extension GuidedPlan {
    /// Rounds and sides of an exercise with a side switch between them, a move between exercises (§3.1, §5.2).
    var mobilityBlocks: [GuidedBlock] {
        var out: [GuidedBlock] = []
        for (i, step) in steps.enumerated() {
            if i > 0 { out.append(GuidedBlock(kind: .rest, part: .main, step: i - 1, seconds: MobilitySet.moveSeconds)) }
            let sides: [Int?] = step.side == nil ? [nil] : [1, 2]
            for round in 1...max(1, step.bouts) {
                for side in sides {
                    if out.last?.kind == .work {
                        out.append(GuidedBlock(kind: .rest, part: .main, step: i, seconds: MobilitySet.sideSwitchSeconds))
                    }
                    var block = GuidedBlock(kind: .work, part: .main, step: i, seconds: step.seconds)
                    if step.bouts > 1 {
                        block.round = round
                        block.rounds = step.bouts
                    }
                    block.side = side
                    out.append(block)
                }
            }
        }
        return out
    }

    /// The set item a step was made from.
    func mobilityItem(_ step: GuidedStep) -> MobilityItem? {
        guard let id = step.mobility else { return nil }
        let exercise = MobilityCatalog.exercise(id)
        var work = exercise.work
        switch work {
        case .hold: work = .hold(step.seconds ?? work.seconds)
        case .breaths(_, let pattern): work = .breaths(max(1, (step.seconds ?? 0) / max(1, pattern.seconds)), pattern)
        default: break
        }
        return MobilityItem(exercise: id, rounds: max(1, step.bouts), work: work, sides: exercise.sides)
    }
}

/// What a mobility block on the watch is doing right now: breathing in, pressing in a contract–relax round.
public enum MobilityPhase: Sendable, Equatable {
    case breatheIn, holdBreath, breatheOut
    case press, letGo, stretch
}

/// Every text of the mobility screens that is built from numbers, in the player's language.
public enum MobilityFormat {
    /// "Hips · Short", "Yoga · 20 min". `minutes`: the length after the pain gate (`MobilitySet.plannedMinutes`, or
    /// the plan's); without it the catalogue's.
    public static func title(_ key: MobilitySetKey, minutes: Int? = nil, language: AppLanguage = .current) -> String {
        key.set.title(in: language) + " · " + lengthLabel(key, minutes: minutes, language: language)
    }

    /// The name of a length; yoga and breathing go by their minutes.
    public static func lengthLabel(_ key: MobilitySetKey, minutes: Int? = nil, language: AppLanguage = .current) -> String {
        guard key.set == .yoga || key.set == .breathing else { return L10n.mobility(language).length(key.length) }
        return L10n.workouts(language).duration("\(minutes ?? MobilityCatalog.set(key).plannedMinutes)")
    }

    /// The picker: "Short · 4 min", "20 min".
    public static func picker(_ key: MobilitySetKey, minutes: Int? = nil, language: AppLanguage = .current) -> String {
        guard key.set != .yoga && key.set != .breathing else { return lengthLabel(key, minutes: minutes, language: language) }
        return lengthLabel(key, language: language) + " · "
            + L10n.workouts(language).duration("\(minutes ?? MobilityCatalog.set(key).plannedMinutes)")
    }

    /// Every length of a set for a list row: "4 / 10 min".
    public static func minutes(_ id: MobilitySetID, language: AppLanguage = .current) -> String {
        minutes(id.lengths.map { MobilityCatalog.set(id, $0) }, language: language)
    }

    /// The same for the sets as today's pain gate leaves them.
    public static func minutes(_ sets: [MobilitySet], language: AppLanguage = .current) -> String {
        L10n.workouts(language).duration(sets.map { "\($0.plannedMinutes)" }.joined(separator: " / "))
    }

    /// "30 s per side", "2 × 30 s per side", "10× per side", "16× alternating", "3 rounds: …", "18 breaths, 4 s in, 6 s out".
    public static func dose(_ item: MobilityItem, language: AppLanguage = .current) -> String {
        let m = L10n.mobility(language), w = L10n.workouts(language)
        let side: String? = switch item.sides {
        case .single: nil
        case .perSide: w.perSide
        case .alternating: m.alternating
        }
        var text: String
        switch item.work {
        case .hold(let seconds):
            text = (item.rounds > 1 ? "\(item.rounds) × " : "") + GuidedFormat.time(seconds, language: language)
        case .reps(let count, _):
            text = (item.rounds > 1 ? "\(item.rounds) × " : "") + "\(count)×"
        case .pnf(let contract, let relax, let stretch):
            text = m.pnfDose(item.rounds, contract, relax, stretch)
        case .breaths(let count, let pattern):
            let rhythm = pattern.holdIn > 0 ? m.boxPattern(pattern.inhale) : m.breathPattern(pattern.inhale, pattern.exhale)
            return m.breaths(count) + ", " + rhythm
        }
        if let side { text += " " + side }
        return text
    }

    /// How the length adds up (§3.1): "182 s of exercise · 3 × 5 s to switch sides · 3 × 15 s to the next exercise · 5 s countdown".
    public static func breakdown(_ set: MobilitySet, language: AppLanguage = .current) -> String {
        let m = L10n.mobility(language)
        var parts = [m.breakdownWork(set.workSeconds)]
        if set.sideSwitches > 0 { parts.append(m.breakdownSwitches(set.sideSwitches, MobilitySet.sideSwitchSeconds)) }
        if set.moves > 0 { parts.append(m.breakdownMoves(set.moves, MobilitySet.moveSeconds)) }
        parts.append(m.breakdownCountdown(MobilitySet.countdownSeconds))
        return parts.joined(separator: " · ")
    }

    public static func block(_ block: MobilityBlock, language: AppLanguage = .current) -> String {
        let m = L10n.mobility(language)
        switch block {
        case .ill: return WorkoutFormat.block(.ill, language: language)
        case .painLogStop: return m.blockNothingToday
        case .sore(let region): return WorkoutFormat.block(.sore(region), language: language)
        case .matchDay: return m.blockMatchDay
        case .dynamicOnly: return m.blockDynamicOnly
        case .dayLimit(let minutes): return m.blockDayLimit(minutes)
        case .tooSoonAfterMatch: return m.blockTooSoon
        case .gentleOnly: return m.blockGentleOnly
        case .weeklyLimit(let done): return WorkoutFormat.block(.weeklyLimit(done), language: language)
        case .alreadyDone: return WorkoutFormat.block(.alreadyDone, language: language)
        }
    }

    public static func note(_ note: MobilityNote, language: AppLanguage = .current) -> String {
        let m = L10n.mobility(language)
        switch note {
        case .afterTeam: return m.noteAfterTeam
        case .teamWarmUp: return m.noteTeamWarmUp
        case .notTraining: return m.noteNotTraining
        case .dayLimit(let minutes): return m.noteDayLimit(minutes)
        }
    }

    /// The line under a set the pain gate shortened; `nil` when nothing was left out.
    public static func omitted(_ set: MobilitySet, language: AppLanguage = .current) -> String? {
        guard !set.omitted.isEmpty else { return nil }
        let regions = set.omittedRegions.map { $0.title(in: language) }.joined(separator: ", ")
        return L10n.mobility(language).omitted(regions)
    }

    /// "Hips · Static hold".
    public static func areasAndKind(_ exercise: MobilityExercise, language: AppLanguage = .current) -> String {
        let m = L10n.mobility(language)
        return (exercise.areas.prefix(2).map { m.area($0) } + [m.kind(exercise.kind)]).joined(separator: " · ")
    }

    // MARK: Watch

    public static func lines(_ plan: GuidedPlan, language: AppLanguage = .current) -> [GuidedLine] {
        plan.steps.enumerated().map { index, step in
            let item = plan.mobilityItem(step)
            return GuidedLine(part: step.part, title: step.mobility?.title(in: language) ?? "",
                              dose: item.map { dose($0, language: language) } ?? "", details: [], index: index)
        }
    }

    /// "Round 1 of 2 · Left side"; `nil` for a single block.
    public static func counter(_ block: GuidedBlock, language: AppLanguage = .current) -> String? {
        var parts: [String] = []
        if let round = block.round, let rounds = block.rounds { parts.append(L10n.guided(language).roundOf(round, rounds)) }
        if let side = block.side { parts.append(sideName(side, language: language)) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The first side is the left one (D).
    public static func sideName(_ side: Int, language: AppLanguage = .current) -> String {
        let m = L10n.mobility(language)
        return side == 1 ? m.sideLeft : m.sideRight
    }

    /// The count under the clock of a repetition or breathing block: "10×", "18 breaths".
    public static func liveDose(_ block: GuidedBlock, in plan: GuidedPlan, language: AppLanguage = .current) -> String? {
        guard block.kind == .work, let item = plan.mobilityItem(plan.steps[block.step]) else { return nil }
        switch item.work {
        case .reps(let count, _): return "\(count)×" + (item.sides == .alternating ? " " + L10n.mobility(language).alternating : "")
        case .breaths(let count, _): return L10n.mobility(language).breaths(count)
        default: return nil
        }
    }

    /// Breathing and contract–relax: the phase at `elapsed` seconds into the block and the seconds left of it.
    public static func phase(_ block: GuidedBlock, in plan: GuidedPlan, elapsed: Double) -> (MobilityPhase, Int)? {
        guard block.kind == .work, let item = plan.mobilityItem(plan.steps[block.step]) else { return nil }
        let t = max(0, elapsed)
        func left(_ end: Double, _ at: Double) -> Int { max(1, Int((end - at).rounded(.up))) }
        switch item.work {
        case .breaths(_, let p):
            let at = t.truncatingRemainder(dividingBy: Double(max(1, p.seconds)))
            let edges: [(MobilityPhase, Int)] = [(.breatheIn, p.inhale), (.holdBreath, p.holdIn), (.breatheOut, p.exhale),
                                                 (.holdBreath, p.holdOut)]
            var end = 0.0
            for (phase, seconds) in edges where seconds > 0 {
                end += Double(seconds)
                if at < end { return (phase, left(end, at)) }
            }
            return nil
        case .pnf(let contract, let relax, let stretch):
            let at = min(t, Double(contract + relax + stretch) - 0.001)
            if at < Double(contract) { return (.press, left(Double(contract), at)) }
            if at < Double(contract + relax) { return (.letGo, left(Double(contract + relax), at)) }
            return (.stretch, left(Double(contract + relax + stretch), at))
        default:
            return nil
        }
    }

    public static func phaseName(_ phase: MobilityPhase, language: AppLanguage = .current) -> String {
        let m = L10n.mobility(language)
        switch phase {
        case .breatheIn: return m.breatheIn
        case .holdBreath: return m.holdBreath
        case .breatheOut: return m.breatheOut
        case .press: return m.pnfPress
        case .letGo: return m.pnfLetGo
        case .stretch: return m.pnfStretch
        }
    }

    /// The big line of a rest: "Left side" → "Right side", "Round 2 of 2", or the next exercise after a move.
    public static func restTitle(after index: Int, in blocks: [GuidedBlock], plan: GuidedPlan,
                                 language: AppLanguage = .current) -> String {
        guard index + 1 < blocks.count else { return L10n.guided(language).lastBlock }
        let next = blocks[index + 1]
        if isSwitch(index, in: blocks) {
            if next.side == 2 { return L10n.mobility(language).otherSide }
            return counter(next, language: language) ?? L10n.mobility(language).otherSide
        }
        return GuidedFormat.name(next, in: plan, language: language)
    }

    /// A short rest between the sides or rounds of one exercise, not a move to the next one.
    public static func isSwitch(_ index: Int, in blocks: [GuidedBlock]) -> Bool {
        guard index + 1 < blocks.count, index > 0, blocks[index].kind == .rest else { return false }
        return blocks[index + 1].step == blocks[index - 1].step
    }

    /// "Next: Other side", "Next: Figure-4 · 30 s · Left side".
    public static func next(after index: Int, in blocks: [GuidedBlock], plan: GuidedPlan, language: AppLanguage = .current) -> String {
        let g = L10n.guided(language)
        guard index + 1 < blocks.count else { return g.lastBlock }
        let block = blocks[index + 1]
        if block.kind == .rest {
            // A work block: what comes after the rest.
            guard index + 2 < blocks.count else { return g.lastBlock }
            if isSwitch(index + 1, in: blocks) { return g.next(restTitle(after: index + 1, in: blocks, plan: plan, language: language)) }
            return g.next(workLine(blocks[index + 2], plan: plan, language: language))
        }
        return g.next(workLine(block, plan: plan, language: language))
    }

    static func workLine(_ block: GuidedBlock, plan: GuidedPlan, language: AppLanguage) -> String {
        var parts = [GuidedFormat.name(block, in: plan, language: language)]
        if let seconds = block.seconds { parts[0] += " " + GuidedFormat.time(seconds, language: language) }
        if let counter = counter(block, language: language) { parts.append(counter) }
        return parts.joined(separator: " · ")
    }
}
