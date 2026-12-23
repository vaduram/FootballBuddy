import Foundation

// The player's own runs (docs/RUNS.md): a quick goal or a structured run the player composed, saved under "My runs" on
// the iPhone and the watch. Every limit below is a design choice of the app, not a training recommendation.

public enum RunLimits {
    public static let seconds = 10...(6 * 3600)
    public static let meters = 50...100_000
    public static let kcal = 10...5_000
    public static let paceKmh = 4.0...30.0
    public static let heartRate = 60...230
    public static let repeats = 1...50
    public static let stepsPerBlock = 8
    public static let blocks = 8
    /// Steps of the whole run with its repeats written out, without warm-up and cool-down.
    public static let expandedSteps = 200
    public static let nameLength = 40
    public static let savedRuns = 50
    /// Deleted runs are remembered so the other device does not bring them back.
    public static let tombstones = 200
}

/// How one step ends.
public enum RunEnd: Hashable, Sendable {
    /// The player taps Next (or ends the run).
    case open
    case time(Int)
    case distance(Int)
    /// The watch's estimate of active energy, kcal.
    case energy(Int)

    public var clamped: RunEnd {
        func clip(_ value: Int, _ range: ClosedRange<Int>) -> Int { min(range.upperBound, max(range.lowerBound, value)) }
        switch self {
        case .open: return .open
        case .time(let s): return .time(clip(s, RunLimits.seconds))
        case .distance(let m): return .distance(clip(m, RunLimits.meters))
        case .energy(let k): return .energy(clip(k, RunLimits.kcal))
        }
    }
}

extension RunEnd: Codable {
    private enum CodingKeys: String, CodingKey { case kind = "k", value = "v" }

    /// An end this version does not know fails: running a different workout than the player composed is worse than
    /// leaving the run out.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try c.decode(String.self, forKey: .kind)
        let value = try c.decodeIfPresent(Int.self, forKey: .value)
        switch (kind, value) {
        case ("open", _): self = .open
        case ("time", let v?): self = RunEnd.time(v).clamped
        case ("distance", let v?): self = RunEnd.distance(v).clamped
        case ("energy", let v?): self = RunEnd.energy(v).clamped
        default: throw DecodingError.dataCorruptedError(forKey: .kind, in: c, debugDescription: "Unknown run end")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .open: try c.encode("open", forKey: .kind)
        case .time(let s): try c.encode("time", forKey: .kind); try c.encode(s, forKey: .value)
        case .distance(let m): try c.encode("distance", forKey: .kind); try c.encode(m, forKey: .value)
        case .energy(let k): try c.encode("energy", forKey: .kind); try c.encode(k, forKey: .value)
        }
    }
}

public enum RunStepKind: String, Codable, Sendable, CaseIterable {
    case work, recovery, warmUp, coolDown
}

/// One step: what it is, how it ends and an optional pace or heart-rate range.
public struct RunStep: Hashable, Sendable {
    public var kind: RunStepKind
    public var end: RunEnd
    public var paceKmh: ClosedRange<Double>?
    public var heartRate: ClosedRange<Int>?
    /// A pacer: this distance step in this time, with the watch showing how far ahead or behind the player is.
    public var pacerSeconds: Int?

    public init(_ kind: RunStepKind = .work, _ end: RunEnd, paceKmh: ClosedRange<Double>? = nil,
                heartRate: ClosedRange<Int>? = nil, pacerSeconds: Int? = nil) {
        self.kind = kind
        self.end = end.clamped
        self.paceKmh = paceKmh.map(Self.clampedPace)
        // One target: a pace wins over a heart rate.
        self.heartRate = paceKmh == nil ? heartRate.map(Self.clampedHeartRate) : nil
        if case .distance = self.end, let pacerSeconds {
            self.pacerSeconds = min(RunLimits.seconds.upperBound, max(RunLimits.seconds.lowerBound, pacerSeconds))
        }
    }

    static func clampedPace(_ range: ClosedRange<Double>) -> ClosedRange<Double> {
        let low = min(RunLimits.paceKmh.upperBound, max(RunLimits.paceKmh.lowerBound, range.lowerBound))
        let high = min(RunLimits.paceKmh.upperBound, max(low, range.upperBound))
        return low...high
    }

    static func clampedHeartRate(_ range: ClosedRange<Int>) -> ClosedRange<Int> {
        let low = min(RunLimits.heartRate.upperBound, max(RunLimits.heartRate.lowerBound, range.lowerBound))
        let high = min(RunLimits.heartRate.upperBound, max(low, range.upperBound))
        return low...high
    }
}

extension RunStep: Codable {
    private enum CodingKeys: String, CodingKey {
        case kind = "k", end = "e", paceKmh = "v", heartRate = "h", pacerSeconds = "p"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let pace = (try? c.decodeIfPresent([Double].self, forKey: .paceKmh)).flatMap { $0 }
            .flatMap { $0.count == 2 && $0[0] <= $0[1] ? $0[0]...$0[1] : nil }
        let heart = (try? c.decodeIfPresent([Int].self, forKey: .heartRate)).flatMap { $0 }.flatMap(GuidedStep.range)
        self.init((try? c.decodeIfPresent(RunStepKind.self, forKey: .kind)) ?? .work,
                  try c.decode(RunEnd.self, forKey: .end), paceKmh: pace, heartRate: heart,
                  pacerSeconds: (try? c.decodeIfPresent(Int.self, forKey: .pacerSeconds)) ?? nil)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(kind, forKey: .kind)
        try c.encode(end, forKey: .end)
        try c.encodeIfPresent(paceKmh.map { [$0.lowerBound, $0.upperBound] }, forKey: .paceKmh)
        try c.encodeIfPresent(heartRate.map(GuidedStep.array), forKey: .heartRate)
        try c.encodeIfPresent(pacerSeconds, forKey: .pacerSeconds)
    }
}

/// Steps repeated a number of times.
public struct RunBlock: Hashable, Sendable, Codable {
    public var repeats: Int
    public var steps: [RunStep]

    public init(repeats: Int = 1, steps: [RunStep]) {
        self.repeats = min(RunLimits.repeats.upperBound, max(RunLimits.repeats.lowerBound, repeats))
        self.steps = Array(steps.prefix(RunLimits.stepsPerBlock))
    }

    private enum CodingKeys: String, CodingKey { case repeats = "n", steps = "s" }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(repeats: (try? c.decodeIfPresent(Int.self, forKey: .repeats)) ?? 1,
                  steps: try c.decode([RunStep].self, forKey: .steps))
    }
}

/// The one goal of a quick run, chosen on the watch or the iPhone.
public enum RunGoal: Hashable, Sendable {
    case open
    case time(seconds: Int)
    case distance(meters: Int)
    case energy(kcal: Int)
    case pacer(meters: Int, seconds: Int)
}

public struct MyRun: Identifiable, Hashable, Sendable {
    public var id: UUID
    /// The player's own name; `nil` for the name built from the content (`MyRunFormat.name`).
    public var name: String?
    public var created: Date
    /// The last edit of name or content; the newer one wins between the devices.
    public var modified: Date
    public var lastUsed: Date?
    public var warmUp: RunStep?
    public var blocks: [RunBlock]
    public var coolDown: RunStep?

    public init(id: UUID = UUID(), name: String? = nil, created: Date = Date(), modified: Date? = nil, lastUsed: Date? = nil,
                warmUp: RunStep? = nil, blocks: [RunBlock], coolDown: RunStep? = nil) {
        self.id = id
        self.name = Self.cleanName(name)
        self.created = created
        self.modified = modified ?? created
        self.lastUsed = lastUsed
        self.warmUp = warmUp.map { var step = $0; step.kind = .warmUp; return step }
        self.coolDown = coolDown.map { var step = $0; step.kind = .coolDown; return step }
        var total = 0
        self.blocks = blocks.prefix(RunLimits.blocks).compactMap { block in
            guard !block.steps.isEmpty else { return nil }
            let room = (RunLimits.expandedSteps - total) / block.steps.count
            guard room > 0 else { return nil }
            var copy = block
            copy.repeats = min(block.repeats, room)
            total += copy.repeats * copy.steps.count
            return copy
        }
    }

    public static func cleanName(_ name: String?) -> String? {
        let text = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : String(text.prefix(RunLimits.nameLength))
    }

    public static func quick(_ goal: RunGoal, id: UUID = UUID(), created: Date = Date()) -> MyRun {
        let step: RunStep
        switch goal {
        case .open: step = RunStep(.work, .open)
        case .time(let s): step = RunStep(.work, .time(s))
        case .distance(let m): step = RunStep(.work, .distance(m))
        case .energy(let k): step = RunStep(.work, .energy(k))
        case .pacer(let m, let s): step = RunStep(.work, .distance(m), pacerSeconds: s)
        }
        return MyRun(id: id, created: created, blocks: [RunBlock(steps: [step])])
    }

    /// The goal of a run that is just one step, without warm-up, cool-down or a target.
    public var quickGoal: RunGoal? {
        guard warmUp == nil, coolDown == nil, blocks.count == 1, blocks[0].repeats == 1, blocks[0].steps.count == 1 else { return nil }
        let step = blocks[0].steps[0]
        guard step.paceKmh == nil, step.heartRate == nil, step.kind == .work else { return nil }
        switch step.end {
        case .open: return .open
        case .time(let s): return .time(seconds: s)
        case .distance(let m): return step.pacerSeconds.map { .pacer(meters: m, seconds: $0) } ?? .distance(meters: m)
        case .energy(let k): return .energy(kcal: k)
        }
    }

    /// The steps in the order they are run, repeats written out, with "which repeat of how many" for a repeated block.
    public var expanded: [(step: RunStep, lap: Int?, laps: Int?)] {
        var out: [(RunStep, Int?, Int?)] = []
        if let warmUp { out.append((warmUp, nil, nil)) }
        for block in blocks {
            for lap in 1...block.repeats {
                for step in block.steps { out.append((step, block.repeats > 1 ? lap : nil, block.repeats > 1 ? block.repeats : nil)) }
            }
        }
        if let coolDown { out.append((coolDown, nil, nil)) }
        return out
    }

    public var isEmpty: Bool { blocks.isEmpty }
}

extension MyRun: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, name = "n", created = "t", modified = "m", lastUsed = "u", warmUp = "w", blocks = "b", coolDown = "c"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let created = (try? c.decodeIfPresent(Date.self, forKey: .created)) ?? Date(timeIntervalSince1970: 0)
        self.init(id: try c.decode(UUID.self, forKey: .id),
                  name: (try? c.decodeIfPresent(String.self, forKey: .name)) ?? nil,
                  created: created,
                  modified: (try? c.decodeIfPresent(Date.self, forKey: .modified)) ?? nil,
                  lastUsed: (try? c.decodeIfPresent(Date.self, forKey: .lastUsed)) ?? nil,
                  warmUp: try c.decodeIfPresent(RunStep.self, forKey: .warmUp),
                  blocks: try c.decode([RunBlock].self, forKey: .blocks),
                  coolDown: try c.decodeIfPresent(RunStep.self, forKey: .coolDown))
        if blocks.isEmpty {
            throw DecodingError.dataCorruptedError(forKey: .blocks, in: c, debugDescription: "A run without steps")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encodeIfPresent(name, forKey: .name)
        try c.encode(created, forKey: .created)
        try c.encode(modified, forKey: .modified)
        try c.encodeIfPresent(lastUsed, forKey: .lastUsed)
        try c.encodeIfPresent(warmUp, forKey: .warmUp)
        try c.encode(blocks, forKey: .blocks)
        try c.encodeIfPresent(coolDown, forKey: .coolDown)
    }
}

/// "My runs" of one device, with what was deleted, so two devices that both changed it can be merged without loss.
public struct MyRunLibrary: Hashable, Sendable {
    public struct Tombstone: Hashable, Sendable, Codable {
        public var id: UUID
        public var at: Date
    }

    /// The key of the library in the application context and in a `transferUserInfo`.
    public static let userInfoKey = "myRuns"
    /// A larger library travels as a `transferUserInfo` instead of inside the settings' application context (design choice).
    public static let contextByteLimit = 40_000

    /// Canonical order: oldest first, so equal libraries compare equal.
    public private(set) var runs: [MyRun]
    public private(set) var deleted: [Tombstone]

    public init(runs: [MyRun] = [], deleted: [Tombstone] = []) {
        self.runs = Self.canonical(runs)
        self.deleted = Self.canonical(deleted)
    }

    public var isEmpty: Bool { runs.isEmpty && deleted.isEmpty }
    public var isFull: Bool { runs.count >= RunLimits.savedRuns }

    /// The list as shown: the last used or edited first.
    public var recent: [MyRun] { runs.sorted { Self.touched($0) > Self.touched($1) } }

    public func run(_ id: UUID) -> MyRun? { runs.first { $0.id == id } }

    /// Adds or replaces. `false` when a new run would not fit (`RunLimits.savedRuns`).
    @discardableResult
    public mutating func save(_ run: MyRun, now: Date = Date()) -> Bool {
        guard !run.isEmpty else { return false }
        var copy = run
        if let existing = self.run(run.id) {
            guard existing != run else { return true }
            copy.lastUsed = [existing.lastUsed, run.lastUsed].compactMap { $0 }.max()
        } else if isFull {
            return false
        }
        copy.modified = now
        runs = Self.canonical(runs.filter { $0.id != run.id } + [copy])
        deleted.removeAll { $0.id == run.id }
        return true
    }

    public mutating func rename(_ id: UUID, to name: String, now: Date = Date()) {
        guard var run = run(id) else { return }
        run.name = MyRun.cleanName(name)
        save(run, now: now)
    }

    /// The copy, or `nil` when the library is full.
    @discardableResult
    public mutating func duplicate(_ id: UUID, name: String?, now: Date = Date()) -> MyRun? {
        guard let run = run(id) else { return nil }
        let copy = MyRun(name: name, created: now, warmUp: run.warmUp, blocks: run.blocks, coolDown: run.coolDown)
        return save(copy, now: now) ? copy : nil
    }

    public mutating func delete(_ id: UUID, now: Date = Date()) {
        guard run(id) != nil else { return }
        runs.removeAll { $0.id == id }
        deleted = Self.canonical(deleted.filter { $0.id != id } + [Tombstone(id: id, at: now)])
    }

    public mutating func deleteAll(now: Date = Date()) {
        for run in runs { delete(run.id, now: now) }
    }

    /// The run was started; does not count as an edit.
    public mutating func markUsed(_ id: UUID, at date: Date = Date()) {
        guard let index = runs.firstIndex(where: { $0.id == id }) else { return }
        runs[index].lastUsed = max(runs[index].lastUsed ?? date, date)
    }

    /// Both devices' changes: per run the newer edit, the later use; a deletion wins over every edit made before it.
    public static func merged(_ first: MyRunLibrary, _ second: MyRunLibrary) -> MyRunLibrary {
        var tombstones: [UUID: Date] = [:]
        for stone in first.deleted + second.deleted { tombstones[stone.id] = max(tombstones[stone.id] ?? stone.at, stone.at) }
        var byID: [UUID: MyRun] = [:]
        for run in first.runs + second.runs {
            guard let kept = byID[run.id] else {
                byID[run.id] = run
                continue
            }
            var winner = run.modified > kept.modified ? run : kept
            winner.lastUsed = [kept.lastUsed, run.lastUsed].compactMap { $0 }.max()
            byID[run.id] = winner
        }
        var runs = byID.values.filter { run in tombstones[run.id].map { $0 < run.modified } ?? true }
        // Both sides can be under the cap and over it together: the ones not touched for longest go.
        runs = Array(runs.sorted { (touched($0), $0.id.uuidString) > (touched($1), $1.id.uuidString) }.prefix(RunLimits.savedRuns))
        for run in runs { tombstones[run.id] = nil }
        return MyRunLibrary(runs: runs, deleted: tombstones.map { Tombstone(id: $0.key, at: $0.value) })
    }

    /// A backup restore is the player asking for the runs back: a run deleted since the backup returns, as of now.
    public static func restored(phone: MyRunLibrary, backup: MyRunLibrary, now: Date) -> MyRunLibrary {
        var result = phone
        for run in backup.runs where phone.run(run.id) == nil {
            result.save(run, now: now)
        }
        return result
    }

    private static func touched(_ run: MyRun) -> Date { max(run.modified, run.lastUsed ?? run.modified) }

    private static func canonical(_ runs: [MyRun]) -> [MyRun] {
        runs.sorted { ($0.created, $0.id.uuidString) < ($1.created, $1.id.uuidString) }
    }

    private static func canonical(_ stones: [Tombstone]) -> [Tombstone] {
        Array(stones.sorted { ($0.at, $0.id.uuidString) < ($1.at, $1.id.uuidString) }.suffix(RunLimits.tombstones))
    }

    public func encoded() -> Data? { try? JSONEncoder().encode(self) }

    public static func decode(_ data: Data?) -> MyRunLibrary? {
        data.flatMap { try? JSONDecoder().decode(MyRunLibrary.self, from: $0) }
    }
}

extension MyRunLibrary: Codable {
    private enum CodingKeys: String, CodingKey { case runs, deleted }

    /// A run this version cannot read is left out; the rest stays.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(runs: c.decodeLenientList(MyRun.self, forKey: .runs, in: decoder),
                  deleted: c.decodeLenientList(Tombstone.self, forKey: .deleted, in: decoder))
    }
}
