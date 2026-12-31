import AppCore
import EventKit
import Foundation

/// Fetches the club's fixtures from a calendar link or an iPhone calendar. No server involved.
enum FixtureSync {
    /// `webcal://` is the same feed over https; plain http is upgraded because of App Transport Security.
    static func feedURL(_ text: String) -> URL? {
        var link = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = link.lowercased()
        if lower.hasPrefix("webcal://") {
            link = "https://" + link.dropFirst("webcal://".count)
        } else if lower.hasPrefix("http://") {
            link = "https://" + link.dropFirst("http://".count)
        }
        guard let url = URL(string: link), url.scheme?.lowercased() == "https", url.host != nil else { return nil }
        return url
    }

    static func download(_ url: URL) async throws -> [CalendarEvent] {
        let (bytes, response) = try await URLSession.shared.bytes(from: url)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        guard response.expectedContentLength <= Int64(ICalendar.maxFeedBytes) else { throw URLError(.dataLengthExceedsMaximum) }
        var data = Data()
        for try await byte in bytes {
            data.append(byte)
            if data.count > ICalendar.maxFeedBytes { throw URLError(.dataLengthExceedsMaximum) }
        }
        guard String(decoding: data.prefix(8192), as: UTF8.self).contains("BEGIN:VCALENDAR") else { throw URLError(.cannotParseResponse) }
        return ICalendar.events(data, charset: response.textEncodingName, defaultTimeZone: .current)
    }

    struct CalendarChoice: Identifiable, Hashable {
        let id: String
        let title: String
    }

    private static let store = EKEventStore()

    static var hasCalendarAccess: Bool {
        EKEventStore.authorizationStatus(for: .event) == .fullAccess
    }

    /// The system asks only once; after a refusal only the Settings app can change the answer.
    static var isCalendarDenied: Bool {
        [.denied, .restricted].contains(EKEventStore.authorizationStatus(for: .event))
    }

    static func requestCalendarAccess() async -> Bool {
        (try? await store.requestFullAccessToEvents()) ?? false
    }

    static func calendars() -> [CalendarChoice] {
        guard hasCalendarAccess else { return [] }
        return store.calendars(for: .event)
            .map { CalendarChoice(id: $0.calendarIdentifier, title: $0.title) }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    /// Events from a year back to a year ahead (`Fixtures.deviceCalendarWindow`). A repeating event gives one fixture
    /// per occurrence.
    static func events(calendarID: String, around now: Date) -> [CalendarEvent] {
        guard hasCalendarAccess, let calendar = store.calendar(withIdentifier: calendarID) else { return [] }
        let window = Fixtures.deviceCalendarWindow(around: now)
        return events(in: [calendar], from: window.start, to: window.end)
    }

    /// Every calendar with the titles and times of four months back and six ahead, for finding the one
    /// with the matches. Only after the player granted access; nothing leaves the phone. Without the
    /// places, as the suggestion card says: only the chosen calendar's matches keep their venue.
    static func scanCalendars(around now: Date) -> [CalendarScan] {
        guard hasCalendarAccess else { return [] }
        let from = now.addingTimeInterval(-120 * 86_400), to = now.addingTimeInterval(180 * 86_400)
        return store.calendars(for: .event).map { calendar in
            CalendarScan(id: calendar.calendarIdentifier, title: calendar.title,
                         events: events(in: [calendar], from: from, to: to, withPlace: false))
        }
    }

    private static func events(in calendars: [EKCalendar], from: Date, to: Date, withPlace: Bool = true) -> [CalendarEvent] {
        let predicate = store.predicateForEvents(withStart: from, end: to, calendars: calendars)
        return store.events(matching: predicate).map { event in
            let base = event.calendarItemExternalIdentifier ?? event.eventIdentifier ?? UUID().uuidString
            return CalendarEvent(uid: "\(base)|\(Int(event.startDate.timeIntervalSince1970))", summary: event.title ?? "",
                                 location: withPlace ? event.location : nil, start: event.startDate, allDay: event.isAllDay)
        }
    }
}
