import Foundation

/// A set of whole numbers (day or week numbers) kept as sorted, non-touching closed ranges, so a
/// daily habit of several years stays a handful of numbers. Encoded as a flat array of bounds.
public struct IntRanges: Codable, Sendable, Hashable {
    public private(set) var ranges: [ClosedRange<Int>] = []

    public init() {}

    public init<S: Sequence>(_ values: S) where S.Element == Int {
        insert(contentsOf: values)
    }

    public var count: Int { ranges.reduce(0) { $0 + $1.count } }
    public var isEmpty: Bool { ranges.isEmpty }
    public var values: [Int] { ranges.flatMap { Array($0) } }

    public func contains(_ value: Int) -> Bool {
        var low = 0, high = ranges.count - 1
        while low <= high {
            let mid = (low + high) / 2
            if ranges[mid].upperBound < value { low = mid + 1 } else if ranges[mid].lowerBound > value { high = mid - 1 } else { return true }
        }
        return false
    }

    public mutating func insert<S: Sequence>(contentsOf values: S) where S.Element == Int {
        let fresh = values.filter { !contains($0) }
        guard !fresh.isEmpty else { return }
        var bounds = ranges
        bounds.append(contentsOf: fresh.map { $0...$0 })
        bounds.sort { $0.lowerBound < $1.lowerBound }
        var merged: [ClosedRange<Int>] = []
        for range in bounds {
            if let last = merged.last, range.lowerBound <= last.upperBound + 1 {
                merged[merged.count - 1] = last.lowerBound...max(last.upperBound, range.upperBound)
            } else {
                merged.append(range)
            }
        }
        ranges = merged
    }

    public func union(_ other: IntRanges) -> IntRanges {
        var result = self
        result.insert(contentsOf: other.values)
        return result
    }

    public init(from decoder: Decoder) throws {
        let bounds = try decoder.singleValueContainer().decode([Int].self)
        var values: [Int] = []
        var i = 0
        while i + 1 < bounds.count {
            if bounds[i] <= bounds[i + 1], bounds[i + 1] - bounds[i] < 100_000 { values += Array(bounds[i]...bounds[i + 1]) }
            i += 2
        }
        self.init(values)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(ranges.flatMap { [$0.lowerBound, $0.upperBound] })
    }
}

/// One stored monthly challenge. The kind is kept as text, so a challenge a later version added
/// survives an older app and a backup round trip.
public struct ChallengeRecord: Codable, Sendable, Hashable {
    public var kind: String
    /// The target chosen when the month started; days the player was ill or logged pain lower the
    /// target that counts (`ChallengeStatus.target`), never this one.
    public var target: Int
    /// The best progress seen, towards the target that counted then.
    public var progress: Int
    /// The target that counted when the month was last evaluated.
    public var countedTarget: Int?
    public var completedOn: Date?
    /// The two numbers from the player's eight weeks before the month that the "why this one" line shows (see
    /// `ChallengeBasis`); kept here because the data they came from is trimmed later. `nil` in a record an older version made.
    public var basisDone: Int?
    public var basisOf: Int?

    public init(kind: String, target: Int, progress: Int = 0, countedTarget: Int? = nil, completedOn: Date? = nil,
                basisDone: Int? = nil, basisOf: Int? = nil) {
        self.kind = kind
        self.target = target
        self.progress = progress
        self.countedTarget = countedTarget
        self.completedOn = completedOn
        self.basisDone = basisDone
        self.basisOf = basisOf
    }
}

/// The challenges of one calendar month. `month` is year × 12 + month − 1.
public struct ChallengeMonth: Codable, Sendable, Hashable {
    public var month: Int
    public var challenges: [ChallengeRecord]
    /// The kind the player swapped out this month (one swap a month); `nil` while the month is as the generator chose it. An older
    /// version ignores the key and shows the month's challenges as they are, and may drop the key when it saves again.
    public var swappedFrom: String?

    public init(month: Int, challenges: [ChallengeRecord], swappedFrom: String? = nil) {
        self.month = month
        self.challenges = challenges
        self.swappedFrom = swappedFrom
    }

    public var year: Int { month / 12 }
    /// 1...12
    public var monthOfYear: Int { month % 12 + 1 }
    public var completed: Int { challenges.filter { $0.completedOn != nil }.count }

    /// How far the player got: challenges completed, then the share of the targets reached.
    var standing: (Int, Double) {
        let reached = challenges.reduce(0.0) { (sum: Double, record: ChallengeRecord) -> Double in
            let target: Int = max(1, record.countedTarget ?? record.target)
            return sum + min(1.0, Double(record.progress) / Double(target))
        }
        return (completed, reached)
    }
}

/// What the endless levels and the monthly challenges remember beyond the data the app keeps:
/// check-ins and HRV are trimmed to a year, Health sleep and the extras log to 60 days and the
/// FIFA 11+ list to 200 entries, yet a count of 400 mornings must not fall back. Each level that
/// reads trimmed data keeps the day (or week) numbers it has counted; only ever added to.
public struct AchievementLedger: Codable, Sendable, Hashable {
    /// By `LadderKind` raw value, plus `breakDaysKey`.
    public var counted: [String: IntRanges]
    /// Oldest first; every month the app was opened in since the challenges began.
    public var challengeMonths: [ChallengeMonth]

    public init(counted: [String: IntRanges] = [:], challengeMonths: [ChallengeMonth] = []) {
        self.counted = counted
        self.challengeMonths = challengeMonths
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        counted = (try? c.decodeIfPresent([String: IntRanges].self, forKey: .counted)) ?? [:]
        challengeMonths = (try? c.decodeIfPresent([ChallengeMonth].self, forKey: .challengeMonths)) ?? []
    }

    /// Restoring a backup: counted days of both sides; per month the phone's challenges, with the
    /// best progress and the earliest completion of either side. When the two sides chose a month apart
    /// (a backup restored on a new phone that already picked the month from no history), the side further
    /// on keeps the whole month; on a tie the backup, whose month came from the player's history.
    public static func merge(_ phone: AchievementLedger?, _ backup: AchievementLedger?) -> AchievementLedger? {
        guard let backup else { return phone }
        guard let phone else { return backup }
        var counted = phone.counted
        for (key, ranges) in backup.counted { counted[key] = counted[key].map { $0.union(ranges) } ?? ranges }
        var months = Dictionary(phone.challengeMonths.map { ($0.month, $0) }, uniquingKeysWith: { first, _ in first })
        for other in backup.challengeMonths {
            guard var mine = months[other.month] else {
                months[other.month] = other
                continue
            }
            if Set(mine.challenges.map(\.kind)) != Set(other.challenges.map(\.kind)) {
                if other.standing >= mine.standing { months[other.month] = other }
                continue
            }
            mine.swappedFrom = mine.swappedFrom ?? other.swappedFrom
            for i in mine.challenges.indices {
                guard let match = other.challenges.first(where: { $0.kind == mine.challenges[i].kind }) else { continue }
                mine.challenges[i].progress = max(mine.challenges[i].progress, match.progress)
                mine.challenges[i].completedOn = [mine.challenges[i].completedOn, match.completedOn].compactMap { $0 }.min()
            }
            months[other.month] = mine
        }
        return AchievementLedger(counted: counted, challengeMonths: months.values.sorted { $0.month < $1.month })
    }
}

extension AchievementLedger {
    /// The `counted` entry with the days season-break plans paused (ACHIEVEMENTS.md rule 4, O2). Kept with the levels' days,
    /// so backups merge it (`merge`) and an older version that saves the ledger again keeps it.
    public static let breakDaysKey = "breakDays"

    /// This ledger with the days `plan` has paused by `today` added: when the player stops or replaces a break plan, its past
    /// weeks stay paused for the streaks and challenges (O2, decided 4 Dec 2026). Another plan, `nil` or a break that has
    /// not begun adds nothing.
    public func recordingBreak(_ plan: TrainingPlan?, today: Date, calendar: Calendar) -> AchievementLedger {
        let gregorian = calendar.gregorian
        guard let days = Achievements.breakDays(plan, today: Days.day(today, gregorian), calendar: gregorian) else { return self }
        var copy = self
        var set = counted[Self.breakDaysKey] ?? IntRanges()
        set.insert(contentsOf: days)
        copy.counted[Self.breakDaysKey] = set
        return copy
    }
}
