import Foundation

// Which mobility and yoga sets fit a day (docs/research/MOBILITY_YOGA.md §1.8, §5.1, §5.3; docs/MOBILITY.md). The
// match calendar and the player's state only ever take sets away; the pain log only leaves exercises out and never
// picks a set (P10). Rules without a study are app defaults (D), listed in docs/MOBILITY.md.

/// Why a set does not fit today; the first rule that applies.
public enum MobilityBlock: Sendable, Hashable {
    case ill
    /// The pain log keeps every suggestion off (an emergency or a knock to the head).
    case painLogStop
    /// The area set's own area is in the pain log (decision 2: any pain, also 1–3/10).
    case sore(BodyRegion)
    /// Match day: breathing and the short evening set only (decision 3).
    case matchDay
    /// MD-1: dynamic sets and breathing only (P1).
    case dynamicOnly
    /// MD-1: at most this many minutes of mobility in the day (WEEK_PLANNING.md).
    case dayLimit(Int)
    /// MD+1 and MD+2: the long and 30-min versions wait (§5.1).
    case tooSoonAfterMatch
    /// Red readiness, a recovery-only day or pain at 4/10: gentle sets only (§5.1).
    case gentleOnly
    /// Recovery extras done this week (decision 4: sets over 10 min count, breathing never).
    case weeklyLimit(Int)
    case alreadyDone

    /// The player's state is the reason: the screens give no "next possible" day.
    public var dependsOnState: Bool {
        switch self {
        case .ill, .painLogStop, .sore, .gentleOnly: true
        default: false
        }
    }
}

public enum MobilityNote: Sendable, Hashable {
    /// A set with static holds on a team-training day: after the session (P1).
    case afterTeam
    /// The dynamic set never replaces FIFA 11+ before team training (decision 9).
    case teamWarmUp
    /// Breathing or the evening set on match day: calm-down, not training.
    case notTraining
    /// MD-1: at most this many minutes of mobility today.
    case dayLimit(Int)
}

public enum MobilityAvailability: Sendable, Hashable {
    case allowed([MobilityNote])
    case blocked(MobilityBlock)

    public var isAllowed: Bool { if case .allowed = self { true } else { false } }

    public var block: MobilityBlock? {
        if case .blocked(let block) = self { return block }
        return nil
    }

    public var notes: [MobilityNote] {
        if case .allowed(let notes) = self { return notes }
        return []
    }
}

public enum MobilityRules {
    /// WEEK_PLANNING.md: on MD-1 at most 15 min of mobility in the day.
    public static let matchMinus1Minutes = WorkoutRules.matchMinus1MobilityMinutes

    /// `set` is the set after the pain gate (`MobilitySet.without`).
    public static func evaluate(_ set: MobilitySet, on c: WorkoutDayContext, history: WorkoutHistory = WorkoutHistory())
        -> MobilityAvailability {
        let to = c.daysToMatch, since = c.daysSinceMatch
        let id = set.key.set
        let history = history.withoutAttempts { $0.mobility?.set == id }
        // The pain log first: it can only take away (P10).
        if c.painBlocksAll { return .blocked(.painLogStop) }
        let sore = Set(c.soreRegions)
        if let area = id.area, let region = BodyRegion.allCases.first(where: { sore.contains($0) && area.painRegions.contains($0) }) {
            return .blocked(.sore(region))
        }
        if set.items.isEmpty, let region = set.omittedRegions.first ?? c.soreRegions.first { return .blocked(.sore(region)) }
        if c.offset == 0 && c.ill { return .blocked(.ill) }

        // The match calendar (§5.1).
        var notes: [MobilityNote] = []
        if to == 0 || since == 0 {
            guard set.isBreathing || set.key == MobilitySetKey(.evening, .short) else { return .blocked(.matchDay) }
            notes.append(.notTraining)
        }
        if to == 1 {
            guard set.isDynamicOnly || set.isBreathing else { return .blocked(.dynamicOnly) }
            let today = history.today.filter { $0.kind == .mobility }.reduce(0) { $0 + ($1.minutes ?? 0) }
            if today + set.plannedMinutes > matchMinus1Minutes { return .blocked(.dayLimit(matchMinus1Minutes)) }
            notes.append(.dayLimit(matchMinus1Minutes))
        }
        if since == 1 {
            let fits = [.recovery, .evening, .breathing].contains(id) || set.key.length == .short
            guard fits else { return .blocked(.tooSoonAfterMatch) }
        }
        if since == 2 && set.key.length == .long && (id.area != nil || id == .yoga) { return .blocked(.tooSoonAfterMatch) }

        // The player's state (§5.1: red readiness leaves the gentle sets).
        let recoveryOnly = c.readiness == .red || (c.offset == 0 && c.restCeiling == .recovery) || c.painStop
        if recoveryOnly && !set.isGentle { return .blocked(.gentleOnly) }

        // The weekly limit of recovery extras and once a day.
        if set.countsTowardWeeklyLimit {
            let done = history.count(.recovery)
            if done >= WorkoutRules.recoveryWeeklyMax { return .blocked(.weeklyLimit(done)) }
        }
        if history.today.contains(where: { $0.mobility?.set == id }) { return .blocked(.alreadyDone) }

        if c.teamSession && !set.isDynamicOnly && !set.isBreathing { notes.append(.afterTeam) }
        if id == .preTraining { notes.append(.teamWarmUp) }
        return .allowed(notes)
    }
}

/// A set as the screens show it today: after the pain gate, with its verdict and the nearest day it fits.
public struct MobilityOption: Sendable, Hashable, Identifiable {
    public var set: MobilitySet
    public var availability: MobilityAvailability
    public var nextDay: Date?

    public var id: MobilitySetKey { self.set.key }
}

extension WorkoutPlanner {
    /// The set with the exercises the pain log leaves out today taken away.
    public func mobilitySet(_ id: MobilitySetID, _ length: MobilityLength, offset: Int = 0) -> MobilitySet {
        MobilityCatalog.set(id, length).without(Set(context(offset).soreRegions))
    }

    public func mobilityAvailability(_ id: MobilitySetID, _ length: MobilityLength, offset: Int = 0) -> MobilityAvailability {
        MobilityRules.evaluate(mobilitySet(id, length, offset: offset), on: context(offset), history: history(offset))
    }

    /// The nearest later day within two weeks that the set fits; `nil` when the player's state is the reason.
    public func mobilityNextDay(_ id: MobilitySetID, _ length: MobilityLength) -> Date? {
        (1...Self.horizonDays).lazy.first { mobilityAvailability(id, length, offset: $0).isAllowed }.map(day)
    }

    public func mobilityOption(_ id: MobilitySetID, _ length: MobilityLength) -> MobilityOption {
        let availability = mobilityAvailability(id, length)
        let next = availability.block.flatMap { $0.dependsOnState ? nil : mobilityNextDay(id, length) }
        return MobilityOption(set: mobilitySet(id, length), availability: availability, nextDay: next)
    }

    /// Every length of a set, in the order of `MobilitySetID.lengths`.
    public func mobilityOptions(_ id: MobilitySetID) -> [MobilityOption] {
        id.lengths.map { mobilityOption(id, $0) }
    }
}
