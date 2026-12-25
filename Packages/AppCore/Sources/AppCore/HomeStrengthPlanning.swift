import Foundation

// When a home strength session fits and at what level (docs/research/HOME_STRENGTH.md §4). The library's rules decide the
// match calendar, illness, readiness, load and pain (`WorkoutRules.evaluate`); the windows, weekly maximums and the
// neighbours (Nordic, Copenhagen, gym legs, the body-area cards) are app choices added here.

public enum HomeBlock: Sendable, Hashable {
    /// The library's reason.
    case workout(WorkoutBlock)
    /// The area was trained today or yesterday.
    case areaRecently
    /// The week's home strength sessions are done.
    case weekDone
    /// A Nordic today or yesterday.
    case nordic
    /// Leg strength in the gym next to this day.
    case gymLegs
    /// The Copenhagen card, or a gym set with it, today.
    case copenhagenDay

    public func text(language: AppLanguage = .current) -> String {
        let s = HomeStrengthStrings.strings(language)
        return switch self {
        case .workout(let block): WorkoutFormat.block(block, language: language)
        case .areaRecently: s.blockAreaRecently
        case .weekDone: s.blockWeekDone
        case .nordic: s.blockNordic
        case .gymLegs: s.blockGymLegs
        case .copenhagenDay: s.blockCopenhagen
        }
    }
}

public struct HomePermit: Sendable, Hashable {
    public var limits: HomeLimits
    public var timing: WorkoutTiming?
}

public enum HomeAvailability: Sendable, Hashable {
    case allowed(HomePermit)
    case blocked(HomeBlock)

    public var permit: HomePermit? {
        if case .allowed(let permit) = self { return permit }
        return nil
    }

    public var block: HomeBlock? {
        if case .blocked(let block) = self { return block }
        return nil
    }
}

public struct HomeProgress: Sendable, Hashable {
    /// 1...3.
    public var level: Int
    /// Completed sessions towards the next level.
    public var completed: Int
    /// Sessions since the last break of 14 days or more.
    public var exposures: Int
    public var lastDone: Date?
}

public struct HomeSession: Sendable, Hashable {
    /// `nil` when no area is picked or none fits the day.
    public var routine: HomeRoutine?
    public var blocked: [BodyRegion: HomeBlock]
    public var timing: WorkoutTiming?
}

extension HomeStrength {
    public static let sessionsToAdvance = 4
    public static let targetEffort = 3...5
    public static let weeklySessions = 3
    public static let weeklySessionsBusyTeam = 2
    static let groinFirstSessions = 2
    static let groinFirstDaysBefore = 4
    static let copenhagenDays = 3

    /// The body-area card that trains the area: its sessions count for the area and the other way round.
    static func card(_ area: BodyRegion) -> WorkoutID? {
        switch area {
        case .ankle: .ankleBalance
        case .calf: .calfStrength
        case .knee: .kneeStrength
        case .lowerBack: .backTrunk
        default: nil
        }
    }

    static func area(of card: WorkoutID) -> BodyRegion? { areas.first { self.card($0) == card } }

    static func window(_ area: BodyRegion) -> MatchWindow {
        switch area {
        case .ankle, .lowerBack: MatchWindow(before: 2, after: 1)
        case .knee, .hamstring: MatchWindow(before: 3, after: 3)
        default: MatchWindow(before: 2, after: 2)
        }
    }

    static func weeklyMax(_ area: BodyRegion, inSeason: Bool) -> Int {
        switch area {
        case .ankle, .lowerBack: 3
        case .hip, .calf, .groin: inSeason ? 2 : 3
        default: inSeason ? 1 : 2
        }
    }

    static func covers(_ entry: ActivityLogEntry, _ area: BodyRegion) -> Bool {
        entry.home?.areas.contains(area) == true || card(area).map { entry.counts(as: $0) } == true
    }
}

extension WorkoutPlanner {
    public func homeProgress(_ area: BodyRegion, offset: Int = 0) -> HomeProgress {
        let today = day(offset)
        let mornings = Set(redMornings.map { calendar.startOfDay(for: $0) })
        let done = log.filter {
            $0.done && !$0.isShortTry && HomeStrength.covers($0, area) && calendar.startOfDay(for: $0.day(in: calendar)) <= today
        }.sorted { $0.day < $1.day }
        func days(_ a: Date, _ b: Date) -> Int { calendar.dateComponents([.day], from: a, to: b).day ?? 0 }

        var level = 1, completed = 0, exposures = 0, advancedLast = false
        var last: Date?
        for entry in done {
            let date = calendar.startOfDay(for: entry.day(in: calendar))
            if let last, days(last, date) >= WorkoutProgression.restartGapDays {
                level = max(1, level - 1)
                completed = 0
                exposures = 0
            }
            last = date
            exposures += 1
            advancedLast = false
            // A body-area card keeps the area going but has levels of its own.
            guard entry.home?.level(of: area) == level else { continue }
            let nextMorning = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            let rating = entry.effortEstimated == true ? nil : entry.effort
            if entry.partial == true || (rating ?? 0) > HomeStrength.targetEffort.upperBound || mornings.contains(nextMorning) {
                completed = 0
            } else if rating != nil {
                completed += 1
            }
            if completed >= HomeStrength.sessionsToAdvance && level < HomeStrength.levelCount {
                level += 1
                completed = 0
                advancedLast = true
            }
        }
        if let last, days(last, today) >= WorkoutProgression.restartGapDays {
            level = max(1, level - 1)
            completed = 0
            exposures = 0
        } else if advancedLast && (pain[area] ?? 0) >= 1 {
            level -= 1
        }
        return HomeProgress(level: level, completed: completed, exposures: exposures, lastDone: last)
    }

    public func homeAvailability(_ area: BodyRegion, settings: HomeStrengthSettings, offset: Int = 0) -> HomeAvailability {
        let context = context(offset), history = history(offset)
        let to = context.daysToMatch, since = context.daysSinceMatch
        let progress = homeProgress(area, offset: offset)
        let inSeason = (to ?? 99) <= 7 || (since ?? 99) <= 7

        var limits = HomeLimits()
        limits.noHops = (since ?? 99) < 2 || (since == 2 && context.teamSession)
        limits.noCalfBackpack = (to ?? 99) < 3
        let copenhagenCap = inSeason ? 1 : 2
        limits.noCopenhagen = (to ?? 99) < HomeStrength.copenhagenDays || (since ?? 99) < HomeStrength.copenhagenDays
            || history.count(WorkoutCategory.copenhagen) >= copenhagenCap || (context.pain[.knee] ?? 0) >= 1
        guard let routine = HomeStrength.routine([area], equipment: settings.equipment, levels: [area: progress.level],
                                                 swaps: settings.swaps, limits: limits) else { return .blocked(.weekDone) }

        var window = HomeStrength.window(area)
        if area == .groin && progress.exposures < HomeStrength.groinFirstSessions { window.before = HomeStrength.groinFirstDaysBefore }
        // Ankle and trunk are recovery-light, as their cards B1 and B4: they also fit two days after a match with training.
        let light = area == .ankle || area == .lowerBack
        let rules = Workout(id: light ? HomeStrength.card(area) ?? .homeRoutine : .homeRoutine, activity: .gym,
                            workoutClass: light ? .recovery : .lowLeg, category: .bodyArea, minutes: 15...20, warmUp: [],
                            levels: [[]], coolDown: [], targetEffort: HomeStrength.targetEffort,
                            weeklyMax: HomeStrength.weeklySessions, window: window, teamDay: .after, regions: routine.loads,
                            equipment: [], sources: "", populations: [], evidence: .d, logKind: .gymUpperCore,
                            isNovelEccentric: false, restartsAtFirstLevel: false, isBodyArea: true)
        let library = WorkoutRules.evaluate(rules, on: context)
        guard let permit = library.permit else { return .blocked(.workout(library.block ?? .matchDay)) }

        if history.lastDay.contains(where: { HomeStrength.covers($0, area) }) { return .blocked(.areaRecently) }
        if area == .hamstring {
            let yesterday = calendar.date(byAdding: .day, value: -1, to: context.day) ?? context.day
            let elevenPlus = elevenPlusDays.contains {
                calendar.isDate($0, inSameDayAs: context.day) || calendar.isDate($0, inSameDayAs: yesterday)
            }
            if elevenPlus || history.lastDay.contains(where: { WorkoutHistory.counts($0, as: .nordic) }) { return .blocked(.nordic) }
        }
        if area == .groin && history.today.contains(where: { $0.home == nil && WorkoutHistory.counts($0, as: .copenhagen) }) {
            return .blocked(.copenhagenDay)
        }
        var areaCount = history.week.filter { HomeStrength.covers($0, area) }.count
        if area == .knee || area == .hamstring {
            let gym = log.filter { $0.done && $0.usesUpLimits && WorkoutHistory.category($0) == .lowerStrength }
            if gym.contains(where: { abs(calendar.dateComponents([.day], from: context.day,
                                                                to: calendar.startOfDay(for: $0.day(in: calendar))).day ?? 99) <= 1 }) {
                return .blocked(.gymLegs)
            }
            // A gym leg session takes the place of one home session of the week.
            areaCount += history.count(WorkoutCategory.lowerStrength)
        }
        if areaCount >= HomeStrength.weeklyMax(area, inSeason: inSeason) { return .blocked(.workout(.weeklyLimit(areaCount))) }
        let sessions = history.week.filter { entry in
            entry.home != nil || HomeStrength.areas.contains { HomeStrength.card($0).map { entry.counts(as: $0) } == true }
        }.count
        let weekly = context.teamSessionsPerWeek >= 3 ? HomeStrength.weeklySessionsBusyTeam : HomeStrength.weeklySessions
        if sessions >= weekly { return .blocked(.weekDone) }

        limits.shorterDay = permit.trimsSets(rules)
        return .allowed(HomePermit(limits: limits, timing: context.teamSession ? .afterTeam : nil))
    }

    /// The day's session: the picked areas that fit, at most two; with three or more, the ones waiting longest.
    public func homeSession(_ settings: HomeStrengthSettings, offset: Int = 0) -> HomeSession {
        var blocked: [BodyRegion: HomeBlock] = [:]
        var allowed: [(area: BodyRegion, permit: HomePermit, last: Date)] = []
        for area in settings.areas where HomeStrength.areas.contains(area) {
            switch homeAvailability(area, settings: settings, offset: offset) {
            case .allowed(let permit): allowed.append((area, permit, homeProgress(area, offset: offset).lastDone ?? .distantPast))
            case .blocked(let block): blocked[area] = block
            }
        }
        if settings.areas.count > HomeStrength.areasPerSession {
            allowed = allowed.enumerated().sorted { ($0.element.last, $0.offset) < ($1.element.last, $1.offset) }.map(\.element)
        }
        let chosen = Array(allowed.prefix(HomeStrength.areasPerSession))
        var limits = HomeLimits()
        for permit in chosen.map(\.permit) {
            limits.noHops = limits.noHops || permit.limits.noHops
            limits.noCalfBackpack = limits.noCalfBackpack || permit.limits.noCalfBackpack
            limits.noCopenhagen = limits.noCopenhagen || permit.limits.noCopenhagen
            limits.shorterDay = limits.shorterDay || permit.limits.shorterDay
        }
        let areas = chosen.map(\.area)
        let levels = Dictionary(areas.map { ($0, homeProgress($0, offset: offset).level) }, uniquingKeysWith: { a, _ in a })
        let routine = HomeStrength.routine(areas, equipment: settings.equipment, levels: levels, swaps: settings.swaps, limits: limits)
        return HomeSession(routine: routine, blocked: blocked, timing: chosen.compactMap(\.permit.timing).first)
    }
}
