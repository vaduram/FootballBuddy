import Foundation

// Every workout the watch can guide and what is on for today and the next days, so a session starts on the watch without
// the iPhone (docs/AUTOMATION.md 3d). The phone builds it with the functions behind "Start on watch" and sends it as a
// file when its content changes; nothing in it changes by itself within a day, so an unchanged one compares equal.

/// The sections of "All workouts" on the watch, in the order of the phone's library.
public enum WatchWorkoutGroup: String, Codable, Sendable, CaseIterable {
    case running, gym, core, cycling, mobility, bodyAreas, mobilityAreas, mobilitySets

    public func title(_ language: AppLanguage = .current) -> String {
        let w = L10n.workouts(language), m = L10n.mobility(language)
        return switch self {
        case .running: w.activity(.running)
        case .gym: w.activity(.gym)
        case .core: w.activity(.core)
        case .cycling: w.activity(.cycling)
        case .mobility: w.activity(.mobility)
        case .bodyAreas: w.bodyAreasTitle
        case .mobilityAreas: m.byArea
        case .mobilitySets: m.wholeSets
        }
    }
}

public struct WatchCatalogue: Codable, Sendable, Equatable {
    /// The `type` in the metadata of its file transfer.
    public static let transferType = "catalogue"
    /// Today and the six days after it, as the week plan.
    public static let dayCount = 7

    /// Why a workout is not advised on a day, in the phone's words.
    public struct Advice: Codable, Sendable, Equatable {
        public var reason: String
        /// The phone offers "Start anyway"; `false` for illness and a sore area (and a blocked mobility set).
        public var anyway: Bool
        /// The nearest day it fits; `nil` with `showsNext` when none is near.
        public var next: Date?
        public var showsNext: Bool
        public var alreadyDone: Bool

        public init(reason: String, anyway: Bool, next: Date? = nil, showsNext: Bool = false, alreadyDone: Bool = false) {
            self.reason = reason
            self.anyway = anyway
            self.next = next
            self.showsNext = showsNext
            self.alreadyDone = alreadyDone
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            reason = (try? c.decode(String.self, forKey: .reason)) ?? ""
            anyway = (try? c.decode(Bool.self, forKey: .anyway)) ?? false
            next = try? c.decodeIfPresent(Date.self, forKey: .next)
            showsNext = (try? c.decode(Bool.self, forKey: .showsNext)) ?? false
            alreadyDone = (try? c.decode(Bool.self, forKey: .alreadyDone)) ?? false
        }
    }

    public struct Item: Codable, Sendable, Equatable {
        public var group: WatchWorkoutGroup
        /// The plan as it differs between the days (a shorter day, a cap).
        public var plans: [GuidedPlan]
        /// Per day of `days`: the index in `plans`.
        public var planOfDay: [Int]
        /// Per day of `days`: the index in `advice`, -1 when it is advised.
        public var adviceOfDay: [Int]

        public var workout: WorkoutID { plans.first?.workout ?? .mobility }
        public var mobility: MobilitySetKey? { plans.first?.mobility }
        public var id: String { mobility.map { "m.\($0.set.rawValue).\($0.length.rawValue)" } ?? "w.\(workout.rawValue)" }
        public var doneKey: String { mobility == nil ? id : WatchCatalogue.Entry.mobilityKey }
    }

    /// One thing on for a day.
    public struct Entry: Codable, Sendable, Equatable {
        public enum Kind: String, Codable, Sendable { case match, training, workout, gym, mobility }

        public static let mobilityKey = "mobility"

        public var kind: Kind
        /// The match or team training as the phone words it.
        public var title: String?
        public var workout: WorkoutID?
        public var minutes: Int?

        public init(kind: Kind, title: String? = nil, workout: WorkoutID? = nil, minutes: Int? = nil) {
            self.kind = kind
            self.title = title
            self.workout = workout
            self.minutes = minutes
        }

        public var doneKey: String {
            switch kind {
            case .workout: "w.\(workout?.rawValue ?? "")"
            case .match, .training, .gym: kind.rawValue
            case .mobility: Self.mobilityKey
            }
        }
    }

    public struct Day: Codable, Sendable, Equatable {
        public var date: Date
        public var entries: [Entry]
        /// The day's work was already done when this was made (today only).
        public var finished: Bool

        public init(date: Date, entries: [Entry], finished: Bool = false) {
            self.date = date
            self.entries = entries
            self.finished = finished
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            date = try c.decode(Date.self, forKey: .date)
            entries = c.decodeLenientList(Entry.self, forKey: .entries, in: decoder)
            finished = (try? c.decode(Bool.self, forKey: .finished)) ?? false
        }
    }

    public var days: [Day]
    public var items: [Item]
    public var advice: [Advice]
    /// Today's gym set, so it starts without the phone on any of the days; each start takes a new session id.
    public var gym: GymWatchPlan?
    public var gymAdviceOfDay: [Int]

    public init(days: [Day], items: [Item] = [], advice: [Advice] = [], gym: GymWatchPlan? = nil, gymAdviceOfDay: [Int] = []) {
        self.days = days
        self.items = items
        self.advice = advice
        self.gym = gym
        self.gymAdviceOfDay = gymAdviceOfDay
    }

    /// Entries this version cannot read (a newer phone's workout or kind) are left out; the rest stays.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        days = c.decodeLenientList(Day.self, forKey: .days, in: decoder)
        items = c.decodeLenientList(Item.self, forKey: .items, in: decoder).filter { !$0.plans.isEmpty }
        // Not read leniently: the items point into it.
        advice = (try? c.decode([Advice].self, forKey: .advice)) ?? []
        gym = try? c.decodeIfPresent(GymWatchPlan.self, forKey: .gym)
        gymAdviceOfDay = (try? c.decode([Int].self, forKey: .gymAdviceOfDay)) ?? []
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(self)
    }

    /// `nil` for data without a single readable day.
    public static func decode(_ data: Data?) -> WatchCatalogue? {
        guard let data, let catalogue = try? JSONDecoder().decode(WatchCatalogue.self, from: data), !catalogue.days.isEmpty
        else { return nil }
        return catalogue
    }

    // MARK: On the watch

    /// The entry of the watch's current day; `nil` past the last one.
    public func dayIndex(now: Date, calendar: Calendar) -> Int? {
        days.firstIndex { calendar.isDate($0.date, inSameDayAs: now) }
    }

    public func item(_ workout: WorkoutID) -> Item? {
        items.first { $0.workout == workout && $0.mobility == nil }
    }

    private func advice(at index: Int?) -> Advice? {
        index.flatMap { advice.indices.contains($0) ? advice[$0] : nil }
    }

    /// Why the workout is not advised today; `nil` when it is, or when the catalogue no longer reaches today.
    public func advice(for item: Item, now: Date, calendar: Calendar) -> Advice? {
        advice(at: dayIndex(now: now, calendar: calendar).flatMap { item.adviceOfDay.indices.contains($0) ? item.adviceOfDay[$0] : nil })
    }

    public func gymAdvice(now: Date, calendar: Calendar) -> Advice? {
        advice(at: dayIndex(now: now, calendar: calendar).flatMap { gymAdviceOfDay.indices.contains($0) ? gymAdviceOfDay[$0] : nil })
    }

    /// The plan to start now: today's, under an id and a time of its own, so every start is a session of its own.
    public func startPlan(_ item: Item, now: Date, calendar: Calendar, id: UUID = UUID()) -> GuidedPlan? {
        let day = dayIndex(now: now, calendar: calendar)
        let index = day.flatMap { item.planOfDay.indices.contains($0) ? item.planOfDay[$0] : nil } ?? item.planOfDay.last ?? 0
        guard item.plans.indices.contains(index) else { return nil }
        var plan = item.plans[index]
        plan.id = id
        plan.created = now
        // Parts to add were worked out for the day the catalogue was made.
        if day != 0 { plan.addable = nil }
        return plan
    }

    /// Today's gym set as a new session; `nil` past the last day, or when the phone would not start it.
    public func gymStart(now: Date, calendar: Calendar, id: UUID = UUID()) -> GymWatchPlan? {
        guard let gym, dayIndex(now: now, calendar: calendar) != nil, gymAdvice(now: now, calendar: calendar)?.anyway != false
        else { return nil }
        return gym.fresh(id: id, now: now)
    }
}

extension GymWatchPlan {
    /// The same set as a session that starts now.
    public func fresh(id: UUID, now: Date) -> GymWatchPlan {
        var copy = self
        copy.state = GymSessionState(plan: state.plan, started: now, id: id)
        copy.sent = now
        return copy
    }
}

/// What was finished on the watch today: not offered again, also while the phone has not answered yet.
public struct WatchDoneLog: Codable, Sendable, Equatable {
    public var day: Date
    public private(set) var keys: Set<String> = []
    /// Those finished to the end: starting one again is a second session, logged beside the first.
    public private(set) var complete: Set<String> = []

    public init(day: Date = .distantPast) {
        self.day = day
    }

    public func today(now: Date, calendar: Calendar) -> WatchDoneLog {
        calendar.isDate(day, inSameDayAs: now) ? self : WatchDoneLog(day: now)
    }

    public mutating func add(_ key: String, complete isComplete: Bool, now: Date, calendar: Calendar) {
        self = today(now: now, calendar: calendar)
        keys.insert(key)
        if isComplete { complete.insert(key) }
    }
}

/// The first place of the watch's start screen.
public enum WatchToday: Equatable, Sendable {
    /// Nothing from the phone yet.
    case noData
    /// The catalogue no longer reaches today: nothing rather than an old suggestion.
    case expired
    case rest
    case done
    /// Empty when the only entry is the match the match-now tile already shows.
    case entries([WatchCatalogue.Entry])

    public static func of(_ catalogue: WatchCatalogue?, now: Date, calendar: Calendar, done: WatchDoneLog,
                          matchNow: Bool) -> WatchToday {
        guard let catalogue else { return .noData }
        guard let index = catalogue.dayIndex(now: now, calendar: calendar) else { return .expired }
        let day = catalogue.days[index]
        if day.entries.isEmpty { return day.finished ? .done : .rest }
        let finished = done.today(now: now, calendar: calendar).keys
        let open = day.entries.filter { !finished.contains($0.doneKey) }
        if open.isEmpty { return .done }
        return .entries(matchNow ? open.filter { $0.kind != .match } : open)
    }

    public var entries: [WatchCatalogue.Entry] {
        if case .entries(let entries) = self { return entries }
        return []
    }
}

// MARK: Building it on the phone

extension WorkoutPlanner {
    /// The plan "Start on watch" sends for a library workout; a run carries what the watch may add to it. `offset`: a
    /// later day, without the parts to add (the watch offers them only on the day they were worked out).
    public func watchPlan(_ id: WorkoutID, goal: WorkoutGoal? = nil, anchors: WorkoutAnchors, offset: Int = 0,
                          id planID: UUID = UUID(), created: Date = Date()) -> GuidedPlan? {
        let workout = id.workout
        if offset == 0 && workout.activity == .running {
            return guidedPlan([id], anchors: anchors, goal: goal, id: planID, created: created)
        }
        return GuidedPlanner.plan(workout, progress: progress(workout, offset: offset),
                                  permit: availability(id, goal: goal, offset: offset).permit, anchors: anchors,
                                  id: planID, created: created)
    }

    /// The library's workouts the watch can guide, in the order of the phone's library.
    public static var watchLibrary: [(group: WatchWorkoutGroup, id: WorkoutID)] {
        let bodyAreas = WorkoutCatalog.bodyAreas
        var seen = Set<WorkoutID>(bodyAreas)
        var library: [(WatchWorkoutGroup, WorkoutID)] = []
        let groups: [(WatchWorkoutGroup, WorkoutActivity)] = [
            (.running, .running), (.gym, .gym), (.core, .core), (.cycling, .cycling), (.mobility, .mobility),
        ]
        for (group, activity) in groups {
            let byGoal = activity.goals.flatMap(\.workouts)
            let others = WorkoutCatalog.all.filter { $0.activity == activity }.map(\.id)
            for id in byGoal + others where id.workout.activity == activity && GuidedPlan.supports(id.workout) {
                if seen.insert(id).inserted { library.append((group, id)) }
            }
        }
        library += bodyAreas.filter { GuidedPlan.supports($0.workout) }.map { (.bodyAreas, $0) }
        return library
    }
}

extension WatchCatalogue {
    /// The plans' ids and times: a start replaces them, and fixed ones let an unchanged catalogue compare equal.
    private static let planID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
    private static let planDate = Date(timeIntervalSinceReferenceDate: 0)

    /// - `week`: the week plan Today and the schedule show, from today.
    /// - `done`, `recorded`: what today already holds on the phone (`TodayTraining.done`, the sessions' kinds).
    /// - `gym`: today's gym set as sent ahead, built at the start of the day.
    /// - `longMobility`: also the sets longer than the short one.
    public static func build(planner: WorkoutPlanner, anchors: WorkoutAnchors, week: [PlannedDay], done: [TodayDone],
                             recorded: Set<SessionKind> = [], gym: GymWatchPlan? = nil, longMobility: Bool = true,
                             language: AppLanguage = .current) -> WatchCatalogue {
        var table: [Advice] = []
        func index(_ advice: Advice) -> Int {
            if let found = table.firstIndex(of: advice) { return found }
            table.append(advice)
            return table.count - 1
        }
        let offsets = 0..<dayCount
        /// The first later day that is allowed.
        func next(after offset: Int, _ allowed: (Int) -> Bool) -> Date? {
            (offset + 1...offset + WorkoutPlanner.horizonDays).first(where: allowed).map(planner.day)
        }
        func advice(_ block: WorkoutBlock, offset: Int, anyway: Bool, allowed: (Int) -> Bool) -> Advice {
            let showsNext = !block.dependsOnSoreness
            return Advice(reason: WorkoutFormat.block(block, language: language), anyway: anyway,
                          next: showsNext ? next(after: offset, allowed) : nil, showsNext: showsNext,
                          alreadyDone: block == .alreadyDone)
        }

        var items: [Item] = []
        for (group, id) in WorkoutPlanner.watchLibrary {
            var cache: [Int: WorkoutAvailability] = [:]
            func availability(_ offset: Int) -> WorkoutAvailability {
                if let known = cache[offset] { return known }
                let value = planner.availability(id, offset: offset)
                cache[offset] = value
                return value
            }
            var item = Item(group: group, plans: [], planOfDay: [], adviceOfDay: [])
            for offset in offsets {
                guard let plan = planner.watchPlan(id, anchors: anchors, offset: offset, id: planID, created: planDate) else { break }
                let same = item.plans.firstIndex { stored in
                    var stored = stored
                    if offset > 0 { stored.addable = nil }
                    return stored == plan
                }
                if let same {
                    item.planOfDay.append(same)
                } else {
                    item.planOfDay.append(item.plans.count)
                    item.plans.append(plan)
                }
                item.adviceOfDay.append(availability(offset).block.map {
                    index(advice($0, offset: offset, anyway: $0.allowsAnyway) { availability($0).isAllowed })
                } ?? -1)
            }
            if !item.plans.isEmpty { items.append(item) }
        }

        for (group, sets) in [(WatchWorkoutGroup.mobilityAreas, MobilitySetID.areaSets), (.mobilitySets, MobilitySetID.wholeSets)] {
            for set in sets {
                for length in set.lengths where longMobility || length == .short {
                    let plan = GuidedPlanner.mobilityPlan(planner.mobilitySet(set, length), id: planID, created: planDate)
                    guard !plan.steps.isEmpty else { continue }
                    let adviceOfDay = offsets.map { offset -> Int in
                        guard let block = planner.mobilityAvailability(set, length, offset: offset).block else { return -1 }
                        let day = block.dependsOnState ? nil
                            : next(after: offset) { planner.mobilityAvailability(set, length, offset: $0).isAllowed }
                        // The phone has no "Start anyway" for a blocked set.
                        return index(Advice(reason: MobilityFormat.block(block, language: language), anyway: false, next: day,
                                            showsNext: !block.dependsOnState))
                    }
                    items.append(Item(group: group, plans: [plan], planOfDay: offsets.map { _ in 0 }, adviceOfDay: adviceOfDay))
                }
            }
        }

        var gymAdvice: [Int] = []
        let gymSet = gym.flatMap { $0.state.plan.isEmpty ? nil : $0 }
        if let set = gymSet?.state.plan {
            gymAdvice = offsets.map { offset in
                let verdict = GymRules.evaluate(set, planner: planner, offset: offset)
                guard let block = verdict.availability.block else { return -1 }
                return index(advice(block, offset: offset, anyway: !verdict.blocksStart) {
                    GymRules.evaluate(set, planner: planner, offset: $0).availability.isAllowed
                })
            }
        }

        let days = week.prefix(dayCount).enumerated().map { offset, planned -> Day in
            let today = offset == 0
            var entries: [Entry] = []
            if planned.isMatchDay {
                if !(today && recorded.contains(.match)) { entries.append(Entry(kind: .match, title: planned.matchLabel)) }
            } else if let session = planned.teamSessions.first, !(today && recorded.contains(.training)) {
                let title = session.name ?? L10n.schedule(language).teamTraining(session.timeText())
                entries.append(Entry(kind: .training, title: title, minutes: session.durationMinutes))
            }
            let suggestions = today ? TodayTraining.planned(planned.suggestions, done: done, log: planner.log) : planned.suggestions
            for suggestion in suggestions {
                switch suggestion.start {
                case .workout(let id): entries.append(Entry(kind: .workout, workout: id, minutes: suggestion.minutes))
                case .gym: entries.append(Entry(kind: .gym, minutes: suggestion.minutes))
                case .mobility: entries.append(Entry(kind: .mobility, minutes: suggestion.minutes))
                }
            }
            let finished = today && entries.isEmpty && (!recorded.isEmpty || !done.isEmpty)
            return Day(date: planned.day, entries: entries, finished: finished)
        }

        return WatchCatalogue(days: days, items: items, advice: table, gym: gymSet, gymAdviceOfDay: gymAdvice)
    }
}
