import Foundation

/// What the iPhone's "My week" and "Last session" widgets show, handed to the widget extension through the App Group; it
/// never goes to the watch. Finished texts travel in the phone's language: the extension runs on the same phone.
public struct PlayerWidgetData: Codable, Sendable, Equatable {
    /// Written only by the app's own version of itself: an unknown mark reads as another activity.
    public enum Mark: String, Codable, Sendable {
        case match, team, strength, upperBody, run, intervals, mobility, swimming, cycling, other

        var kind: WeekDayMark.Kind {
            switch self {
            case .match: .match
            case .team, .other: .training
            case .strength: .extra(.gymStrength)
            case .upperBody: .extra(.gymUpperCore)
            case .run: .extra(.easyRun)
            case .intervals: .extra(.intervals)
            case .mobility: .extra(.mobility)
            case .swimming: .extra(.swimming)
            case .cycling: .extra(.cycling)
            }
        }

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
        /// The shortest and longest of the earlier sessions that median comes from; `nil` with it.
        public var usualLow: Double?
        public var usualHigh: Double?

        public init(id: UUID, kind: SessionKind, date: Date, opponent: String? = nil, seconds: Double, meters: Double? = nil,
                    topSpeed: Double? = nil, sprints: Int? = nil, distanceOfUsual: Int? = nil, usualLow: Double? = nil,
                    usualHigh: Double? = nil) {
            self.id = id
            self.kind = kind
            self.date = date
            self.opponent = opponent
            self.seconds = seconds
            self.meters = meters
            self.topSpeed = topSpeed
            self.sprints = sprints
            self.distanceOfUsual = distanceOfUsual
            self.usualLow = usualLow
            self.usualHigh = usualHigh
        }

        /// Where the usual range and this distance sit on a bar, each from 0 to 1.
        public var usualBar: UsualBar? {
            guard let meters, let usualLow, let usualHigh else { return nil }
            let from = min(usualLow, meters) * 0.85, to = max(usualHigh, meters) * 1.15
            guard to > from else { return nil }
            func at(_ value: Double) -> Double { (value - from) / (to - from) }
            return UsualBar(low: at(usualLow), high: at(usualHigh), value: at(meters))
        }
    }

    public struct UsualBar: Sendable, Equatable {
        public var low: Double
        public var high: Double
        public var value: Double
    }

    public static let storageKey = "playerWidgets"
    /// Design choices: the usual distance is the median of up to 8 earlier sessions of the kind in 90 days, from 3 up.
    static let usualSessions = 3...8
    static let usualDays = 90

    public var days: [Day]
    public var last: Last?
    /// `nil` in data an earlier version of the app wrote.
    public var progress: WeekProgress?
    /// The widgets My week and Last session belong to Plus and this player has none.
    public var locked: Bool?

    public init(days: [Day], last: Last?, progress: WeekProgress? = nil) {
        self.days = days
        self.last = last
        self.progress = progress
    }

    public init(week: [PlannedDay], summaries: [SessionSummary], progress: WeekProgress? = nil, language: AppLanguage = .current) {
        self.init(days: week.map { Self.day($0, language: language) }, last: Self.last(summaries), progress: progress)
    }

    /// The week containing `now` as the widget can know it without the app: a day planned before today may or may not
    /// have happened, so it stays empty, and a new week has the plan's marks but no goals.
    public func week(now: Date, calendar: Calendar = Trends.weekCalendar()) -> WeekProgress {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return WeekProgress(days: [], goals: []) }
        let today = calendar.startOfDay(for: now)
        if let progress, let first = progress.days.first, calendar.isDate(first.day, inSameDayAs: week.start) {
            let marks = progress.days.map { $0.isPlanned && $0.day < today ? WeekDayMark(day: $0.day, kind: .ahead) : $0 }
            return WeekProgress(days: marks, goals: progress.goals)
        }
        let marks = (0..<7).compactMap { offset -> WeekDayMark? in
            guard let date = calendar.date(byAdding: .day, value: offset, to: week.start) else { return nil }
            let item = date < today ? nil : days.first { calendar.isDate($0.date, inSameDayAs: date) }?.items.first
            guard let item else { return WeekDayMark(day: date, kind: .ahead) }
            return WeekDayMark(day: date, kind: item.mark.kind, isPlanned: true)
        }
        return WeekProgress(days: marks, goals: [])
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
        let usual = measured ? ofUsual(newest, among: sessions.dropFirst()) : nil
        return Last(id: newest.id, kind: newest.kind, date: newest.startDate, opponent: newest.opponent,
                    seconds: newest.activeSeconds, meters: measured ? newest.meters : nil,
                    topSpeed: measured && newest.robustTopSpeed > 0 ? newest.robustTopSpeed : nil,
                    sprints: measured ? newest.sprints : nil,
                    distanceOfUsual: usual?.percent, usualLow: usual?.low, usualHigh: usual?.high)
    }

    /// A session the GPS covered only in part has too short a distance to compare.
    private static func isWhole(_ s: SessionSummary) -> Bool {
        s.meters > 0 && (s.gpsShare ?? 1) >= SeasonCalculator.minimumGPSShare
    }

    private static func ofUsual(_ session: SessionSummary, among earlier: ArraySlice<SessionSummary>)
        -> (percent: Int, low: Double, high: Double)? {
        guard isWhole(session) else { return nil }
        let since = session.startDate.addingTimeInterval(-Double(usualDays) * 86_400)
        let distances = earlier.filter { $0.kind == session.kind && isWhole($0) && $0.startDate >= since }
            .prefix(usualSessions.upperBound).map(\.meters)
        guard distances.count >= usualSessions.lowerBound, let usual = Stats.median(distances), usual > 0,
              let low = distances.min(), let high = distances.max() else { return nil }
        return (Int((session.meters / usual * 100).rounded()), low, high)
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
                       meters: 9_420, topSpeed: 8.1, sprints: 14, distanceOfUsual: 106, usualLow: 8_100, usualHigh: 9_900),
            progress: sampleProgress(now: today, calendar: calendar))
    }

    private static func sampleProgress(now: Date, calendar: Calendar) -> WeekProgress? {
        var monday = calendar
        monday.firstWeekday = 2
        guard let start = monday.dateInterval(of: .weekOfYear, for: now)?.start else { return nil }
        let kinds: [WeekDayMark.Kind] = [.training, .extra(.gymStrength), .training, .extra(.mobility), .match, .ahead, .extra(.easyRun)]
        let days = kinds.enumerated().map { offset, kind in
            let day = calendar.date(byAdding: .day, value: offset, to: start) ?? start
            return WeekDayMark(day: day, kind: kind, isPlanned: kind != .ahead && day >= now)
        }
        return WeekProgress(days: days, goals: [WeekGoal(slot: .strength, done: 1, planned: 2),
                                                WeekGoal(slot: .conditioning, done: 0, planned: 1),
                                                WeekGoal(slot: .mobility, done: 1, planned: 2)])
    }
}
