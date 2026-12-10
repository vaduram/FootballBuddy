import Foundation

/// What a player chose to share with others. Everything is off until the player opts in.
public struct SharingOptions: Codable, Sendable, Hashable {
    /// Weekly running stats appear in the comparison of the player's competition.
    public var appearInCompetition = false
    /// Others can find the player by handle or ID and ask to follow.
    public var acceptFollowRequests = false

    public init(appearInCompetition: Bool = false, acceptFollowRequests: Bool = false) {
        self.appearInCompetition = appearInCompetition
        self.acceptFollowRequests = acceptFollowRequests
    }

    public var sharesAnything: Bool { appearInCompetition || acceptFollowRequests }
}

/// The public face of a player in the community: no name, birth date, location or health data.
public struct PlayerShareProfile: Codable, Sendable, Hashable, Identifiable {
    /// Random and stable; the short ID shown to friends is derived from it.
    public var id: UUID
    /// "#MartinV", see `CommunityHandle.normalize`.
    public var handle: String
    public var country: String?
    public var competition: String?
    public var club: String?
    public var position: PlayingPosition?
    public var sharing: SharingOptions
    /// When the player agreed to share; `nil` means never.
    public var consentedAt: Date?

    public init(id: UUID = UUID(), handle: String, country: String? = nil, competition: String? = nil, club: String? = nil,
                position: PlayingPosition? = nil, sharing: SharingOptions = SharingOptions(), consentedAt: Date? = nil) {
        self.id = id
        self.handle = handle
        self.country = country
        self.competition = competition
        self.club = club
        self.position = position
        self.sharing = sharing
        self.consentedAt = consentedAt
    }

    public var shortID: String { CommunityHandle.shortID(id) }

    /// The player is in a comparison: they appear in their competition's, and have a competition. Without one the
    /// group is never loaded, so nobody is compared with anybody.
    public var isInCompetitionComparison: Bool { sharing.appearInCompetition && groupKey != nil }

    /// The competition key players are grouped by: country + competition name, case- and diacritics-insensitive.
    public var groupKey: String? {
        guard let competition, !competition.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        return CommunityHandle.fold((country ?? "") + "|" + competition)
    }

    /// The profile with the country, competition, club and position the player now has in Settings. The consent covers
    /// sharing them, so the shared profile follows Settings; nothing else from Settings enters it.
    public func updated(from settings: AppSettings) -> PlayerShareProfile {
        var updated = self
        updated.country = settings.country
        updated.competition = settings.competition
        updated.club = settings.club
        updated.position = settings.position
        return updated
    }
}

public enum CommunityHandle {
    public static let minLength = 3
    public static let maxLength = 20

    /// "martin v" → "#martinv" keeps the player's capitals: "Martin V" → "#MartinV". Letters are
    /// folded to ASCII, only letters, digits, "_" and "." stay. `nil` when too short or too long.
    public static func normalize(_ raw: String) -> String? {
        let folded = raw.folding(options: [.diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        let kept = folded.unicodeScalars.filter { scalar in
            scalar.isASCII && (CharacterSet.alphanumerics.contains(scalar) || scalar == "_" || scalar == ".")
        }
        let body = String(String.UnicodeScalarView(kept))
        guard (minLength...maxLength).contains(body.count) else { return nil }
        return "#" + body
    }

    /// Crockford base32 without I, L, O, U, so a friend can read it out: "FB-7K2Q9M".
    public static func shortID(_ id: UUID) -> String {
        let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
        // FNV-1a over all 16 bytes, so IDs that share a prefix still differ.
        let bytes = withUnsafeBytes(of: id.uuid) { Array($0) }
        var value: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in bytes { value = (value ^ UInt64(byte)) &* 0x0000_0100_0000_01b3 }
        var chars: [Character] = []
        for i in stride(from: 35, through: 0, by: -5) where chars.count < 6 {
            chars.append(alphabet[Int((value >> UInt64(i)) & 31)])
        }
        return "FB-" + String(chars)
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .trimmingCharacters(in: .whitespaces)
    }
}

/// One player's week, the only activity data that leaves the phone: totals, no heart rate,
/// no sleep or check-in, no GPS track, no session names or notes. The comparison uses only
/// `matchTotals` (matches of at least 30 minutes, standard bands, FITNESS.md §2.12).
public struct SharedWeekStats: Codable, Sendable, Hashable {
    public var playerID: UUID
    /// The week's Monday as 00:00 UTC (`CommunityRecords.canonicalWeekStart`), whatever time zone the player is in.
    public var weekStart: Date
    public var minutes: Double
    public var distanceMeters: Double
    public var highSpeedMeters: Double
    public var sprints: Int
    /// m/s, the best 2-s value of the week.
    public var topSpeed: Double
    public var accelerations: Int
    public var sessions: Int
    public var matches: Int
    /// The week's qualifying matches (`SeasonCalculator.qualifyingMatches`), which the league's per-90 numbers come from.
    /// `nil` in weeks shared by app versions before it existed.
    public var matchTotals: SharedMatchTotals?

    public init(playerID: UUID, weekStart: Date, minutes: Double, distanceMeters: Double, highSpeedMeters: Double, sprints: Int,
                topSpeed: Double, accelerations: Int, sessions: Int, matches: Int, matchTotals: SharedMatchTotals? = nil) {
        self.playerID = playerID
        self.weekStart = weekStart
        self.minutes = minutes
        self.distanceMeters = distanceMeters
        self.highSpeedMeters = highSpeedMeters
        self.sprints = sprints
        self.topSpeed = topSpeed
        self.accelerations = accelerations
        self.sessions = sessions
        self.matches = matches
        self.matchTotals = matchTotals
    }

    /// The week starting at `weekStart` built from the player's own session summaries.
    public static func from(_ summaries: [SessionSummary], playerID: UUID, weekStart: Date,
                            calendar: Calendar = Trends.weekCalendar()) -> SharedWeekStats {
        let end = calendar.date(byAdding: .day, value: 7, to: weekStart) ?? weekStart.addingTimeInterval(7 * 86_400)
        let week = summaries.filter { $0.startDate >= weekStart && $0.startDate < end }
        let matches = week.filter { $0.kind == .match }
        return SharedWeekStats(
            playerID: playerID,
            weekStart: weekStart,
            minutes: week.reduce(0) { $0 + $1.activeSeconds } / 60,
            distanceMeters: week.reduce(0) { $0 + $1.meters },
            highSpeedMeters: week.reduce(0) { $0 + $1.highSpeedMeters },
            sprints: week.reduce(0) { $0 + $1.sprints },
            topSpeed: week.map(\.robustTopSpeed).max() ?? 0,
            accelerations: week.reduce(0) { $0 + ($1.accelerations ?? 0) },
            sessions: week.count,
            matches: matches.count,
            matchTotals: SharedMatchTotals(SeasonCalculator.qualifyingMatches(matches))
        )
    }

    /// The last `count` weeks up to and including the week of `now`, oldest first. Each week is summed over Monday to
    /// Sunday in `calendar`, and carries that Monday as `CommunityRecords.canonicalWeekStart`.
    public static func recentWeeks(_ summaries: [SessionSummary], playerID: UUID, now: Date, count: Int,
                                   calendar: Calendar = Trends.weekCalendar()) -> [SharedWeekStats] {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        return (0..<count).reversed().compactMap { back in
            calendar.date(byAdding: .weekOfYear, value: -back, to: thisWeek).map {
                var week = from(summaries, playerID: playerID, weekStart: $0, calendar: calendar)
                week.weekStart = CommunityRecords.canonicalWeekStart(of: $0, in: calendar)
                return week
            }
        }
    }
}

/// Match play of one week: recorded active minutes and what was run in them, on the standard
/// bands (metres at or above 19.8 km/h, sprints at 25.2 km/h held 2 s) so players compare fairly.
public struct SharedMatchTotals: Codable, Sendable, Hashable {
    public var minutes: Double
    public var distanceMeters: Double
    public var highSpeedMeters: Double
    public var sprints: Int
    public var accelerations: Int
    /// m/s, the best 2-s value of the matches; 0 in weeks shared before it existed.
    public var topSpeed: Double

    public init(minutes: Double, distanceMeters: Double, highSpeedMeters: Double, sprints: Int, accelerations: Int,
                topSpeed: Double = 0) {
        self.minutes = minutes
        self.distanceMeters = distanceMeters
        self.highSpeedMeters = highSpeedMeters
        self.sprints = sprints
        self.accelerations = accelerations
        self.topSpeed = topSpeed
    }

    /// Pass `SeasonCalculator.qualifyingMatches`: appearances under 30 minutes inflate per-90 numbers.
    public init(_ matches: [SessionSummary]) {
        self.init(minutes: matches.reduce(0) { $0 + SeasonCalculator.playedMinutes(of: $1) },
                  distanceMeters: matches.reduce(0) { $0 + $1.meters },
                  highSpeedMeters: matches.reduce(0) { $0 + SeasonCalculator.highSpeed($1) },
                  sprints: matches.reduce(0) { $0 + Int(SeasonCalculator.sprints($1)) },
                  accelerations: matches.reduce(0) { $0 + ($1.accelerations ?? 0) },
                  topSpeed: matches.map(\.robustTopSpeed).max() ?? 0)
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        minutes = try c.decode(Double.self, forKey: .minutes)
        distanceMeters = try c.decode(Double.self, forKey: .distanceMeters)
        highSpeedMeters = try c.decode(Double.self, forKey: .highSpeedMeters)
        sprints = try c.decode(Int.self, forKey: .sprints)
        accelerations = try c.decode(Int.self, forKey: .accelerations)
        topSpeed = try c.decodeIfPresent(Double.self, forKey: .topSpeed) ?? 0
    }
}

/// Several weeks of one player added up.
public struct SharedPeriodStats: Sendable, Hashable {
    public var minutes: Double
    public var distanceMeters: Double
    public var highSpeedMeters: Double
    public var sprints: Int
    public var topSpeed: Double
    public var accelerations: Int
    public var sessions: Int
    /// Matches only: the per-90 numbers and the minutes a ranking needs. Training is not comparable
    /// with match play, so it never enters them.
    public var matches: SharedMatchTotals

    public init(_ weeks: [SharedWeekStats]) {
        minutes = weeks.reduce(0) { $0 + $1.minutes }
        distanceMeters = weeks.reduce(0) { $0 + $1.distanceMeters }
        highSpeedMeters = weeks.reduce(0) { $0 + $1.highSpeedMeters }
        sprints = weeks.reduce(0) { $0 + $1.sprints }
        topSpeed = weeks.map(\.topSpeed).max() ?? 0
        accelerations = weeks.reduce(0) { $0 + $1.accelerations }
        sessions = weeks.reduce(0) { $0 + $1.sessions }
        let played = weeks.compactMap(\.matchTotals)
        matches = SharedMatchTotals(minutes: played.reduce(0) { $0 + $1.minutes },
                                    distanceMeters: played.reduce(0) { $0 + $1.distanceMeters },
                                    highSpeedMeters: played.reduce(0) { $0 + $1.highSpeedMeters },
                                    sprints: played.reduce(0) { $0 + $1.sprints },
                                    accelerations: played.reduce(0) { $0 + $1.accelerations },
                                    topSpeed: played.map(\.topSpeed).max() ?? 0)
    }

    func per90(_ matchTotal: Double) -> Double { matches.minutes > 0 ? matchTotal / matches.minutes * 90 : 0 }
}

/// Finds players by handle or short ID among those who accept follow requests.
public enum CommunityDirectory {
    public static func search(_ query: String, in profiles: [PlayerShareProfile], excluding me: UUID? = nil) -> [PlayerShareProfile] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        let candidates = profiles.filter { $0.sharing.acceptFollowRequests && $0.id != me }
        let upper = trimmed.uppercased()
        if upper.hasPrefix("FB-") || (upper.count == 6 && upper.allSatisfy { $0.isLetter || $0.isNumber } && !trimmed.hasPrefix("#")) {
            let wanted = upper.hasPrefix("FB-") ? upper : "FB-" + upper
            let byID = candidates.filter { $0.shortID == wanted }
            if !byID.isEmpty { return byID }
        }
        let needle = CommunityHandle.fold(trimmed.hasPrefix("#") ? String(trimmed.dropFirst()) : trimmed)
        guard !needle.isEmpty else { return [] }
        return candidates
            .filter { CommunityHandle.fold(String($0.handle.dropFirst())).hasPrefix(needle) }
            .sorted { $0.handle.count < $1.handle.count }
    }
}
