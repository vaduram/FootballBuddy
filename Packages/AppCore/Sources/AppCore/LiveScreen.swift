import Foundation

/// A number the watch can show while it records.
public enum LiveField: String, Codable, Sendable, CaseIterable, Identifiable {
    case periodClock, totalTime, distance, heartRate, speed, topSpeed, sprints, accelerations, kicks, average, pace, calories

    public var id: String { rawValue }
}

public enum LiveScreenKind: String, Codable, Sendable, CaseIterable, Identifiable {
    case match, training, run

    public var id: String { rawValue }

    public init(_ session: SessionKind) {
        self = session == .match ? .match : .training
    }

    /// Only what has a live source: a run has no periods and no kick detector, and a match or training does not read
    /// the active energy from Health.
    public var available: [LiveField] {
        LiveField.allCases.filter { field in
            switch field {
            case .periodClock: self == .match
            case .kicks: self != .run
            case .calories: self == .run
            default: true
            }
        }
    }

    /// Our design choice, not taken from any source.
    public var defaultFields: [LiveField] {
        switch self {
        case .match: [.periodClock, .heartRate, .distance, .topSpeed, .sprints, .kicks, .accelerations, .speed, .totalTime]
        case .training: [.totalTime, .heartRate, .distance, .topSpeed, .sprints, .kicks, .accelerations, .speed]
        case .run: [.pace, .heartRate, .distance, .totalTime, .average, .calories, .topSpeed]
        }
    }
}

/// The fields one kind of recording shows, in order: the first is the big number. Never empty.
public struct LiveScreenLayout: Sendable, Hashable {
    public static let gridCount = 4
    public static let pageCount = 6

    public let kind: LiveScreenKind
    public private(set) var fields: [LiveField]

    public init(kind: LiveScreenKind, fields: [LiveField]? = nil) {
        self.kind = kind
        let available = kind.available
        var seen: Set<LiveField> = []
        let kept = (fields ?? []).filter { available.contains($0) && seen.insert($0).inserted }
        self.fields = kept.isEmpty ? kind.defaultFields : kept
    }

    public var hidden: [LiveField] { kind.available.filter { !fields.contains($0) } }
    public var canRemove: Bool { fields.count > 1 }

    public mutating func remove(_ field: LiveField) {
        guard canRemove else { return }
        fields.removeAll { $0 == field }
    }

    public mutating func add(_ field: LiveField) {
        guard hidden.contains(field) else { return }
        fields.append(field)
    }

    /// The same meaning as SwiftUI's `move(fromOffsets:toOffset:)`.
    public mutating func move(from source: IndexSet, to destination: Int) {
        let moved = source.filter { fields.indices.contains($0) }.map { fields[$0] }
        let before = fields.indices.prefix(max(0, destination)).filter { !source.contains($0) }.count
        var rest = fields.indices.filter { !source.contains($0) }.map { fields[$0] }
        rest.insert(contentsOf: moved, at: min(before, rest.count))
        fields = rest
    }

    public struct Pages: Sendable, Equatable {
        /// `nil` when what is left of a run's step takes its place.
        public var big: LiveField?
        public var grid: [LiveField]
        public var more: [[LiveField]]
    }

    public func pages(goalIsBig: Bool = false) -> Pages {
        let rest = Array(fields.dropFirst(goalIsBig ? 0 : 1))
        let further = Array(rest.dropFirst(Self.gridCount))
        return Pages(
            big: goalIsBig ? nil : fields.first,
            grid: Array(rest.prefix(Self.gridCount)),
            more: stride(from: 0, to: further.count, by: Self.pageCount).map {
                Array(further[$0..<min($0 + Self.pageCount, further.count)])
            }
        )
    }
}

/// The player's choice for every kind; a kind never set follows the default.
public struct LiveScreenLayouts: Codable, Sendable, Hashable {
    private var match: [LiveField]?
    private var training: [LiveField]?
    private var run: [LiveField]?

    public init() {}

    private enum CodingKeys: String, CodingKey { case match, training, run }

    /// A field a newer version added is skipped, the rest of the list stays.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        for (key, kind) in [(CodingKeys.match, LiveScreenKind.match), (.training, .training), (.run, .run)] {
            guard let names = try? c.decodeIfPresent([String].self, forKey: key) else { continue }
            let fields = names.compactMap(LiveField.init(rawValue:))
            if !fields.isEmpty { self[kind] = LiveScreenLayout(kind: kind, fields: fields) }
        }
    }

    public subscript(kind: LiveScreenKind) -> LiveScreenLayout {
        get {
            switch kind {
            case .match: LiveScreenLayout(kind: kind, fields: match)
            case .training: LiveScreenLayout(kind: kind, fields: training)
            case .run: LiveScreenLayout(kind: kind, fields: run)
            }
        }
        set {
            let fields = newValue.fields == kind.defaultFields ? nil : newValue.fields
            switch kind {
            case .match: match = fields
            case .training: training = fields
            case .run: run = fields
            }
        }
    }
}

extension LiveMetrics {
    /// Made-up numbers for the iPhone's preview of the watch screen.
    public static let example = LiveMetrics(periodSeconds: 1_421, totalSeconds: 3_130, meters: 3_240, sprints: 8, heartRate: 156,
                                            speed: 3.4, topSpeed: 7.7, accelerations: 14, kicks: 11, calories: 212)
}

/// One field as the screen writes it. The wrist down drops the seconds of the clocks.
public struct LiveFieldText: Sendable, Equatable {
    public var value: String
    public var unit: String?

    public static let none = "--"

    public init(_ field: LiveField, kind: LiveScreenKind, metrics: LiveMetrics, lowered: Bool = false,
                language: AppLanguage = .current) {
        func clock(_ seconds: Double) -> String { lowered ? "\(Int(seconds / 60))′" : Format.duration(seconds) }
        func kmh(_ speed: Double?) -> String { speed.map { Format.number($0 * 3.6, digits: 1, language: language) } ?? Self.none }
        unit = nil
        switch field {
        case .periodClock: value = clock(metrics.periodSeconds)
        case .totalTime: value = clock(metrics.totalSeconds)
        case .distance:
            value = Format.number(max(0, metrics.meters) / 1000, digits: 2, language: language)
            unit = "km"
        case .heartRate: value = metrics.heartRate.map { "\(Int($0.rounded()))" } ?? Self.none
        case .speed:
            value = kmh(metrics.speed)
            unit = "km/h"
        case .topSpeed:
            value = kmh(metrics.topSpeed)
            unit = "km/h"
        case .sprints: value = "\(metrics.sprints)"
        case .accelerations: value = "\(metrics.accelerations)"
        case .kicks: value = metrics.kicks.map { "\($0)" } ?? Self.none
        case .average:
            let pace = RunProgress.averagePaceSeconds(meters: metrics.meters, seconds: metrics.totalSeconds)
            if kind == .run {
                value = pace.map { RunFormat.pace(secondsPerKilometer: $0) } ?? Self.none
                unit = "/km"
            } else {
                value = kmh(pace.map { 1000 / $0 })
                unit = "km/h"
            }
        case .pace:
            value = metrics.speed.flatMap { RunFormat.paceSeconds(kmh: $0 * 3.6) }
                .map { RunFormat.pace(secondsPerKilometer: $0) } ?? Self.none
            unit = "/km"
        case .calories:
            value = metrics.calories.map { "\($0)" } ?? Self.none
            unit = "kcal"
        }
    }
}
