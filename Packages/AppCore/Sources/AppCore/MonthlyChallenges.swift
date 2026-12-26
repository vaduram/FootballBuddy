import Foundation

// Monthly challenges: two or three small goals a month, sized from the player's own last eight
// weeks (adaptive goals, docs/research/ACHIEVEMENTS.md). They ask for habits and recovery only:
// check-ins, sleep, the FIFA 11+ warm-up, light recovery, a rest day, rating sessions. None of
// them counts hard days, load, distance or speed. Days the player marked ill or logged pain lower
// the target, and such weeks count as done.

public enum ChallengeKind: String, CaseIterable, Sendable {
    case checkIns, hrvMornings, goodNights, mobility, recoveryAfterMatches, restWeeks, warmUpWeeks, ratedSessions, matchNotes

    enum Group: Int, CaseIterable { case mornings, recovery, football }

    var group: Group {
        switch self {
        case .checkIns, .hrvMornings: .mornings
        case .goodNights, .mobility, .recoveryAfterMatches, .restWeeks: .recovery
        case .warmUpWeeks, .ratedSessions, .matchNotes: .football
        }
    }

    public var unit: AchievementUnit {
        switch self {
        case .checkIns, .hrvMornings: .mornings
        case .goodNights: .nights
        case .mobility: .days
        case .ratedSessions: .sessions
        case .recoveryAfterMatches, .matchNotes: .matches
        case .restWeeks, .warmUpWeeks: .weeks
        }
    }

    /// Counted per week: a week the player was mostly ill or sore counts as done instead.
    var isWeekly: Bool { self == .restWeeks || self == .warmUpWeeks }

    /// Fixed per kind, so adding a kind does not reshuffle the months already chosen.
    var seed: UInt64 {
        switch self {
        case .checkIns: 1
        case .hrvMornings: 2
        case .goodNights: 3
        case .mobility: 4
        case .recoveryAfterMatches: 5
        case .restWeeks: 6
        case .warmUpWeeks: 7
        case .ratedSessions: 8
        case .matchNotes: 9
        }
    }
}

/// A challenge of the current or a past month, as the screen shows it.
public struct ChallengeStatus: Sendable, Equatable, Identifiable {
    public var kind: ChallengeKind
    /// year × 12 + month − 1
    public var month: Int
    /// The target that counts: lowered for days marked ill, with pain or in a break (weekly ones count those weeks instead).
    public var target: Int
    /// The target chosen when the month started.
    public var plannedTarget: Int
    /// Towards `target`, capped at it.
    public var progress: Int
    public var completedOn: Date?
    /// Days of the month marked ill, with pain that limited the day, or in a season break.
    public var pausedDays: Int
    /// The numbers of the "why this one" line: from the eight weeks before the month, as `ChallengeRecord.basisDone` and `basisOf`.
    public var basisDone: Int? = nil
    public var basisOf: Int? = nil
    /// The kind this challenge would be swapped for; `nil` when the swap is not offered (this month's one swap is used, the
    /// challenge is done, or no candidate is left).
    public var swapTo: ChallengeKind? = nil

    public var id: String { "\(month)-\(kind.rawValue)" }
    public var isDone: Bool { completedOn != nil }
    public var fraction: Double { target > 0 ? min(1, Double(progress) / Double(target)) : 0 }

    public func title(_ strings: MotivationStrings = L10n.motivation) -> String { strings.challengeTitle(kind) }
    public func rule(_ strings: MotivationStrings = L10n.motivation) -> String { strings.challengeRule(kind, target) }
    public func progressLine(_ strings: MotivationStrings = L10n.motivation) -> String { strings.progress(progress, target, kind.unit) }
    /// Said only when the pauses changed something this month.
    public func pauseLine(_ strings: MotivationStrings = L10n.motivation) -> String? {
        pausedDays > 0 && (target < plannedTarget || kind.isWeekly) ? strings.pausedNote(pausedDays) : nil
    }
    /// "Why this one", from the numbers the generator used; `nil` for a month an older version chose.
    public func whyLine(_ strings: ReturnStrings = .current) -> String? {
        guard let basisDone, let basisOf else { return nil }
        return basisOf == 0 ? strings.whyFresh : strings.whyChallenge(kind, basisDone, basisOf)
    }
}

public struct ChallengeMonthReport: Sendable, Equatable {
    public var month: Int
    public var challenges: [ChallengeStatus]
    /// Today included.
    public var daysLeft: Int

    public var year: Int { month / 12 }
    public var monthOfYear: Int { month % 12 + 1 }
    public var completed: Int { challenges.filter(\.isDone).count }
    /// The open ones first, the closest to done on top (by share done, then by how little is left); the done ones last.
    /// Ties keep the month's order.
    public var closestFirst: [ChallengeStatus] {
        challenges.enumerated().sorted { a, b in
            if a.element.isDone != b.element.isDone { return b.element.isDone }
            if a.element.fraction != b.element.fraction { return a.element.fraction > b.element.fraction }
            let left = (a.element.target - a.element.progress, b.element.target - b.element.progress)
            return left.0 != left.1 ? left.0 < left.1 : a.offset < b.offset
        }.map(\.element)
    }
}

enum MonthlyChallenges {
    /// The weeks before a month that size its targets (app default: about two months).
    static let baselineDays = 56
    /// A month stays open to late data (a watch sync on the 1st) for this many days after it ends.
    static let graceDays = 7
    /// Most challenges a month gets.
    static let maxPerMonth = 3
    /// Weight of the month's own variety against the player's need (app default).
    static let jitterWeight = 0.5
    /// Taken off a kind the previous month already had, so the months vary (app default); a kind the two
    /// months before both had sits this month out.
    static let repeatPenalty = 0.4

    struct Month {
        let key: Int
        let firstDay: Int
        let lastDay: Int
        var days: Int { lastDay - firstDay + 1 }
        /// Monday-based weeks with at least 4 of their days in the month: each week belongs to one month.
        var weeks: [Int] {
            let candidates = Days.week(firstDay)...Days.week(lastDay)
            return candidates.filter { week in
                let monday = week * 7 - 3
                return (monday...(monday + 6)).filter { $0 >= firstDay && $0 <= lastDay }.count >= 4
            }
        }

        init(key: Int) {
            self.key = key
            let year = key / 12, month = key % 12 + 1
            firstDay = Days.civil(year: year, month: month, day: 1)
            lastDay = Days.civil(year: month == 12 ? year + 1 : year, month: month == 12 ? 1 : month + 1, day: 1) - 1
        }
    }

    static func key(day: Int) -> Int {
        let c = Days.components(day)
        return c.year * 12 + c.month - 1
    }

    // MARK: Choosing

    /// The month's challenges from the data before it starts (and the fixtures in it) and the kinds of the
    /// two months before (`previous`, the latest first): the same history gives the same challenges, and
    /// nothing logged inside the month changes them, except that a month first seen after it began (a
    /// newcomer, weeks without the app) asks no more than `reachable` and leaves out what can no longer be done.
    static func generate(_ month: Month, _ data: AchievementData, previous: [[ChallengeKind]] = []) -> [ChallengeRecord] {
        let chosen = fill(ranked(month, data, previous: previous), keeping: [], count: maxPerMonth)
        return chosen
            .sorted { $0.kind.group.rawValue != $1.kind.group.rawValue ? $0.kind.group.rawValue < $1.kind.group.rawValue
                : $0.kind.seed < $1.kind.seed }
            .map { $0.record }
    }

    /// A challenge the generator can offer: the target, how much the player needs it (the larger, the earlier it is picked)
    /// and the two numbers of the "why this one" line.
    struct Candidate {
        let kind: ChallengeKind
        var target: Int
        let need: Double
        let basisDone: Int
        let basisOf: Int

        var record: ChallengeRecord {
            ChallengeRecord(kind: kind.rawValue, target: target, basisDone: basisDone, basisOf: basisOf)
        }
    }

    /// The candidates in the order the generator prefers them: the same history gives the same order. A swap takes the next
    /// one from this list.
    static func ranked(_ month: Month, _ data: AchievementData, previous: [[ChallengeKind]] = []) -> [Candidate] {
        let start = month.firstDay - baselineDays, end = month.firstDay - 1
        let days = Double(month.days)
        func inWindow(_ day: Int) -> Bool { day >= start && day <= end }
        func perMonth(_ count: Int) -> Double { Double(count) * days / Double(baselineDays) }
        func clamp(_ value: Int, _ low: Int, _ high: Int) -> Int { min(max(value, low), max(low, high)) }

        var candidates: [Candidate] = []

        let checkInDays = data.checkInDays.keys.filter(inWindow).count
        let checkIns = perMonth(checkInDays)
        candidates.append(Candidate(kind: .checkIns, target: clamp(Int(checkIns.rounded()) + 3, 8, month.days - 4),
                                    need: 1 - min(1, checkIns / days), basisDone: checkInDays, basisOf: baselineDays))

        let hrv = data.hrvDays.keys.filter(inWindow).count
        if hrv >= 4 {
            let base = perMonth(hrv)
            candidates.append(Candidate(kind: .hrvMornings, target: clamp(Int(base.rounded()) + 2, 6, month.days - 8),
                                        need: 1 - min(1, base / (0.7 * days)), basisDone: hrv, basisOf: baselineDays))
        }

        let nights = data.sleepHours.filter { inWindow($0.key) }
        if nights.count >= 14 {
            let good = nights.values.filter { $0 >= Achievements.sleepHours }.count
            let share = Double(good) / Double(nights.count)
            candidates.append(Candidate(kind: .goodNights, target: clamp(Int((share * days).rounded()) + 2, 6, month.days - 6),
                                        need: 1 - share, basisDone: good, basisOf: nights.count))
        }

        let windowWeeks = Set((start...end).map(Days.week))
        let warmUpWeeks = Dictionary(grouping: data.warmUpDays.filter(inWindow), by: Days.week).values
            .filter { $0.count >= FIFA11Plus.sessionsPerWeek }.count
        candidates.append(Candidate(kind: .warmUpWeeks, target: max(2, month.weeks.count - 1),
                                    need: 1 - min(1, Double(warmUpWeeks) / Double(max(1, windowWeeks.count))),
                                    basisDone: warmUpWeeks, basisOf: windowWeeks.count))

        let windowSessions = data.sessions.filter { inWindow($0.day) }
        let matches = windowSessions.filter { $0.summary.kind == .match }
        let fixtures = data.fixtureDays.filter { $0 >= month.firstDay && $0 <= month.lastDay }.count
        let expectedMatches = fixtures > 0 ? Double(fixtures) : perMonth(matches.count)
        if expectedMatches.rounded() >= 2 {
            let recovered = matches.filter { data.recovered(matchDay: $0.day) != nil }.count
            candidates.append(Candidate(kind: .recoveryAfterMatches, target: 2,
                                        need: matches.isEmpty ? 0.5 : 1 - Double(recovered) / Double(matches.count),
                                        basisDone: recovered, basisOf: matches.count))
            let noted = matches.filter { $0.summary.diary != nil }.count
            candidates.append(Candidate(kind: .matchNotes, target: 2,
                                        need: matches.isEmpty ? 0.5 : 1 - Double(noted) / Double(matches.count),
                                        basisDone: noted, basisOf: matches.count))
        }

        // Only when three of every four usual sessions make 3 or more: a lower usual month would need extra sessions.
        let rated = Int((perMonth(windowSessions.count) * 0.75).rounded())
        if rated >= 3 {
            let unrated = windowSessions.filter { $0.summary.effort == nil }.count
            candidates.append(Candidate(kind: .ratedSessions, target: min(rated, 12),
                                        need: Double(unrated) / Double(windowSessions.count),
                                        basisDone: windowSessions.count - unrated, basisOf: windowSessions.count))
        }

        let mobility = data.mobilityDays.filter(inWindow).count
        if data.extrasOn || mobility > 0 {
            let base = perMonth(mobility)
            candidates.append(Candidate(kind: .mobility, target: clamp(Int(base.rounded()) + 2, 4, 12),
                                        need: base < 4 ? 1 - base / 4 : 0.2, basisDone: mobility, basisOf: baselineDays))
        }

        if !windowSessions.isEmpty {
            let withoutRest = windowWeeks.filter { week in
                let monday = week * 7 - 3
                return !(monday...(monday + 6)).filter(inWindow).contains(where: data.isRestDay)
            }.count
            candidates.append(Candidate(kind: .restWeeks, target: month.weeks.count,
                                        need: Double(withoutRest) / Double(max(1, windowWeeks.count)),
                                        basisDone: windowWeeks.count - withoutRest, basisOf: windowWeeks.count))
        }

        let share = Double(month.lastDay - max(data.today, month.firstDay) + 1) / days
        let sessionsAhead = Int((perMonth(windowSessions.count) * share).rounded(.up))
        let matchesAhead = fixtures > 0 ? data.fixtureDays.filter { $0 >= data.today && $0 <= month.lastDay }.count
            : Int((perMonth(matches.count) * share).rounded(.up))
        candidates = candidates.compactMap { candidate -> Candidate? in
            let most = reachable(candidate.kind, month, data, sessionsAhead: sessionsAhead, matchesAhead: matchesAhead)
            guard most >= 1 else { return nil }
            var kept = candidate
            kept.target = min(candidate.target, most)
            return kept
        }

        let last = previous.first ?? [], before = previous.dropFirst().first ?? []
        let rested = candidates.filter { !(last.contains($0.kind) && before.contains($0.kind)) }
        let pool = rested.count >= 2 ? rested : candidates
        let scores: [Double] = pool.map { candidate -> Double in
            let penalty: Double = last.contains(candidate.kind) ? repeatPenalty : 0
            return candidate.need + jitterWeight * jitter(month.key, candidate.kind) - penalty
        }
        return pool.indices.sorted { (a: Int, b: Int) -> Bool in
            scores[a] != scores[b] ? scores[a] > scores[b] : pool[a].kind.seed < pool[b].kind.seed
        }.map { pool[$0] }
    }

    /// Up to `count` candidates from `ranked` for a month that already has the kinds in `kept`: first one from each group the
    /// month does not have yet, then the best of what is left. Kinds in `excluded` are never taken.
    static func fill(_ ranked: [Candidate], keeping kept: [ChallengeKind], excluding excluded: Set<ChallengeKind> = [],
                     count: Int) -> [Candidate] {
        var chosen: [Candidate] = []
        var kinds = kept
        for candidate in ranked where chosen.count < count && !excluded.contains(candidate.kind)
            && !kinds.contains(where: { $0.group == candidate.kind.group }) {
            chosen.append(candidate)
            kinds.append(candidate.kind)
        }
        for candidate in ranked where chosen.count < count && !excluded.contains(candidate.kind) && !kinds.contains(candidate.kind) {
            chosen.append(candidate)
            kinds.append(candidate.kind)
        }
        return chosen
    }

    // MARK: Swapping

    /// The challenge that replaces `swapped` in `stored` this month: the next candidate the generator would have picked from the
    /// same history for the kinds the month keeps. It is never a kind the month has, and never one that would be done at once from
    /// the month's start (it counts from the 1st, so the next candidate is taken instead). `nil` when the month's swap is used,
    /// `swapped` is done or not in the month, or no candidate is left.
    static func replacement(for swapped: ChallengeKind, in stored: ChallengeMonth, ranked: [Candidate], _ data: AchievementData) -> Candidate? {
        guard stored.swappedFrom == nil,
              let record = stored.challenges.first(where: { $0.kind == swapped.rawValue }), record.completedOn == nil else { return nil }
        let month = Month(key: stored.month)
        let kept = stored.challenges.filter { $0.kind != swapped.rawValue }.compactMap { ChallengeKind(rawValue: $0.kind) }
        var excluded: Set<ChallengeKind> = [swapped]
        while let candidate = fill(ranked, keeping: kept, excluding: excluded, count: 1).first {
            if status(candidate.record, kind: candidate.kind, month: month, data).completedOn == nil { return candidate }
            excluded.insert(candidate.kind)
        }
        return nil
    }

    /// `stored` with `swapped` replaced; `nil` when `replacement` finds none.
    static func swap(_ swapped: ChallengeKind, in months: [ChallengeMonth], _ data: AchievementData) -> [ChallengeMonth]? {
        let currentKey = key(day: data.today)
        guard let index = months.firstIndex(where: { $0.month == currentKey }) else { return nil }
        let order = ranked(Month(key: currentKey), data, previous: previousKinds(months, currentKey))
        guard let candidate = replacement(for: swapped, in: months[index], ranked: order, data) else { return nil }
        var result = months
        var month = result[index]
        month.challenges.removeAll { $0.kind == swapped.rawValue }
        month.challenges.append(candidate.record)
        month.challenges.sort { (a: ChallengeRecord, b: ChallengeRecord) -> Bool in
            guard let x = ChallengeKind(rawValue: a.kind), let y = ChallengeKind(rawValue: b.kind) else { return a.kind < b.kind }
            return x.group.rawValue != y.group.rawValue ? x.group.rawValue < y.group.rawValue : x.seed < y.seed
        }
        month.swappedFrom = swapped.rawValue
        result[index] = month
        return result
    }

    /// The kinds of the two months before `key`, the latest first.
    static func previousKinds(_ months: [ChallengeMonth], _ key: Int) -> [[ChallengeKind]] {
        [1, 2].map { back in
            months.first { $0.month == key - back }?.challenges.compactMap { ChallengeKind(rawValue: $0.kind) } ?? []
        }
    }

    /// The most a challenge chosen today can still reach in `month`: what the days before today hold plus a
    /// perfect rest of the month. On the month's first day it never limits a target.
    static func reachable(_ kind: ChallengeKind, _ month: Month, _ data: AchievementData,
                          sessionsAhead: Int, matchesAhead: Int) -> Int {
        let today = max(data.today, month.firstDay)
        let gone: [Int] = Array(month.firstDay..<today)
        let ahead = max(0, month.lastDay - today + 1)
        let played = data.sessions.filter { $0.day >= month.firstDay && $0.day < today }
        switch kind {
        case .checkIns:
            return gone.filter { data.checkInDays[$0] != nil }.count + ahead
        case .hrvMornings:
            return gone.filter { data.hrvDays[$0] != nil }.count + ahead
        case .goodNights:
            return gone.filter { (data.sleepHours[$0] ?? 0) >= Achievements.sleepHours }.count + ahead
        case .mobility:
            return gone.filter { data.mobilityDays.contains($0) }.count + ahead
        case .ratedSessions:
            // A session already played can still be rated.
            return played.count + sessionsAhead
        case .matchNotes:
            return played.filter { $0.summary.kind == .match }.count + matchesAhead
        case .recoveryAfterMatches:
            let open = played.filter { $0.summary.kind == .match && (data.recovered(matchDay: $0.day) != nil || $0.day >= today - 2) }
            return open.count + matchesAhead
        case .warmUpWeeks:
            return month.weeks.filter { (week: Int) -> Bool in
                let days = (week * 7 - 3)...(week * 7 + 3)
                let before = data.warmUpDays.filter { days.contains($0) && $0 < today }.count
                return before + days.filter { $0 >= today }.count >= FIFA11Plus.sessionsPerWeek || data.pausedWeeks.contains(week)
            }.count
        case .restWeeks:
            return month.weeks.filter { (week: Int) -> Bool in
                let days = (week * 7 - 3)...(week * 7 + 3)
                return days.contains { $0 >= today || data.isRestDay($0) } || data.pausedWeeks.contains(week)
            }.count
        }
    }

    /// SplitMix64 of the month and the kind: stable on every platform and run (Swift's `Hasher` is seeded per process).
    static func jitter(_ month: Int, _ kind: ChallengeKind) -> Double {
        var z = UInt64(bitPattern: Int64(month)) &* 0x9E37_79B9_7F4A_7C15 &+ kind.seed &* 0xD1B5_4A32_D192_ED03
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return Double(z >> 11) / Double(UInt64(1) << 53)
    }

    // MARK: Progress

    /// Progress of one stored challenge from the data, up to today.
    static func status(_ record: ChallengeRecord, kind: ChallengeKind, month: Month, _ data: AchievementData) -> ChallengeStatus {
        let last = min(month.lastDay, data.today)
        let paused = data.paused.filter { $0 >= month.firstDay && $0 <= month.lastDay }.count
        let days = month.firstDay <= last ? Array(month.firstDay...last) : []
        func date(_ day: Int) -> Date { Days.date(day, data.calendar) }

        var items: [Date] = []
        switch kind {
        case .checkIns:
            items = days.compactMap { data.checkInDays[$0] }
        case .hrvMornings:
            items = days.compactMap { data.hrvDays[$0] }
        case .goodNights:
            items = days.filter { (data.sleepHours[$0] ?? 0) >= Achievements.sleepHours }.map(date)
        case .mobility:
            items = days.filter(data.mobilityDays.contains).map(date)
        case .ratedSessions:
            items = data.sessions.filter { days.contains($0.day) && $0.summary.effort != nil }.map(\.summary.startDate)
        case .matchNotes:
            items = data.sessions.filter { days.contains($0.day) && $0.summary.kind == .match && $0.summary.diary != nil }
                .map(\.summary.startDate)
        case .recoveryAfterMatches:
            items = data.sessions.filter { days.contains($0.day) && $0.summary.kind == .match }
                .compactMap { data.recovered(matchDay: $0.day).flatMap { $0 <= data.today ? date($0) : nil } }
                .sorted()
        case .warmUpWeeks, .restWeeks:
            for week in month.weeks {
                let monday = week * 7 - 3
                let weekDays = (monday...(monday + 6)).filter { $0 <= data.today }
                let done: Int?
                if kind == .warmUpWeeks {
                    let warmUps = data.warmUpDays.filter(weekDays.contains)
                    done = warmUps.count >= FIFA11Plus.sessionsPerWeek ? warmUps[FIFA11Plus.sessionsPerWeek - 1] : nil
                } else {
                    // A day counts as rest once it is over.
                    done = weekDays.filter { $0 < data.today }.first(where: data.isRestDay)
                }
                if let done {
                    items.append(date(done))
                } else if data.pausedWeeks.contains(week), let day = weekDays.last(where: data.paused.contains) {
                    items.append(date(day))
                }
            }
            items.sort()
        }

        let target = kind.isWeekly || kind == .checkIns || paused == 0 ? record.target
            : max(1, Int((Double(record.target) * Double(month.days - paused) / Double(month.days)).rounded(.up)))
        let completed = items.count >= target ? items[target - 1] : nil
        return ChallengeStatus(kind: kind, month: month.key, target: target, plannedTarget: record.target,
                               progress: min(items.count, target), completedOn: completed, pausedDays: paused)
    }

    struct Result {
        var current: ChallengeMonthReport
        var history: [ChallengeMonthReport]
        var months: [ChallengeMonth]
        var fresh: [ChallengeStatus]
    }

    /// Chooses this month's challenges the first time the month is seen, refreshes the months still
    /// open to late data and keeps the best progress and the first completion of each.
    static func evaluate(_ stored: [ChallengeMonth], _ data: AchievementData) -> Result {
        let currentKey = key(day: data.today)
        var months = stored
        if !months.contains(where: { $0.month == currentKey }) {
            let previous = previousKinds(months, currentKey)
            months.append(ChallengeMonth(month: currentKey, challenges: generate(Month(key: currentKey), data, previous: previous)))
            months.sort { $0.month < $1.month }
        }
        var order: [Candidate]?
        var fresh: [ChallengeStatus] = []
        var reports: [ChallengeMonthReport] = []
        for i in months.indices {
            let month = Month(key: months[i].month)
            let open = month.lastDay + graceDays >= data.today && month.firstDay <= data.today
            var statuses: [ChallengeStatus] = []
            for j in months[i].challenges.indices {
                var record = months[i].challenges[j]
                guard let kind = ChallengeKind(rawValue: record.kind) else { continue }
                if open {
                    let now = status(record, kind: kind, month: month, data)
                    record.progress = max(record.progress, now.progress)
                    record.countedTarget = now.target
                    if record.completedOn == nil, let done = now.completedOn {
                        record.completedOn = done
                        fresh.append(now)
                    }
                    months[i].challenges[j] = record
                }
                let target = record.countedTarget ?? record.target
                var swapTo: ChallengeKind?
                if month.key == currentKey, months[i].swappedFrom == nil, record.completedOn == nil {
                    if order == nil { order = ranked(month, data, previous: previousKinds(months, currentKey)) }
                    swapTo = replacement(for: kind, in: months[i], ranked: order ?? [], data)?.kind
                }
                statuses.append(ChallengeStatus(
                    kind: kind, month: month.key, target: target, plannedTarget: record.target,
                    progress: record.completedOn != nil ? target : min(record.progress, target), completedOn: record.completedOn,
                    pausedDays: data.paused.filter { $0 >= month.firstDay && $0 <= min(month.lastDay, data.today) }.count,
                    basisDone: record.basisDone, basisOf: record.basisOf, swapTo: swapTo
                ))
            }
            reports.append(ChallengeMonthReport(month: month.key, challenges: statuses, daysLeft: max(0, month.lastDay - data.today + 1)))
        }
        let current = reports.first { $0.month == currentKey } ?? ChallengeMonthReport(month: currentKey, challenges: [], daysLeft: 0)
        let history = reports.filter { $0.month < currentKey && !$0.challenges.isEmpty }.reversed()
        return Result(current: current, history: Array(history), months: months, fresh: fresh)
    }
}
