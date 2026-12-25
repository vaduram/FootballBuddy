import Foundation

/// What the readiness widgets show, computed by the iPhone app and handed to the widget
/// extensions (App Group on the phone, application context to the watch). Only raw values
/// travel; the widget turns them into text in its own language.
public struct ReadinessSnapshot: Codable, Sendable, Equatable {
    /// The watch app can be older than the phone's: a level it does not know reads as unknown, so the snapshot still arrives.
    public enum Level: String, Codable, Sendable {
        case green, orange, red, unknown

        public init(from decoder: Decoder) throws {
            self = Level(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
        }
    }

    /// A status the watch app does not know reads as not enough data: the sign is not counted.
    public enum SignStatus: String, Codable, Sendable {
        case normal, deviation, insufficientData

        public init(from decoder: Decoder) throws {
            self = SignStatus(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .insufficientData
        }
    }

    public struct Sign: Codable, Sendable, Equatable {
        /// `ReadinessComponent.id`: "wellness", "sleep", "restingHR" or "hrv".
        public var id: String
        public var status: SignStatus

        public init(id: String, status: SignStatus) {
            self.id = id
            self.status = status
        }
    }

    /// Points of one sign in the number (`ScoreContribution`).
    public struct Points: Codable, Sendable, Equatable {
        public var id: String
        public var points: Int

        public init(id: String, points: Int) {
            self.id = id
            self.points = points
        }
    }

    public struct NextMatch: Codable, Sendable, Equatable {
        public var date: Date
        public var hasKickoffTime: Bool
        public var opponent: String?
        public var isHome: Bool?

        public init(date: Date, hasKickoffTime: Bool, opponent: String?, isHome: Bool?) {
            self.date = date
            self.hasKickoffTime = hasKickoffTime
            self.opponent = opponent
            self.isHome = isHome
        }

        public init(_ fixture: Fixture) {
            self.init(date: fixture.kickoff, hasKickoffTime: fixture.hasKickoffTime, opponent: fixture.opponent,
                      isHome: fixture.isHome)
        }

        /// When a match with a kick-off time counts as over, as `Fixture.assumedEnd` on Today; `nil` without a time:
        /// such a match lasts the whole day.
        public var assumedEnd: Date? {
            hasKickoffTime ? date.addingTimeInterval(MatchSchedule.assumedMatchLength) : nil
        }

        /// The match date for day arithmetic in `calendar`: a match without a kick-off time is a stored day, read at noon
        /// (P10).
        public func date(in calendar: Calendar) -> Date {
            hasKickoffTime ? date : calendar.storedDay(date)
        }
    }

    /// Key in the WatchConnectivity application context and in the shared defaults.
    public static let storageKey = "readinessSnapshot"
    /// After this the widget asks the player to open the app instead of showing yesterday's verdict.
    public static let maxAge: TimeInterval = 18 * 3600

    public var generatedAt: Date
    public var level: Level
    public var signs: [Sign]
    /// `TrainingType.rawValue` of today's suggestion.
    public var adviceType: String
    public var nextMatch: NextMatch?
    /// The match after `nextMatch`, so the widgets move on once today's match is over even when the app has not run
    /// since. Optional so older snapshots decode.
    public var followingMatch: NextMatch?
    /// Load of the last 7 days (`LoadTrend.lastSevenDays`); the key keeps its older name.
    public var loadThisWeek: Double
    public var loadUsual: Double?
    public var checkInDone: Bool
    /// Marked ill in today's check-in: the widget says rest, not a count of signs. Optional so older snapshots decode.
    public var ill: Bool?

    /// The readiness number 0–100 (`ReadinessScore.value`); `nil` without one, and in snapshots from older versions.
    public var score: Int?
    /// Each sign's points in the number, adding up to `score − ReadinessScoring.usualDay`.
    public var points: [Points]?

    public var isIll: Bool { ill == true }

    /// The number the widgets show: none without a score and none on a day marked ill (`ScoreStrings.headline`). Siri's
    /// "Today's plan" says it exactly when the widget shows it (U1).
    public var shownScore: Int? { isIll ? nil : score }

    public init(generatedAt: Date, level: Level, signs: [Sign], adviceType: String, nextMatch: NextMatch?,
                loadThisWeek: Double, loadUsual: Double?, checkInDone: Bool, ill: Bool? = nil, score: Int? = nil,
                points: [Points]? = nil, followingMatch: NextMatch? = nil) {
        self.generatedAt = generatedAt
        self.level = level
        self.signs = signs
        self.adviceType = adviceType
        self.nextMatch = nextMatch
        self.followingMatch = followingMatch
        self.loadThisWeek = loadThisWeek
        self.loadUsual = loadUsual
        self.checkInDone = checkInDone
        self.ill = ill
        self.score = score
        self.points = points
    }

    /// Built from the same calculators as the Today screen, so the widget never disagrees with it.
    public init(readiness: Readiness, advice: TrainingAdvice, nextMatch: NextMatch?, followingMatch: NextMatch? = nil,
                load: LoadTrend, checkInDone: Bool, now: Date, score: ReadinessScore? = nil) {
        let level: Level = switch readiness.level {
        case .green: .green
        case .orange: .orange
        case .red: .red
        case .unknown: .unknown
        }
        let signs = readiness.components.map { component -> Sign in
            let status: SignStatus = switch component.status {
            case _ where component.affected: .insufficientData
            case .normal, .expected: .normal
            case .deviation: .deviation
            case .insufficientData: .insufficientData
            }
            return Sign(id: component.id, status: status)
        }
        self.init(generatedAt: now, level: level, signs: signs, adviceType: advice.type.rawValue, nextMatch: nextMatch,
                  loadThisWeek: load.lastSevenDays, loadUsual: load.comparableUsual, checkInDone: checkInDone,
                  ill: readiness.ill ? true : nil, score: score?.value,
                  points: score.map { $0.contributions.map { Points(id: $0.id, points: $0.points) } },
                  followingMatch: followingMatch)
    }

    /// The next match and the one after it, as Today finds them: the upcoming fixtures, else the date set by hand.
    public static func matches(fixtures: [Fixture], manual: Date?, now: Date,
                               calendar: Calendar) -> (next: NextMatch?, following: NextMatch?) {
        let upcoming = MatchSchedule.upcoming(fixtures, now: now, calendar: calendar)
        if let first = upcoming.first {
            return (NextMatch(first), upcoming.dropFirst().first.map { NextMatch($0) })
        }
        let byHand = MatchSchedule.nextMatch(fixtures: [], manual: manual, now: now, calendar: calendar)
        return (byHand.map { NextMatch(date: $0, hasKickoffTime: false, opponent: nil, isHome: nil) }, nil)
    }

    /// The points of one sign in the number; `nil` without a number or for a sign without a result.
    public func points(of id: String) -> Int? {
        points?.first { $0.id == id }?.points
    }

    /// Same content on the same day: a newer timestamp alone is not worth a widget reload or a
    /// new application context.
    public func hasSameContent(as other: ReadinessSnapshot, calendar: Calendar = .current) -> Bool {
        var aligned = other
        aligned.generatedAt = generatedAt
        return aligned == self && calendar.isDate(generatedAt, inSameDayAs: other.generatedAt)
    }

    public var signsOff: Int { signs.filter { $0.status == .deviation }.count }
    /// Signs that already know the player's usual values.
    public var signsCounted: Int { signs.filter { $0.status != .insufficientData }.count }

    public var adviceTitle: String { adviceTitle(in: .current) }

    public func adviceTitle(in language: AppLanguage) -> String {
        TrainingType(rawValue: adviceType)?.title(in: language) ?? ""
    }

    public var loadRatio: Double? {
        guard let loadUsual, loadUsual > 0 else { return nil }
        return loadThisWeek / loadUsual
    }

    /// Yesterday's verdict is not today's: a snapshot from another day or older than `maxAge` is stale.
    public func isStale(now: Date, calendar: Calendar = .current) -> Bool {
        now.timeIntervalSince(generatedAt) > Self.maxAge || !calendar.isDate(generatedAt, inSameDayAs: now)
    }

    /// The first match not yet over at `now`: `nextMatch`, or `followingMatch` once a match with a kick-off time has
    /// ended or its day is over (as `MatchSchedule.upcoming` decides on Today); `nil` when there is none left.
    public func upcomingMatch(now: Date, calendar: Calendar = .current) -> NextMatch? {
        [nextMatch, followingMatch].compactMap { $0 }.first { match in
            if let end = match.assumedEnd, end <= now { return false }
            return calendar.startOfDay(for: match.date(in: calendar)) >= calendar.startOfDay(for: now)
        }
    }

    /// The match after `upcomingMatch`, as far as the snapshot knows it.
    public func matchAfterUpcoming(now: Date, calendar: Calendar = .current) -> NextMatch? {
        guard let first = upcomingMatch(now: now, calendar: calendar), first == nextMatch else { return nil }
        return followingMatch
    }

    /// Whole days until the next match (0 = today); `nil` without one or when it is over.
    public func daysToNextMatch(now: Date, calendar: Calendar = .current) -> Int? {
        guard let match = upcomingMatch(now: now, calendar: calendar) else { return nil }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                           to: calendar.startOfDay(for: match.date(in: calendar))).day
        guard let days, days >= 0 else { return nil }
        return days
    }

    /// The widgets' morning, 05:00 to 10:59 local time: the Smart Stack rule below and H15.
    public static let morningHours = 5..<11

    /// 0–100 for the Smart Stack: high on match day and in the morning until the check-in is done or when a sign is off,
    /// low otherwise so the stack does not push it all day. A stale snapshot gets 5, except on the iPhone in the morning
    /// after yesterday's snapshot (H15, `awaitsTodaysCheckIn`).
    public func relevance(now: Date, calendar: Calendar = .current, onPhone: Bool = false) -> Double {
        if isStale(now: now, calendar: calendar) {
            return awaitsTodaysCheckIn(now: now, calendar: calendar, onPhone: onPhone) ? 80 : 5
        }
        if daysToNextMatch(now: now, calendar: calendar) == 0 { return 90 }
        let morning = Self.morningHours.contains(calendar.component(.hour, from: now))
        if morning && !checkInDone { return 80 }
        if morning && (level == .orange || level == .red) { return 70 }
        if morning { return 40 }
        return 10
    }

    /// Generated on the calendar day before `now`: the iPhone app has not run today, so today's check-in is not done yet.
    public func isFromYesterday(now: Date, calendar: Calendar = .current) -> Bool {
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: now) else { return false }
        return calendar.isDate(generatedAt, inSameDayAs: yesterday)
    }

    /// H15: an iPhone widget in the morning with yesterday's snapshot goes up the Smart Stack and its tap opens the
    /// check-in. Only on the iPhone: opening the iPhone app refreshes the snapshot, opening the watch app does not.
    public func awaitsTodaysCheckIn(now: Date, calendar: Calendar = .current, onPhone: Bool) -> Bool {
        onPhone && isFromYesterday(now: now, calendar: calendar)
            && Self.morningHours.contains(calendar.component(.hour, from: now))
    }

    /// Whether a widget tap opens the check-in rather than Today: on the iPhone only (the watch app has no check-in),
    /// when today's check-in is missing in a fresh snapshot or it is the morning after yesterday's snapshot (H15).
    /// No snapshot: Today.
    public static func widgetOpensCheckIn(_ snapshot: ReadinessSnapshot?, now: Date, calendar: Calendar = .current,
                                          onPhone: Bool) -> Bool {
        guard let snapshot else { return false }
        if snapshot.isStale(now: now, calendar: calendar) {
            return snapshot.awaitsTodaysCheckIn(now: now, calendar: calendar, onPhone: onPhone)
        }
        return onPhone && !snapshot.checkInDone
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) -> ReadinessSnapshot? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(ReadinessSnapshot.self, from: data)
    }

    /// For widget previews and the placeholder while the system loads the timeline.
    public static func sample(now: Date = Date()) -> ReadinessSnapshot {
        ReadinessSnapshot(
            generatedAt: now, level: .orange,
            signs: [Sign(id: "wellness", status: .normal), Sign(id: "sleep", status: .deviation),
                    Sign(id: "restingHR", status: .normal), Sign(id: "hrv", status: .insufficientData)],
            adviceType: TrainingType.light.rawValue,
            nextMatch: NextMatch(date: now.addingTimeInterval(2 * 86_400), hasKickoffTime: true, opponent: "FK Dubina", isHome: true),
            loadThisWeek: 1210, loadUsual: 1350, checkInDone: true, score: 53,
            points: [Points(id: "sleep", points: -35), Points(id: "wellness", points: 2), Points(id: "restingHR", points: 1)])
    }
}

extension ReadinessSnapshot {
    /// How full the match widget's ring is: it fills over the last week before the match.
    public static func countdownShare(days: Int) -> Double {
        days <= 0 ? 1 : max(0.04, Double(7 - min(days, 7)) / 7)
    }
}
