import Foundation

/// What gets in each other's way and so is not planned at the same time. Sources and our choices:
/// docs/research/SUPPLEMENTS.md.
public enum SupplementSpacing {
    /// Our choice: iron on an empty stomach this long before breakfast.
    public static let ironMinutesBeforeBreakfast = 60
    /// Our choice: NIH ODS advises different times of day for iron and calcium, without hours.
    public static let gapMinutes = 120
    static let keptFromIron: Set<Supplement> = [.calcium, .zinc, .magnesium, .multivitamin]

    public static func keptApart(_ a: Supplement, _ b: Supplement) -> Bool {
        (a == .iron && keptFromIron.contains(b)) || (b == .iron && keptFromIron.contains(a))
    }

    /// Never the previous day, so a breakfast before 1:00 leaves less than the hour.
    public static func ironMinutes(breakfast: Int) -> Int { max(0, breakfast - ironMinutesBeforeBreakfast) }

    /// Between two times of day that repeat daily: 23:30 and 0:30 are an hour apart.
    public static func distance(_ a: Int, _ b: Int) -> Int {
        let difference = ((a - b) % 1440 + 1440) % 1440
        return min(difference, 1440 - difference)
    }

    public struct Slot: Sendable, Equatable {
        /// Past midnight.
        public var minutes: Int
        public var timing: Supplement.Timing
        /// No time of the day keeps it far enough from what it is kept apart from.
        public var tooClose = false
    }

    /// Where a supplement taken at breakfast, before it or at dinner goes; `nil` for the ones that follow the football.
    /// `reminded` is the time its reminder comes at, which the quiet hour before a kickoff can bring forward.
    public static func slot(for supplement: Supplement, settings: SupplementSettings, reminded: (Int) -> Int = { $0 }) -> Slot? {
        let breakfast = Slot(minutes: settings.morningMinutes, timing: .breakfast)
        let dinner = Slot(minutes: settings.eveningMinutes, timing: .dinner)
        let preferred: Slot
        let other: Slot
        switch supplement.timing {
        case .beforeBreakfast: return Slot(minutes: ironMinutes(breakfast: settings.morningMinutes), timing: .beforeBreakfast)
        case .breakfast: (preferred, other) = (breakfast, dinner)
        case .dinner: (preferred, other) = (dinner, breakfast)
        default: return nil
        }
        guard settings.planned.contains(.iron), keptApart(.iron, supplement) else { return preferred }

        let iron = ironMinutes(breakfast: settings.morningMinutes)
        let ironTimes = [iron, reminded(iron)]
        let candidates = [preferred, other, Slot(minutes: iron + gapMinutes, timing: .apartFromIron),
                          Slot(minutes: iron - gapMinutes, timing: .apartFromIron)]
        let free = candidates.first { slot in
            (0..<1440).contains(slot.minutes) && [slot.minutes, reminded(slot.minutes)].allSatisfy { time in
                ironTimes.allSatisfy { distance(time, $0) >= gapMinutes }
            }
        }
        if let free { return free }
        var clash = preferred
        clash.tooClose = true
        return clash
    }
}
