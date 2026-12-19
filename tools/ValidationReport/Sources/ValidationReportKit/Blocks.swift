import Foundation

public enum BlockKind: String, Sendable {
    case stand, corner, lap, fly, free, other
}

/// One stretch of the validation day, in seconds since the session start.
public struct Block: Sendable, Equatable {
    public var kind: BlockKind
    public var label: String
    public var start: Double
    public var end: Double
    /// The length measured by hand: the lap along the lines, or the flying distance (40 m).
    public var knownMeters: Double?
    /// The hand-timed seconds over `knownMeters` (flying runs).
    public var handSeconds: Double?

    public var duration: Double { end - start }

    public init(kind: BlockKind, label: String, start: Double, end: Double, knownMeters: Double? = nil, handSeconds: Double? = nil) {
        self.kind = kind
        self.label = label
        self.start = start
        self.end = end
        self.knownMeters = knownMeters
        self.handSeconds = handSeconds
    }
}

public enum BlockError: Error, CustomStringConvertible {
    case badLine(Int, String)

    public var description: String {
        switch self {
        case .badLine(let number, let why): "Blocks file, line \(number): \(why)"
        }
    }
}

/// The blocks file: one block per line, `kind,label,start,end,known_m,hand_s`; the last two are optional. Empty lines,
/// lines starting with `#` and a first line starting with `kind` are skipped. A time is seconds since the session start
/// (`185`), `m:ss` or `h:mm:ss` since the session start, or the clock time `@14:32:10` in the given time zone.
public enum BlockFile {
    public static func parse(_ text: String, sessionStart: Date, timeZone: TimeZone) throws -> [Block] {
        var blocks: [Block] = []
        for (offset, raw) in text.split(whereSeparator: \.isNewline).enumerated() {
            let number = offset + 1
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let fields = line.split(separator: ",", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            if fields[0].lowercased() == "kind" { continue }
            guard fields.count >= 4 else { throw BlockError.badLine(number, "needs kind,label,start,end") }
            guard let kind = BlockKind(rawValue: fields[0].lowercased()) else {
                throw BlockError.badLine(number, "kind '\(fields[0])' is not stand, corner, lap, fly, free or other")
            }
            guard let start = time(fields[2], sessionStart: sessionStart, timeZone: timeZone),
                  let end = time(fields[3], sessionStart: sessionStart, timeZone: timeZone) else {
                throw BlockError.badLine(number, "cannot read the start or the end time")
            }
            guard end > start else { throw BlockError.badLine(number, "the end is not after the start") }
            func positive(_ index: Int) throws -> Double? {
                guard fields.count > index, !fields[index].isEmpty else { return nil }
                guard let value = Double(fields[index].replacingOccurrences(of: ",", with: ".")), value > 0 else {
                    throw BlockError.badLine(number, "'\(fields[index])' is not a positive number")
                }
                return value
            }
            blocks.append(Block(kind: kind, label: fields[1], start: start, end: end,
                                knownMeters: try positive(4), handSeconds: try positive(5)))
        }
        return blocks
    }

    /// Seconds since the session start, or `nil` when the text is not a time.
    public static func time(_ text: String, sessionStart: Date, timeZone: TimeZone) -> Double? {
        if text.hasPrefix("@") {
            let parts = text.dropFirst().split(separator: ":").map { Int($0) }
            guard parts.count == 2 || parts.count == 3, !parts.contains(nil) else { return nil }
            let values = parts.compactMap { $0 }
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            var day = calendar.dateComponents([.year, .month, .day], from: sessionStart)
            day.hour = values[0]
            day.minute = values[1]
            day.second = values.count == 3 ? values[2] : 0
            guard let date = calendar.date(from: day) else { return nil }
            var seconds = date.timeIntervalSince(sessionStart)
            if seconds < -12 * 3600 { seconds += 24 * 3600 }
            return seconds
        }
        if text.contains(":") {
            let parts = text.split(separator: ":").map { Double($0) }
            guard parts.count == 2 || parts.count == 3, !parts.contains(nil) else { return nil }
            return parts.compactMap { $0 }.reduce(0) { $0 * 60 + $1 }
        }
        return Double(text.hasSuffix("s") ? String(text.dropLast()) : text)
    }
}
