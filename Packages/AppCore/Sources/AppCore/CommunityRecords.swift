import Foundation

/// Rules every community backend applies to what it reads (docs/COMMUNITY.md).
public enum CommunityRecords {
    /// Written into every shared record; readers skip records of a newer schema than they know.
    public static let schemaVersion = 1

    /// Far above any footballer (elite match peaks 29–32 km/h, `StudyLevels`). App default from
    /// docs/research/BACKEND_ARCHITECTURE.md 6.3; no study gives a cut-off.
    public static let maximumSpeed = 45 / 3.6
    /// Far above any match (elite professionals ~11.2 km, `StudyLevels`). App default as above.
    public static let maximumMetersPer90 = 16_000.0

    /// Weeks created by the account behind the player they name, and only physically possible ones:
    /// anyone signed in can create a record with another player's ID or made-up numbers, and nothing
    /// on a backend without our own server checks them. A week shared twice (see `canonicalWeekStart`) counts once.
    public static func verifiedWeeks(_ weeks: [OwnedRecord<SharedWeekStats>], players: [OwnedRecord<PlayerShareProfile>]) -> [SharedWeekStats] {
        var owners: [UUID: String] = [:]
        for record in players {
            if let creator = record.creator { owners[record.value.id] = creator }
        }
        var kept: [WeekKey: (week: SharedWeekStats, current: Bool)] = [:]
        var order: [WeekKey] = []
        for record in weeks {
            guard let creator = record.creator, owners[record.value.playerID] == creator, isPlausible(record.value) else { continue }
            var week = record.value
            let key = WeekKey(player: week.playerID, start: canonicalWeekStart(week.weekStart))
            let current = week.weekStart == key.start
            week.weekStart = key.start
            if let existing = kept[key] {
                // The record under the time-zone-free name is the live one; of two older ones the fuller week is later.
                guard (current && !existing.current) || (current == existing.current && week.minutes > existing.week.minutes) else { continue }
            } else {
                order.append(key)
            }
            kept[key] = (week, current)
        }
        return order.compactMap { kept[$0]?.week }
    }

    private struct WeekKey: Hashable {
        var player: UUID
        var start: Date
    }

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    /// The Monday of a shared week as 00:00 UTC, the same instant for every player and reader. Weeks used to be
    /// stored as Monday 00:00 in the player's own time zone, so after a trip the same week had two records. An older
    /// value lies between Sunday 10:00 and Monday 12:00 UTC (UTC+14 to UTC-12), and maps to that Monday.
    public static func canonicalWeekStart(_ weekStart: Date) -> Date {
        var day = utc.startOfDay(for: weekStart.addingTimeInterval(12 * 3600))
        if utc.component(.weekday, from: day) == 1 { day = utc.date(byAdding: .day, value: 1, to: day) ?? day }
        return day
    }

    /// The same, for the Monday the player's calendar starts the week on (`Trends.weekCalendar`): its date there.
    public static func canonicalWeekStart(of monday: Date, in calendar: Calendar) -> Date {
        let day = calendar.dateComponents([.year, .month, .day], from: monday)
        return utc.date(from: day) ?? canonicalWeekStart(monday)
    }

    /// The name of the week's record: the player and the canonical week, so one week is one record in every time zone.
    public static func recordName(_ week: SharedWeekStats) -> String {
        "\(week.playerID.uuidString)-\(Int(canonicalWeekStart(week.weekStart).timeIntervalSince1970))"
    }

    /// Queries ask for weeks from this far before the window, so records still in the old time-zone-bound form are
    /// read; `verifiedWeeks` then moves them to their canonical week.
    public static func queryStart(for since: Date) -> Date {
        since.addingTimeInterval(-86_400)
    }

    /// Bounds only what cannot happen; made-up numbers inside them need checks on a server.
    public static func isPlausible(_ week: SharedWeekStats) -> Bool {
        let totals = [week.minutes, week.distanceMeters, week.highSpeedMeters, week.topSpeed]
        guard totals.allSatisfy({ $0.isFinite && $0 >= 0 }), week.sprints >= 0, week.accelerations >= 0, week.sessions >= 0,
              week.matches >= 0, week.minutes <= 7 * 24 * 60, week.topSpeed <= maximumSpeed,
              week.highSpeedMeters <= week.distanceMeters else { return false }
        guard let match = week.matchTotals else { return true }
        let values = [match.minutes, match.distanceMeters, match.highSpeedMeters, match.topSpeed]
        guard values.allSatisfy({ $0.isFinite && $0 >= 0 }), match.sprints >= 0, match.accelerations >= 0,
              match.minutes <= 7 * 24 * 60, match.topSpeed <= maximumSpeed,
              match.highSpeedMeters <= match.distanceMeters else { return false }
        return match.minutes > 0 ? match.distanceMeters / match.minutes * 90 <= maximumMetersPer90 : match.distanceMeters == 0
    }
}

/// The player's community ID across reinstalls: `AppSettings.communityPlayerID` (in backups too) is the
/// source of truth, the profile on the phone follows it.
public enum CommunityIdentity {
    /// The ID settings should hold and the profile with it. Versions before the ID moved to settings
    /// kept it only in the stored profile, which then hands it over.
    public static func resolve(settingsID: UUID?, stored: PlayerShareProfile?) -> (id: UUID?, profile: PlayerShareProfile?) {
        guard let settingsID else { return (stored?.id, stored) }
        var profile = stored
        profile?.id = settingsID
        return (settingsID, profile)
    }

    /// Publishes the profile. When its ID belongs to another account, which only happens after a backup
    /// from another Apple ID was restored, that account's records cannot be changed from here: the
    /// player continues under a new ID, and the profile that was published is returned.
    public static func publish(_ profile: PlayerShareProfile, to service: any CommunityService,
                               newID: () -> UUID = UUID.init) async throws -> PlayerShareProfile {
        do {
            try await service.publish(profile)
            return profile
        } catch CommunityError.notOwner {
            var fresh = profile
            fresh.id = newID()
            try await service.publish(fresh)
            return fresh
        }
    }

    /// After the player deleted what they shared under `id`: the ID is retired, so no backup brings it back and the
    /// next opt-in starts under a new one; the blocks go too.
    public static func retire(_ id: UUID, in settings: inout AppSettings) {
        settings.communityRetiredIDs.insert(id)
        if let current = settings.communityPlayerID { settings.communityRetiredIDs.insert(current) }
        settings.communityPlayerID = nil
        settings.communityBlocked = []
    }
}

/// One field of a shared record as a backend stores it.
public struct CommunityRecordField: Sendable, Equatable {
    public enum Value: Sendable, Equatable {
        case int(Int), double(Double), string(String), date(Date)
    }

    public let key: String
    /// `nil` clears the field.
    public let value: Value?
}

extension SharedWeekStats {
    /// The fields of the week's `WeekStats` record. A week without match totals names the match fields too, empty: a
    /// save writes only the fields a record names, so a week that lost its match would keep the old totals on the
    /// backend and the league would go on counting that match (docs/COMMUNITY.md, rule 8).
    public func recordFields(groupKey: String?) -> [CommunityRecordField] {
        func field(_ key: String, _ value: CommunityRecordField.Value?) -> CommunityRecordField {
            CommunityRecordField(key: key, value: value)
        }
        var fields = [
            field("schema", .int(CommunityRecords.schemaVersion)),
            field("playerID", .string(playerID.uuidString)),
            field("groupKey", .string(groupKey ?? "")),
            field("weekStart", .date(weekStart)),
            field("minutes", .double(minutes)),
            field("distance", .double(distanceMeters)),
            field("highSpeed", .double(highSpeedMeters)),
            field("sprints", .int(sprints)),
            field("topSpeed", .double(topSpeed)),
            field("accelerations", .int(accelerations)),
            field("sessions", .int(sessions)),
            field("matches", .int(matches)),
        ]
        let match = matchTotals
        fields += [
            field("matchMinutes", match.map { .double($0.minutes) }),
            field("matchDistance", match.map { .double($0.distanceMeters) }),
            field("matchHighSpeed", match.map { .double($0.highSpeedMeters) }),
            field("matchSprints", match.map { .int($0.sprints) }),
            field("matchAccelerations", match.map { .int($0.accelerations) }),
            field("matchTopSpeed", match.map { .double($0.topSpeed) }),
        ]
        return fields
    }
}

/// `CompetitionMedians` is also the summary record a backend can keep per competition, so the app
/// reads one record per competition instead of every player's weeks (docs/COMMUNITY.md).
extension CompetitionMedians: Codable {
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, key, name, country, players, medians, spreads
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let schema = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        guard schema <= CommunityRecords.schemaVersion else {
            throw DecodingError.dataCorruptedError(forKey: .schemaVersion, in: c, debugDescription: "Newer schema \(schema)")
        }
        func metrics(_ key: CodingKeys) throws -> [ComparisonMetric: Double] {
            let raw = try c.decodeIfPresent([String: Double].self, forKey: key) ?? [:]
            return Dictionary(uniqueKeysWithValues: raw.compactMap { name, value in ComparisonMetric(rawValue: name).map { ($0, value) } })
        }
        self.init(key: try c.decode(String.self, forKey: .key), name: try c.decode(String.self, forKey: .name),
                  country: try c.decodeIfPresent(String.self, forKey: .country), players: try c.decode(Int.self, forKey: .players),
                  medians: try metrics(.medians), spreads: try metrics(.spreads))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(CommunityRecords.schemaVersion, forKey: .schemaVersion)
        try c.encode(key, forKey: .key)
        try c.encode(name, forKey: .name)
        try c.encodeIfPresent(country, forKey: .country)
        try c.encode(players, forKey: .players)
        try c.encode(Dictionary(uniqueKeysWithValues: medians.map { ($0.key.rawValue, $0.value) }), forKey: .medians)
        try c.encode(Dictionary(uniqueKeysWithValues: spreads.map { ($0.key.rawValue, $0.value) }), forKey: .spreads)
    }
}
