import Foundation

/// One event from an iCalendar feed.
public struct CalendarEvent: Sendable, Hashable {
    public var uid: String?
    public var summary: String
    public var location: String?
    public var start: Date
    /// A `VALUE=DATE` event: the day is known, the time is not.
    public var allDay: Bool

    public init(uid: String?, summary: String, location: String?, start: Date, allDay: Bool) {
        self.uid = uid
        self.summary = summary
        self.location = location
        self.start = start
        self.allDay = allDay
    }
}

/// The part of RFC 5545 that fixture feeds use: VEVENTs with UID, SUMMARY, LOCATION, DTSTART
/// (UTC, TZID or floating date-time, or an all-day date) and STATUS. Recurrence rules are ignored.
public enum ICalendar {
    /// A downloaded feed. Lines are unfolded on the bytes, before decoding: RFC 5545 3.1 warns that simple
    /// writers fold in the middle of a multi-byte UTF-8 character.
    public static func events(_ data: Data, defaultTimeZone: TimeZone = .current) -> [CalendarEvent] {
        events(String(decoding: unfold(data), as: UTF8.self), defaultTimeZone: defaultTimeZone)
    }

    /// CRLF (or a bare LF) followed by one space or tab is a fold.
    static func unfold(_ data: Data) -> [UInt8] {
        let bytes = [UInt8](data)
        var out: [UInt8] = []
        out.reserveCapacity(bytes.count)
        func isBlank(_ k: Int) -> Bool { k < bytes.count && (bytes[k] == 0x20 || bytes[k] == 0x09) }
        var i = 0
        while i < bytes.count {
            if bytes[i] == 0x0D, i + 1 < bytes.count, bytes[i + 1] == 0x0A, isBlank(i + 2) {
                i += 3
            } else if bytes[i] == 0x0A, isBlank(i + 1) {
                i += 2
            } else {
                out.append(bytes[i])
                i += 1
            }
        }
        return out
    }

    public static func events(_ text: String, defaultTimeZone: TimeZone = .current) -> [CalendarEvent] {
        var events: [CalendarEvent] = []
        var current: [String: Property]?
        var nested = 0
        for line in unfold(text) {
            guard let property = Property(line) else { continue }
            let value = property.value.uppercased()
            if property.name == "BEGIN" {
                if value == "VEVENT" && current == nil {
                    current = [:]
                } else if current != nil {
                    nested += 1
                }
            } else if property.name == "END" {
                if nested > 0 {
                    nested -= 1
                } else if value == "VEVENT", let fields = current {
                    if let event = event(fields, defaultTimeZone: defaultTimeZone) { events.append(event) }
                    current = nil
                }
            } else if nested == 0, current != nil, current?[property.name] == nil {
                current?[property.name] = property
            }
        }
        return events
    }

    private static func event(_ fields: [String: Property], defaultTimeZone: TimeZone) -> CalendarEvent? {
        guard fields["STATUS"]?.value.uppercased() != "CANCELLED",
              let startField = fields["DTSTART"],
              let parsed = date(startField, defaultTimeZone: defaultTimeZone) else { return nil }
        let (start, allDay) = parsed
        let summary = unescape(fields["SUMMARY"]?.value ?? "").trimmingCharacters(in: .whitespaces)
        let location = fields["LOCATION"].map { unescape($0.value).trimmingCharacters(in: .whitespaces) }
        let uid = fields["UID"]?.value.trimmingCharacters(in: .whitespaces)
        return CalendarEvent(uid: uid?.isEmpty == false ? uid : nil, summary: summary,
                             location: location?.isEmpty == false ? location : nil, start: start, allDay: allDay)
    }

    /// Long lines continue on the next line after a leading space or tab.
    static func unfold(_ text: String) -> [String] {
        var lines: [String] = []
        for raw in text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false) {
            if let first = raw.first, first == " " || first == "\t", !lines.isEmpty {
                lines[lines.count - 1] += raw.dropFirst()
            } else {
                lines.append(String(raw))
            }
        }
        return lines
    }

    static func unescape(_ text: String) -> String {
        var result = ""
        var escaping = false
        for character in text {
            if escaping {
                switch character {
                case "n", "N": result.append("\n")
                default: result.append(character)
                }
                escaping = false
            } else if character == "\\" {
                escaping = true
            } else {
                result.append(character)
            }
        }
        return result
    }

    static func date(_ property: Property, defaultTimeZone: TimeZone) -> (Date, Bool)? {
        let digits = Array(property.value.trimmingCharacters(in: .whitespaces))
        func number(_ range: Range<Int>) -> Int? {
            guard range.upperBound <= digits.count else { return nil }
            return Int(String(digits[range]))
        }
        guard let year = number(0..<4), let month = number(4..<6), let day = number(6..<8) else { return nil }
        let isDate = property.params["VALUE"]?.uppercased() == "DATE" || digits.count == 8
        var components = DateComponents(year: year, month: month, day: day)
        var zone = defaultTimeZone
        if !isDate {
            guard digits.count >= 15, digits[8] == "T",
                  let hour = number(9..<11), let minute = number(11..<13), let second = number(13..<15) else { return nil }
            components.hour = hour
            components.minute = minute
            components.second = second
            if digits.last == "Z" {
                zone = TimeZone(identifier: "UTC")!
            } else if let id = property.params["TZID"], let named = timeZone(id) {
                zone = named
            }
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        guard let date = calendar.date(from: components) else { return nil }
        return (date, isDate)
    }

    /// Olson names, also the "/Europe/Prague" form some feeds use. Other names (Windows) fall back to the default.
    private static func timeZone(_ id: String) -> TimeZone? {
        let trimmed = id.trimmingCharacters(in: CharacterSet(charactersIn: "\"/ "))
        return TimeZone(identifier: trimmed)
    }

    struct Property {
        let name: String
        let params: [String: String]
        let value: String

        init?(_ line: String) {
            var inQuotes = false
            var colon: String.Index?
            for index in line.indices {
                let character = line[index]
                if character == "\"" {
                    inQuotes.toggle()
                } else if character == ":" && !inQuotes {
                    colon = index
                    break
                }
            }
            guard let colon else { return nil }
            value = String(line[line.index(after: colon)...])
            let head = line[..<colon].split(separator: ";", omittingEmptySubsequences: false)
            guard let first = head.first, !first.isEmpty else { return nil }
            name = first.uppercased()
            var params: [String: String] = [:]
            for part in head.dropFirst() {
                guard let equals = part.firstIndex(of: "=") else { continue }
                let key = part[..<equals].uppercased()
                params[key] = String(part[part.index(after: equals)...]).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            }
            self.params = params
        }
    }
}
