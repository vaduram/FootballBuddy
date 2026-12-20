import Foundation

// What happened yesterday evening, for the morning light (package D2; decisions C25, P63, Q6). Cold water, alcohol and the
// cycle mark make a morning "affected": the night's HRV and the resting heart rate are shown with their values and that word,
// without a colour, and do not decide the light; such a morning stays out of the usual values. Sauna and late caffeine are
// only shown. docs/research/algorithms/READINESS.md section 3.10. The marks stay on the device and in the player's backup.

/// What makes a morning "affected".
public enum EveningMark: String, Sendable, CaseIterable {
    case coldWater, alcohol, cycle
}

public enum EveningContext {
    /// The marks of the morning's check-in. Alcohol is the existing answer (any drink), cold water and the cycle tap are
    /// `true` only when tapped; absent never counts as "no".
    public static func marks(of entry: WellnessEntry) -> [EveningMark] {
        var marks: [EveningMark] = []
        if entry.coldWater == true { marks.append(.coldWater) }
        if let alcohol = entry.alcohol, alcohol != .zero { marks.append(.alcohol) }
        if entry.cycleAffects == true { marks.append(.cycle) }
        return marks
    }

    /// Sauna and late caffeine: a plain line under the light, nothing else (the sources do not give a direction for the
    /// night's HRV).
    public static func shownOnly(of entry: WellnessEntry, language: AppLanguage) -> [String] {
        let s = EveningStrings.strings(language)
        var items: [String] = []
        if entry.sauna == true { items.append(s.shownSauna) }
        if entry.lateCaffeine == true { items.append(s.shownLateCaffeine) }
        return items
    }
}

/// The cold water and sauna answers of the check-in row "Yesterday evening": one tap each, "None of these" answers both.
public struct EveningAnswers: Sendable, Equatable {
    public enum Item: Sendable { case coldWater, sauna }

    public var coldWater: Bool?
    public var sauna: Bool?

    public init(coldWater: Bool? = nil, sauna: Bool? = nil) {
        self.coldWater = coldWater
        self.sauna = sauna
    }

    public func isOn(_ item: Item) -> Bool {
        (item == .coldWater ? coldWater : sauna) == true
    }

    public var isNone: Bool { coldWater == false && sauna == false }

    /// An item that is on goes back to unanswered; one that is not goes on.
    public mutating func tap(_ item: Item) {
        let next: Bool? = isOn(item) ? nil : true
        switch item {
        case .coldWater: coldWater = next
        case .sauna: sauna = next
        }
    }

    /// Answers both with "no"; tapped again, both go back to unanswered.
    public mutating func tapNone() {
        let next: Bool? = isNone ? nil : false
        coldWater = next
        sauna = next
    }
}

extension ReadinessCalculator {
    /// How a morning's marks work on the light.
    struct AffectedMorning: Equatable {
        var marks: [EveningMark] = []
        /// The marks apply: the signs are shown as affected.
        var applies = false
        /// The guard kept the marked mornings in the usual values, so "affected" is not applied.
        var guardKept = false
    }

    /// The marks of the check-in of `date`'s day, unless the day is marked ill. The guard (our choice): the marked mornings
    /// leave the usual values only while the rest still reach the days the usual needs (HRV: `hrvBaselineMin` values over
    /// `hrvBaselineSpanDays`; resting heart rate: `restingBaselineMin`). If leaving them out would drop either usual below
    /// that, they stay in, nothing is "affected" and the light works as before.
    static func affectedMorning(_ input: ReadinessInput, at date: Date, context: ReadinessContext,
                                calendar: Calendar) -> AffectedMorning {
        let day = calendar.startOfDay(for: date)
        guard let entry = input.wellness.first(where: { calendar.isStoredDay($0.day, sameDayAs: day) }), entry.ill != true else {
            return AffectedMorning()
        }
        let marks = EveningContext.marks(of: entry)
        guard !marks.isEmpty else { return AffectedMorning() }
        let hrv = hrvWindowsChecked(day: day, values: input.morningHRV, context: context, calendar: calendar).guardKeptMarked
        let source = restingSource(today: date, apple: input.restingHeartRate, strap: input.morningHeartRate, context: context,
                                   calendar: calendar)
        let resting = restingWindowsChecked(day: day, days: source.values, context: context, calendar: calendar).guardKeptMarked
        return AffectedMorning(marks: marks, applies: !(hrv || resting), guardKept: hrv || resting)
    }

    /// The HRV and the resting heart rate of a marked morning: values and "affected" with what moved them, no colour, not counted.
    /// The sources of the cold water sentence measured the HRV only, so the resting heart rate gets a sentence that names the rule.
    static func affected(_ components: [ReadinessComponent], marks: [EveningMark], language: AppLanguage) -> [ReadinessComponent] {
        let s = EveningStrings.strings(language)
        return components.map { component in
            guard component.id == "hrv" || component.id == "restingHR", component.status != .insufficientData else { return component }
            var marked = component
            marked.status = .normal
            marked.affected = true
            let resting = component.id == "restingHR"
            marked.detail += " " + s.affectedTag + ". " + marks.map { s.sentence($0, resting: resting) }.joined(separator: " ")
            return marked
        }
    }

    /// The note about an evening match when marks other than alcohol alone apply with it: both named, no verdict which it was.
    static func eveningMatchNote(marks: [EveningMark], language: AppLanguage) -> String {
        let s = EveningStrings.strings(language)
        return s.eveningMatchWithMarks(L10n.readiness(language).joinAnd(marks.map(s.name)))
    }

    /// The lines of a marked morning under the light: the guard's note and the plain "Yesterday: sauna" line.
    static func eveningNotes(_ affected: AffectedMorning, entry: WellnessEntry?, language: AppLanguage) -> [String] {
        let s = EveningStrings.strings(language)
        var notes: [String] = []
        if affected.guardKept { notes.append(s.guardNote) }
        if let entry {
            let shown = EveningContext.shownOnly(of: entry, language: language)
            if !shown.isEmpty { notes.append(s.yesterdayLine(shown.joined(separator: ", "))) }
        }
        return notes
    }
}

extension DemoData {
    /// The `affected` demo screen: today is marked with cold water, sauna and late caffeine, and the last four mornings' HRV is
    /// far below and the resting heart rate far above the usual, so the card shows the "affected" signs.
    public static func affectedMorning(wellness: [WellnessEntry], hrv: [DailyValue], heart: [DailyValue], now: Date,
                                       calendar: Calendar = Calendar(identifier: .gregorian))
        -> (wellness: [WellnessEntry], hrv: [DailyValue], heart: [DailyValue]) {
        let today = calendar.startOfDay(for: now)
        func recent(_ value: DailyValue) -> Bool {
            (calendar.dateComponents([.day], from: calendar.startOfDay(for: value.day), to: today).day ?? 99) < 4
        }
        var marked = wellness
        if let index = marked.firstIndex(where: { calendar.isDate($0.day, inSameDayAs: today) }) {
            marked[index].coldWater = true
            marked[index].sauna = true
            marked[index].lateCaffeine = true
        }
        return (marked,
                hrv.map { recent($0) ? DailyValue(day: $0.day, value: log(42)) : $0 },
                heart.map { recent($0) ? DailyValue(day: $0.day, value: 62) : $0 })
    }
}
