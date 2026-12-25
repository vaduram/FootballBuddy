import Foundation

// What the iPhone's home strength screens, the Today card and the reminder read (HomeStrength.swift has the rules).

/// Another way to do a slot's movement, ready to show.
public struct HomeSwapLine: Sendable, Hashable, Identifiable {
    public var track: HomeTrack
    /// What it is done with.
    public var equipment: String
    public var name: String
    public var dose: String
    public var loadNote: String?

    public var id: HomeTrack { track }
}

/// One exercise of the day's routine, ready to show.
public struct HomeLine: Sendable, Hashable, Identifiable {
    public var slot: HomeSlot
    public var exercise: Exercise
    public var name: String
    public var dose: String
    /// "lower in 3 s", "about 6 s each".
    public var tempo: [String]
    public var loadNote: String?
    public var instruction: String
    public var form: String
    public var swaps: [HomeSwapLine]

    public var id: HomeSlot { slot }
}

extension HomeStrength {
    private static let bandMoves: Set<Exercise> = [.ankleEversionBand, .bandAdduction, .bandSideWalk, .bandLegCurl, .pallofPress]

    public static func lines(_ routine: HomeRoutine, language: AppLanguage = .current) -> [HomeLine] {
        let s = HomeStrengthStrings.strings(language)
        let w = L10n.workouts(language)
        return routine.items.map { item in
            let step = item.dose.step
            let text = s.exercise(item.dose.exercise)
            let swaps = item.alternatives.map { other in
                let dose = other.dose
                // The front plank sits in the household column but needs nothing.
                let equipment = dose.load == .band || bandMoves.contains(dose.exercise) ? s.load(.band)
                    : other.track == .household && dose.exercise != .frontPlank ? s.equipment(.household) : s.ownWeight
                return HomeSwapLine(track: other.track, equipment: equipment, name: w.exercise(dose.exercise),
                                    dose: GuidedFormat.dose(dose.step, language: language), loadNote: s.loadNote(dose.exercise, dose.load))
            }
            return HomeLine(slot: item.slot, exercise: item.dose.exercise, name: w.exercise(item.dose.exercise),
                            dose: GuidedFormat.dose(step, language: language),
                            tempo: step.cues.map { GuidedFormat.cue($0, language: language) },
                            loadNote: s.loadNote(item.dose.exercise, item.dose.load), instruction: text?.instruction ?? "",
                            form: text?.form ?? "", swaps: swaps)
        }
    }

    /// "Ankle, Knee".
    public static func areaList(_ areas: [BodyRegion], language: AppLanguage = .current) -> String {
        areas.map { $0.title(in: language) }.joined(separator: ", ")
    }

    /// The name of a logged session: "Home strength · Ankle, Knee".
    public static func title(_ areas: [BodyRegion], language: AppLanguage = .current) -> String {
        HomeStrengthStrings.strings(language).title + " · " + areaList(areas, language: language)
    }

    /// The band, anchor and household checks for what the player has; a routine never uses anything else.
    public static func safety(_ equipment: Set<HomeEquipment>, language: AppLanguage = .current) -> [String] {
        let s = HomeStrengthStrings.strings(language)
        var out: [String] = []
        if equipment.contains(.longBand) || equipment.contains(.miniBand) { out.append(s.bandSafety) }
        // Only the long band is ever anchored.
        if equipment.contains(.longBand) { out.append(s.anchorSafety) }
        if equipment.contains(.household) { out.append(s.householdSafety) }
        return out
    }
}

extension WorkoutPlanner {
    /// Today's home strength session, once it is done: there is no second one that day.
    public var homeDoneToday: ActivityLogEntry? {
        log.last { $0.home != nil && $0.done && !$0.isAbortedAttempt && calendar.isDate($0.day(in: calendar), inSameDayAs: today) }
    }

    /// Nobody has finished one yet: the screen shows who asks a doctor first.
    public var homeIsNew: Bool { !log.contains { $0.home != nil && $0.done } }

    /// Today has a session to offer.
    public func homeFitsToday(_ settings: HomeStrengthSettings) -> Bool {
        settings.isOn && homeDoneToday == nil && homeSession(settings).routine != nil
    }
}

public enum HomeReminder {
    public static let daysAhead = 7

    /// When to remind: the coming days a session is expected to fit, at the chosen time. None in the quiet hour before a
    /// kickoff and none today once it is done. `planner.today` is now; later days are judged by the calendar and the log as
    /// they are, so the list is built again whenever one of them changes.
    public static func dates(planner: WorkoutPlanner, settings: HomeStrengthSettings, kickoffs: [Date]) -> [Date] {
        guard settings.reminder, settings.isOn else { return [] }
        var out: [Date] = []
        for offset in 0..<daysAhead where out.count < PhoneReminder.homeStrengthLimit {
            guard let date = planner.calendar.date(bySettingHour: settings.reminderMinutes / 60,
                                                   minute: settings.reminderMinutes % 60, second: 0, of: planner.day(offset)),
                  date > planner.today, !QuietBeforeKickoff.isQuiet(date, kickoffs: kickoffs),
                  offset > 0 || planner.homeDoneToday == nil,
                  planner.homeSession(settings, offset: offset).routine != nil else { continue }
            out.append(date)
        }
        return out
    }
}
