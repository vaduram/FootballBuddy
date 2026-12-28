import Foundation

/// The weeks a player shares with approved friends, as the text that a backend encrypts before it stores it
/// (docs/COMMUNITY.md). Nothing in it is readable without a friend's key.
public struct FriendWeeks: Codable, Sendable, Equatable {
    public var schema: Int
    public var weeks: [SharedWeekStats]

    public init(weeks: [SharedWeekStats]) {
        schema = CommunityRecords.schemaVersion
        self.weeks = weeks
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    /// `nil` for a newer schema or damaged data: the friend's weeks are then missing, not wrong.
    public static func decoded(_ data: Data) -> FriendWeeks? {
        guard let read = try? JSONDecoder().decode(FriendWeeks.self, from: data), read.schema <= CommunityRecords.schemaVersion else { return nil }
        return read
    }
}

/// A player's note to the people who run the app about another player's name or numbers.
public struct PlayerReport: Sendable, Hashable {
    public enum Reason: String, Sendable, CaseIterable {
        case name, numbers, other
    }

    public var id: UUID
    public var by: UUID
    public var about: UUID
    public var reason: Reason
    public var date: Date

    public init(id: UUID = UUID(), by: UUID, about: UUID, reason: Reason, date: Date) {
        self.id = id
        self.by = by
        self.about = about
        self.reason = reason
        self.date = date
    }
}

/// Keeps the coarsest words out of handles and club names. A short list of our own: it stops the obvious ones, the rest
/// is what reporting and blocking are for.
public enum CommunityFilter {
    /// Not part of ordinary words or names, so they count anywhere in the text.
    private static let anywhere = [
        "fuck", "nigger", "nigga", "faggot", "bitch", "wichser", "hurensohn", "arschloch", "fotze", "kurva", "kokot", "zmrd",
        "curak", "pizda", "jebat", "jebac", "chuj", "kurwa", "encule", "salope", "connard", "gilipollas", "hijodeputa",
        "maricon", "hitler", "siegheil",
    ]
    /// Also inside harmless words (Scunthorpe), so they count only alone.
    private static let alone: Set<String> = ["cunt", "shit", "puta", "pute", "nazi", "pica", "kunda", "rape"]

    public static func isClean(_ text: String) -> Bool {
        let digits: [Character: Character] = ["0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t"]
        let folded = CommunityHandle.fold(text).map { digits[$0] ?? $0 }
        let words = folded.split { !$0.isLetter }.map { String($0) }
        let joined = words.joined()
        return !anywhere.contains { joined.contains($0) } && !words.contains { alone.contains($0) }
    }

    /// Who the player gets to see in the comparison: not the ones they blocked, nor names the filter refuses. A club or
    /// competition name it refuses is left out and the player stays.
    public static func visible(_ profiles: [PlayerShareProfile], to me: UUID, blocked: Set<UUID>) -> [PlayerShareProfile] {
        profiles.compactMap { profile in
            guard profile.id != me else { return profile }
            guard !blocked.contains(profile.id), isClean(profile.handle) else { return nil }
            var shown = profile
            if let club = profile.club, !isClean(club) { shown.club = nil }
            return shown
        }
    }
}
