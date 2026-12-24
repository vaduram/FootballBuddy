import Foundation

// The off-season plan (docs/research/LEVEL_AND_OFFSEASON.md parts 2–3, phase F2): the questionnaire's answers,
// the phases from the end of the season to the first team training (rest → blocks of three rising weeks and a
// lighter one → a bridge to pre-season), each week laid out from the library by goal and days, and the gate that
// repeats a week that went badly. Phase lengths, block steps, the bridge volume and the 70 % / 50 % lines are app
// defaults that no study tested (§3.2 and "Co není ověřené").

/// Question 2: rest and keep fit, or work on yourself.
public enum BreakGoal: String, Codable, Sendable, CaseIterable, Identifiable {
    case maintain, improve

    public var id: String { rawValue }
}

/// Question 3: one goal or more (decision 4.5 #7 was one; Martin asked for several, 22 Dec 2026). The body goal is
/// withdrawn (decision C17); a plan saved with it loads as strength.
public enum BreakFocus: String, Codable, Sendable, CaseIterable, Identifiable {
    case endurance, speed, strength

    public var id: String { rawValue }

    /// The order the goals come in: the aerobic and strength base first, speed last, nearest the team's start
    /// (Issurin 2010: accumulation, then transmutation, then realization).
    public var sequence: Int {
        switch self {
        case .endurance: 0
        case .strength: 1
        case .speed: 2
        }
    }
}

/// Question 3b, with two goals or more: every week holds each goal, or the goals follow each other.
public enum BreakMix: String, Codable, Sendable, CaseIterable, Identifiable {
    case week, blocks

    public var id: String { rawValue }
}

/// Question 6: where the player can train; it filters the library by equipment.
public enum BreakPlace: String, Codable, Sendable, CaseIterable, Identifiable {
    case gym, pitch, hill, pool, bike, home, ballWall, partner

    public var id: String { rawValue }

    var equipment: Set<WorkoutEquipment> {
        switch self {
        case .gym: [.gym, .bench]
        case .hill: [.hillOrSled]
        case .pool: [.pool]
        case .bike: [.bike]
        case .partner: [.partnerOrAnchor]
        case .pitch, .home, .ballWall: []
        }
    }

    /// The places the player's chosen extra activities point to (the question's default).
    public static func defaults(for activities: Set<ActivityKind>) -> Set<BreakPlace> {
        var places: Set<BreakPlace> = [.pitch, .home]
        if activities.contains(.gymStrength) || activities.contains(.gymUpperCore) { places.insert(.gym) }
        if activities.contains(.swimming) { places.insert(.pool) }
        if activities.contains(.cycling) { places.insert(.bike) }
        return places
    }
}

/// Question 7: another sport in the break.
public enum BreakSport: String, Codable, Sendable, CaseIterable, Identifiable {
    case futsal, hockey, skiing, crossCountrySkiing, squash, other

    public var id: String { rawValue }

    /// A hard day (PLANNING.md B2; decision 4.5 #10 for indoor football): the plan drops one of its own hard
    /// sessions for each. The others replace an easy session (app default).
    public var isHard: Bool {
        switch self {
        case .futsal, .hockey, .squash: true
        case .skiing, .crossCountrySkiing, .other: false
        }
    }
}

/// The optional test: offered, never required (decision 4.5 #9).
public enum BreakTest: String, Codable, Sendable, CaseIterable, Identifiable {
    /// The submaximal run, heart rate at fixed speeds (HRex).
    case submax
    case ift
    /// Camera jump and sprint.
    case camera
    case noTest

    public var id: String { rawValue }
}

/// The questionnaire's answers (§3.1). Every question can be skipped; skipped ones keep these defaults.
public struct BreakPlanSetup: Codable, Sendable, Hashable {
    public var lastMatch: Date?
    /// The first team training: the plan ends the week before it (L5).
    public var teamStart: Date?
    public var firstMatch: Date?
    public var goal: BreakGoal = .maintain
    public var focus: BreakFocus?
    /// Further goals, in the order picked.
    public var moreFocus: [BreakFocus] = []
    public var mix: BreakMix = .week
    public var weakerFoot = false
    public var daysPerWeek = 3
    /// `Calendar` weekdays (1 = Sunday); empty lets the app spread the days.
    public var weekdays: [Int] = []
    public var minutes = 30
    public var places: Set<BreakPlace> = [.pitch, .home]
    public var sport: BreakSport?
    public var sportPerWeek = 1
    /// Start days of the weeks the player is away.
    public var awayWeeks: [Date] = []
    public var test: BreakTest = .submax

    public static let days = 2...5
    public static let minuteChoices = [20, 30, 45, 60]
    public static let sportsPerWeek = 1...3

    public init() {}

    /// Unknown or broken answers fall back to the defaults instead of dropping the plan.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = BreakPlanSetup()
        lastMatch = try? c.decodeIfPresent(Date.self, forKey: .lastMatch)
        teamStart = try? c.decodeIfPresent(Date.self, forKey: .teamStart)
        firstMatch = try? c.decodeIfPresent(Date.self, forKey: .firstMatch)
        goal = (try? c.decodeIfPresent(BreakGoal.self, forKey: .goal)) ?? d.goal
        let storedFocus = try? c.decodeIfPresent(String.self, forKey: .focus)
        focus = storedFocus.flatMap { $0 == "body" ? BreakFocus.strength : BreakFocus(rawValue: $0) }
        moreFocus = ((try? c.decodeIfPresent([String].self, forKey: .moreFocus)) ?? nil)?.compactMap(BreakFocus.init(rawValue:)) ?? []
        mix = (try? c.decodeIfPresent(BreakMix.self, forKey: .mix)) ?? d.mix
        weakerFoot = (try? c.decodeIfPresent(Bool.self, forKey: .weakerFoot)) ?? d.weakerFoot
        daysPerWeek = (try? c.decodeIfPresent(Int.self, forKey: .daysPerWeek)) ?? d.daysPerWeek
        weekdays = (try? c.decodeIfPresent([Int].self, forKey: .weekdays)) ?? d.weekdays
        minutes = (try? c.decodeIfPresent(Int.self, forKey: .minutes)) ?? d.minutes
        places = Set(((try? c.decodeIfPresent([String].self, forKey: .places)) ?? nil)?.compactMap(BreakPlace.init(rawValue:))
            ?? Array(d.places))
        sport = try? c.decodeIfPresent(BreakSport.self, forKey: .sport)
        sportPerWeek = (try? c.decodeIfPresent(Int.self, forKey: .sportPerWeek)) ?? d.sportPerWeek
        awayWeeks = (try? c.decodeIfPresent([Date].self, forKey: .awayWeeks)) ?? d.awayWeeks
        test = (try? c.decodeIfPresent(BreakTest.self, forKey: .test)) ?? d.test
    }

    /// The main goal that counts: none while maintaining.
    public var effectiveFocus: BreakFocus? { goal == .improve ? focus : nil }

    /// Every goal that counts, each once, in their order (`BreakFocus.sequence`): none while maintaining.
    public var effectiveFocuses: [BreakFocus] {
        guard goal == .improve, let focus else { return [] }
        return Array(Set([focus] + moreFocus)).sorted { $0.sequence < $1.sequence }
    }

    /// A tap on a goal: adds it or takes it away, keeping one.
    public mutating func toggleFocus(_ tapped: BreakFocus) {
        let current = focus.map { main in [main] + moreFocus.filter { other in other != main } } ?? []
        if current.contains(tapped) {
            let rest = current.filter { $0 != tapped }
            guard let first = rest.first else { return }
            focus = first
            moreFocus = Array(rest.dropFirst())
        } else if current.isEmpty {
            focus = tapped
        } else {
            moreFocus = Array(current.dropFirst()) + [tapped]
        }
    }

    /// The dates at local noon, so a trip a few time zones west or east keeps them on the same day and week.
    func atNoon(_ calendar: Calendar) -> BreakPlanSetup {
        var copy = self
        copy.lastMatch = lastMatch.map { BreakPlanner.noon($0, calendar) }
        copy.teamStart = teamStart.map { BreakPlanner.noon($0, calendar) }
        copy.firstMatch = firstMatch.map { BreakPlanner.noon($0, calendar) }
        copy.awayWeeks = awayWeeks.map { BreakPlanner.noon($0, calendar) }
        return copy
    }

    /// A new break's answers that keep only this one's preferences: goal, days, minutes, places and test. The dates, the
    /// weeks away and the other sport belong to one break.
    func preferences() -> BreakPlanSetup {
        var fresh = BreakPlanSetup()
        fresh.goal = goal
        fresh.focus = focus
        fresh.moreFocus = moreFocus
        fresh.mix = mix
        fresh.weakerFoot = weakerFoot
        fresh.daysPerWeek = daysPerWeek
        fresh.weekdays = weekdays
        fresh.minutes = minutes
        fresh.places = places
        fresh.test = test
        return fresh
    }
}

/// A part of the break (§3.2).
public enum BreakPhase: String, Sendable, Hashable, CaseIterable {
    /// One week when the break is at most four weeks (the research's summer example), otherwise two: mobility and
    /// free movement only.
    case rest
    /// Weeks 1–3 of a block, rising when the previous week went well.
    case block
    /// The block's fourth week: volume −30 to −40 %, intensity kept.
    case deload
    /// Weeks too few for another block: the same week without rising.
    case maintain
    /// The last one or two weeks: football movement, volume toward 0.6 × B.
    case bridge
    /// A week the player said they are away.
    case away

    public var focus: PlanFocus {
        switch self {
        case .rest: .recharge
        case .block: .block
        case .deload: .deload
        case .maintain: .keepFit
        case .bridge: .bridge
        case .away: .away
        }
    }
}

public struct BreakPhaseWeek: Sendable, Hashable {
    public var phase: BreakPhase
    /// 1–4 inside a block (4 is the lighter week).
    public var blockWeek: Int?
    /// 1-based week of the bridge and the bridge's length.
    public var bridgeWeek: Int?
    public var bridgeWeeks: Int?
    /// 1-based week among the block, lighter and keep-fit weeks, and their count; `nil` in an open-ended plan.
    public var middleWeek: Int?
    public var middleWeeks: Int?
}

/// What a session in the off-season week trains (§3.2 table): H, E, S, P, U, B and mobility.
public enum BreakSlot: String, Sendable, Hashable, CaseIterable {
    case intense, easy, strength, speed, upperCore, ball, mobility

    /// Counts toward "no three hard days in a row" (PLANNING.md R3).
    var isHard: Bool { self == .intense || self == .strength || self == .speed }
}

public struct BreakSession: Sendable, Hashable {
    public var slot: BreakSlot
    /// The library card; `nil` for the weaker-foot ball work, which has none.
    public var workout: WorkoutID?
    /// Before the week's minutes scale.
    public var minutes: Int
    /// The day is over and nothing matching was logged (`BreakMissed`); the session was moved on or dropped.
    public var missed = false
    /// A missed session moved here from this `Calendar` weekday.
    public var movedFrom: Int?
    /// Left out of the week: no room that the rules allow was left for it.
    public var dropped = false

    /// Still to do: not left out of the week and not a missed one that moved on.
    public var isOpenPlan: Bool { !dropped && !missed }
}

public struct BreakDay: Sendable, Hashable {
    /// `Calendar` weekday, 1 = Sunday.
    public var weekday: Int
    public var sessions: [BreakSession]
}

/// The plan week after the current one, for the days of the seven-day week plan that fall into it.
public struct BreakWeekLayout: Sendable, Hashable {
    public var days: [BreakDay]
    public var minutesScale: Double
    /// The break ended: those days are the team's again.
    public var breakOver: Bool
}

/// One week of the break as planned from the calendar (the preview and the plan screen's timeline).
public struct BreakWeekPlan: Sendable, Hashable, Identifiable {
    public var index: Int
    public var start: Date
    public var phase: BreakPhaseWeek
    public var days: [BreakDay]
    public var test: BreakTest?
    /// The week's minutes scale on the calendar's steps (block weeks 0.8, 0.9, 1.0; the lighter week 0.65).
    public var scale: Double

    public var id: Int { index }

    /// A session's minutes in this week, rounded to 5 and never under 10.
    public func minutes(_ session: BreakSession) -> Int {
        guard scale != 1, session.slot != .ball else { return session.minutes }
        return max(10, Int((Double(session.minutes) * scale / 5).rounded()) * 5)
    }
}

public enum BreakPlanner {
    /// §3.2: volume of block weeks 1–3, the lighter fourth week (−35 %, inside −30 to −40 %; WORKOUTS.md §3.6,
    /// Bosquet 2007), rest weeks and the weeks after the last block. App defaults.
    static let blockScales = [0.8, 0.9, 1.0]
    static let deloadScale = 0.65
    static let restScale = 0.8
    static let blockLength = 4
    /// The bridge's last week aims at 0.5–0.6 × B, the week before at 0.4–0.5 × B: pre-season week 1 starts at 0.6 × B (R8).
    static let bridgeShares = [0.5, 0.6]
    /// Two judged weeks in a row under half done: offer fewer days, shorter sessions or keeping fit (§3.2).
    public static let weakShare = 0.5
    public static let weakWeeks = 2
    /// Tests at most once every two weeks (§3.2).
    static let testGapWeeks = 2
    static let ballMinutes = 15

    // MARK: Plan

    /// The plan from the answers: it starts this week, or the week after the last match if that is later, and ends the
    /// week before the first team training; without one, five weeks before the first match (§3.1 question 1); without
    /// either it is open-ended. The next fixture stands in for a first match the player left out only when it can be one
    /// (`firstMatch(from:after:today:)`). Its dates and start are kept at local noon.
    public static func plan(_ setup: BreakPlanSetup, today: Date, nextMatch: Date? = nil,
                            calendar: Calendar = Trends.weekCalendar()) -> TrainingPlan {
        plan(setup, today: today, from: nil, nextMatch: nextMatch, calendar: calendar)
    }

    /// `from`: an earlier day the plan may start on (a running break's start); the next fixture is still judged from today.
    static func plan(_ setup: BreakPlanSetup, today: Date, from: Date?, nextMatch: Date?, calendar: Calendar) -> TrainingPlan {
        var setup = setup.atNoon(calendar)
        if setup.firstMatch == nil {
            setup.firstMatch = firstMatch(from: nextMatch, after: setup.lastMatch, today: today, calendar: calendar)
        }
        let thisWeek = TrainingPlanner.weekStart(from ?? today, calendar)
        let afterSeason = setup.lastMatch.flatMap { calendar.date(byAdding: .day, value: 7, to: TrainingPlanner.weekStart($0, calendar)) }
        let start = max(thisWeek, afterSeason ?? thisWeek)
        let weeks = end(setup, calendar: calendar).map { max(1, TrainingPlanner.weeksBetween(start, TrainingPlanner.weekStart($0, calendar), calendar)) }
        var plan = TrainingPlan(kind: .seasonBreak, start: noon(start, calendar), weeks: weeks, breakSetup: setup)
        plan.created = noon(today, calendar)
        return plan
    }

    /// The next fixture as the new season's first match: only when it is still to come and clearly after a break, at least
    /// three weeks (`TrainingPlanner.breakDays`) after the last match, or after today when the last match is unknown. The
    /// season's own next fixture, a match a few days on or an old manual match date never ends the break.
    public static func firstMatch(from nextMatch: Date?, after lastMatch: Date?, today: Date,
                                  calendar: Calendar = Trends.weekCalendar()) -> Date? {
        guard let nextMatch else { return nil }
        let day = calendar.startOfDay(for: nextMatch)
        let now = calendar.startOfDay(for: today)
        let gapFrom = lastMatch.map { calendar.startOfDay(for: $0) } ?? now
        guard day > now, TrainingPlanner.days(gapFrom, day, calendar) >= TrainingPlanner.breakDays else { return nil }
        return noon(nextMatch, calendar)
    }

    /// The first day the team can be back: from tomorrow, and not in the week of the last match, where the break has yet to start.
    public static func earliestReturn(after lastMatch: Date?, today: Date, calendar: Calendar = Trends.weekCalendar()) -> Date {
        let now = calendar.startOfDay(for: today)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        let afterSeason = lastMatch.flatMap { calendar.date(byAdding: .day, value: 7, to: TrainingPlanner.weekStart($0, calendar)) }
        return noon(max(tomorrow, afterSeason ?? tomorrow), calendar)
    }

    /// Where the questionnaire's date of the first team training starts: the shortest break after the last match or today.
    public static func suggestedTeamStart(_ setup: BreakPlanSetup, today: Date, calendar: Calendar = Trends.weekCalendar()) -> Date {
        let from = max(setup.lastMatch ?? today, today)
        let suggested = calendar.date(byAdding: .day, value: TrainingPlanner.breakDays, to: from) ?? from
        return max(noon(suggested, calendar), earliestReturn(after: setup.lastMatch, today: today, calendar: calendar))
    }

    /// And of the first match: five weeks after the first team training.
    public static func suggestedFirstMatch(_ setup: BreakPlanSetup, today: Date, calendar: Calendar = Trends.weekCalendar()) -> Date {
        let from = setup.teamStart ?? suggestedTeamStart(setup, today: today, calendar: calendar)
        return noon(calendar.date(byAdding: .day, value: TrainingPlanner.preseasonLeadDays, to: from) ?? from, calendar)
    }

    /// The first team training, or five weeks before the first match.
    public static func end(_ setup: BreakPlanSetup, calendar: Calendar = Trends.weekCalendar()) -> Date? {
        setup.teamStart ?? setup.firstMatch.flatMap { calendar.date(byAdding: .day, value: -TrainingPlanner.preseasonLeadDays, to: $0) }
    }

    /// How a plan's break ends, for the line above its weeks.
    public enum End: Sendable, Hashable {
        case teamStart(Date)
        /// Five weeks before the first match.
        case beforeFirstMatch(Date)
        case openEnded
    }

    /// The end of the plan as built (its setup has the first match the plan used).
    public static func end(of plan: TrainingPlan, calendar: Calendar = Trends.weekCalendar()) -> End {
        guard plan.weeks != nil, let setup = plan.breakSetup, let date = end(setup, calendar: calendar) else { return .openEnded }
        return setup.teamStart != nil ? .teamStart(date) : .beforeFirstMatch(date)
    }

    /// The stored break while it runs or has yet to start; `nil` for a finished break or another plan.
    public static func running(_ plan: TrainingPlan?, today: Date, calendar: Calendar = Trends.weekCalendar()) -> TrainingPlan? {
        guard let plan, plan.kind == .seasonBreak, plan.breakSetup != nil else { return nil }
        let index = TrainingPlanner.weeksBetween(plan.startWeek(calendar), TrainingPlanner.weekStart(today, calendar),
                                                 calendar)
        return plan.weeks.map { index < $0 } ?? true ? plan : nil
    }

    /// The questionnaire's first answers. A break that runs or has yet to start keeps its own. Otherwise the dates start
    /// fresh from the season (the last match played, the next fixture when it can be the first match) and only the
    /// preferences of an earlier break come over; without one the places follow the player's extras.
    public static func draft(current: TrainingPlan?, today: Date, lastMatch: Date?, nextMatch: Date?, places: Set<BreakPlace>,
                             calendar: Calendar = Trends.weekCalendar()) -> BreakPlanSetup {
        if let setup = running(current, today: today, calendar: calendar)?.breakSetup { return setup }
        var setup = current?.breakSetup?.preferences() ?? BreakPlanSetup()
        if current?.breakSetup == nil { setup.places = places }
        setup.lastMatch = lastMatch.map { noon($0, calendar) }
        setup.firstMatch = firstMatch(from: nextMatch, after: lastMatch, today: today, calendar: calendar)
        return setup
    }

    /// The plan from new answers. A break that still runs (or has yet to start) keeps its start and baseline week when
    /// the answers would start it later; a finished break or another plan is replaced, and the new plan gets its own
    /// baseline when it starts.
    public static func replan(_ setup: BreakPlanSetup, current: TrainingPlan?, today: Date, nextMatch: Date?,
                              calendar: Calendar = Trends.weekCalendar()) -> TrainingPlan {
        let fresh = plan(setup, today: today, nextMatch: nextMatch, calendar: calendar)
        guard let active = running(current, today: today, calendar: calendar), active.start < fresh.start else { return fresh }
        var kept = plan(setup, today: today, from: active.start, nextMatch: nextMatch, calendar: calendar)
        kept.anchor = active.anchor
        return kept
    }

    static func noon(_ date: Date, _ calendar: Calendar) -> Date {
        calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
    }

    // MARK: Phases

    /// The phases of `weeks` plan weeks (`nil`: open-ended, `count` weeks shown). `breakLength` counts from the end of
    /// the season (L), `restDone` of its weeks passed before the plan began; `away` are plan week indices.
    public static func phases(weeks: Int?, breakLength: Int?, restDone: Int = 0, away: Set<Int> = [], count: Int = 0) -> [BreakPhaseWeek] {
        let n = weeks ?? max(count, 1)
        var phase = [BreakPhase?](repeating: nil, count: n)
        var result = [BreakPhaseWeek](repeating: BreakPhaseWeek(phase: .maintain), count: n)
        for i in 0..<n where away.contains(i) { phase[i] = .away }
        let restLength = max(0, ((breakLength ?? 9) <= 4 ? 1 : 2) - max(0, restDone))
        for i in 0..<min(restLength, n) where phase[i] == nil { phase[i] = .rest }
        if weeks != nil {
            let bridgeLength = (breakLength ?? n) <= 4 ? 1 : 2
            let tail = max(0, n - bridgeLength)..<n
            var bridge = tail.filter { phase[$0] == nil }
            if bridge.isEmpty, let earlier = (0..<tail.lowerBound).last(where: { phase[$0] == nil }) { bridge = [earlier] }
            for (k, i) in bridge.enumerated() {
                phase[i] = .bridge
                result[i].bridgeWeek = k + 1
                result[i].bridgeWeeks = bridge.count
            }
        }
        let middle = (0..<n).filter { phase[$0] == nil }
        var k = 0
        while k < middle.count {
            let left = middle.count - k
            if left >= blockLength || weeks == nil {
                for j in 0..<min(blockLength, left) {
                    phase[middle[k + j]] = j == blockLength - 1 ? .deload : .block
                    result[middle[k + j]].blockWeek = j + 1
                }
                k += blockLength
            } else {
                for j in k..<middle.count { phase[middle[j]] = .maintain }
                k = middle.count
            }
        }
        for i in 0..<n { result[i].phase = phase[i] ?? .maintain }
        if weeks != nil {
            for (k, i) in middle.enumerated() {
                result[i].middleWeek = k + 1
                result[i].middleWeeks = middle.count
            }
        }
        return result
    }

    /// The plan's phases from its setup and calendar.
    public static func phases(_ plan: TrainingPlan, setup: BreakPlanSetup, count: Int = 0,
                              calendar: Calendar = Trends.weekCalendar()) -> [BreakPhaseWeek] {
        let start = plan.startWeek(calendar)
        let seasonEnd = setup.lastMatch.flatMap { calendar.date(byAdding: .day, value: 7, to: TrainingPlanner.weekStart($0, calendar)) } ?? start
        let restDone = max(0, TrainingPlanner.weeksBetween(seasonEnd, start, calendar))
        let n = plan.weeks ?? max(count, 1)
        let away = Set(setup.awayWeeks.map { TrainingPlanner.weeksBetween(start, TrainingPlanner.weekStart($0, calendar), calendar) }
            .filter { (0..<n).contains($0) })
        return phases(weeks: plan.weeks, breakLength: plan.weeks.map { $0 + restDone }, restDone: restDone, away: away, count: count)
    }

    // MARK: The week

    /// §3.2 table: sessions per day for a goal and 2–5 days ("X + Y" is one day, strength or speed first). Maintaining
    /// with four days takes the easy session of "E or U".
    public static func layout(_ focus: BreakFocus?, days: Int) -> [[BreakSlot]] {
        let (h, e, s, p, u): (BreakSlot, BreakSlot, BreakSlot, BreakSlot, BreakSlot) = (.intense, .easy, .strength, .speed, .upperCore)
        let rows: [[[BreakSlot]]]
        switch focus {
        case nil: rows = [[[h, s], [h]], [[h], [h], [s]], [[h], [h], [s], [e]], [[h], [h], [s], [e], [u]]]
        case .endurance?: rows = [[[h], [h, s]], [[h], [h], [s]], [[h], [h], [s], [e]], [[h], [h], [s], [e], [u]]]
        case .speed?: rows = [[[p, s], [h]], [[p], [s], [h]], [[p], [p, s], [h], [e]], [[p], [p, s], [h], [e], [u]]]
        case .strength?: rows = [[[s], [s, h]], [[s], [s], [h]], [[s], [s], [h], [u]], [[s], [s], [h], [u], [e]]]
        }
        return rows[min(max(days, BreakPlanSetup.days.lowerBound), BreakPlanSetup.days.upperBound) - BreakPlanSetup.days.lowerBound]
    }

    /// Two or three goals in one week (22 Dec 2026, app design): each goal's sessions from the §3.2 rows, speed apart from
    /// the running days and paired with strength ("X + Y" is one day, strength or speed first). Speed and explosive
    /// strength suffer most when endurance shares the session (Schumann 2022), so speed never shares a day with a run.
    public static func layout(_ focuses: [BreakFocus], days: Int) -> [[BreakSlot]] {
        guard focuses.count > 1 else { return layout(focuses.first, days: days) }
        let (h, e, s, p, u): (BreakSlot, BreakSlot, BreakSlot, BreakSlot, BreakSlot) = (.intense, .easy, .strength, .speed, .upperCore)
        let set = Set(focuses)
        let rows: [[[BreakSlot]]]
        if set == [.endurance, .strength] {
            rows = [[[s, h], [s, h]], [[h], [s], [s, h]], [[h], [s], [h], [s]], [[h], [s], [h], [s], [e]]]
        } else if set == [.endurance, .speed] {
            rows = [[[p, s], [h]], [[p, s], [h], [h]], [[p, s], [h], [p], [h]], [[p, s], [h], [p], [h], [e]]]
        } else if set == [.strength, .speed] {
            rows = [[[p, s], [s, h]], [[p, s], [h], [s]], [[p, s], [s], [h], [p]], [[p, s], [s], [h], [p], [u]]]
        } else {
            rows = [[[p, s], [s, h]], [[p, s], [h], [s, h]], [[p, s], [h], [s], [h]], [[p, s], [h], [s], [h], [e]]]
        }
        return rows[min(max(days, BreakPlanSetup.days.lowerBound), BreakPlanSetup.days.upperBound) - BreakPlanSetup.days.lowerBound]
    }

    /// The goals one plan week trains. One goal: that one. "Within each week": all of them, but speed only from the
    /// second half of the middle weeks (base first; the bridge brings speed anyway). "One after another": the middle
    /// weeks split into equal runs in goal order, when each run gets two weeks or more; otherwise as "within each week".
    public static func weekFocuses(_ week: BreakPhaseWeek, setup: BreakPlanSetup) -> [BreakFocus] {
        let all = setup.effectiveFocuses
        guard all.count > 1, let n = week.middleWeek, let total = week.middleWeeks, total > 0 else { return all }
        if setup.mix == .blocks, total / all.count >= 2 {
            return [all[min(all.count - 1, (n - 1) * all.count / total)]]
        }
        let base = all.filter { $0 != .speed }
        return n * 2 > total || base.isEmpty ? all : base
    }

    /// The bridge (§2.5): changes of direction, sprints and small games, with the minimum strength.
    static func bridgeLayout(days: Int) -> [[BreakSlot]] {
        let (h, e, s, p, u): (BreakSlot, BreakSlot, BreakSlot, BreakSlot, BreakSlot) = (.intense, .easy, .strength, .speed, .upperCore)
        switch min(max(days, BreakPlanSetup.days.lowerBound), BreakPlanSetup.days.upperBound) {
        case 2: return [[h, s], [h]]
        case 3: return [[h], [s], [h]]
        case 4: return [[h], [s], [h], [e]]
        default: return [[h], [s, p], [h], [e], [u]]
        }
    }

    /// The days the plan uses, always among the player's own picks and never fewer than 2 or more than 5: 2-5 picked days
    /// are used as they are, 6 or 7 are thinned evenly to 5, and a single day gets a second one from the spread layout.
    /// Nothing picked lets the app spread the days over the week.
    public static func weekdays(_ setup: BreakPlanSetup) -> [Int] {
        let chosen = Array(Set(setup.weekdays.filter { (1...7).contains($0) })).sorted { mondayFirst($0) < mondayFirst($1) }
        let limit = BreakPlanSetup.days
        if limit.contains(chosen.count) { return chosen }
        if chosen.count > limit.upperBound {
            let last = Double(chosen.count - 1)
            let step = last / Double(limit.upperBound - 1)
            return (0..<limit.upperBound).map { chosen[Int((Double($0) * step).rounded())] }
        }
        let spread = spreadWeekdays(setup.daysPerWeek)
        if chosen.isEmpty { return spread }
        let extra = spread.filter { !chosen.contains($0) }
        let added = extra.max { distance($0, from: chosen) < distance($1, from: chosen) }
        return ((chosen + [added].compactMap { $0 })).sorted { mondayFirst($0) < mondayFirst($1) }
    }

    private static func spreadWeekdays(_ daysPerWeek: Int) -> [Int] {
        switch min(max(daysPerWeek, BreakPlanSetup.days.lowerBound), BreakPlanSetup.days.upperBound) {
        case 2: return [3, 7]
        case 3: return [2, 4, 6]
        case 4: return [2, 3, 5, 7]
        default: return [2, 3, 5, 6, 1]
        }
    }

    /// Days from the nearest picked day, around the week.
    private static func distance(_ weekday: Int, from chosen: [Int]) -> Int {
        chosen.map { let d = abs(mondayFirst($0) - mondayFirst(weekday)); return min(d, 7 - d) }.min() ?? 0
    }

    static func mondayFirst(_ weekday: Int) -> Int { (weekday + 5) % 7 }

    /// The slots of one plan week before workouts are picked.
    static func slots(_ week: BreakPhaseWeek, setup: BreakPlanSetup, days: Int) -> [[BreakSlot]] {
        switch week.phase {
        case .away:
            return Array(repeating: [], count: days)
        case .rest:
            var items = Array(repeating: [BreakSlot](), count: days)
            items[0] = [.mobility]
            if days > 2 { items[days / 2] = [.mobility] } else { items[days - 1] = [.mobility] }
            return items
        case .bridge:
            return withSport(bridgeLayout(days: days), setup: setup)
        case .block, .deload, .maintain:
            return withSport(layout(weekFocuses(week, setup: setup), days: days), setup: setup)
        }
    }

    /// Another sport takes the place of the plan's own sessions: a hard one drops a short hard session, a light one
    /// an easy session (§3.2 "Jiné sporty"); strength always stays.
    static func withSport(_ items: [[BreakSlot]], setup: BreakPlanSetup) -> [[BreakSlot]] {
        guard let sport = setup.sport else { return items }
        var result = items
        var left = min(max(setup.sportPerWeek, BreakPlanSetup.sportsPerWeek.lowerBound), BreakPlanSetup.sportsPerWeek.upperBound)
        let dropped: BreakSlot = sport.isHard ? .intense : .easy
        for i in result.indices.reversed() where left > 0 {
            if let index = result[i].lastIndex(of: dropped) {
                result[i].remove(at: index)
                left -= 1
            }
        }
        return result
    }

    /// Places the days on the weekdays so that no three hard days follow each other and two strength days are at
    /// least two days apart (PLANNING.md R3, R5; the week repeats, so Sunday is followed by Monday). The table's
    /// order wins ties. A run of three hard days the chosen weekdays force turns its middle short hard session easy.
    public static func arrange(_ items: [[BreakSlot]], on weekdays: [Int]) -> [(weekday: Int, slots: [BreakSlot])] {
        let n = min(items.count, weekdays.count)
        guard n > 0 else { return [] }
        let positions = weekdays.prefix(n).map(mondayFirst)
        func penalty(_ order: [Int]) -> Int {
            var hard = Set<Int>(), strength = [Int]()
            for (k, item) in order.enumerated() {
                if items[item].contains(where: \.isHard) { hard.insert(positions[k]) }
                if items[item].contains(.strength) { strength.append(positions[k]) }
            }
            var score = 0
            for day in hard where hard.contains((day + 1) % 7) && hard.contains((day + 2) % 7) { score += 10 }
            for a in strength.indices {
                for b in strength.indices where b > a {
                    let gap = abs(strength[a] - strength[b])
                    if min(gap, 7 - gap) < 2 { score += 5 }
                }
            }
            return score
        }
        var best = Array(0..<n)
        var bestScore = penalty(best)
        for order in permutations(Array(0..<n)) where bestScore > 0 {
            let score = penalty(order)
            if score < bestScore {
                best = order
                bestScore = score
            }
        }
        var result = best.enumerated().map { (weekday: weekdays[$0.offset], slots: items[$0.element]) }
        let byPosition = Dictionary(uniqueKeysWithValues: result.indices.map { (positions[$0], $0) })
        for day in byPosition.keys.sorted() {
            guard let a = byPosition[day], let b = byPosition[(day + 1) % 7], let c = byPosition[(day + 2) % 7],
                  [a, b, c].allSatisfy({ result[$0].slots.contains(where: \.isHard) }), result[b].slots == [.intense] else { continue }
            result[b].slots = [.easy]
        }
        return result
    }

    /// All orders of `items`, the given order first.
    static func permutations(_ items: [Int]) -> [[Int]] {
        guard items.count > 1 else { return [items] }
        var result: [[Int]] = []
        for (i, first) in items.enumerated() {
            var rest = items
            rest.remove(at: i)
            for tail in permutations(rest) { result.append([first] + tail) }
        }
        return result
    }

    /// Library candidates for a slot, best first (§3.2: H = R3, R4, R5, R10, X3, X4; E = R1, X1, X2; S = S1, S2, S6, S7;
    /// P = R6, R7, S3; U = S8, C1, C2). Under 30 minutes the short forms lead (R4, X4, S2); a strength goal does its
    /// hard cardio on the bike first, which gets in the way of strength less than running (Wilson 2012). X6 swim
    /// intervals are hard in the library, so they count as H, not E.
    static func candidates(_ slot: BreakSlot, focus: BreakFocus?, phase: BreakPhase, minutes: Int) -> [WorkoutID] {
        let short = minutes < 30
        switch slot {
        case .intense:
            if phase == .bridge { return [.repeatedSprints, .smallSidedGame, .fifteenFifteen] }
            let run: [WorkoutID] = short ? [.fifteenFifteen, .fourByFour, .thirtyThirty] : [.fourByFour, .fifteenFifteen, .thirtyThirty, .smallSidedGame]
            let bike: [WorkoutID] = short ? [.bikeSprints, .bikeFourByFour] : [.bikeFourByFour, .bikeSprints]
            return (focus == .strength ? bike + run : run + bike) + [.swimIntervals]
        case .easy:
            return [.easyRun, .easySpin, .easySwim]
        case .strength:
            if phase == .bridge { return [.minimalLegs, .homeLegs, .singleLeg] }
            return short ? [.minimalLegs, .homeLegs, .heavyLegs, .singleLeg] : [.heavyLegs, .minimalLegs, .singleLeg, .homeLegs]
        case .speed:
            return [.acceleration, .maxSpeed, .plyometrics]
        case .upperCore:
            return [.upperBody, .coreCircuit, .loadedTrunk]
        case .mobility:
            return [.mobility]
        case .ball:
            return []
        }
    }

    /// The first candidate the player's places allow, a different one from the week's earlier sessions of the slot
    /// when there is one; running and body-weight cards need nothing. A card logged as a kind the day already has comes
    /// last: the log keeps one entry per kind and day, so a second one could never be marked done.
    static func pick(_ slot: BreakSlot, setup: BreakPlanSetup, phase: BreakPhase, used: [WorkoutID],
                     dayKinds: Set<ActivityKind> = [], focus: BreakFocus?? = nil) -> WorkoutID? {
        let equipment = setup.places.reduce(into: Set<WorkoutEquipment>()) { $0.formUnion($1.equipment) }
        let allowed = candidates(slot, focus: focus ?? setup.effectiveFocus, phase: phase, minutes: setup.minutes)
            .filter { $0.workout.equipment.isSubset(of: equipment) }
        let fitting = allowed.filter { !dayKinds.contains($0.workout.logKind) }
        return fitting.first { !used.contains($0) } ?? fitting.first ?? allowed.first { !used.contains($0) } ?? allowed.first
    }

    /// The player's minutes inside the card's own range.
    static func minutes(_ workout: WorkoutID, answer: Int) -> Int {
        let range = workout.workout.minutes
        return min(max(answer, range.lowerBound), range.upperBound)
    }

    /// The week's days with library workouts and the weaker-foot add-on.
    public static func days(_ week: BreakPhaseWeek, setup: BreakPlanSetup) -> [BreakDay] {
        let dayList = Self.weekdays(setup)
        let arranged = arrange(slots(week, setup: setup, days: dayList.count), on: dayList)
        // The hard cardio goes on the bike only when strength leads the week without endurance.
        let focuses = weekFocuses(week, setup: setup)
        let cardioFocus: BreakFocus? = focuses.contains(.endurance) ? .endurance : focuses.first
        // Days with two sessions pick first and strength first inside a day, so a speed day's sprint card is not plyometrics
        // (logged as gym strength like the strength card beside it); plyometrics goes to a speed day of its own.
        let order: [Int] = arranged.indices.filter { arranged[$0].slots.count > 1 } + arranged.indices.filter { arranged[$0].slots.count <= 1 }
        var used: [WorkoutID] = []
        var picked = [[BreakSession?]](repeating: [], count: arranged.count)
        for i in order {
            let slots = arranged[i].slots
            var sessions = [BreakSession?](repeating: nil, count: slots.count)
            var kinds: Set<ActivityKind> = []
            let slotOrder: [Int] = slots.indices.filter { slots[$0] == .strength } + slots.indices.filter { slots[$0] != .strength }
            for k in slotOrder {
                guard let workout = pick(slots[k], setup: setup, phase: week.phase, used: used, dayKinds: kinds, focus: .some(cardioFocus))
                else { continue }
                used.append(workout)
                kinds.insert(workout.workout.logKind)
                sessions[k] = BreakSession(slot: slots[k], workout: workout, minutes: minutes(workout, answer: setup.minutes))
            }
            picked[i] = sessions
        }
        var days = arranged.indices.map { BreakDay(weekday: arranged[$0].weekday, sessions: picked[$0].compactMap { $0 }) }
        // §3.2: weaker foot 2–3 times a week on any day, 15–20 min; light days first.
        if setup.goal == .improve && setup.weakerFoot && [.block, .deload, .maintain, .bridge].contains(week.phase) {
            let count = days.count >= 4 ? 3 : 2
            let order = days.indices.sorted { a, b in
                let ha = days[a].sessions.contains { $0.slot.isHard }, hb = days[b].sessions.contains { $0.slot.isHard }
                return ha != hb ? !ha : a < b
            }
            for i in order.prefix(count) { days[i].sessions.append(BreakSession(slot: .ball, workout: nil, minutes: ballMinutes)) }
        }
        return days.sorted { mondayFirst($0.weekday) < mondayFirst($1.weekday) }
    }

    /// The week's volume: block steps 0–2 rise, the fourth week is lighter (§3.2).
    static func scale(_ week: BreakPhaseWeek, step: Int) -> Double {
        switch week.phase {
        case .rest: restScale
        case .block: blockScales[min(max(step, 0), blockScales.count - 1)]
        case .deload: deloadScale
        case .maintain, .bridge, .away: 1
        }
    }

    /// The plan week's goal for the week plan: counts per slot from the picked cards' log kinds, the layout, and the
    /// team's trainings left out.
    public static func target(_ days: [BreakDay], week: BreakPhaseWeek, step: Int) -> PlanWeekTarget {
        var counts: [ActivitySlot: Int] = [:]
        var hard = 0
        var intervals = false
        for session in days.flatMap(\.sessions) {
            guard let id = session.workout else { continue }
            let kind = id.workout.logKind
            counts[kind.slot, default: 0] += 1
            if session.slot == .intense { hard += 1 }
            if kind == .intervals { intervals = true }
        }
        var target = PlanWeekTarget(strength: counts[.strength] ?? 0, conditioning: counts[.conditioning] ?? 0,
                                    upperCore: counts[.upperCore] ?? 0, mobility: counts[.mobility] ?? 0,
                                    intervals: intervals || hard > 0, minutesScale: scale(week, step: step), teamPaused: true,
                                    hardSessions: hard)
        target.layout = days
        return target
    }

    /// The tests along the way (§3.2 "Kontroly"): the player's test after the rest, the submaximal run in the lighter
    /// week, the goal's main test in the first bridge week; never two within two weeks, none when the player said no.
    static func tests(_ phases: [BreakPhaseWeek], setup: BreakPlanSetup) -> [BreakTest?] {
        guard setup.test != .noTest else { return phases.map { _ in nil } }
        var result = [BreakTest?](repeating: nil, count: phases.count)
        var last: Int?
        func add(_ i: Int, _ test: BreakTest) {
            if let last, i - last < testGapWeeks { return }
            result[i] = test
            last = i
        }
        var first = true
        for (i, week) in phases.enumerated() {
            switch week.phase {
            case .rest, .away:
                continue
            case .block, .maintain, .deload, .bridge:
                if first {
                    add(i, setup.test)
                    first = false
                } else if week.phase == .deload {
                    add(i, .submax)
                } else if week.phase == .bridge && week.bridgeWeek == 1 {
                    add(i, mainTest(setup.effectiveFocuses.last))
                }
            }
        }
        return result
    }

    /// The goal's own test: the 30-15 IFT for endurance, the camera for speed and strength, the submaximal run otherwise.
    static func mainTest(_ focus: BreakFocus?) -> BreakTest {
        switch focus {
        case .endurance?: .ift
        case .speed?, .strength?: .camera
        case nil: .submax
        }
    }

    /// The whole break week by week as the calendar lays it out (no gate): the preview and the timeline. An
    /// open-ended plan shows `count` weeks.
    public static func timeline(_ plan: TrainingPlan, setup: BreakPlanSetup, count: Int = 8,
                                calendar: Calendar = Trends.weekCalendar()) -> [BreakWeekPlan] {
        let start = plan.startWeek(calendar)
        let planPhases = Self.phases(plan, setup: setup, count: count, calendar: calendar)
        let planTests = Self.tests(planPhases, setup: setup)
        return planPhases.enumerated().map { i, week in
            BreakWeekPlan(index: i, start: calendar.date(byAdding: .day, value: 7 * i, to: start) ?? start, phase: week,
                          days: Self.days(week, setup: setup), test: planTests[i], scale: scale(week, step: (week.blockWeek ?? 1) - 1))
        }
    }

    /// The bridge week's load goal in effort × minutes, from the anchor's B.
    static func bridgeTarget(_ week: BreakPhaseWeek, level: Int?, anchor: PlanAnchor) -> PlanLoadTarget? {
        guard week.phase == .bridge, let bridgeWeek = week.bridgeWeek, let weeks = week.bridgeWeeks else { return nil }
        let reached = min(level ?? bridgeWeek, bridgeWeek)
        let share = bridgeShares[max(0, bridgeShares.count - 1 - (weeks - reached))]
        return PlanLoadTarget(low: (share - 0.1) * anchor.baseline, high: share * anchor.baseline)
    }
}

extension TrainingPlanner {
    /// The snapshot of a break planned from the questionnaire: calendar phases, block steps that rise only after a
    /// week that passed the gate (≥ 70 % done, ≤ 1 red morning; PLANNING.md R8), no making up for missed sessions, and
    /// an offer of a lighter plan after two weeks in a row under half done (§3.2).
    static func breakSnapshot(_ plan: TrainingPlan, setup: BreakPlanSetup, today: Date, readiness: ReadinessLevel,
                              loadWellAbove: Bool, log: [ActivityLogEntry], calendar: Calendar, language: AppLanguage,
                              history: PlanHistory?, adjustment: TrainingAdjustment?, teamPerWeek: Int,
                              matchDays: [Date] = []) -> PlanSnapshot {
        let start = plan.startWeek(calendar)
        let offset = weeksBetween(start, weekStart(today, calendar), calendar)
        // Planned before the season's last match: the break has not begun, so this week stays the team's.
        let startsLater = offset < 0
        let index = max(0, offset)
        func weekDate(_ i: Int) -> Date { calendar.date(byAdding: .weekOfYear, value: i, to: start) ?? start }
        let total = plan.weeks
        let finished = total.map { index >= $0 } ?? false
        let count = max(total ?? (index + 2), 1)
        let shown = min(index, count - 1)
        let phases = BreakPlanner.phases(plan, setup: setup, count: count, calendar: calendar)
        let tests = BreakPlanner.tests(phases, setup: setup)
        let anchor: PlanAnchor? = history.map { h in
            plan.anchor ?? PlanProgress.anchor(start: plan.start, loads: h.loads, extras: log, usualWeek: nil, teamPerWeek: teamPerWeek,
                                               calendar: calendar)
        }
        func counts(_ goal: PlanWeekTarget, _ i: Int) -> (done: Int, skipped: Int) {
            let entries = log.filter { weekStart($0.day(in: calendar), calendar) == weekDate(i) }
            var done = 0
            for slot in ActivitySlot.allCases {
                done += min(goal.count(slot), entries.filter { $0.done && !$0.isAbortedAttempt && $0.kind.slot == slot }.count)
            }
            return (done, min(max(0, goal.total - done), entries.filter { !$0.done }.count))
        }

        var weeks: [PlanWeek] = []
        var loads: [PlanLoadTarget?] = []
        var gates: [PlanGate?] = []
        var repeated: [Bool] = []
        var shares: [Double] = []
        var step = 0, bridgeLevel = 0
        var advanced = true
        for i in 0..<count {
            let week = phases[i]
            var isRepeat = false
            switch week.phase {
            case .block:
                if (week.blockWeek ?? 1) <= 1 {
                    step = 0
                } else if advanced {
                    step = min(step + 1, BreakPlanner.blockScales.count - 1)
                } else {
                    isRepeat = true
                }
            case .bridge:
                if (week.bridgeWeek ?? 1) <= 1 {
                    bridgeLevel = 1
                } else if advanced {
                    bridgeLevel += 1
                } else {
                    isRepeat = true
                }
            case .rest, .deload, .maintain, .away:
                break
            }
            let days = BreakPlanner.days(week, setup: setup)
            let target = BreakPlanner.target(days, week: week, step: step)
            let load = anchor.flatMap { BreakPlanner.bridgeTarget(week, level: bridgeLevel, anchor: $0) }
            weeks.append(PlanWeek(index: i, focus: week.phase.focus, target: target))
            loads.append(load)
            repeated.append(isRepeat)
            var gate: PlanGate?
            if i < index, let history, week.phase != .rest, week.phase != .away {
                let verdict = PlanProgress.judge(weekIndex: i, weekStart: weekDate(i), planned: target.total, done: counts(target, i).done,
                                                 target: load, anchor: anchor, history: history, extras: log, calendar: calendar)
                gate = verdict
                advanced = verdict.advances
                shares.append(verdict.completedShare)
            } else if week.phase != .rest && week.phase != .away {
                advanced = true
            }
            gates.append(gate)
        }

        let week = weeks[shown]
        let base = week.target
        let adjustment = (adjustment ?? TrainingAdjustment.decide(readiness: readiness, loadWellAbove: loadWellAbove))
            .respectingBreaks(running: .seasonBreak, wellness: [], now: today, calendar: calendar)
        let (eased, ease) = finished || startsLater ? (base, nil) : Self.ease(base, adjustment: adjustment, focus: week.focus)
        var target = eased
        if !finished && !startsLater {
            // A session whose day is over with nothing logged moves on (BreakMissed); the days stay marked.
            if let layout = target.layout, ![.rest, .away].contains(phases[index].phase) {
                target.layout = BreakMissed.adapt(layout, weekStart: weekDate(index), today: today,
                                                  eligibleFrom: BreakMissed.eligibleFrom(plan, weekIndex: index), log: log,
                                                  matchDays: matchDays, focus: BreakPlanner.weekFocuses(phases[index], setup: setup).first,
                                                  calendar: calendar)
            }
            // The week plan's seven days can reach into next week: they follow that week's days, or the team's
            // week once the break is over.
            target.layoutWeek = weekDate(index)
            target.nextLayout = index + 1 < count
                ? BreakWeekLayout(days: weeks[index + 1].target.layout ?? [], minutesScale: weeks[index + 1].target.minutesScale,
                                  breakOver: false)
                : BreakWeekLayout(days: [], minutesScale: 1, breakOver: true)
        }
        let previousGate = index >= 1 && index - 1 < gates.count ? gates[index - 1] : nil
        let offer = shares.count >= BreakPlanner.weakWeeks && shares.suffix(BreakPlanner.weakWeeks).allSatisfy { $0 < BreakPlanner.weakShare }

        let progress: [PlanWeekProgress] = (0..<count).map { i in
            let goal = i == index ? target : weeks[i].target
            let (done, skipped) = counts(goal, i)
            let state: PlanWeekProgress.State
            if i == index && !finished && !startsLater {
                state = .current
            } else if i > index || startsLater {
                state = .upcoming
            } else if phases[i].phase == .rest {
                // Rest and weeks away are part of the plan: never "missed", and not a box ticked either.
                state = .rest
            } else if phases[i].phase == .away {
                state = .away
            } else if done >= goal.total {
                state = .done
            } else {
                state = done > 0 ? .partial : .missed
            }
            return PlanWeekProgress(index: i, start: weekDate(i), focus: weeks[i].focus, planned: goal.total, done: done, skipped: skipped,
                                    state: state, repeated: repeated[i])
        }

        var snapshot = PlanSnapshot(plan: plan, title: title(plan, calendar: calendar, language: language), weekIndex: index, week: week,
                                    target: target, ease: ease, isFinished: finished, weeks: progress, totalWeeks: total)
        snapshot.startsLater = startsLater
        if !finished {
            // Only a repeated week answers to the gate; the others follow the calendar and say so in the notes.
            snapshot.gate = repeated[shown] || previousGate?.advances == true ? previousGate : nil
            snapshot.anchor = anchor
            snapshot.load = loads[shown]
            if index >= 1, let history {
                snapshot.lastWeekLoad = PlanProgress.weekLoad(weekDate(index - 1), loads: history.loads, extras: log, calendar: calendar)
            }
            snapshot.offerLighterBreak = offer
            snapshot.notes = breakNotes(phases[shown], test: tests[shown], gate: previousGate, repeated: repeated[shown], load: loads[shown],
                                        offer: offer, language: language)
        }
        return snapshot
    }

    static func breakNotes(_ week: BreakPhaseWeek, test: BreakTest?, gate: PlanGate?, repeated: Bool, load: PlanLoadTarget?,
                           offer: Bool, language: AppLanguage) -> [String] {
        let b = BreakStrings.strings(language)
        let p = L10n.planning(language)
        func tens(_ value: Double) -> Int { Int((value / 10).rounded()) * 10 }
        var lines = [b.phaseNote(week.phase, week.blockWeek ?? 1)]
        if let gate {
            let percent = Int((min(gate.completedShare, 1) * 100).rounded())
            switch gate.reason {
            case .completed:
                lines.append(p.gateMovesOn(percent))
            case .tooLittle where repeated:
                lines.append(p.gateTooLittle(min(percent, PlanningNumbers.completionPercent - 1)))
            case .redDays where repeated:
                lines.append(p.gateRedDays(gate.redDays))
            case .effort where repeated:
                lines.append(p.gateEffort(Int((gate.effort ?? 0).rounded()), Int((gate.usualEffort ?? 0).rounded())))
            case .tooLittle, .redDays, .effort:
                // The lighter week, the weeks after the last block and the bridge's first week follow the calendar.
                lines.append(b.weekGoesOn(percent))
            }
        }
        if let load { lines.append(p.weekGoal(tens(load.low), tens(load.high))) }
        if let test { lines.append(b.testThisWeek(b.testTitle(test))) }
        if offer { lines.append(b.offerLighter) }
        return lines
    }
}

extension PlanWeekTarget {
    /// A break session's minutes in this week: the week's scale, never under 10; the ball work stays as it is.
    public func minutes(_ session: BreakSession) -> Int {
        session.slot == .ball ? session.minutes : scaled(session.minutes)
    }
}

// MARK: The day advice (L20)

/// What today is in a running off-season plan, for the day advice (LEVEL_AND_OFFSEASON.md §4.5 #13, decided 4 Dec 2026).
public enum BreakDayKind: String, Sendable, Hashable, CaseIterable {
    /// An intense, strength or speed session today: a main day.
    case demanding
    /// Another session (easy endurance, upper body and core, mobility): a moderate day.
    case other
    /// No session today, also in a week away: a light day, "rest or move freely". The weaker-foot ball work has no card and
    /// leaves the day free (the light day's "technique and ball work").
    case free
    /// A rest week: every day is light.
    case restWeek
}

extension PlanSnapshot {
    /// L20: today's kind of day in a running season-break plan. `nil` for another plan, before the break begins, after it
    /// ends, and in the keep-fit weeks of a break without the questionnaire, which has no days.
    public func breakDay(today: Date, calendar: Calendar) -> BreakDayKind? {
        guard plan.kind == .seasonBreak, isRunning else { return nil }
        if week.focus == .recharge { return .restWeek }
        guard let layout = target.layout else { return nil }
        let weekday = calendar.component(.weekday, from: today)
        let slots = (layout.first { $0.weekday == weekday }?.sessions ?? []).filter { $0.workout != nil && $0.isOpenPlan }.map(\.slot)
        if slots.contains(where: \.isHard) { return .demanding }
        return slots.isEmpty ? .free : .other
    }
}
