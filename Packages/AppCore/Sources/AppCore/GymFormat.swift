import Foundation

/// The gym screens' lines (GymStrings), so the iPhone only lays them out.
public enum GymFormat {
    /// "4 × 4 · 72.5 kg", "3 × 6 per leg · 12 kg", "3 × 30 s", "3 × 20 m per side · 16 kg".
    public static func dose(_ item: GymPlannedExercise, suggestion: GymSuggestion?, language: AppLanguage = .current) -> String {
        let g = L10n.gym(language), w = L10n.workouts(language)
        let p = item.prescription
        var parts: [String] = []
        if let seconds = suggestion?.seconds ?? p.seconds {
            parts.append(g.setsSeconds(p.sets, seconds))
        } else if let meters = p.meters {
            parts.append(g.setsMeters(p.sets, meters))
        } else if let reps = suggestion?.reps ?? p.reps {
            parts.append(g.setsReps(p.sets, reps))
        }
        if p.perSide, let first = parts.first {
            parts[0] = first + " " + (item.info?.primaryPart == .legs ? w.perLeg : w.perSide)
        }
        if let load = suggestion?.load, p.usesLoad {
            parts.append(g.kg(GymStrings.weight(load, language: language)))
        } else if p.role == .bodyweight {
            parts.append(g.bodyweight)
        }
        return parts.joined(separator: " · ")
    }

    /// Tempo, effort and rest: "Lower in about 2 s, push up fast · 1–2 reps in reserve · Rest 3 min".
    /// The line under a set for several parts: how it covers them (only with a time chosen).
    public static func cover(_ plan: GymSetPlan, language: AppLanguage = .current) -> String? {
        let g = L10n.gym(language)
        guard plan.request.parts.count > 1, let minutes = plan.request.minutes else { return nil }
        return plan.combined ? g.combinedNote(minutes) : g.separateNote
    }

    /// "Also works: back, shoulders"; German keeps its capitals. `nil` when the set works only the chosen parts.
    public static func alsoWorks(_ plan: GymSetPlan, language: AppLanguage = .current) -> String? {
        let parts = plan.alsoWorks
        guard !parts.isEmpty else { return nil }
        let names = parts.map { part in
            let title = part.title(in: language)
            return language == .de ? title : title.lowercased()
        }
        return L10n.gym(language).alsoWorks(names.joined(separator: ", "))
    }

    public static func how(_ prescription: GymPrescription, language: AppLanguage = .current) -> String {
        let g = L10n.gym(language), w = L10n.workouts(language)
        var parts = [g.tempo(prescription.tempo)]
        if let low = prescription.rirLow, let high = prescription.rirHigh {
            parts.append(w.repsInReserve(WorkoutFormat.range(low...high)))
        }
        parts.append(g.rest(prescription.restSeconds))
        return parts.joined(separator: " · ")
    }

    /// Why the weight is what it is; `nil` when there is nothing to explain.
    public static func reason(_ suggestion: GymSuggestion, language: AppLanguage = .current) -> String? {
        let g = L10n.gym(language)
        let change = GymStrings.signedWeight(suggestion.change ?? 0, language: language)
        switch suggestion.reason {
        case .calibration: return g.calibration
        case .afterSet(.easy): return g.afterEasy(change)
        case .afterSet(.hard): return g.afterHard(change)
        case .afterSet(.right): return (suggestion.change ?? 0) == 0 ? g.afterRight : g.kg(change)
        case .fromEstimate: return suggestion.estimate.map { g.fromEstimate(GymStrings.weight($0.rounded(), language: language)) }
        case .topOfRange: return g.topOfRange
        case .eased: return g.eased
        case .restart: return g.restart
        case .noLoad: return nil
        }
    }

    /// One logged set: "72.5 kg × 4 · Right", "30 s · Easy", "× 8 · Hard".
    public static func set(_ set: GymSetLog, language: AppLanguage = .current) -> String {
        let g = L10n.gym(language)
        var amount: [String] = []
        if let load = set.load { amount.append(g.kg(GymStrings.weight(load, language: language))) }
        if let reps = set.reps { amount.append("× \(reps)") }
        if let seconds = set.seconds { amount.append("\(seconds) s") }
        return (amount.joined(separator: " ") + " · " + g.rating(set.effectiveRating))
    }

    /// "Last time: 72.5 kg × 4 · Right": the heaviest set of the session before `date`, the longest or fullest one without a weight.
    public static func lastTime(_ exercise: Exercise, log: GymLog, before date: Date, language: AppLanguage = .current) -> String? {
        let sets = log.past(exercise, before: date).last?.sets ?? []
        func size(_ set: GymSetLog) -> (Double, Int) { (set.load ?? 0, set.reps ?? set.seconds ?? 0) }
        return sets.max { size($0) < size($1) }.map { L10n.gym(language).lastTime(self.set($0, language: language)) }
    }

    /// The sets as columns: the weight on top and the reps under it, only the reps or seconds without a weight. The heights
    /// start at half of the largest value, so a step of 2.5 kg shows.
    public static func columns(_ sets: [GymSetLog], language: AppLanguage = .current) -> [GymSetColumn] {
        let weighted = sets.contains { ($0.load ?? 0) > 0 }
        func size(_ set: GymSetLog) -> Double { weighted ? set.load ?? 0 : Double(set.reps ?? set.seconds ?? 0) }
        let top = sets.map(size).max() ?? 0
        return sets.map { set in
            let amount = set.reps.map { "\($0)×" } ?? set.seconds.map { "\($0) s" } ?? ""
            return GymSetColumn(share: top > 0 ? max(0.15, size(set) / top * 2 - 1) : 0.15,
                                top: weighted ? GymStrings.weight(set.load ?? 0, language: language) : amount, bottom: weighted ? amount : "",
                                rating: set.effectiveRating)
        }
    }

    /// "Estimated max 82–90 kg: …" for the best set of an exercise, or `nil` without a usable one.
    public static func estimate(_ point: GymExercisePoint, language: AppLanguage = .current) -> String? {
        guard let range = point.estimateRange else { return nil }
        return L10n.gym(language).estimate(GymStrings.weight(range.lowerBound.rounded(), language: language),
                                           GymStrings.weight(range.upperBound.rounded(), language: language))
    }

    /// The day's best for a list: "75 kg", "45 s" or "× 12".
    public static func best(_ point: GymExercisePoint, language: AppLanguage = .current) -> String {
        if let load = point.topLoad { return L10n.gym(language).kg(GymStrings.weight(load, language: language)) }
        if let seconds = point.bestSeconds { return "\(seconds) s" }
        return point.bestReps.map { "× \($0)" } ?? ""
    }

    /// "Next time: 72.5 kg", "Next time: 9 reps", "Next time: 35 s".
    public static func nextTime(_ suggestion: GymSuggestion, language: AppLanguage = .current) -> String? {
        let g = L10n.gym(language)
        if let load = suggestion.load { return g.nextTime(GymStrings.weight(load, language: language)) }
        if let seconds = suggestion.seconds { return g.nextTimeSeconds(seconds) }
        if let reps = suggestion.reps { return g.nextTimeReps(reps) }
        return nil
    }

    /// "Hard on the legs" and "At least 3 days before a match and 3 days after one."
    public static func setClass(_ setClass: GymSetClass, language: AppLanguage = .current) -> (title: String, window: String) {
        let g = L10n.gym(language)
        return (g.setClass(setClass.kind), g.window(setClass.window.before, setClass.window.after))
    }
}

/// One set in the summary's picture.
public struct GymSetColumn: Sendable, Hashable {
    /// Of the full height, 0.15 to 1.
    public var share: Double
    public var top: String
    public var bottom: String
    public var rating: SetRating
}
