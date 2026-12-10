import Foundation

/// A match the watch should know about, sent with the watch settings.
public struct WatchMatch: Codable, Sendable, Hashable {
    public var kickoff: Date
    /// "vs FK Dubina" in the phone's language, when known. Still sent for watch apps older than `opponent`.
    public var label: String?
    /// With these the watch words the match itself (`title`), in its own language. Optional: older phones do not
    /// send them.
    public var opponent: String?
    public var isHome: Bool?

    public init(kickoff: Date, label: String?, opponent: String? = nil, isHome: Bool? = nil) {
        self.kickoff = kickoff
        self.label = label
        self.opponent = opponent
        self.isHome = isHome
    }

    public init(_ fixture: Fixture) {
        self.init(kickoff: fixture.kickoff, label: fixture.label, opponent: fixture.opponent, isHome: fixture.isHome)
    }

    /// "vs FK Dubina" in `language`; from an older phone, its own `label`.
    public func title(_ language: AppLanguage = .current) -> String? {
        guard let opponent, !opponent.isEmpty else { return label }
        return Fixture.label(opponent: opponent, isHome: isHome, language: language)
    }
}

/// A local notification on the watch that offers to start recording at training or match time.
/// watchOS lets a third-party app start a workout only after the player taps, so this is a prompt,
/// not an automatic start.
public struct TrainingPrompt: Sendable, Hashable, Identifiable {
    public var id: String
    public var fireDate: Date
    public var kind: SessionKind
    public var title: String
    public var body: String
}

public enum TrainingPrompts {
    /// How long before kick-off the match prompt comes.
    public static let matchLead: TimeInterval = 20 * 60
    /// watchOS keeps at most 64 pending notifications per app; stay well below.
    public static let maxPending = 20
    public static let idPrefix = "prompt-"
    /// Prompts this soon after a session starts would only interrupt it.
    public static let quietAfterStart: TimeInterval = 3 * 3600

    /// The pending prompts to withdraw when a session starts: ours, due within `quietAfterStart`.
    public static func idsToWithdraw(pending: [(id: String, fireDate: Date?)], sessionStart: Date) -> [String] {
        let limit = sessionStart.addingTimeInterval(quietAfterStart)
        return pending.compactMap { request in
            guard request.id.hasPrefix(idPrefix), let date = request.fireDate, date <= limit else { return nil }
            return request.id
        }
    }

    /// Prompts for team trainings with a start time and matches with a kick-off time within `horizonDays`.
    /// A day with a match gets only the match prompt; a team training in `teamPause` (a break plan pauses the team,
    /// `WatchSettings.teamPause`) gets none. `matchDays`: days with a match that has no kick-off time, which also get no
    /// team training prompt.
    public static func plan(now: Date, sessions: [TeamSession], matches: [WatchMatch], teamPause: DateInterval? = nil,
                            matchDays untimedMatchDays: [Date] = [], calendar: Calendar, horizonDays: Int = 7, language: AppLanguage = .current) -> [TrainingPrompt] {
        let s = L10n.schedule(language)
        let today = calendar.startOfDay(for: now)
        guard let end = calendar.date(byAdding: .day, value: horizonDays, to: today) else { return [] }
        let schedule = WeeklySchedule(sessions: sessions)
        var prompts: [TrainingPrompt] = []
        let matchDays = Set((matches.map(\.kickoff) + untimedMatchDays).map { calendar.startOfDay(for: $0) })

        for match in matches where match.kickoff < end {
            let fire = match.kickoff.addingTimeInterval(-matchLead)
            guard fire > now else { continue }
            prompts.append(TrainingPrompt(id: idPrefix + "match-\(Int(match.kickoff.timeIntervalSince1970))", fireDate: fire,
                                          kind: .match, title: s.promptMatchTitle(match.title(language)), body: s.promptMatchBody))
        }
        for offset in 0..<horizonDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today), !matchDays.contains(day) else { continue }
            for session in schedule.sessions(on: day, calendar: calendar) {
                guard let start = schedule.start(of: session, on: day, calendar: calendar), start > now,
                      !(teamPause.map { start >= $0.start && start < $0.end } ?? false) else { continue }
                prompts.append(TrainingPrompt(id: idPrefix + "training-\(Int(start.timeIntervalSince1970))", fireDate: start,
                                              kind: .training, title: session.name ?? s.promptTrainingTitle,
                                              body: s.promptTrainingBody))
            }
        }
        return Array(prompts.sorted { $0.fireDate < $1.fireDate }.prefix(maxPending))
    }
}
