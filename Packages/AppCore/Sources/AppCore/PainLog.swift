import Foundation

// The pain log in the wellness scope (docs/PAIN_LOG.md; docs/research/algorithms/PAIN.md, option A).
// It does three things only: refers to a doctor or physio when a safety question is answered yes,
// lightens the day and keeps extras off a sore area, and guards training with pain at 3/10. It never
// picks, names or links an exercise for the pain and never says what the problem is. Thresholds that
// PAIN.md marks as inferred are app defaults, not validated values.

public enum PainOnset: String, Codable, CaseIterable, Sendable {
    case sudden, gradual
}

/// The safety questions of PAIN.md 1.2, answered yes or no. R9 (7/10 or more, or rising entry after
/// entry) is worked out from the levels, not asked.
public enum PainQuestion: String, Codable, CaseIterable, Sendable {
    case cannotWalk
    case bonyTenderness
    case kneeBend
    case popSwelling
    case lockingGivingWay
    case numbness
    case saddleNumbness
    case systemic
    case hardImpact
    case headKnock
    case chestPain
    case calfKick

    /// The item in PAIN.md 1.2.
    public var code: String {
        switch self {
        case .cannotWalk: "R1"
        case .bonyTenderness: "R2"
        case .kneeBend, .popSwelling, .lockingGivingWay: "R3"
        case .numbness: "R4"
        case .saddleNumbness: "R5"
        case .systemic: "R6"
        case .hardImpact, .headKnock: "R7"
        case .chestPain: "R8"
        case .calfKick: "R10"
        }
    }

    /// Call 112: back pain with saddle numbness or bladder or bowel problems (R5), chest pain or
    /// fainting during exercise (R8).
    public var isEmergency: Bool { self == .saddleNumbness || self == .chestPain }

    /// PAIN.md asks for a check "today" for these, otherwise "before you train it".
    public var isToday: Bool { self == .cannotWalk || self == .bonyTenderness || self == .calfKick }

    /// The questions for one area, the general ones for every area.
    public static func questions(for region: BodyRegion) -> [PainQuestion] {
        let specific: [PainQuestion] = switch region {
        case .ankle: [.bonyTenderness, .popSwelling]
        case .knee: [.bonyTenderness, .kneeBend, .popSwelling, .lockingGivingWay]
        case .calf: [.calfKick]
        case .hip: [.lockingGivingWay]
        case .lowerBack: [.saddleNumbness]
        case .groin, .hamstring, .other: []
        }
        return [.cannotWalk] + specific + [.numbness, .systemic, .hardImpact, .headKnock, .chestPain]
    }

    public func text(for region: BodyRegion, in language: AppLanguage = .current) -> String {
        L10n.pain(language).question(self, region)
    }

    public func label(in language: AppLanguage = .current) -> String {
        L10n.pain(language).flagLabel(self)
    }
}

public struct PainEntry: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var region: BodyRegion
    /// Worst pain in the last 24 hours, 0 (none) to 10.
    public var level: Int
    public var onset: PainOnset
    /// The day it started.
    public var since: Date
    public var recordedAt: Date
    /// Shown back only to the player, at most `noteLimit` characters.
    public var note: String?
    /// The safety questions answered yes.
    public var flags: Set<PainQuestion>
    /// Whether the questions were asked for this entry. An update at the same or a lower level skips
    /// them and keeps the earlier answers (`PainLog.prepared`).
    public var asked: Bool
    /// Self-declared: a doctor or physio has checked it and the player may train. Nothing about the
    /// visit is stored.
    public var clearedAt: Date?
    /// The level when the questions were last answered, for an update that carried the answers over.
    public var answeredLevel: Int?

    public static let noteLimit = 140

    public init(id: UUID = UUID(), region: BodyRegion, level: Int, onset: PainOnset, since: Date, recordedAt: Date,
                note: String? = nil, flags: Set<PainQuestion> = [], asked: Bool = false, clearedAt: Date? = nil) {
        self.id = id
        self.region = region
        self.level = min(10, max(0, level))
        self.onset = onset
        self.since = min(since, recordedAt)
        self.recordedAt = recordedAt
        let trimmed = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.note = trimmed.isEmpty ? nil : String(trimmed.prefix(Self.noteLimit))
        self.flags = flags
        self.asked = asked
        self.clearedAt = clearedAt
    }

    /// A question a later app version added is skipped rather than failing the whole log.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        region = (try? c.decode(BodyRegion.self, forKey: .region)) ?? .other
        level = min(10, max(0, try c.decode(Int.self, forKey: .level)))
        onset = (try? c.decode(PainOnset.self, forKey: .onset)) ?? .gradual
        since = try c.decode(Date.self, forKey: .since)
        recordedAt = try c.decode(Date.self, forKey: .recordedAt)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        flags = Set((try c.decodeIfPresent([String].self, forKey: .flags) ?? []).compactMap(PainQuestion.init(rawValue:)))
        asked = try c.decodeIfPresent(Bool.self, forKey: .asked) ?? false
        clearedAt = try c.decodeIfPresent(Date.self, forKey: .clearedAt)
        answeredLevel = try c.decodeIfPresent(Int.self, forKey: .answeredLevel)
    }

    /// The yes answers that still count: cleared entries have none, and a hard fall or collision counts
    /// only when answered at 4/10 or more (PAIN.md 5.2 row 2); a lower update keeps it until answered again.
    public var openFlags: [PainQuestion] {
        guard clearedAt == nil else { return [] }
        return PainQuestion.allCases.filter { flags.contains($0) && ($0 != .hardImpact || (answeredLevel ?? level) >= 4) }
    }
}

/// The next-morning answer after training with pain.
public struct PainMorningCheck: Codable, Sendable, Hashable {
    public var region: BodyRegion
    public var answeredAt: Date
    /// Back to how it was before the training.
    public var settled: Bool

    public init(region: BodyRegion, answeredAt: Date, settled: Bool) {
        self.region = region
        self.answeredAt = answeredAt
        self.settled = settled
    }
}

/// PAIN.md 5.2, evaluated in this order; the first that applies wins for the area. Row 5 (7/10 or
/// more) is R9 and so part of `referral`; row 8 (soreness after unusual exercise) needs inputs the log
/// doesn't ask for and is not used; row 9 is the separate `persistent` hint.
public enum PainRule: Int, Sendable, Comparable, CaseIterable {
    case emergency = 1
    case referral = 2
    case headKnock = 3
    case suddenRecent = 4
    case restArea = 6
    case mild = 7
    case painFree = 10

    public static func < (a: PainRule, b: PainRule) -> Bool { a.rawValue < b.rawValue }

    /// Rules 1–6 leave recovery only for the day (variant A: pain 4/10 or more anywhere).
    public var limitsToRecovery: Bool { self < .mild }
}

public enum PainTrend: Sendable, Equatable {
    case first, better, same, worse
}

public struct PainAssessment: Sendable, Equatable {
    public var entry: PainEntry
    public var rule: PainRule
    /// The yes answers behind a referral, an emergency or a head knock.
    public var flags: [PainQuestion]
    /// R9: 7/10 or more.
    public var severe: Bool
    /// R9: clearly worse than the entry before, two entries running.
    public var rising: Bool
    public var trend: PainTrend
    /// The morning after training with it, the player said it had not settled.
    public var notSettled: Bool
    /// Row 9: sore for two weeks or more, or the third episode in eight weeks.
    public var persistent: Bool

    public var region: BodyRegion { entry.region }
    public var level: Int { entry.level }
    /// Emergency or a knock to the head: no training suggestion of any kind (PAIN.md 5.2 rows 1 and 3).
    public var blocksAllSuggestions: Bool { rule == .emergency || flags.contains(.headKnock) }
    public var refersToday: Bool { flags.contains { $0.isToday } }
}

/// What the pain log changes about today.
public struct PainDayEffect: Sendable, Equatable {
    /// `.recovery` for rules 1–6, `nil` when the pain only lightens the day or nothing is logged.
    public var ceiling: TrainingType?
    /// Pain 1–3/10 with nothing else: one step lighter.
    public var stepDown: Bool
    public var reasons: [String]
    public var blocksAllSuggestions: Bool

    public static let none = PainDayEffect(ceiling: nil, stepDown: false, reasons: [], blocksAllSuggestions: false)
}

/// S8 (decided 4 Dec 2026): why a mild area (1–3/10) cannot make the day one step lighter. The day's line, the result
/// screen and the Today status then leave the step out; before a match they say to talk to the coach.
public enum PainKeptDay: Sendable, Equatable {
    case matchDay
    /// The day before a match (`TrainingType.activation`).
    case dayBeforeMatch
    /// The planner's recovery day, or the pain log's own for another area at 4/10 or more.
    case recovery

    /// The planner's types that `oneStepDown` leaves as they are; `nil` for a day a mild area makes lighter.
    public init?(planned: TrainingType) {
        switch planned {
        case .matchDay: self = .matchDay
        case .activation: self = .dayBeforeMatch
        case .recovery: self = .recovery
        case .light, .moderate, .main: return nil
        }
    }
}

/// What the result screen shows after an entry. Only referral, load management and the guard;
/// never an exercise and never a reassurance after a yes answer.
public struct PainResult: Sendable, Equatable {
    public var rule: PainRule
    public var title: String
    public var lines: [String]
    public var showsEmergencyCall: Bool
    /// The numbers to offer a call button for; empty without `showsEmergencyCall`.
    public var emergencyNumbers: [String] = []
    /// "A doctor or physio has checked it": offered while a referral, emergency or head knock stands.
    public var offersClearance: Bool
}

/// PAIN.md 2.3 (app default): anything guided stops when pain goes above 3/10, stricter than the 5/10
/// of Silbernagel 2007 because no clinician is in the loop. The next morning the check-in asks whether
/// the pain settled (`PainLog.morningChecksDue`).
public enum PainGuard {
    public static let stopAbove = 3

    public static func mayContinue(painNow level: Int) -> Bool {
        level <= stopAbove
    }
}

/// S5 (decided 4 Dec 2026): the body areas the week plan keeps its extras off, built from the extras gate
/// (`PainLog.extrasGate`, the levels the library reads as `AppModel.painLevels`), so the week plan, the library and Today
/// agree. It only ever takes suggestions away; it never picks one.
public struct PainAreaFilter: Sendable, Equatable {
    /// Today (day offset 0): every area the gate lists, 1/10 or more, as the library and Today's line ("no extras that
    /// load it").
    public var today: Set<BodyRegion>
    /// The following days: the areas at 4/10 or more (`PainLog.recoveryLevel`). An open yes answer reports 10, an emergency
    /// or a knock to the head every area, a worse trend or a morning that did not settle at least 4. They stay out of every
    /// day the plan shows until an update brings them below 4/10, the entry goes stale or a professional's check lifts the
    /// referral; nothing is projected.
    public var later: Set<BodyRegion>

    public static let none = PainAreaFilter(today: [], later: [])

    public init(today: Set<BodyRegion>, later: Set<BodyRegion>) {
        self.today = today
        self.later = later
    }

    public init(levels: [BodyRegion: Int]) {
        today = Set(levels.filter { $0.value >= 1 }.keys)
        later = Set(levels.filter { $0.value >= PainLog.recoveryLevel }.keys)
    }

    public func regions(dayOffset: Int) -> Set<BodyRegion> {
        dayOffset == 0 ? today : later
    }

    /// The first area, in `BodyRegion.allCases` order, that `loads` puts weight on and this filter keeps extras off on that
    /// day; `nil` when the extra may stay.
    public func blocked(_ loads: Set<BodyRegion>, dayOffset: Int) -> BodyRegion? {
        let kept = regions(dayOffset: dayOffset)
        return BodyRegion.allCases.first { kept.contains($0) && loads.contains($0) }
    }

    public func allows(_ loads: Set<BodyRegion>, dayOffset: Int) -> Bool {
        blocked(loads, dayOffset: dayOffset) == nil
    }
}

/// Every pain entry and next-morning answer, on the phone only (GDPR art. 9, PAIN.md 4.6).
public struct PainLog: Codable, Sendable, Equatable {
    public var entries: [PainEntry]
    public var morningChecks: [PainMorningCheck]

    /// App default (PAIN.md 4.6 item 5): entries older than a year are dropped when the log is saved.
    public static let retentionDays = 365
    /// App default: an entry without an open yes answer stops counting when it has not been updated for
    /// two weeks; Today then asks how it is.
    public static let staleAfterDays = 14
    /// PAIN.md 5.1 (inferred): a change of 2 points is "clearly" better or worse.
    public static let trendPoints = 2
    /// PAIN.md 5.2 row 4: sudden pain of the last 72 hours.
    public static let recentDays = 3
    /// PAIN.md 5.2 row 9: sore for 14 days, or 3 episodes in 8 weeks.
    public static let persistentDays = 14
    public static let episodeWindowDays = 56
    public static let episodeCount = 3
    /// Variant A: 4/10 or more anywhere leaves recovery only.
    public static let recoveryLevel = 4
    /// R9: 7/10 or more is a reason to have it checked.
    public static let severeLevel = 7
    /// S6 (decided 4 Dec 2026; PAIN.md 5.2 row 4, "re-ask the screen in 48 h"): a sudden pain gets the safety questions once
    /// more at the first update this many calendar days after they were first answered.
    public static let recheckDays = 2

    public init(entries: [PainEntry] = [], morningChecks: [PainMorningCheck] = []) {
        self.entries = entries
        self.morningChecks = morningChecks
    }

    /// A morning check for a body area a later app version added is skipped rather than failing the whole log.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        entries = try c.decodeIfPresent([PainEntry].self, forKey: .entries) ?? []
        morningChecks = (try c.decodeIfPresent([Skippable<PainMorningCheck>].self, forKey: .morningChecks) ?? []).compactMap(\.value)
    }

    private struct Skippable<Value: Decodable>: Decodable {
        let value: Value?

        init(from decoder: Decoder) throws {
            value = try? Value(from: decoder)
        }
    }

    public var isEmpty: Bool { entries.isEmpty && morningChecks.isEmpty }

    // MARK: Changes

    public mutating func add(_ entry: PainEntry, now: Date, calendar: Calendar) {
        entries.removeAll { $0.id == entry.id }
        entries.append(entry)
        entries.sort { $0.recordedAt < $1.recordedAt }
        trim(now: now, calendar: calendar)
    }

    public mutating func recordMorningCheck(region: BodyRegion, settled: Bool, now: Date, calendar: Calendar) {
        morningChecks.removeAll { $0.region == region && calendar.isDate($0.answeredAt, inSameDayAs: now) }
        morningChecks.append(PainMorningCheck(region: region, answeredAt: now, settled: settled))
        trim(now: now, calendar: calendar)
    }

    /// The player says a doctor or physio has checked it and they may train.
    public mutating func clear(_ id: UUID, now: Date) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[index].clearedAt = now
    }

    public mutating func trim(now: Date, calendar: Calendar) {
        guard let cutoff = calendar.date(byAdding: .day, value: -Self.retentionDays, to: now) else { return }
        entries.removeAll { $0.recordedAt < cutoff }
        morningChecks.removeAll { $0.answeredAt < cutoff }
    }

    /// Restoring a backup: the phone's entries win, the backup adds what the phone lacks.
    public func merged(with other: PainLog) -> PainLog {
        var ids = Set(entries.map(\.id))
        let addedEntries = other.entries.filter { ids.insert($0.id).inserted }
        struct Key: Hashable { let region: BodyRegion; let at: Date }
        var keys = Set(morningChecks.map { Key(region: $0.region, at: $0.answeredAt) })
        let addedChecks = other.morningChecks.filter { keys.insert(Key(region: $0.region, at: $0.answeredAt)).inserted }
        return PainLog(entries: (entries + addedEntries).sorted { $0.recordedAt < $1.recordedAt },
                       morningChecks: (morningChecks + addedChecks).sorted { $0.answeredAt < $1.answeredAt })
    }

    // MARK: Entering pain

    public func latest(_ region: BodyRegion) -> PainEntry? {
        history(region).last
    }

    func history(_ region: BodyRegion) -> [PainEntry] {
        entries.filter { $0.region == region }.sorted { $0.recordedAt < $1.recordedAt }
    }

    /// The previous entry still describes the same episode: it had pain or an open yes answer and is
    /// not stale.
    func ongoing(_ region: BodyRegion, now: Date, calendar: Calendar) -> PainEntry? {
        guard let previous = latest(region), isCurrent(previous, now: now, calendar: calendar) else { return nil }
        return previous
    }

    /// The form's starting values: the ongoing episode's, or a new one that started today.
    public func draft(region: BodyRegion, now: Date, calendar: Calendar) -> PainEntry {
        if let previous = ongoing(region, now: now, calendar: calendar) {
            return PainEntry(region: region, level: previous.level, onset: previous.onset, since: previous.since, recordedAt: now)
        }
        return PainEntry(region: region, level: 2, onset: .gradual, since: calendar.startOfDay(for: now), recordedAt: now)
    }

    /// The safety questions come every time a new episode is logged and every time the level rises
    /// (PAIN.md 1.2), and once more for a sudden pain at the first update two days after the first answers (S6).
    public func needsQuestions(region: BodyRegion, level: Int, now: Date, calendar: Calendar) -> Bool {
        guard let previous = ongoing(region, now: now, calendar: calendar) else { return level > 0 }
        return level > previous.level || (previous.level == 0 && level > 0)
            || (level > 0 && recheckDue(region, now: now, calendar: calendar))
    }

    /// The area's current episode, oldest first: the ongoing entry and every earlier one that was still ongoing when the
    /// next one came (the trend's rule in `assess`). Empty when nothing is ongoing.
    func episode(_ region: BodyRegion, now: Date, calendar: Calendar) -> [PainEntry] {
        guard let latest = ongoing(region, now: now, calendar: calendar) else { return [] }
        var result = [latest]
        for earlier in history(region).dropLast().reversed() {
            guard let next = result.first, isCurrent(earlier, now: next.recordedAt, calendar: calendar) else { break }
            result.insert(earlier, at: 0)
        }
        return result
    }

    /// S6: the episode started suddenly, its first answers are `recheckDays` or more days old, and no entry since then
    /// answered the questions again.
    func recheckDue(_ region: BodyRegion, now: Date, calendar: Calendar) -> Bool {
        let entries = episode(region, now: now, calendar: calendar)
        guard entries.last?.onset == .sudden, let anchor = entries.first(where: \.asked) ?? entries.first else { return false }
        func daysAfterAnchor(_ date: Date) -> Int { Self.days(from: anchor.recordedAt, to: date, calendar) ?? 0 }
        guard daysAfterAnchor(now) >= Self.recheckDays else { return false }
        return !entries.contains { $0.asked && daysAfterAnchor($0.recordedAt) >= Self.recheckDays }
    }

    /// An update that skipped the questions keeps the earlier answers and clearance, so a yes answer
    /// is lifted only by the player's "checked by a professional" or by answering the questions again.
    public func prepared(_ entry: PainEntry, now: Date, calendar: Calendar) -> PainEntry {
        guard !entry.asked, let previous = ongoing(entry.region, now: now, calendar: calendar) else { return entry }
        var carried = entry
        carried.flags = previous.flags
        carried.clearedAt = previous.clearedAt
        carried.answeredLevel = previous.answeredLevel ?? previous.level
        return carried
    }

    // MARK: Assessment

    func isCurrent(_ entry: PainEntry, now: Date, calendar: Calendar) -> Bool {
        if !entry.openFlags.isEmpty { return true }
        guard entry.level > 0, let age = Self.days(from: entry.recordedAt, to: now, calendar) else { return false }
        return age < Self.staleAfterDays
    }

    /// The latest entry of each area that still counts, most serious first.
    public func assessments(now: Date, calendar: Calendar) -> [PainAssessment] {
        BodyRegion.allCases
            .compactMap { latest($0) }
            .filter { isCurrent($0, now: now, calendar: calendar) }
            .map { assess($0, now: now, calendar: calendar) }
            .sorted { ($0.rule, -$0.level) < ($1.rule, -$1.level) }
    }

    /// Latest entries that stopped counting because nobody updated them: Today asks how they are now.
    public func stale(now: Date, calendar: Calendar) -> [PainEntry] {
        BodyRegion.allCases.compactMap { latest($0) }
            .filter { $0.level > 0 && !isCurrent($0, now: now, calendar: calendar) }
            .filter { (Self.days(from: $0.recordedAt, to: now, calendar) ?? 0) < Self.retentionDays }
    }

    public func assess(_ entry: PainEntry, now: Date, calendar: Calendar) -> PainAssessment {
        let before = history(entry.region).filter { $0.recordedAt < entry.recordedAt && $0.id != entry.id }
        // The trend stays inside the episode: an earlier entry counts while it was still ongoing when the next came.
        func sameEpisode(_ earlier: PainEntry?, as later: PainEntry) -> PainEntry? {
            earlier.flatMap { isCurrent($0, now: later.recordedAt, calendar: calendar) ? $0 : nil }
        }
        let previous = sameEpisode(before.last, as: entry)
        let previousTwo = previous.flatMap { sameEpisode(before.dropLast().last, as: $0) }
        let trend: PainTrend
        if let previous, previous.level > 0 {
            let change = entry.level - previous.level
            trend = change >= Self.trendPoints ? .worse : change <= -Self.trendPoints ? .better : .same
        } else {
            trend = .first
        }
        let rising = trend == .worse && previous.map { previous in
            guard let previousTwo, previousTwo.level > 0 else { return false }
            return previous.level - previousTwo.level >= Self.trendPoints
        } == true
        let cleared = entry.clearedAt != nil
        let severe = !cleared && entry.level >= Self.severeLevel
        let notSettled = morningChecks.filter { $0.region == entry.region && $0.answeredAt > entry.recordedAt }
            .max { $0.answeredAt < $1.answeredAt }.map { !$0.settled } ?? false
        let flags = entry.openFlags
        let sinceDays = Self.days(from: Days.noon(entry.since), to: now, calendar) ?? 0

        let rule: PainRule
        if flags.contains(where: \.isEmergency) {
            rule = .emergency
        } else if flags.contains(where: { $0 != .headKnock }) || severe || (rising && !cleared) {
            rule = .referral
        } else if flags.contains(.headKnock) {
            rule = .headKnock
        } else if entry.onset == .sudden, sinceDays <= Self.recentDays, entry.level >= Self.recoveryLevel {
            rule = .suddenRecent
        } else if entry.level >= Self.recoveryLevel || (entry.level > 0 && (trend == .worse || notSettled)) {
            rule = .restArea
        } else if entry.level > 0 {
            rule = .mild
        } else {
            rule = .painFree
        }

        let persistent: Bool = {
            guard entry.level > 0 else { return false }
            if sinceDays >= Self.persistentDays { return true }
            guard let windowStart = calendar.date(byAdding: .day, value: -Self.episodeWindowDays, to: now) else { return false }
            let episodes = Set(history(entry.region)
                .filter { $0.level > 0 && $0.recordedAt >= windowStart }
                .map { calendar.storedDay($0.since) })
            return episodes.count >= Self.episodeCount
        }()

        return PainAssessment(entry: entry, rule: rule, flags: flags, severe: severe, rising: rising && !cleared, trend: trend,
                              notSettled: notSettled, persistent: persistent)
    }

    // MARK: What it changes

    /// Pain level per area for the extras gate: an area that is not in the map is free. Areas with an open
    /// yes answer report 10, and an emergency or a knock to the head reports 10 for every area. An area that
    /// leaves the day at recovery (a worse trend or a morning that did not settle, also under 4/10) reports at
    /// least 4, so the library offers no more than Today: recovery only.
    public func extrasGate(now: Date, calendar: Calendar) -> [BodyRegion: Int] {
        let current = assessments(now: now, calendar: calendar)
        if current.contains(where: \.blocksAllSuggestions) {
            return Dictionary(uniqueKeysWithValues: BodyRegion.allCases.map { ($0, 10) })
        }
        var levels: [BodyRegion: Int] = [:]
        for assessment in current where assessment.rule != .painFree {
            levels[assessment.region] = assessment.rule <= .headKnock ? 10
                : assessment.rule.limitsToRecovery ? max(assessment.level, Self.recoveryLevel) : assessment.level
        }
        return levels
    }

    /// S5: the areas the week plan keeps its extras off now (`PainAreaFilter`), from the same levels.
    public func areaFilter(now: Date, calendar: Calendar) -> PainAreaFilter {
        PainAreaFilter(levels: extrasGate(now: now, calendar: calendar))
    }

    /// S8: the day a mild area cannot make lighter, from the planner's type before the pain log
    /// (`AppModel.plannedAdvice`): recovery when the log itself leaves the day at recovery, else `PainKeptDay(planned:)`;
    /// `nil` when a mild area makes the day one step lighter.
    public func keptDay(planned: TrainingType, now: Date, calendar: Calendar) -> PainKeptDay? {
        let current = assessments(now: now, calendar: calendar).filter { $0.rule != .painFree }
        if current.first?.rule.limitsToRecovery == true { return .recovery }
        return PainKeptDay(planned: planned)
    }

    public func dayEffect(now: Date, calendar: Calendar, language: AppLanguage = .current) -> PainDayEffect {
        dayEffect(now: now, calendar: calendar, language: language, keptDay: false)
    }

    /// `keptDay`: the planner's day cannot get one step lighter (a match day, the day before one, a recovery day). A mild
    /// area's line then leaves the step out (S8, decided 4 Dec 2026), as it does when the pain log itself leaves the day at
    /// recovery.
    func dayEffect(now: Date, calendar: Calendar, language: AppLanguage, keptDay: Bool) -> PainDayEffect {
        let current = assessments(now: now, calendar: calendar).filter { $0.rule != .painFree }
        guard let worst = current.first else { return .none }
        let s = L10n.pain(language)
        let mildKept = keptDay || worst.rule.limitsToRecovery
        var reasons: [String] = []
        for a in current {
            let region = a.region.title(in: language)
            switch a.rule {
            case .emergency: reasons.append(s.dayEmergency)
            case .referral:
                reasons.append(s.dayReferral(region))
                // Another yes answer wins the area, but the knock to the head still means no training at all.
                if a.flags.contains(.headKnock) { reasons.append(s.dayHeadKnock) }
            case .headKnock: reasons.append(s.dayHeadKnock)
            case .suddenRecent, .restArea: reasons.append(s.dayRest(region, a.level))
            case .mild: reasons.append(mildKept ? s.dayMildKept(region, a.level) : s.dayMild(region, a.level))
            case .painFree: break
            }
            if a.persistent && a.rule >= .suddenRecent {
                reasons.append(s.persistentLine(region))
            }
        }
        var unique: [String] = []
        for reason in reasons where !unique.contains(reason) { unique.append(reason) }
        return PainDayEffect(ceiling: worst.rule.limitsToRecovery ? .recovery : nil, stepDown: worst.rule == .mild,
                             reasons: unique, blocksAllSuggestions: current.contains(where: \.blocksAllSuggestions))
    }

    /// Today's suggestion with the pain log applied: recovery only for rules 1–6 (their reasons replace
    /// the schedule's, which no longer apply), one step lighter for 1–3/10. A day that cannot get lighter (a match day, the
    /// day before one, a recovery day) stays as it is without "one step lighter", and before a match the player is told to
    /// talk to the coach (S8). The tip becomes the "not medical advice" line, so nothing next to a pain entry names an
    /// exercise.
    public func adjust(_ advice: TrainingAdvice, now: Date, calendar: Calendar, language: AppLanguage = .current) -> TrainingAdvice {
        let kept = PainKeptDay(planned: advice.type)
        let effect = dayEffect(now: now, calendar: calendar, language: language, keptDay: kept != nil)
        guard !effect.reasons.isEmpty else { return advice }
        let s = L10n.pain(language)
        var result = advice
        result.tip = s.footer
        if let ceiling = effect.ceiling {
            let lowered = advice.type.intensity > ceiling.intensity
            result.type = lowered ? ceiling : advice.type
            // A planner that already chose recovery (ill, day after a match) keeps its own reasons too.
            result.reasons = effect.reasons + (lowered ? [] : advice.reasons) + (advice.type == .matchDay ? [s.dayMatch] : [])
        } else {
            if effect.stepDown { result.type = advice.type.oneStepDown }
            let coach: [String] = switch kept {
            case .matchDay?: [s.dayMatch]
            case .dayBeforeMatch?: [s.dayMatchTomorrow]
            case .recovery?, nil: []
            }
            result.reasons = effect.reasons + coach + advice.reasons
        }
        result.keepMatchRoomHonest()
        return result
    }

    /// The week plan with the pain log applied: after an emergency or a knock to the head no day of it suggests
    /// anything, as the result screen promises, until the entry is cleared or the questions are answered again. Today's
    /// line says so instead of a reason that offered an extra ("only easy recovery", "mobility at most").
    public func gate(_ week: [PlannedDay], now: Date, calendar: Calendar, language: AppLanguage = .current) -> [PlannedDay] {
        guard assessments(now: now, calendar: calendar).contains(where: \.blocksAllSuggestions) else { return week }
        return week.enumerated().map { i, day in
            var gated = day
            gated.suggestions = []
            if i == 0 && !day.isMatchDay { gated.note = L10n.mobility(language).blockNothingToday }
            return gated
        }
    }

    /// Areas the morning check asks about: pain logged before yesterday's training (the player trained
    /// with it) and no answer yet today.
    public func morningChecksDue(trainedOn days: [Date], now: Date, calendar: Calendar) -> [BodyRegion] {
        let today = calendar.startOfDay(for: now)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
              days.contains(where: { calendar.isDate($0, inSameDayAs: yesterday) }) else { return [] }
        return assessments(now: now, calendar: calendar)
            .filter { $0.level > 0 && calendar.startOfDay(for: $0.entry.recordedAt) <= yesterday }
            .filter { a in !morningChecks.contains { $0.region == a.region && $0.answeredAt >= today } }
            .map(\.region)
    }

    // MARK: Result screen

    /// `keptDay` (S8): the day a mild entry cannot make lighter (`keptDay(planned:now:calendar:)`); other rules ignore it.
    public func result(for entry: PainEntry, now: Date, calendar: Calendar, language: AppLanguage = .current,
                       keptDay: PainKeptDay? = nil, country: String? = EmergencyNumbers.deviceCountry) -> PainResult {
        Self.result(assess(entry, now: now, calendar: calendar), language: language, keptDay: keptDay, country: country)
    }

    public static func result(_ a: PainAssessment, language: AppLanguage = .current, keptDay: PainKeptDay? = nil,
                              country: String? = EmergencyNumbers.deviceCountry) -> PainResult {
        let s = L10n.pain(language)
        let region = a.region.title(in: language)
        var lines: [String] = []
        switch a.rule {
        case .emergency:
            let numbers = EmergencyNumbers.phrase(country: country, language: language)
            if a.flags.contains(.saddleNumbness) { lines.append(s.emergencyBack(numbers)) }
            if a.flags.contains(.chestPain) { lines.append(s.emergencyChest(numbers)) }
            return PainResult(rule: .emergency, title: s.emergencyTitle, lines: lines, showsEmergencyCall: true,
                              emergencyNumbers: EmergencyNumbers.numbers(country: country), offersClearance: true)
        case .referral:
            var reasons = a.flags.filter { $0 != .headKnock }.map { $0.label(in: language) }
            if a.severe { reasons.append(s.flagSevere) }
            if a.rising { reasons.append(s.flagRising) }
            lines.append(s.referralBody(s.list(reasons)))
            if a.refersToday { lines.append(s.referralToday) }
            if a.flags.contains(.headKnock) { lines += [s.headKnockBody, s.headKnockTimeline, s.headKnockSigns] }
            return PainResult(rule: .referral, title: s.referralTitle, lines: lines, showsEmergencyCall: false, offersClearance: true)
        case .headKnock:
            return PainResult(rule: .headKnock, title: s.headKnockTitle, lines: [s.headKnockBody, s.headKnockTimeline, s.headKnockSigns],
                              showsEmergencyCall: false,
                              offersClearance: true)
        case .suddenRecent, .restArea:
            if a.level >= Self.recoveryLevel {
                lines.append(s.restLevel(region, a.level))
            } else if a.notSettled {
                lines.append(s.restNotSettled(region))
            } else {
                lines.append(s.restWorse(region))
            }
            if a.rule == .suddenRecent { lines.append(s.restSudden) }
            lines.append(s.restCommon)
        case .mild:
            if let keptDay {
                // S8: the day stays; before a match the screen says what Today says.
                lines.append(s.mildKeptBody(region, a.level))
                switch keptDay {
                case .matchDay: lines.append(s.dayMatch)
                case .dayBeforeMatch: lines.append(s.dayMatchTomorrow)
                case .recovery: break
                }
            } else {
                lines.append(s.mildBody(region, a.level))
            }
            lines.append(s.guardLine)
        case .painFree:
            lines.append(s.painFreeBody)
        }
        if a.persistent { lines.append(s.persistentLine(region)) }
        if a.entry.clearedAt != nil {
            lines.append(s.clearedLine)
        } else if a.entry.asked && a.level > 0 {
            lines.append(s.negativeScreen)
        }
        let mildTitle = switch keptDay {
        case .matchDay?, .dayBeforeMatch?: s.mildCoachTitle
        case .recovery?: s.mildKeptTitle
        case nil: s.mildTitle
        }
        let title = switch a.rule {
        case .suddenRecent, .restArea: s.restTitle
        case .mild: mildTitle
        default: s.painFreeTitle
        }
        return PainResult(rule: a.rule, title: title, lines: lines, showsEmergencyCall: false, offersClearance: false)
    }

    /// One short status for the Today card; `keptDay` (S8) changes only a mild area's.
    public static func status(_ rule: PainRule, keptDay: PainKeptDay? = nil, language: AppLanguage = .current) -> String {
        let s = L10n.pain(language)
        let mild = switch keptDay {
        case .matchDay?, .dayBeforeMatch?: s.statusMildCoach
        case .recovery?: s.statusMildKept
        case nil: s.statusMild
        }
        return switch rule {
        case .emergency: s.statusEmergency
        case .referral: s.statusReferral
        case .headKnock: s.statusHeadKnock
        case .suddenRecent, .restArea: s.statusRest
        case .mild: mild
        case .painFree: s.painFreeTitle
        }
    }

    // MARK: Export

    /// The player's own copy of the log (Settings → Pain log). Notes are theirs, so they are included.
    public func csv(calendar: Calendar = .current) -> String {
        let formatter = ISO8601DateFormatter()
        var lines = ["recorded,area,level,onset,since,yes_answers,checked_by_professional,note"]
        for e in entries.sorted(by: { $0.recordedAt < $1.recordedAt }) {
            let flags = PainQuestion.allCases.filter { e.flags.contains($0) }.map(\.rawValue).joined(separator: " ")
            let note = (e.note ?? "").replacingOccurrences(of: "\"", with: "\"\"")
            lines.append([formatter.string(from: e.recordedAt), e.region.rawValue, "\(e.level)", e.onset.rawValue,
                          calendar.isoDay(Days.noon(e.since)), flags, e.clearedAt.map { formatter.string(from: $0) } ?? "",
                          "\"\(note)\""].joined(separator: ","))
        }
        for c in morningChecks.sorted(by: { $0.answeredAt < $1.answeredAt }) {
            lines.append([formatter.string(from: c.answeredAt), c.region.rawValue, "", c.settled ? "settled" : "not_settled",
                          "", "", "", "\"\""].joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    static func days(from start: Date, to end: Date, _ calendar: Calendar) -> Int? {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day
    }
}

extension BackupMerge {
    /// S7 (decided 4 Dec 2026): a backup's pain entries come in only under this iPhone's agreement: the one it has (in
    /// `settings`, after the settings choice, which never takes the backup's), or the one the player gave on the restore
    /// screen (`agreedAt`). The agreement date a backup carries never comes back. Entries past the one-year retention do
    /// not come back from an old backup.
    public static func mergePainLog(_ backup: BackupContents, phone: PainLog, settings: AppSettings, agreedAt: Date? = nil,
                                    now: Date, calendar: Calendar) -> (log: PainLog, consent: Date?) {
        let consent = settings.painLogConsent ?? agreedAt
        guard consent != nil else { return (phone, nil) }
        var merged = phone.merged(with: backup.painLog)
        merged.trim(now: now, calendar: calendar)
        return (merged, consent)
    }

    /// S7: the restore screen asks for the agreement first when the backup would bring pain entries (within the
    /// retention) to an iPhone without one: never given or withdrawn, which look the same and may not take the backup's.
    public static func painRestoreNeedsConsent(_ backup: PainLog, phoneConsent: Date?, now: Date, calendar: Calendar) -> Bool {
        guard phoneConsent == nil else { return false }
        var restorable = backup
        restorable.trim(now: now, calendar: calendar)
        return !restorable.isEmpty
    }
}
