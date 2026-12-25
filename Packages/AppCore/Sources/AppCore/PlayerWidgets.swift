import Foundation

/// What the iPhone's "My week" and "Last session" widgets show, handed to the widget extension through the App Group; it
/// never goes to the watch. Finished texts travel in the phone's language: the extension runs on the same phone.
public struct PlayerWidgetData: Codable, Sendable, Equatable {
    /// Written only by the app's own version of itself: an unknown mark reads as another activity.
    public enum Mark: String, Codable, Sendable {
        case match, team, strength, upperBody, run, intervals, mobility, swimming, cycling, other

        public init(from decoder: Decoder) throws {
            self = Mark(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .other
        }

        init(_ kind: ActivityKind) {
            self = switch kind {
            case .gymStrength: .strength
            case .gymUpperCore: .upperBody
            case .easyRun: .run
            case .intervals: .intervals
            case .mobility: .mobility
            case .swimming: .swimming
            case .cycling: .cycling
            }
        }
    }

    public struct Item: Codable, Sendable, Equatable {
        public var mark: Mark
        public var title: String

        public init(mark: Mark, title: String) {
            self.mark = mark
            self.title = title
        }
    }

    public struct Day: Codable, Sendable, Equatable {
        public var date: Date
        /// The day's match first, then team trainings, then extras; empty on a free day.
        public var items: [Item]

        public init(date: Date, items: [Item]) {
            self.date = date
            self.items = items
        }
    }

    public struct Last: Codable, Sendable, Equatable {
        public var id: UUID
        public var kind: SessionKind
        public var date: Date
        public var opponent: String?
        public var seconds: Double
        /// `nil` for a session without GPS (added by hand).
        public var meters: Double?
        /// m/s, held for 2 s, as every record in the app.
        public var topSpeed: Double?
        public var sprints: Int?
        /// The distance against the player's median of the same kind, in percent (100 = as usual); `nil` while there are too few.
        public var distanceOfUsual: Int?

        public init(id: UUID, kind: SessionKind, date: Date, opponent: String? = nil, seconds: Double, meters: Double? = nil,
                    topSpeed: Double? = nil, sprints: Int? = nil, distanceOfUsual: Int? = nil) {
            self.id = id
            self.kind = kind
            self.date = date
            self.opponent = opponent
            self.seconds = seconds
            self.meters = meters
            self.topSpeed = topSpeed
            self.sprints = sprints
            self.distanceOfUsual = distanceOfUsual
        }
    }

    public static let storageKey = "playerWidgets"
    /// Design choices: the usual distance is the median of up to 8 earlier sessions of the kind in 90 days, from 3 up.
    static let usualSessions = 3...8
    static let usualDays = 90

    public var days: [Day]
    public var last: Last?

    public init(days: [Day], last: Last?) {
        self.days = days
        self.last = last
    }

    public init(week: [PlannedDay], summaries: [SessionSummary], language: AppLanguage = .current) {
        self.init(days: week.map { Self.day($0, language: language) }, last: Self.last(summaries))
    }

    static func day(_ planned: PlannedDay, language: AppLanguage) -> Day {
        var items: [Item] = []
        if planned.isMatchDay {
            items.append(Item(mark: .match, title: planned.matchLabel ?? SessionKind.match.title(in: language)))
        }
        items += planned.teamSessions.map {
            Item(mark: .team, title: $0.name ?? L10n.schedule(language).teamTraining($0.timeText(in: language)))
        }
        items += planned.suggestions.map {
            Item(mark: Mark($0.kind), title: $0.workout?.title(in: language) ?? $0.kind.title(in: language))
        }
        return Day(date: planned.day, items: items)
    }

    /// The newest match or training; a guided fitness test is neither.
    static func last(_ summaries: [SessionSummary]) -> Last? {
        let sessions = summaries.filter { $0.fitnessTest == nil }.sorted { $0.startDate > $1.startDate }
        guard let newest = sessions.first else { return nil }
        let measured = newest.meters > 0
        return Last(id: newest.id, kind: newest.kind, date: newest.startDate, opponent: newest.opponent,
                    seconds: newest.activeSeconds, meters: measured ? newest.meters : nil,
                    topSpeed: measured && newest.robustTopSpeed > 0 ? newest.robustTopSpeed : nil,
                    sprints: measured ? newest.sprints : nil,
                    distanceOfUsual: measured ? ofUsual(newest, among: sessions.dropFirst()) : nil)
    }

    /// A session the GPS covered only in part has too short a distance to compare.
    private static func isWhole(_ s: SessionSummary) -> Bool {
        s.meters > 0 && (s.gpsShare ?? 1) >= SeasonCalculator.minimumGPSShare
    }

    private static func ofUsual(_ session: SessionSummary, among earlier: ArraySlice<SessionSummary>) -> Int? {
        guard isWhole(session) else { return nil }
        let since = session.startDate.addingTimeInterval(-Double(usualDays) * 86_400)
        let distances = earlier.filter { $0.kind == session.kind && isWhole($0) && $0.startDate >= since }
            .prefix(usualSessions.upperBound).map(\.meters)
        guard distances.count >= usualSessions.lowerBound, let usual = Stats.median(distances), usual > 0 else { return nil }
        return Int((session.meters / usual * 100).rounded())
    }

    /// The days from `now` on: the plan was written on an earlier day when the app has not run since.
    public func upcoming(now: Date, calendar: Calendar = .current) -> [Day] {
        let today = calendar.startOfDay(for: now)
        return days.filter { calendar.startOfDay(for: $0.date) >= today }
    }

    /// The next day with something on it, today included.
    public func nextBusyDay(now: Date, calendar: Calendar = .current) -> Day? {
        upcoming(now: now, calendar: calendar).first { !$0.items.isEmpty }
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    public static func decode(_ data: Data) -> PlayerWidgetData? {
        try? JSONDecoder().decode(PlayerWidgetData.self, from: data)
    }

    /// For the widget gallery and the placeholder.
    public static func sample(now: Date = Date(), calendar: Calendar = .current, language: AppLanguage = .current) -> PlayerWidgetData {
        let today = calendar.startOfDay(for: now)
        let team = Item(mark: .team, title: L10n.schedule(language).teamTraining("18:00"))
        let plan: [[Item]] = [
            [team], [Item(mark: .strength, title: ActivityKind.gymStrength.title(in: language))], [team], [],
            [Item(mark: .match, title: WidgetStrings.strings(language).versus("FK Dubina"))], [],
            [Item(mark: .mobility, title: ActivityKind.mobility.title(in: language))],
        ]
        return PlayerWidgetData(
            days: plan.enumerated().map { Day(date: calendar.date(byAdding: .day, value: $0.offset, to: today) ?? today, items: $0.element) },
            last: Last(id: UUID(), kind: .match, date: now.addingTimeInterval(-3 * 86_400), opponent: "SK Lipová", seconds: 84 * 60,
                       meters: 9_420, topSpeed: 8.1, sprints: 14, distanceOfUsual: 106))
    }
}
