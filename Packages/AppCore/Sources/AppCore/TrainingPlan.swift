import Foundation

/// What a slot in the week's extras trains; plans and the suggester count sessions per slot.
public enum ActivitySlot: String, Sendable, CaseIterable, Codable {
    case strength, conditioning, upperCore, mobility
}

extension ActivityKind {
    public var slot: ActivitySlot {
        switch self {
        case .gymStrength: .strength
        case .intervals, .easyRun, .swimming, .cycling: .conditioning
        case .gymUpperCore: .upperCore
        case .mobility: .mobility
        }
    }
}

/// The phases of an amateur season, from docs/research/WEEK_PLANNING.md (section 6).
public enum TrainingPlanKind: String, Codable, Sendable, CaseIterable, Identifiable {
    /// Build-up before the first match, 3–6 weeks.
    case preseason
    /// Maintenance while matches come every week; open-ended.
    case inSeason
    /// Winter break or summer off-season without team training; open-ended or until pre-season.
    case seasonBreak
    /// Back after two or more weeks without football, 2–4 weeks.
    case comeback

    public var id: String { rawValue }

    public static let preseasonWeeks = 3...6
    /// From the first team training the player entered, pre-season runs to the first match: up to 10 weeks, as Czech
    /// amateur winters need (LEVEL_AND_OFFSEASON.md §2.1, L5, decision 4.5 #6).
    public static let preseasonWeeksAfterBreak = 3...10
    public static let comebackWeeks = 2...4

    /// Length when nothing else decides it; `nil` for open-ended plans.
    public var defaultWeeks: Int? {
        switch self {
        case .preseason: 5
        case .comeback: 3
        case .inSeason, .seasonBreak: nil
        }
    }

    public func summary(in language: AppLanguage = .current) -> String { L10n.plans(language).summaries[self] ?? "" }
    public func basis(in language: AppLanguage = .current) -> String { L10n.plans(language).bases[self] ?? "" }
}

/// The emphasis of one plan week.
public enum PlanFocus: String, Sendable, CaseIterable {
    case base, build, sharpen
    case maintain
    case recharge, keepFit
    case easeIn, rebuild, backToNormal
    /// The off-season plan's phases (BreakPlan.swift); rest is `recharge`, the weeks after the last block `keepFit`.
    case block, deload, bridge, away

    public func title(in language: AppLanguage = .current) -> String { L10n.plans(language).focusTitles[self] ?? rawValue }
    public func detail(in language: AppLanguage = .current) -> String { L10n.plans(language).focusDetails[self] ?? "" }
}

/// How many extra sessions of each slot a plan week asks for; the suggester uses it instead of its
/// own weekly caps.
public struct PlanWeekTarget: Sendable, Hashable {
    public var strength: Int
    public var conditioning: Int
    public var upperCore: Int
    public var mobility: Int
    /// An interval session may fill a conditioning slot.
    public var intervals: Bool
    /// Short high-intensity sessions the week asks for (intervals or a small-sided game); 0 without intervals.
    public var hardSessions: Int
    /// Suggested minutes are multiplied by this (0.7 = 30 % shorter).
    public var minutesScale: Double
    /// The team does not train (a break), so its weekly sessions are left out of the plan.
    public var teamPaused: Bool
    /// The off-season plan's days with their library workouts; the week plan follows them instead of placing the
    /// counts itself (`ActivitySuggester`).
    public var layout: [BreakDay]?
    /// The start of the week `layout` belongs to, and the plan's next week for the days after it.
    public var layoutWeek: Date?
    public var nextLayout: BreakWeekLayout?
    /// The plan's next calendar week (an array of at most one, so the type can hold itself); the week plan's days after
    /// Sunday follow it. `nil` keeps this week's counts for them.
    var following: [PlanWeekTarget] = []
    /// The plan ends with this week: `nextWeek` holds the usual caps, and its interval session is not "your plan's".
    public var endsThisWeek = false

    public var nextWeek: PlanWeekTarget? {
        get { following.first }
        set { following = newValue.map { [$0] } ?? [] }
    }

    public init(strength: Int, conditioning: Int, upperCore: Int, mobility: Int, intervals: Bool,
                minutesScale: Double = 1, teamPaused: Bool = false, hardSessions: Int? = nil) {
        self.strength = strength
        self.conditioning = conditioning
        self.upperCore = upperCore
        self.mobility = mobility
        self.intervals = intervals
        self.minutesScale = minutesScale
        self.teamPaused = teamPaused
        self.hardSessions = hardSessions ?? (intervals ? 1 : 0)
    }

    /// The week plan's own caps when no plan runs (ActivitySuggester's defaults), so readiness and a taper
    /// can ease them the same way as a plan's week. Keeping up with the competition asks only for the minimum
    /// (LEVEL_AND_OFFSEASON.md §1.4): one strength session, one hard conditioning session only for a team that
    /// trains at most once a week.
    public static func unplanned(teamPerWeek: Int, ambition: LevelAmbition = .improve) -> PlanWeekTarget {
        var target = inSeason(teamPerWeek: teamPerWeek, ambition: ambition)
        target.mobility = 3
        return target
    }

    /// The in-season week's extras for a team that trains `teamPerWeek` times (PLANNING.md R9; WORKOUTS.md §3.2).
    public static func inSeason(teamPerWeek: Int, ambition: LevelAmbition = .improve) -> PlanWeekTarget {
        switch ambition {
        case .keepUp:
            PlanWeekTarget(strength: 1, conditioning: teamPerWeek <= 1 ? 1 : 0, upperCore: 0, mobility: 2,
                           intervals: teamPerWeek <= 1)
        case .improve, .stepUp:
            PlanWeekTarget(strength: teamPerWeek >= 2 ? 1 : 2, conditioning: teamPerWeek >= 3 ? 0 : 1, upperCore: 1, mobility: 2,
                           intervals: teamPerWeek <= 1)
        }
    }

    public func count(_ slot: ActivitySlot) -> Int {
        switch slot {
        case .strength: strength
        case .conditioning: conditioning
        case .upperCore: upperCore
        case .mobility: mobility
        }
    }

    public var total: Int { ActivitySlot.allCases.reduce(0) { $0 + count($1) } }

    func scaled(_ minutes: Int) -> Int {
        guard minutesScale != 1 else { return minutes }
        return max(10, Int((Double(minutes) * minutesScale / 5).rounded()) * 5)
    }
}

public struct PlanWeek: Sendable, Hashable {
    /// 0-based.
    public var index: Int
    public var focus: PlanFocus
    public var target: PlanWeekTarget
}

/// The plan the player chose. Weeks follow calendar weeks starting with the one containing `start`.
public struct TrainingPlan: Codable, Sendable, Hashable {
    public var kind: TrainingPlanKind
    public var start: Date
    /// `nil` for an open-ended plan.
    public var weeks: Int?
    /// The player's pre-break week and the rest of what the plan is sized from; plans saved before it
    /// existed get it the first time they are opened (`TrainingPlanner.anchored`).
    public var anchor: PlanAnchor?
    /// The off-season questionnaire's answers; a break without them follows the plain template.
    public var breakSetup: BreakPlanSetup?
    /// The day a break plan was made from its answers: a planned day before it can never be missed (`BreakMissed`). `nil` in
    /// plans saved before it existed.
    public var created: Date?

    public init(kind: TrainingPlanKind, start: Date, weeks: Int?, anchor: PlanAnchor? = nil, breakSetup: BreakPlanSetup? = nil) {
        self.kind = kind
        self.start = start
        self.weeks = weeks
        self.anchor = anchor
        self.breakSetup = breakSetup
    }
}

/// A suggestion the player turned down; the same kind is not offered again for two weeks.
public struct PlanDismissal: Codable, Sendable, Hashable {
    public var kind: TrainingPlanKind
    public var day: Date

    public init(kind: TrainingPlanKind, day: Date) {
        self.kind = kind
        self.day = day
    }
}

public enum PlanEase: String, Sendable {
    /// One readiness sign is off today.
    case readinessOrange
    /// Several readiness signs are off today.
    case readinessRed
    /// This week's load is well above the player's usual.
    case load
    /// Orange or red on three or more of the last five mornings.
    case offMornings
    /// Red two mornings in a row.
    case redTwoMornings
    /// Two weeks clearly under the usual load with every sign normal: work comes back.
    case addBack

    public func message(in language: AppLanguage = .current) -> String {
        let s = L10n.plans(language)
        let p = L10n.planning(language)
        switch self {
        case .readinessOrange: return s.easeOrange
        case .readinessRed: return s.easeRed
        case .load: return s.easeLoad
        case .offMornings: return p.easeOffMornings
        case .redTwoMornings: return p.easeRedTwoMornings
        case .addBack: return p.easeAddBack
        }
    }
}

public struct PlanWeekProgress: Sendable, Hashable, Identifiable {
    /// `rest` and `away`: a past rest week or week away, part of the plan rather than done or missed.
    public enum State: String, Sendable { case done, partial, missed, current, upcoming, rest, away }

    public var index: Int
    public var start: Date
    public var focus: PlanFocus
    public var planned: Int
    public var done: Int
    public var skipped: Int
    public var state: State
    /// The week repeats the previous week's level because the gate held it back (PLANNING.md R8, R11).
    public var repeated = false

    public var id: Int { index }
}

/// What the plan screens show for today.
public struct PlanSnapshot: Sendable, Equatable {
    public var plan: TrainingPlan
    public var title: String
    /// 0-based; can exceed the last week when the plan is finished.
    public var weekIndex: Int
    public var week: PlanWeek
    /// The week's target after easing for readiness or load.
    public var target: PlanWeekTarget
    public var ease: PlanEase?
    public var isFinished: Bool
    public var weeks: [PlanWeekProgress]
    /// The plan's length so far: a comeback grows by the weeks it repeats; `nil` when open-ended.
    public var totalWeeks: Int?
    /// This week's load goal in effort × minutes (pre-season, comeback); `nil` otherwise.
    public var load: PlanLoadTarget? = nil
    /// Last week's load, sessions and logged extras.
    public var lastWeekLoad: Double? = nil
    /// The verdict on last week, when the plan advances by it.
    public var gate: PlanGate? = nil
    public var anchor: PlanAnchor? = nil
    /// Plain lines under the week's focus: the baseline, the load goal, why the plan moved on or stayed.
    public var notes: [String] = []
    /// Two weeks of the off-season plan in a row went under half done: offer fewer days or keeping fit.
    public var offerLighterBreak = false
    /// The plan begins after this week (a break planned before the season's last match): the week, its extras and the
    /// day advice stay as without it.
    public var startsLater = false

    /// This week repeats last week's level.
    public var isRepeating: Bool { gate.map { !$0.advances } ?? false }

    /// The plan shapes this week.
    public var isRunning: Bool { !isFinished && !startsLater }

    /// Today shows the plan while it runs or waits to start, and a finished plan only in the week after its last one; a
    /// stored finished plan would otherwise keep a "Finished" card on Today for good.
    public var showsOnToday: Bool { !isFinished || totalWeeks.map { weekIndex <= $0 } ?? false }

    /// "Week 2 of 5", "Week 3" for an open-ended plan, or "Starts 7 December" before it begins.
    public func weekText(in language: AppLanguage = .current) -> String {
        if startsLater, let first = weeks.first {
            return BreakStrings.strings(language).startsOn(ScheduleFormat.dayMonth(first.start, language: language))
        }
        let s = L10n.plans(language)
        return totalWeeks.map { s.weekOf(min(weekIndex, $0 - 1) + 1, $0) } ?? s.week(weekIndex + 1)
    }

    /// "Pre-season build-up · Week 2 of 5" for Today.
    public func todayLine(in language: AppLanguage = .current) -> String {
        isFinished ? "\(title) · \(L10n.plans(language).finished)" : "\(title) · \(weekText(in: language))"
    }
}

public struct PlanSuggestion: Sendable, Hashable {
    public var plan: TrainingPlan
    public var title: String
    public var reason: String
}

/// Week-by-week templates and their bookkeeping. The numbers are app defaults derived from the
/// sources in docs/research/WEEK_PLANNING.md, not a validated programme.
public enum TrainingPlanner {
    /// No match for longer than this counts as a break.
    static let breakDays = 21
    /// A first match at most this far away starts a pre-season.
    static let preseasonMaxDays = 49
    /// Pre-season takes about this long before the next match; the break plan ends then.
    static let preseasonLeadDays = 35
    /// This long without football suggests easing back in.
    static let comebackDays = 14
    /// A dismissed suggestion stays quiet this long.
    static let dismissalDays = 14
    /// Without a known next match, a calendar whose last match is older than this says nothing.
    static let staleCalendarDays = 70

    // MARK: Templates

    /// The week's target for a player whose team trains `teamPerWeek` times (ignored during a break); the ambition
    /// shapes only the in-season extras (LEVEL_AND_OFFSEASON.md L3).
    public static func week(_ kind: TrainingPlanKind, index: Int, of total: Int?, teamPerWeek: Int,
                            ambition: LevelAmbition = .improve) -> PlanWeek {
        let t = PlanWeekTarget.self
        let focus: PlanFocus
        var target: PlanWeekTarget
        switch kind {
        case .preseason:
            let n = max(total ?? kind.defaultWeeks ?? 5, 2)
            if index >= n - 1 {
                focus = .sharpen
                target = t.init(strength: 1, conditioning: 1, upperCore: 0, mobility: 2, intervals: true, minutesScale: 0.7)
            } else if index == 0 {
                // PLANNING.md R8: weeks 1–2 are an aerobic base with two strength sessions to re-introduce it.
                focus = .base
                target = t.init(strength: 2, conditioning: 2, upperCore: 1, mobility: 2, intervals: false, minutesScale: 0.8)
            } else if index == 1 && n >= 4 {
                focus = .base
                target = t.init(strength: 2, conditioning: 2, upperCore: 1, mobility: 2, intervals: false)
            } else {
                focus = .build
                target = t.init(strength: 2, conditioning: 2, upperCore: 1, mobility: 2, intervals: true)
            }
        case .inSeason:
            focus = .maintain
            target = t.inSeason(teamPerWeek: teamPerWeek, ambition: ambition)
        case .seasonBreak:
            // PLANNING.md R10: one week off before a break of up to 3 weeks, two before a longer one; then the minimal
            // dose that held fitness, two short high-intensity sessions and one strength session a week (Spiering 2021;
            // Joo 2018; LEVEL_AND_OFFSEASON.md §2.3, decision 4.5 #5).
            if index < Self.rechargeWeeks(total) {
                focus = .recharge
                target = t.init(strength: 0, conditioning: 0, upperCore: 0, mobility: 2, intervals: false, minutesScale: 0.8,
                                teamPaused: true)
            } else {
                focus = .keepFit
                target = t.init(strength: 1, conditioning: 2, upperCore: 0, mobility: 1, intervals: true, teamPaused: true,
                                hardSessions: 2)
            }
        case .comeback:
            let n = max(total ?? kind.defaultWeeks ?? 3, 2)
            if index == 0 {
                focus = .easeIn
                target = t.init(strength: 1, conditioning: 1, upperCore: 0, mobility: 2, intervals: false, minutesScale: 0.7)
            } else if index >= n - 1 {
                focus = .backToNormal
                target = t.init(strength: 1, conditioning: 1, upperCore: 1, mobility: 2, intervals: true)
            } else {
                focus = .rebuild
                target = t.init(strength: 1, conditioning: 2, upperCore: 1, mobility: 2, intervals: false, minutesScale: 0.85)
            }
        }
        // Three or more team sessions already carry the running and the intensity.
        if !target.teamPaused && kind != .inSeason && teamPerWeek >= 3 {
            target.conditioning = max(0, target.conditioning - (teamPerWeek - 2))
            target.intervals = false
            target.hardSessions = 0
        }
        return PlanWeek(index: index, focus: focus, target: target)
    }

    /// Weeks off at the start of a break of `total` weeks (open-ended: one).
    static func rechargeWeeks(_ total: Int?) -> Int {
        guard let total else { return 1 }
        return total <= 3 ? 1 : 2
    }

    /// Fewer and easier sessions while readiness is off or the load is well above usual, graded the same way
    /// as the day advice and the week plan (`TrainingAdjustment`).
    public static func ease(_ target: PlanWeekTarget, readiness: ReadinessLevel, loadWellAbove: Bool) -> (PlanWeekTarget, PlanEase?) {
        ease(target, adjustment: TrainingAdjustment.decide(readiness: readiness, loadWellAbove: loadWellAbove))
    }

    public static func ease(_ target: PlanWeekTarget, adjustment: TrainingAdjustment,
                            focus: PlanFocus? = nil) -> (PlanWeekTarget, PlanEase?) {
        (adjustment.apply(target, focus: focus), adjustment.planEase)
    }

    // MARK: Progress

    /// `history` turns on the load-anchored plan (PLANNING.md R8–R11): the week's load goal, the gate that
    /// repeats a week that went badly, and the in-season week shape. Without it the weeks follow the calendar.
    public static func snapshot(_ plan: TrainingPlan, today: Date, teamPerWeek: Int, readiness: ReadinessLevel,
                                loadWellAbove: Bool, log: [ActivityLogEntry], calendar: Calendar = Trends.weekCalendar(),
                                language: AppLanguage = .current, history: PlanHistory? = nil,
                                adjustment: TrainingAdjustment? = nil, ambition: LevelAmbition = .improve,
                                matchDays: [Date] = []) -> PlanSnapshot {
        if plan.kind == .seasonBreak, let setup = plan.breakSetup {
            return breakSnapshot(plan, setup: setup, today: today, readiness: readiness, loadWellAbove: loadWellAbove, log: log,
                                 calendar: calendar, language: language, history: history, adjustment: adjustment, teamPerWeek: teamPerWeek,
                                 matchDays: matchDays)
        }
        let start = plan.startWeek(calendar)
        let index = max(0, weeksBetween(start, weekStart(today, calendar), calendar))
        func weekDate(_ i: Int) -> Date { calendar.date(byAdding: .weekOfYear, value: i, to: start) ?? start }
        let anchor: PlanAnchor? = history.map { h in
            plan.anchor ?? PlanProgress.anchor(start: plan.start, loads: h.loads, extras: log, usualWeek: nil, teamPerWeek: teamPerWeek,
                                               calendar: calendar)
        }
        let n = max(plan.weeks ?? plan.kind.defaultWeeks ?? 3, 2)
        let progresses = anchor != nil && (plan.kind == .preseason || plan.kind == .comeback)
        let maxLevel = plan.kind == .preseason ? max(0, n - 2) : n - 1

        func template(_ i: Int, level: Int) -> PlanWeek {
            switch plan.kind {
            case .preseason:
                return Self.week(.preseason, index: i >= n - 1 ? n - 1 : min(level, maxLevel), of: n, teamPerWeek: teamPerWeek)
            case .comeback:
                return Self.week(.comeback, index: min(level, n - 1), of: n, teamPerWeek: teamPerWeek)
            case .inSeason, .seasonBreak:
                return Self.week(plan.kind, index: plan.weeks.map { min(i, $0 - 1) } ?? i, of: plan.weeks, teamPerWeek: teamPerWeek,
                                 ambition: ambition)
            }
        }
        func counts(_ goal: PlanWeekTarget, _ i: Int) -> (done: Int, skipped: Int) {
            let entries = log.filter { weekStart($0.day(in: calendar), calendar) == weekDate(i) }
            var done = 0
            for slot in ActivitySlot.allCases {
                done += min(goal.count(slot), entries.filter { $0.done && !$0.isAbortedAttempt && $0.kind.slot == slot }.count)
            }
            return (done, min(max(0, goal.total - done), entries.filter { !$0.done }.count))
        }

        // Levels: the calendar week, or one step only after a week that passed the gate.
        var levels = [0]
        var gates: [PlanGate?] = [nil]
        var finishIndex: Int? = plan.weeks
        if progresses, let history, let anchor {
            finishIndex = plan.kind == .preseason ? n : nil
            let lastJudged = plan.kind == .preseason ? min(index, n - 1) : index
            var i = 1
            while i <= lastJudged {
                let reached = levels[i - 1]
                let goal = template(i - 1, level: reached).target
                let verdict = PlanProgress.judge(weekIndex: i - 1, weekStart: weekDate(i - 1), planned: goal.total,
                                                 done: counts(goal, i - 1).done,
                                                 target: PlanProgress.loadTarget(plan, anchor: anchor, index: i - 1, level: reached),
                                                 anchor: anchor, history: history, extras: log, calendar: calendar)
                if plan.kind == .comeback && ((reached == maxLevel && verdict.advances) || i >= n + PlanProgress.maximumExtraWeeks) {
                    finishIndex = i
                    break
                }
                levels.append(min(maxLevel, verdict.advances ? reached + 1 : reached))
                // The pre-season's last week tapers whatever the gate said, so it neither moves on nor repeats.
                gates.append(plan.kind == .preseason && i == n - 1 ? nil : verdict)
                i += 1
            }
        } else if index > 0 {
            levels = Array(0...index)
            gates = Array(repeating: nil, count: index + 1)
        }
        func level(_ i: Int) -> Int {
            if i < levels.count { return levels[i] }
            let projected = (levels.last ?? 0) + (i - levels.count + 1)
            return progresses ? min(maxLevel, projected) : projected
        }
        let repeats = gates.compactMap { $0 }.filter { !$0.advances }.count
        let total: Int? = finishIndex ?? (plan.kind == .comeback && progresses ? n + min(repeats, PlanProgress.maximumExtraWeeks) : plan.weeks)
        let finished = total.map { index >= $0 } ?? false
        let shownIndex = total.map { min(index, $0 - 1) } ?? index
        let currentLevel = level(shownIndex)
        let week = template(shownIndex, level: currentLevel)

        var base = week.target
        var notes: [String] = []
        if !finished, plan.kind == .inSeason, let history {
            let shaped = inSeasonShape(base, history: history, teamPerWeek: teamPerWeek, today: today, calendar: calendar)
            base = shaped.target
            if let note = shaped.note { notes.append(note.text(language, calendar: calendar)) }
        }
        let adjustment = (adjustment ?? TrainingAdjustment.decide(readiness: readiness, loadWellAbove: loadWellAbove))
            .respectingBreaks(running: plan.kind, wellness: [], now: today, calendar: calendar)
        let (target, ease) = finished ? (week.target, nil) : Self.ease(base, adjustment: adjustment, focus: week.focus)

        var load: PlanLoadTarget?
        var lastWeekLoad: Double?
        let gate = index < gates.count ? gates[index] : nil
        if let anchor, let history, !finished {
            if progresses { load = PlanProgress.loadTarget(plan, anchor: anchor, index: index, level: currentLevel) }
            if index >= 1 { lastWeekLoad = PlanProgress.weekLoad(weekDate(index - 1), loads: history.loads, extras: log, calendar: calendar) }
            notes = planNotes(plan, anchor: anchor, history: history, index: index, n: n, load: load, lastWeekLoad: lastWeekLoad,
                              gate: gate, language: language) + notes
        }

        let last = total.map { $0 - 1 } ?? index + 1
        let first = total == nil ? max(0, index - 7) : 0
        let weeks: [PlanWeekProgress] = first > last ? [] : (first...last).map { i in
            let weekTemplate = template(i, level: level(i))
            let goal = i == index ? target : weekTemplate.target
            let (done, skipped) = counts(goal, i)
            let state: PlanWeekProgress.State
            if i == index && !finished {
                state = .current
            } else if i > index {
                state = .upcoming
            } else if weekTemplate.focus == .recharge {
                state = .rest
            } else if done >= goal.total {
                state = .done
            } else {
                state = done > 0 ? .partial : .missed
            }
            let repeated = i < gates.count && gates[i].map { !$0.advances } == true
            return PlanWeekProgress(index: i, start: weekDate(i), focus: weekTemplate.focus, planned: goal.total, done: done,
                                    skipped: skipped, state: state, repeated: repeated)
        }
        var shaped = target
        if !finished {
            // The week plan's seven days reach into next week: those days follow the plan's next week, or the usual caps
            // when the plan ends with this one. Today's easing stays with this week (WEEK_PLANNING.md §6).
            if total.map({ index + 1 < $0 }) ?? true {
                var next = template(index + 1, level: level(index + 1)).target
                if plan.kind == .inSeason, let history, let nextStart = calendar.date(byAdding: .day, value: 7, to: weekDate(index)) {
                    next = inSeasonShape(next, history: history, teamPerWeek: teamPerWeek, today: nextStart, calendar: calendar).target
                }
                shaped.nextWeek = next
            } else {
                shaped.nextWeek = .unplanned(teamPerWeek: teamPerWeek, ambition: ambition)
                shaped.endsThisWeek = true
            }
        }
        var snapshot = PlanSnapshot(plan: plan, title: title(plan, calendar: calendar, language: language), weekIndex: index,
                                    week: week, target: shaped, ease: ease, isFinished: finished, weeks: weeks, totalWeeks: total)
        snapshot.load = load
        snapshot.lastWeekLoad = lastWeekLoad
        snapshot.gate = finished ? nil : gate
        snapshot.anchor = progresses ? anchor : nil
        snapshot.notes = finished ? [] : notes
        return snapshot
    }

    /// The team does not train while a break plan runs (WEEK_PLANNING.md §6: the team's schedule is ignored during a break):
    /// from the break's first week to its last, as `snapshot` counts them (`isRunning` with a team-paused target). A cheap
    /// check for the day advice, the extras library, the load target and the after-training card, which read it often.
    public static func pausesTeam(_ plan: TrainingPlan?, today: Date, calendar: Calendar = Trends.weekCalendar()) -> Bool {
        guard let plan, plan.kind == .seasonBreak else { return false }
        let index = weeksBetween(plan.startWeek(calendar), weekStart(today, calendar), calendar)
        // A plain break template counts its first week as running even before it starts; a planned break waits for it.
        if index < 0 && plan.breakSetup != nil { return false }
        return plan.weeks.map { max(0, index) < $0 } ?? true
    }

    /// How far ahead `teamPause` looks. A design choice: the watch plans its prompts a week ahead and the phone sends a newer
    /// pause each time the app starts or comes back to the front.
    public static let teamPauseLookaheadWeeks = 26

    /// The weeks from today's on in which `pausesTeam` holds, as one stretch, for the watch: it skips its training-time
    /// prompts there without knowing the plan. `nil` when no week in `teamPauseLookaheadWeeks` is paused; a longer break
    /// ends at that horizon.
    public static func teamPause(_ plan: TrainingPlan?, from today: Date, calendar: Calendar = Trends.weekCalendar()) -> DateInterval? {
        let thisWeek = weekStart(today, calendar)
        var start: Date?
        for i in 0...teamPauseLookaheadWeeks {
            guard let week = calendar.date(byAdding: .weekOfYear, value: i, to: thisWeek) else { break }
            let paused = i < teamPauseLookaheadWeeks && pausesTeam(plan, today: week, calendar: calendar)
            if paused && start == nil { start = week }
            if !paused, let start { return DateInterval(start: start, end: week) }
        }
        return nil
    }

    /// The plan with its anchor; a plan saved before anchors existed gets one from the history before its start.
    public static func anchored(_ plan: TrainingPlan, loads: [SessionLoad], extras: [ActivityLogEntry], usualWeek: Double?,
                                fitness: HeartRateAtSpeed? = nil, teamPerWeek: Int? = nil,
                                calendar: Calendar = Trends.weekCalendar()) -> TrainingPlan {
        guard plan.anchor == nil else { return plan }
        var copy = plan
        copy.anchor = PlanProgress.anchor(start: plan.start, loads: loads, extras: extras, usualWeek: usualWeek, fitness: fitness,
                                          teamPerWeek: teamPerWeek, calendar: calendar)
        return copy
    }

    /// PLANNING.md R9: no extra running in a week with two matches; one hard session in a week without a match
    /// and with at most one team training, or after three weeks with at most one hard day and no match.
    static func inSeasonShape(_ target: PlanWeekTarget, history: PlanHistory, teamPerWeek: Int, today: Date,
                              calendar: Calendar) -> (target: PlanWeekTarget, note: InSeasonNote?) {
        let thisWeek = weekStart(today, calendar)
        let next = calendar.date(byAdding: .day, value: 7, to: thisWeek) ?? thisWeek
        let matchDays = Set(history.matchDays.map { calendar.startOfDay(for: $0) })
        let thisWeeksMatches = matchDays.filter { $0 >= thisWeek && $0 < next }.sorted()
        var t = target
        if thisWeeksMatches.count >= 2 {
            t.conditioning = 0
            t.intervals = false
            t.hardSessions = 0
            return (t, .twoMatches(thisWeeksMatches))
        }
        let threeWeeksAgo = calendar.date(byAdding: .day, value: -21, to: thisWeek) ?? thisWeek
        let quiet = history.loads.contains { $0.start < threeWeeksAgo }
            && !matchDays.contains { $0 >= threeWeeksAgo && $0 < thisWeek }
            && PlanProgress.hardDaysPerWeek(history.loads, matchLoad: history.matchLoad, now: today, weeks: 3, calendar: calendar)
                .allSatisfy { $0 <= 1 }
        if thisWeeksMatches.isEmpty && (teamPerWeek <= 1 || quiet) {
            t.conditioning = max(1, t.conditioning)
            t.intervals = true
            t.hardSessions = max(1, t.hardSessions)
            return (t, .lowExposure)
        }
        return (t, nil)
    }

    enum InSeasonNote: Equatable {
        case twoMatches([Date])
        case lowExposure

        func text(_ language: AppLanguage, calendar: Calendar) -> String {
            let p = L10n.planning(language)
            switch self {
            case .twoMatches(let days):
                let names = days.map { L10n.load(language).weekdays[calendar.component(.weekday, from: $0) - 1] }
                return p.twoMatchWeek(names.joined(separator: ", "))
            case .lowExposure:
                return p.lowExposureWeek
            }
        }
    }

    static func planNotes(_ plan: TrainingPlan, anchor: PlanAnchor, history: PlanHistory, index: Int, n: Int, load: PlanLoadTarget?,
                          lastWeekLoad: Double?, gate: PlanGate?, language: AppLanguage) -> [String] {
        let p = L10n.planning(language)
        var lines: [String] = []
        func tens(_ value: Double) -> Int { Int((value / 10).rounded()) * 10 }
        switch plan.kind {
        case .preseason, .comeback:
            let b = tens(anchor.baseline)
            if anchor.isTypical, let team = anchor.typicalTeamSessions, team != LevelDefaults.fallbackTeamSessions {
                lines.append(TeamLevelStrings.strings(language).baselineTypicalTeam(b, team))
            } else {
                lines.append(anchor.isTypical ? p.baselineTypical(b) : p.baselineOwn(b, anchor.baselineWeeks))
            }
            if let load {
                let goal = p.weekGoal(tens(load.low), tens(load.high))
                lines.append(lastWeekLoad.map { goal + " " + p.lastWeek(tens($0)) } ?? goal)
            }
            if let gate {
                switch gate.reason {
                case .completed:
                    lines.append(p.gateMovesOn(Int((min(gate.completedShare, 1) * 100).rounded())))
                case .tooLittle:
                    // 69.6 % must not read as the 70 % that moves the plan on.
                    let percent = min(Int((gate.completedShare * 100).rounded()), PlanningNumbers.completionPercent - 1)
                    lines.append(p.gateTooLittle(percent))
                case .redDays:
                    lines.append(p.gateRedDays(gate.redDays))
                case .effort:
                    lines.append(p.gateEffort(Int((gate.effort ?? 0).rounded()), Int((gate.usualEffort ?? 0).rounded())))
                }
            }
            if plan.kind == .preseason {
                if index >= n - 1 { lines.append(p.taperWeek) }
                if index == 0 && anchor.weekOneShare < PlanProgress.weekOneShare { lines.append(p.driftStart(anchor.longestGapDays)) }
                if n <= 3 && index == 0 { lines.append(p.compressed) }
            } else if index == 0 {
                lines.append(p.comebackWeekOne)
            }
            if let before = anchor.fitnessAtStart, let now = history.fitnessNow, let speed = anchor.fitnessSpeedKmh {
                lines.append(p.fitnessMarker(Format.number(speed, digits: 1, language: language), Int(before.rounded()), Int(now.rounded())))
            }
        case .seasonBreak:
            lines.append(index < rechargeWeeks(plan.weeks) ? p.rechargeWeek : p.keepFitWeek)
        case .inSeason:
            break
        }
        return lines
    }

    public static func title(_ plan: TrainingPlan, calendar: Calendar = .current, language: AppLanguage = .current) -> String {
        title(plan.kind, start: plan.start, calendar: calendar, language: language)
    }

    /// The break is called a winter break when it starts between November and March.
    public static func title(_ kind: TrainingPlanKind, start: Date, calendar: Calendar = .current,
                             language: AppLanguage = .current) -> String {
        let s = L10n.plans(language)
        guard kind == .seasonBreak else { return s.titles[kind] ?? kind.rawValue }
        let month = calendar.gregorian.component(.month, from: start)
        return [11, 12, 1, 2, 3].contains(month) ? s.titleWinterBreak : s.titleOffSeason
    }

    // MARK: Suggestion from the fixtures

    /// The plan that fits the fixture calendar, or `nil` when it already runs, was turned down lately
    /// or the calendar does not tell. `lastFootball` is the last recorded training or match.
    public static func suggest(today: Date, fixtures: [Fixture], recordedMatches: [Date], lastFootball: Date?,
                               current: TrainingPlan?, dismissed: PlanDismissal?, calendar: Calendar = Trends.weekCalendar(),
                               language: AppLanguage = .current) -> PlanSuggestion? {
        let s = L10n.plans(language)
        let day = calendar.startOfDay(for: today)
        let matchDays = Set(fixtures.map { calendar.startOfDay(for: $0.kickoff(in: calendar)) } + recordedMatches.map { calendar.startOfDay(for: $0) })
        let next = matchDays.filter { $0 >= day }.min()
        let last = matchDays.filter { $0 < day }.max()
        let toNext = next.map { days(day, $0, calendar) }
        let sinceLast = last.map { days($0, day, calendar) }
        let sinceFootball = lastFootball.map { days(calendar.startOfDay(for: $0), day, calendar) }
        let thisWeek = weekStart(day, calendar)

        // L5: a break planned up to the first team training hands over to pre-season there.
        if let current, current.kind == .seasonBreak, let teamStart = current.breakSetup?.teamStart {
            let teamWeek = weekStart(teamStart, calendar)
            let first = current.breakSetup?.firstMatch.map { calendar.startOfDay(for: $0) } ?? next
            if thisWeek >= teamWeek, let first, first > day {
                let range = TrainingPlanKind.preseasonWeeksAfterBreak
                let weeks = min(max(weeksBetween(teamWeek, weekStart(first, calendar), calendar), range.lowerBound), range.upperBound)
                let plan = TrainingPlan(kind: .preseason, start: teamWeek, weeks: weeks)
                if let dismissed, dismissed.kind == .preseason, days(calendar.startOfDay(for: dismissed.day), day, calendar) < dismissalDays {
                    return nil
                }
                return PlanSuggestion(plan: plan, title: title(plan, calendar: calendar, language: language),
                                      reason: BreakStrings.strings(language).reasonTeamPreseason(weeks))
            }
        }

        let plan: TrainingPlan
        let reason: String
        // "First match in 3 weeks" quotes the time to the match, not the plan's calendar weeks (which count this one).
        let weeksToMatch = toNext.map { max(1, Int((Double($0) / 7).rounded())) } ?? 0
        if let toNext, toNext <= breakDays {
            if let sinceFootball, sinceFootball >= comebackDays {
                let weeks = comebackWeeks(daysOff: sinceFootball)
                plan = TrainingPlan(kind: .comeback, start: thisWeek, weeks: weeks)
                reason = s.reasonComeback(sinceFootball, weeks)
            } else {
                plan = TrainingPlan(kind: .inSeason, start: thisWeek, weeks: nil)
                reason = s.reasonInSeason
            }
        } else if let toNext, toNext <= preseasonMaxDays, let next {
            let range = TrainingPlanKind.preseasonWeeks
            let weeks = min(max(weeksBetween(thisWeek, weekStart(next, calendar), calendar), range.lowerBound), range.upperBound)
            plan = TrainingPlan(kind: .preseason, start: thisWeek, weeks: weeks)
            reason = s.reasonPreseason(weeksToMatch)
        } else if let toNext {
            let weeks = max(1, (toNext - preseasonLeadDays) / 7)
            plan = TrainingPlan(kind: .seasonBreak, start: thisWeek, weeks: weeks)
            reason = s.reasonBreakUntil(weeksToMatch)
        } else if let sinceLast, sinceLast <= staleCalendarDays {
            plan = TrainingPlan(kind: .seasonBreak, start: thisWeek, weeks: nil)
            reason = s.reasonBreak
        } else {
            return nil
        }

        if let current {
            let index = weeksBetween(current.startWeek(calendar), thisWeek, calendar)
            let running = current.weeks.map { index < $0 } ?? true
            if current.kind == plan.kind && running { return nil }
            // A finite plan runs to its end; only open-ended ones give way to the next phase.
            if running && current.weeks != nil { return nil }
        }
        if let dismissed, dismissed.kind == plan.kind, days(calendar.startOfDay(for: dismissed.day), day, calendar) < dismissalDays {
            return nil
        }
        return PlanSuggestion(plan: plan, title: title(plan, calendar: calendar, language: language), reason: reason)
    }

    /// PLANNING.md R11: 14–20 days off → 2 weeks, 21–41 → 3, 42 or more → 4 (Mohr 2020's 3–5 weeks after about
    /// eight weeks off, scaled down for shorter breaks; app default).
    public static func comebackWeeks(daysOff: Int) -> Int {
        switch daysOff {
        case ..<21: 2
        case ..<42: 3
        default: 4
        }
    }

    // MARK: Calendar helpers

    static func weekStart(_ date: Date, _ calendar: Calendar) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    static func weeksBetween(_ a: Date, _ b: Date, _ calendar: Calendar) -> Int {
        Int((Double(days(a, b, calendar)) / 7).rounded(.down))
    }

    static func days(_ a: Date, _ b: Date, _ calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
    }
}
