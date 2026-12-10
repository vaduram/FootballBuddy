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
/// (UTC, TZID or floating date-time, or an all-day date), STATUS and RECURRENCE-ID. Recurrence rules
/// (RRULE, RDATE, EXDATE) are not expanded: a repeating series gives its first instance only. A club
/// calendar repeats mostly its trainings, and a title like "Training - pitch B" reads as a match, so
/// expanding would put a match into every week.
public enum ICalendar {
    /// A fixtures feed of a season has hundreds of kB; a larger download is not one (a video, a backup) and is refused
    /// before it is decoded.
    public static let maxFeedBytes = 10_000_000

    /// A downloaded feed in the charset its HTTP header names; without one, or with one the app does not know,
    /// UTF-8, the iCalendar default (RFC 5545 3.1.4). Lines are unfolded on the bytes, before decoding:
    /// RFC 5545 3.1 warns that simple writers fold in the middle of a multi-byte UTF-8 character.
    public static func events(_ data: Data, charset: String? = nil, defaultTimeZone: TimeZone = .current) -> [CalendarEvent] {
        guard data.count <= maxFeedBytes else { return [] }
        let bytes = unfold(data)
        let text = encoding(charset).flatMap { String(bytes: bytes, encoding: $0) } ?? String(decoding: bytes, as: UTF8.self)
        return events(text, defaultTimeZone: defaultTimeZone)
    }

    /// The single-byte charsets of European club and league sites. They keep ASCII where it is, so a fold is
    /// still found on the bytes.
    static func encoding(_ charset: String?) -> String.Encoding? {
        switch charset?.trimmingCharacters(in: CharacterSet(charactersIn: "\" ")).lowercased() {
        case "iso-8859-1", "iso_8859-1", "latin1": .isoLatin1
        case "iso-8859-2", "iso_8859-2", "latin2": .isoLatin2
        case "windows-1250", "cp1250": .windowsCP1250
        case "windows-1252", "cp1252": .windowsCP1252
        default: nil
        }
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

    /// An instance moved or cancelled on its own (same UID, a RECURRENCE-ID) is its own event, with the UID of
    /// that instance, "UID|start"; it replaces the series' first instance only when it is that instance.
    public static func events(_ text: String, defaultTimeZone: TimeZone = .current) -> [CalendarEvent] {
        var events: [CalendarEvent] = []
        var replacedInstances: Set<String> = []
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
                    let instance = recurrenceInstance(fields, defaultTimeZone: defaultTimeZone)
                    if let instance { replacedInstances.insert(instance) }
                    if var event = event(fields, defaultTimeZone: defaultTimeZone) {
                        if let instance { event.uid = instance }
                        events.append(event)
                    }
                    current = nil
                }
            } else if nested == 0, current != nil, current?[property.name] == nil {
                current?[property.name] = property
            }
        }
        return events.filter { event in
            event.uid.map { !replacedInstances.contains(instanceKey($0, event.start)) } ?? true
        }
    }

    private static func recurrenceInstance(_ fields: [String: Property], defaultTimeZone: TimeZone) -> String? {
        guard let uid = fields["UID"]?.value.trimmingCharacters(in: .whitespaces), !uid.isEmpty,
              let property = fields["RECURRENCE-ID"], let parsed = date(property, defaultTimeZone: defaultTimeZone) else { return nil }
        return instanceKey(uid, parsed.0)
    }

    private static func instanceKey(_ uid: String, _ start: Date) -> String {
        "\(uid)|\(Int(start.timeIntervalSince1970))"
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

    /// Olson names, also the "/Europe/Prague" form some feeds use, and the Windows names Outlook and Exchange write. A name in
    /// neither form falls back to the default.
    private static func timeZone(_ id: String) -> TimeZone? {
        let trimmed = id.trimmingCharacters(in: CharacterSet(charactersIn: "\"/ "))
        return TimeZone(identifier: trimmed) ?? windowsZones[trimmed.lowercased()].flatMap { TimeZone(identifier: $0) }
    }

    /// Windows zone names to the IANA zone Unicode CLDR (windowsZones.xml) gives for the world territory: the European ones
    /// and the common North American ones. Keys are lowercase.
    static let windowsZones: [String: String] = [
        "w. europe standard time": "Europe/Berlin",
        "central europe standard time": "Europe/Budapest",
        "central european standard time": "Europe/Warsaw",
        "romance standard time": "Europe/Paris",
        "gmt standard time": "Europe/London",
        "greenwich standard time": "Atlantic/Reykjavik",
        "gtb standard time": "Europe/Bucharest",
        "fle standard time": "Europe/Kiev",
        "e. europe standard time": "Europe/Chisinau",
        "turkey standard time": "Europe/Istanbul",
        "russian standard time": "Europe/Moscow",
        "utc": "UTC",
        "eastern standard time": "America/New_York",
        "central standard time": "America/Chicago",
        "mountain standard time": "America/Denver",
        "pacific standard time": "America/Los_Angeles",
    ]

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
