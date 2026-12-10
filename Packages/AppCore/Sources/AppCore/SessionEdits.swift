import Foundation

/// The Details sheet keeps a draft from when it opened. Saving writes only the fields the player
/// changed in the sheet onto the session as it is now, so a pitch found on the map, a score from
/// the calendar or the watch's effort that arrived meanwhile are not undone.
public enum SessionDetailsEdit {
    public static func apply(original: SessionDetails, edited: SessionDetails, to current: SessionDetails) -> SessionDetails {
        var out = current
        if edited.name != original.name { out.name = edited.name }
        if edited.opponent != original.opponent { out.opponent = edited.opponent }
        if edited.goalsFor != original.goalsFor { out.goalsFor = edited.goalsFor }
        if edited.goalsAgainst != original.goalsAgainst { out.goalsAgainst = edited.goalsAgainst }
        if edited.effort != original.effort { out.effort = edited.effort }
        if edited.notes != original.notes { out.notes = edited.notes }
        if edited.drankLitres != original.drankLitres { out.drankLitres = edited.drankLitres }
        // Picking a pitch also drops the session's own outline: the two travel together.
        if edited.pitchID != original.pitchID || edited.pitchOverride != original.pitchOverride {
            out.pitchID = edited.pitchID
            out.pitchOverride = edited.pitchOverride
            out.pitchChoice = edited.pitchChoice
        }
        return out
    }
}

/// An effort rating still to be written to the session's Health workout. Writing needs Health
/// permission, which is never asked while the app is in the background, so a rating can wait here
/// until the next time the player opens the app.
public struct PendingEffort: Codable, Sendable, Hashable {
    public var sessionID: UUID
    public var effort: Int
    public var start: Date
    public var end: Date
    /// A fitness test is a running workout in Health, not a soccer one.
    public var isFitnessTest: Bool
    public var attempts: Int
    public var addedAt: Date

    public init(sessionID: UUID, effort: Int, start: Date, end: Date, isFitnessTest: Bool, attempts: Int = 0, addedAt: Date) {
        self.sessionID = sessionID
        self.effort = effort
        self.start = start
        self.end = end
        self.isFitnessTest = isFitnessTest
        self.attempts = attempts
        self.addedAt = addedAt
    }
}

public enum PendingEfforts {
    /// Health may get the workout late (watch sync); give up after this many tries or days.
    public static let maxAttempts = 5
    public static let maxAgeDays = 14.0

    public enum Outcome: Sendable, Equatable {
        case saved
        /// Permission denied or Health unavailable: retrying will not help.
        case refused
        /// Not allowed yet, no workout yet or a failed write: try again later.
        case retry
    }

    /// The newest rating per session replaces an older one still waiting.
    public static func adding(_ effort: PendingEffort, to list: [PendingEffort]) -> [PendingEffort] {
        list.filter { $0.sessionID != effort.sessionID } + [effort]
    }

    public static func removing(_ sessionID: UUID, from list: [PendingEffort]) -> [PendingEffort] {
        list.filter { $0.sessionID != sessionID }
    }

    /// After one attempt: saved and refused leave the list, a retry counts towards the limit.
    public static func after(_ outcome: Outcome, for sessionID: UUID, in list: [PendingEffort], now: Date) -> [PendingEffort] {
        switch outcome {
        case .saved, .refused:
            return removing(sessionID, from: list)
        case .retry:
            return list.compactMap { item in
                guard item.sessionID == sessionID else { return item }
                var next = item
                next.attempts += 1
                return isExpired(next, now: now) ? nil : next
            }
        }
    }

    /// As `after(_:for:in:now:)` for the rating that was tried: a newer rating of the same session, queued while the
    /// write was waiting for Health, stays as it is.
    public static func after(_ outcome: Outcome, tried item: PendingEffort, in list: [PendingEffort], now: Date) -> [PendingEffort] {
        guard list.contains(where: { isSameRating($0, item) }) else { return list }
        return after(outcome, for: item.sessionID, in: list, now: now)
    }

    /// The ratings queued since `tried` was taken: they still need a write.
    public static func queued(since tried: [PendingEffort], in list: [PendingEffort]) -> [PendingEffort] {
        list.filter { current in !tried.contains { isSameRating($0, current) } }
    }

    private static func isSameRating(_ a: PendingEffort, _ b: PendingEffort) -> Bool {
        a.sessionID == b.sessionID && a.effort == b.effort && a.addedAt == b.addedAt
    }

    public static func pruned(_ list: [PendingEffort], now: Date) -> [PendingEffort] {
        list.filter { !isExpired($0, now: now) }
    }

    static func isExpired(_ item: PendingEffort, now: Date) -> Bool {
        item.attempts >= maxAttempts || now.timeIntervalSince(item.addedAt) > maxAgeDays * 86_400
    }
}
