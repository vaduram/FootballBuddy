import Foundation

public enum TrainingType: String, Sendable, Equatable, CaseIterable {
    case matchDay
    case recovery
    case activation
    case light
    case moderate
    case main

    public var title: String { title(in: .current) }
    public var detail: String { detail(in: .current) }

    public func title(in language: AppLanguage) -> String {
        let s = L10n.strings(language)
        return switch self {
        case .matchDay: s.typeMatchDay
        case .recovery: s.typeRecovery
        case .activation: s.typeActivation
        case .light: s.typeLight
        case .moderate: s.typeModerate
        case .main: s.typeMain
        }
    }

    public func detail(in language: AppLanguage) -> String {
        let s = L10n.strings(language)
        return switch self {
        case .matchDay: s.detailMatchDay
        case .recovery: s.detailRecovery
        case .activation: s.detailActivation
        case .light: s.detailLight
        case .moderate: s.detailModerate
        case .main: s.detailMain
        }
    }

    var intensity: Int {
        switch self {
        case .matchDay: 4
        case .recovery: 0
        case .activation, .light: 1
        case .moderate: 2
        case .main: 3
        }
    }

    var oneStepDown: TrainingType {
        switch self {
        case .main: .moderate
        case .moderate: .light
        case .light: .recovery
        case .matchDay, .recovery, .activation: self
        }
    }
}

public struct TrainingAdvice: Sendable, Equatable {
    public var type: TrainingType
    /// Why, in plain words, so the player can judge and ignore it.
    public var reasons: [String]
    public var tip: String
    /// "Match in 4 days: room for your hardest session." and the same without the promise, for a day that ends lower.
    var matchRoom: MatchRoom? = nil

    struct MatchRoom: Sendable, Equatable {
        var full: String
        var plain: String
    }

    /// The room for the hardest session is promised only while the day stays a main day.
    mutating func keepMatchRoomHonest() {
        guard type != .main, let room = matchRoom, let index = reasons.firstIndex(of: room.full) else { return }
        reasons[index] = room.plain
    }
}

public struct DayContext: Sendable {
    public var today: Date
    public var lastMatch: Date?
    public var nextMatch: Date?
    public var readiness: Readiness
    public var lastNightHours: Double?
    public var load: LoadTrend
    /// "vs FK Dubina" when the next match is a known fixture; named in the reasons.
    public var nextMatchLabel: String?
    /// The team training on this day, if the schedule has one.
    public var teamSession: TeamSession?
    /// The whole team schedule, to tell team days from free days and find the week's hard team day.
    public var schedule: WeeklySchedule?
    /// Hard-day streak and leftover fatigue (HardDays.swift); `nil` keeps the schedule-only rules.
    public var memory: TrainingMemory?
    /// The player marked the next match as important: the week before it tapers (PLANNING.md R7).
    public var nextMatchImportant = false
    /// Readiness trend and under-load (ReadinessAdjustment.swift, R13); `nil` keeps today's readiness rule only.
    public var adjustment: TrainingAdjustment?
    /// Today in a running off-season plan (`PlanSnapshot.breakDay`, L20): on days at least three days from both matches the
    /// day advice takes its type from it. `nil` without a running break plan.
    public var breakDay: BreakDayKind?
    /// Where the player is in an illness and the test session after it (IllnessReturn.swift); `.none` keeps the rules above.
    public var illnessStage: IllnessReturn.Stage = .none

    public init(today: Date, lastMatch: Date?, nextMatch: Date?, readiness: Readiness, lastNightHours: Double?, load: LoadTrend,
                nextMatchLabel: String? = nil) {
        self.today = today
        self.lastMatch = lastMatch
        self.nextMatch = nextMatch
        self.readiness = readiness
        self.lastNightHours = lastNightHours
        self.load = load
        self.nextMatchLabel = nextMatchLabel
    }
}

/// Transparent rules from docs/research/SPORTS_SCIENCE.md, table 6.2. No validated model for
/// amateurs exists, so every rule says why it applied.
public enum DayPlanner {
    public static let veryShortNightHours = ReadinessCalculator.acuteShortNightHours
    public static let congestedMatchDays = 4

    public static func advise(_ c: DayContext, calendar: Calendar, language: AppLanguage = .current) -> TrainingAdvice {
        let s = L10n.strings(language)
        let today = calendar.startOfDay(for: c.today)
        let sinceMatch = c.lastMatch.flatMap { days(from: $0, to: today, calendar) }
        let toMatch = c.nextMatch.flatMap { days(from: today, to: $0, calendar) }
        var reasons: [String] = []
        var type: TrainingType
        var matchRoom: TrainingAdvice.MatchRoom?
        let opponent = c.nextMatchLabel.map { " (\($0))" } ?? ""

        // An ill day rests, whatever the schedule or the signs say.
        if c.readiness.ill {
            var illReasons = [L10n.readiness(language).reasonIll]
            if case .ill(.wholeBody) = c.illnessStage { illReasons.append(L10n.safety(language).wholeBodyAdvice) }
            return TrainingAdvice(type: .recovery, reasons: illReasons, tip: s.warmUpTip)
        }
        if c.illnessStage == .stoppedToday {
            return TrainingAdvice(type: .recovery, reasons: [L10n.safety(language).stoppedToday], tip: s.warmUpTip)
        }
        let holdBack = c.illnessStage.holdsBack

        // Schedule around matches. A match recorded today wins over today's planned date,
        // which stays set after the final whistle.
        if sinceMatch == 0 {
            type = .recovery
            reasons.append(s.reasonPlayedToday)
        } else if toMatch == 0 {
            var matchReasons = [s.reasonMatchToday(opponent)]
            if let memory = c.memory, memory.hardDays.streak >= memory.limits.light {
                matchReasons.append(L10n.load(language).reasonMatchAfterStreak(memory.hardDays.streak))
            }
            if holdBack {
                return TrainingAdvice(type: .light, reasons: matchReasons + [L10n.safety(language).testSessionReason], tip: s.warmUpTip)
            }
            return TrainingAdvice(type: .matchDay, reasons: matchReasons, tip: s.warmUpTip)
        } else if sinceMatch == 1 {
            if let match = c.memory?.lastMatch, match.isShortAppearance, calendar.isDate(match.day, inSameDayAs: c.lastMatch ?? match.day) {
                type = .moderate
                reasons.append(L10n.load(language).reasonTopUp(Int(match.minutes.rounded())))
            } else {
                type = .recovery
                reasons.append(s.reasonDayAfterMatch)
            }
        } else if toMatch == 1 {
            type = .activation
            reasons.append(s.reasonMatchTomorrow(opponent))
            if c.teamSession == nil { reasons.append(L10n.planning(language).reasonSoloActivation) }
        } else if sinceMatch == 2 {
            if c.teamSession != nil {
                type = .moderate
                reasons.append(L10n.load(language).reasonTeamAfterMatch)
            } else {
                type = .light
                reasons.append(s.reasonTwoDaysAfterMatch)
            }
        } else if toMatch == 2 {
            type = .moderate
            reasons.append(s.reasonMatchInTwoDays(opponent))
        } else {
            let base = DayBase.ordinary(c, today: today, toMatch: toMatch, calendar: calendar, language: language)
            type = base.type
            if let toMatch {
                let plain = L10n.load(language).reasonMatchInDaysPlain(toMatch, opponent)
                if base.type == .main {
                    matchRoom = TrainingAdvice.MatchRoom(full: s.reasonMatchInDays(toMatch, opponent), plain: plain)
                    reasons.append(s.reasonMatchInDays(toMatch, opponent))
                } else {
                    reasons.append(plain)
                }
            } else {
                reasons.append(s.reasonNoMatchSoon)
            }
            reasons += base.reasons
        }
        let scheduleType = type
        if c.nextMatchImportant, let toMatch, (1...MatchTaper.windowDays).contains(toMatch) {
            reasons.append(L10n.planning(language).reasonTaper(toMatch, opponent))
        }

        if let last = c.lastMatch, let next = c.nextMatch, let since = sinceMatch, let to = toMatch,
           since >= 1, to >= 1, let gap = days(from: last, to: next, calendar), gap <= congestedMatchDays {
            type = to == 1 ? .activation : .recovery
            reasons.append(s.reasonCongested(gap))
        }

        if let memory = c.memory, let call = RestDayCall.decide(memory, readiness: c.readiness),
           call.ceiling.intensity < type.intensity {
            type = call.ceiling
            reasons += call.reasons(memory, calendar: calendar, language: language)
        }

        // Readiness
        switch c.readiness.level {
        case .orange:
            let lowered = type.oneStepDown
            if lowered != type {
                type = lowered
                reasons.append(s.reasonOneSignOff)
            }
        case .red:
            // At most light, and never easier than one sign off: a day that is already light goes one step down too.
            if type.intensity > TrainingType.light.intensity {
                type = .light
            } else {
                type = type.oneStepDown
            }
            reasons.append(s.reasonSeveralSignsOff)
        case .unknown:
            reasons.append(s.reasonNotEnoughData)
        case .green:
            break
        }

        // Readiness trend (PLANNING.md R13): two red mornings make a recovery day; a run of off mornings rules out the main day.
        if let adjustment = c.adjustment {
            let p = L10n.planning(language)
            if adjustment.causes.contains(.redTwoMornings), type.intensity > TrainingType.recovery.intensity {
                type = .recovery
                reasons.append(p.reasonRedTwoMornings)
            } else if case .offMornings(let n)? = adjustment.causes.first(where: \.isOffMornings),
                      type.intensity > TrainingType.moderate.intensity {
                type = .moderate
                reasons.append(p.reasonOffMornings(n))
            }
        }

        if let hours = c.lastNightHours, ReadinessCalculator.isShortNight(hours), type.intensity > TrainingType.light.intensity {
            type = .light
            reasons.append(s.reasonShortNight(ReadinessCalculator.hoursText(hours, language: language)))
        }

        if c.load.isWellAbove, type.intensity > TrainingType.moderate.intensity {
            type = .moderate
            reasons.append(s.reasonLoadWellAbove)
        }

        // Work comes back after two weeks under the usual load with every sign normal (R13): a free day can be harder.
        // Not in the 7 days before an important match: the taper decides those (R7).
        let tapering = c.nextMatchImportant && (1...MatchTaper.windowDays).contains(toMatch ?? 0)
        if c.adjustment?.addBack == true, !tapering, c.readiness.level == .green, c.teamSession == nil, type == .moderate,
           scheduleType == .moderate, (toMatch ?? 99) >= 3, (sinceMatch ?? 99) >= 3 {
            type = .main
            reasons.append(L10n.planning(language).reasonAddBack)
        }

        if let session = c.teamSession, sinceMatch != 0 {
            reasons.append(L10n.schedule(language).reasonTeamTrainingToday(session.timeText(in: language)))
            if type.intensity >= scheduleType.intensity, let to = toMatch, let share = MatchTaper.teamCeilingShare(toMatch: to) {
                // PLANNING.md R7/R2: on the team days just before a match, a ceiling for the player's own effort.
                reasons.append(L10n.planning(language).reasonTeamCeiling(to, Int((share * 100).rounded())))
            }
            if type.intensity < scheduleType.intensity {
                // Never "skip the team session": say how to go there instead (PLANNING.md R1 step 5).
                if type == .recovery {
                    reasons.append(L10n.load(language).reasonTeamRecovery)
                } else if let effort = TargetLoad.band(type)?.effort {
                    reasons.append(L10n.load(language).reasonTeamOwnEffort(effort.lowerBound, effort.upperBound))
                }
            }
        }

        // After an illness: no match load and no hard session until the test session and its checks are done or declined.
        if holdBack {
            if type.intensity > TrainingType.light.intensity { type = .light }
            reasons.append(L10n.safety(language).testSessionReason)
        }

        var advice = TrainingAdvice(type: type, reasons: reasons, tip: s.warmUpTip, matchRoom: matchRoom)
        advice.keepMatchRoomHonest()
        return advice
    }

    public static var tip: String { L10n.s.warmUpTip }

    private static func days(from: Date, to: Date, _ calendar: Calendar) -> Int? {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day
    }
}
