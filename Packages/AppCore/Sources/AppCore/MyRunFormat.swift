import Foundation

/// Every number of an own run as the watch and the iPhone word it.
public enum MyRunFormat {
    private static func decimal(_ value: Double, language: AppLanguage) -> String {
        for digits in 0...1 where abs(value * pow(10, Double(digits)) - (value * pow(10, Double(digits))).rounded()) < 0.001 {
            return Format.number(value, digits: digits, language: language)
        }
        return Format.number(value, digits: 2, language: language)
    }

    /// "400 m", "5 km", "2,5 km".
    public static func distance(_ meters: Int, language: AppLanguage = .current) -> String {
        meters < 1000 ? "\(meters) m" : "\(decimal(Double(meters) / 1000, language: language)) km"
    }

    public static func kcal(_ value: Int) -> String { "\(value) kcal" }

    /// How a step ends: "2 min", "400 m", "300 kcal", "A tap".
    public static func end(_ end: RunEnd, language: AppLanguage = .current) -> String {
        switch end {
        case .open: MyRunStrings.strings(language).endTap
        case .time(let s): GuidedFormat.time(s, language: language)
        case .distance(let m): distance(m, language: language)
        case .energy(let k): kcal(k)
        }
    }

    /// Minutes per kilometre at a speed: "5:00".
    public static func pace(kmh: Double) -> String { RunFormat.pace(secondsPerKilometer: 3600 / max(0.1, kmh)) }

    /// "5:00–5:30 /km" (the faster first) or "140–150 bpm".
    public static func target(_ step: RunStep, language: AppLanguage = .current) -> String? {
        if let range = step.paceKmh { return paceRange(range) }
        return step.heartRate.map { GuidedFormat.heartRate($0, language: language) }
    }

    public static func paceRange(_ range: ClosedRange<Double>) -> String {
        let fast = pace(kmh: range.upperBound), slow = pace(kmh: range.lowerBound)
        return (fast == slow ? fast : "\(fast)–\(slow)") + " /km"
    }

    /// The player's own name, else one built from the content: "5 km", "6 × 400 m", "5 km · 25:00".
    public static func name(_ run: MyRun, language: AppLanguage = .current) -> String {
        if let name = run.name { return name }
        let s = MyRunStrings.strings(language)
        if let goal = run.quickGoal { return name(goal, language: language) }
        let repeated = run.blocks.filter { $0.repeats > 1 }.max { $0.repeats < $1.repeats }
        if let block = repeated, let work = block.steps.first(where: { $0.kind == .work }) ?? block.steps.first {
            return work.end == .open ? "\(block.repeats) × \(s.work)" : "\(block.repeats) × \(end(work.end, language: language))"
        }
        let work = run.blocks.flatMap(\.steps).filter { $0.kind == .work }
        if work.count == 1, let step = work.first {
            return step.end == .open ? s.openGoal : end(step.end, language: language)
        }
        return s.intervals
    }

    public static func name(_ goal: RunGoal, language: AppLanguage = .current) -> String {
        switch goal {
        case .open: MyRunStrings.strings(language).openGoal
        case .time(let t): GuidedFormat.time(t, language: language)
        case .distance(let m): distance(m, language: language)
        case .energy(let k): kcal(k)
        case .pacer(let m, let t): "\(distance(m, language: language)) · \(Format.duration(Double(t)))"
        }
    }

    /// The expected length of the whole run: "About 32 min", with the known distance, "… + open" with an open step.
    public static func estimate(_ run: MyRun, language: AppLanguage = .current) -> String {
        let s = MyRunStrings.strings(language)
        let total = RunEstimate.total(run)
        if total.seconds == 0 { return s.openLength }
        var time = L10n.workouts(language).duration("\(max(1, Int((Double(total.seconds) / 60).rounded())))")
        if total.isRough { time = s.estimate(time) }
        var parts = [time]
        if let meters = total.meters, meters > 0 { parts.insert(distance(meters, language: language), at: 0) }
        let text = parts.joined(separator: " · ")
        return total.isOpen ? s.plusOpen(text) : text
    }

    public static func kind(_ kind: RunStepKind, language: AppLanguage = .current) -> String {
        let s = MyRunStrings.strings(language)
        switch kind {
        case .work: return s.work
        case .recovery: return s.recovery
        case .warmUp: return s.warmUp
        case .coolDown: return s.coolDown
        }
    }

    /// The plan screen: one line per step, a repeated block's steps with its count.
    public static func lines(_ run: MyRun, language: AppLanguage = .current) -> [GuidedLine] {
        var out: [GuidedLine] = []
        func add(_ step: RunStep, part: GuidedPart, repeats: Int) {
            var details = target(step, language: language).map { [$0] } ?? []
            if let seconds = step.pacerSeconds { details.append(MyRunStrings.strings(language).inTime + " " + Format.duration(Double(seconds))) }
            let dose = step.end == .open ? MyRunStrings.strings(language).endTap : end(step.end, language: language)
            out.append(GuidedLine(part: part, title: kind(step.kind, language: language),
                                  dose: repeats > 1 ? "\(repeats) × \(dose)" : dose, details: details, index: out.count))
        }
        if let step = run.warmUp { add(step, part: .warmUp, repeats: 1) }
        for block in run.blocks {
            for step in block.steps { add(step, part: .main, repeats: block.repeats) }
        }
        if let step = run.coolDown { add(step, part: .coolDown, repeats: 1) }
        return out
    }

    /// "0:12 ahead", "0:05 behind", "On pace".
    public static func pacer(_ status: PacerStatus, language: AppLanguage = .current) -> String {
        let s = MyRunStrings.strings(language)
        if status.isOnPace { return s.onPace }
        let time = Format.duration(abs(status.seconds))
        return status.seconds > 0 ? s.ahead(time) : s.behind(time)
    }

    public static func split(_ split: RunSplit, language: AppLanguage = .current) -> String {
        MyRunStrings.strings(language).kmSplit(split.kilometer, Format.duration(split.seconds))
    }
}
