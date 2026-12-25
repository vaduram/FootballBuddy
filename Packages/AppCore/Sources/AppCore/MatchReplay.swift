import Foundation

/// A session's track on the pitch by playing time, for playing it back: where the player was, the trail behind and the
/// sprints and marks on the way. Pauses and the break take no time. The orientation is the heat map's.
public struct MatchReplay: Sendable {
    public struct Point: Sendable, Equatable {
        /// Seconds of play from the start.
        public var time: Double
        public var u: Double
        public var v: Double
        /// The first point after a pause, a break or a hole in the GPS: no line leads to it.
        public var startsAnew: Bool
    }

    public struct Event: Sendable, Equatable, Identifiable {
        public enum Kind: Sendable, Equatable {
            case sprint(meters: Double, topSpeed: Double)
            case mark(MarkKind)
        }

        public var time: Double
        /// As players count it (`SessionRecord.minute(at:)`).
        public var minute: Int
        public var kind: Kind
        public var u: Double
        public var v: Double
        public var id: Double { time }
    }

    /// Our choices: a longer hole than this breaks the line, and the trail is this long.
    public static let gapSeconds = 10.0
    public static let trailSeconds = 25.0

    public let points: [Point]
    /// In time order.
    public let events: [Event]
    /// Seconds of play.
    public let duration: Double
    private let starts: [(play: Double, raw: Double)]
    private let record: SessionRecord

    /// `nil` with fewer than two places on the pitch.
    public init?(record: SessionRecord, sprints: [SprintEvent], projector: PitchProjector) {
        let intervals = record.intervals.isEmpty
            ? [ActiveInterval(period: 0, start: 0, end: record.locations.map(\.time).max() ?? 0)]
            : record.intervals.sorted { $0.start < $1.start }
        let fixes = record.locations.sorted { $0.time < $1.time }
        var points: [Point] = [], starts: [(play: Double, raw: Double)] = [], played = 0.0, next = 0
        for interval in intervals {
            starts.append((played, interval.start))
            var last: Double?
            while next < fixes.count, fixes[next].time < interval.start { next += 1 }
            while next < fixes.count, fixes[next].time <= interval.end {
                let fix = fixes[next]
                next += 1
                // Two fixes of one moment: the first stands.
                if let last, fix.time <= last { continue }
                let place = Self.place(fix.coordinate, at: fix.time, record: record, projector: projector)
                points.append(Point(time: played + fix.time - interval.start, u: place.u, v: place.v,
                                    startsAnew: last.map { fix.time - $0 > Self.gapSeconds } ?? true))
                last = fix.time
            }
            played += max(0, interval.end - interval.start)
        }
        guard points.count > 1, played > 0 else { return nil }
        self.points = points
        self.starts = starts
        self.record = record
        duration = played

        func event(_ raw: Double, _ kind: Event.Kind) -> Event? {
            guard let index = intervals.firstIndex(where: { $0.contains(raw) }) else { return nil }
            let time = starts[index].play + raw - intervals[index].start
            let place = Self.position(at: time, in: points)
            return Event(time: time, minute: record.minute(at: raw), kind: kind, u: place.u, v: place.v)
        }
        events = (sprints.compactMap { event($0.start, .sprint(meters: $0.meters, topSpeed: $0.topSpeed)) }
            + record.marks.compactMap { event($0.time, .mark($0.kind)) }).sorted { $0.time < $1.time }
    }

    /// Where the player was, between two fixes on the line that joins them; in a hole the last known place.
    public func position(at time: Double) -> (u: Double, v: Double) {
        Self.position(at: time, in: points)
    }

    /// The way of the last seconds up to `time`, ending at `position(at:)`; one run of places per unbroken line.
    public func trail(at time: Double) -> [[(u: Double, v: Double)]] {
        var lines: [[(u: Double, v: Double)]] = []
        var index = Self.firstIndex(in: points, after: time - Self.trailSeconds)
        while index < points.count, points[index].time <= time {
            if lines.isEmpty || points[index].startsAnew { lines.append([]) }
            lines[lines.count - 1].append((points[index].u, points[index].v))
            index += 1
        }
        if !lines.isEmpty { lines[lines.count - 1].append(position(at: time)) }
        return lines
    }

    /// The minute shown at `time`.
    public func minute(at time: Double) -> Int {
        let start = starts.last { $0.play <= time } ?? (0, 0)
        return record.minute(at: start.raw + time - start.play)
    }

    /// The last event up to `time`, while it is at most `within` seconds old.
    public func event(at time: Double, within seconds: Double = 60) -> Event? {
        events.last { $0.time <= time && time - $0.time <= seconds }
    }

    public func nextEvent(after time: Double) -> Event? {
        events.first { $0.time > time + 0.5 }
    }

    public func previousEvent(before time: Double) -> Event? {
        events.last { $0.time < time - 0.5 }
    }

    private static func place(_ coordinate: GeoCoordinate, at time: Double, record: SessionRecord,
                              projector: PitchProjector) -> (u: Double, v: Double) {
        let place = projector.project(coordinate)
        return record.isPitchMirrored(at: time) ? (1 - place.u, 1 - place.v) : place
    }

    /// The first point later than `time`.
    private static func firstIndex(in points: [Point], after time: Double) -> Int {
        var low = 0, high = points.count
        while low < high {
            let middle = (low + high) / 2
            if points[middle].time > time { high = middle } else { low = middle + 1 }
        }
        return low
    }

    private static func position(at time: Double, in points: [Point]) -> (u: Double, v: Double) {
        let index = firstIndex(in: points, after: time)
        guard index > 0 else { return (points[0].u, points[0].v) }
        let before = points[index - 1]
        guard index < points.count, !points[index].startsAnew else { return (before.u, before.v) }
        let after = points[index]
        let share = (time - before.time) / (after.time - before.time)
        return (before.u + (after.u - before.u) * share, before.v + (after.v - before.v) * share)
    }
}

/// The words of the replay, in the six app languages.
public struct MatchReplayStrings: Sendable {
    public let title: String
    public let play: String
    public let pause: String
    public let next: String
    public let previous: String
    public let position: String
    /// Metres and km/h, both formatted.
    public let sprint: @Sendable (String, String) -> String
    public let pitchLabel: String

    public static var current: MatchReplayStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> MatchReplayStrings {
        switch language {
        case .en: MatchReplayStrings(title: "Replay", play: "Play", pause: "Pause", next: "Next moment", previous: "Previous moment",
                                     position: "Match time", sprint: { "Sprint \($0) m, \($1) km/h" },
                                     pitchLabel: "Your movement on the pitch")
        case .cs: MatchReplayStrings(title: "Přehrání", play: "Přehrát", pause: "Pozastavit", next: "Další okamžik",
                                     previous: "Předchozí okamžik", position: "Čas zápasu",
                                     sprint: { "Sprint \($0) m, \($1) km/h" }, pitchLabel: "Tvůj pohyb po hřišti")
        case .de: MatchReplayStrings(title: "Ablauf", play: "Abspielen", pause: "Anhalten", next: "Nächster Moment",
                                     previous: "Voriger Moment", position: "Spielzeit",
                                     sprint: { "Sprint \($0) m, \($1) km/h" }, pitchLabel: "Deine Bewegung auf dem Platz")
        case .fr: MatchReplayStrings(title: "Revoir", play: "Lire", pause: "Mettre en pause", next: "Moment suivant",
                                     previous: "Moment précédent", position: "Temps de jeu",
                                     sprint: { "Sprint \($0) m, \($1) km/h" }, pitchLabel: "Tes déplacements sur le terrain")
        case .es: MatchReplayStrings(title: "Repetición", play: "Reproducir", pause: "Pausar", next: "Momento siguiente",
                                     previous: "Momento anterior", position: "Tiempo de juego",
                                     sprint: { "Sprint \($0) m, \($1) km/h" }, pitchLabel: "Tu movimiento en el campo")
        case .pl: MatchReplayStrings(title: "Powtórka", play: "Odtwórz", pause: "Wstrzymaj", next: "Następny moment",
                                     previous: "Poprzedni moment", position: "Czas meczu",
                                     sprint: { "Sprint \($0) m, \($1) km/h" }, pitchLabel: "Twój ruch na boisku")
        }
    }
}
