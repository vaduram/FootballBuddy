import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The weather service a sample came from. The player's own temperature is not a source here:
/// it is `SessionDetails.temperatureC` and always wins.
public enum WeatherSource: String, Codable, Sendable, CaseIterable {
    /// Free for non-commercial use, data under CC BY 4.0 (https://open-meteo.com/en/terms).
    case openMeteo
    /// WeatherKit; needs the paid Apple Developer Program and the Apple Weather attribution.
    case appleWeather

    /// The page the attribution links to, next to every place the data is shown.
    public var attributionURL: URL {
        switch self {
        case .openMeteo: URL(string: "https://open-meteo.com/")!
        case .appleWeather: URL(string: "https://developer.apple.com/weatherkit/data-source-attribution/")!
        }
    }

    public var licenceURL: URL? {
        switch self {
        case .openMeteo: URL(string: "https://creativecommons.org/licenses/by/4.0/")
        case .appleWeather: nil
        }
    }
}

/// The weather at one hour of a session, as a weather service reported it for the rounded place.
public struct WeatherSample: Codable, Sendable, Hashable {
    public var temperatureC: Double
    public var relativeHumidityPercent: Double?
    public var apparentTemperatureC: Double?
    public var source: WeatherSource
    /// The full hour the values are for.
    public var time: Date
    public var fetchedAt: Date

    public init(temperatureC: Double, relativeHumidityPercent: Double? = nil, apparentTemperatureC: Double? = nil,
                source: WeatherSource, time: Date, fetchedAt: Date) {
        self.temperatureC = temperatureC
        self.relativeHumidityPercent = relativeHumidityPercent
        self.apparentTemperatureC = apparentTemperatureC
        self.source = source
        self.time = time
        self.fetchedAt = fetchedAt
    }
}

extension SessionDetails {
    /// The temperature the app works with: the player's own value wins over the looked-up one.
    public var effectiveTemperatureC: Double? { temperatureC ?? weather?.temperatureC }

    public var relativeHumidityPercent: Double? { weather?.relativeHumidityPercent }
}

/// What is sent to a weather service: a place rounded to 2 decimals (about 1 km) and one full
/// hour. Nothing about the player.
public struct WeatherLookup: Sendable, Hashable {
    public var latitude: Double
    public var longitude: Double
    public var hour: Date

    public init(latitude: Double, longitude: Double, hour: Date) {
        self.latitude = Self.rounded(latitude)
        self.longitude = Self.rounded(longitude)
        self.hour = Self.nearestHour(hour)
    }

    public static func rounded(_ degrees: Double) -> Double {
        (degrees * 100).rounded() / 100
    }

    public static func nearestHour(_ date: Date) -> Date {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 3600).rounded() * 3600)
    }

    /// "50.08", "-0.13": two decimals with a dot, whatever the device's locale.
    public static func text(_ degrees: Double) -> String {
        let hundredths = Int((degrees * 100).rounded())
        let whole = abs(hundredths) / 100, fraction = abs(hundredths) % 100
        return "\(hundredths < 0 ? "-" : "")\(whole).\(fraction < 10 ? "0" : "")\(fraction)"
    }
}

/// When and where a session's weather is looked up.
public enum WeatherAutofill {
    /// Fewer fixes than this is an indoor session or a watch that never found the sky.
    public static let minFixes = 10

    /// The place is the median of the session's GPS fixes; the hour is the one nearest the middle
    /// of the session, or nearest the start of a fitness test. `nil` without GPS or when the
    /// session already has its weather.
    public static func lookup(for record: SessionRecord) -> WeatherLookup? {
        guard record.details.weather == nil, record.locations.count >= minFixes,
              let latitude = Stats.median(record.locations.map(\.coordinate.latitude)),
              let longitude = Stats.median(record.locations.map(\.coordinate.longitude)) else { return nil }
        return WeatherLookup(latitude: latitude, longitude: longitude, hour: record.startDate.addingTimeInterval(moment(in: record)))
    }

    /// Seconds after the session start that the weather should describe.
    static func moment(in record: SessionRecord) -> Double {
        if let test = record.fitnessTest { return test.start }
        let end = record.intervals.map(\.end).max() ?? record.locations.map(\.time).max() ?? 0
        return max(0, end) / 2
    }

    /// Fills the looked-up weather in once; the player's own temperature stays and still wins.
    public static func filling(_ details: SessionDetails, with sample: WeatherSample) -> SessionDetails {
        guard details.weather == nil else { return details }
        var out = details
        out.weather = sample
        return out
    }
}

public enum WeatherFetchError: Error, Equatable, Sendable {
    /// No connection: try again later without counting it as a failed attempt.
    case offline
    case http(Int)
    /// The service answered with an error reason.
    case rejected(String)
    case unreadable
}

/// A weather service the app can ask; the iOS app picks one in `WeatherProviders` (WeatherKit). Sessions from before keep
/// their Open-Meteo values and its attribution.
public protocol WeatherProvider: Sendable {
    var source: WeatherSource { get }
    /// `nil` when the service has no value for that hour yet.
    func sample(for lookup: WeatherLookup, now: Date) async throws -> WeatherSample?
}

/// Open-Meteo, not asked any more: free without a key for non-commercial use under 10 000 calls a day
/// (https://open-meteo.com/en/terms). Recent hours come from the forecast API, which keeps the
/// last days (`past_days`, https://open-meteo.com/en/docs); older ones from the historical
/// weather API (https://open-meteo.com/en/docs/historical-weather-api), whose ERA5 data trails
/// real time by about 5 days.
public enum OpenMeteo {
    public static let forecastURL = URL(string: "https://api.open-meteo.com/v1/forecast")!
    public static let archiveURL = URL(string: "https://archive-api.open-meteo.com/v1/archive")!
    public static let hourlyVariables = "temperature_2m,relative_humidity_2m,apparent_temperature"
    /// Hours up to this many days old use the forecast API; it serves up to 92 past days.
    public static let forecastDays = 7

    public enum Endpoint: Sendable, Equatable {
        case forecast(pastDays: Int)
        case archive(day: String)
    }

    public static func endpoint(for hour: Date, now: Date) -> Endpoint {
        let age = now.timeIntervalSince(hour)
        if age < Double(forecastDays) * 86_400 {
            return .forecast(pastDays: min(92, max(0, Int((age / 86_400).rounded(.up))) + 1))
        }
        return .archive(day: utcDay(hour))
    }

    /// Times in UTC (the default `GMT` time zone) as Unix seconds, so the hour is found without
    /// any time-zone arithmetic.
    public static func url(for lookup: WeatherLookup, now: Date) -> URL {
        let choice = endpoint(for: lookup.hour, now: now)
        var items = [
            URLQueryItem(name: "latitude", value: WeatherLookup.text(lookup.latitude)),
            URLQueryItem(name: "longitude", value: WeatherLookup.text(lookup.longitude)),
            URLQueryItem(name: "hourly", value: hourlyVariables),
            URLQueryItem(name: "timeformat", value: "unixtime"),
        ]
        let base: URL
        switch choice {
        case .forecast(let pastDays):
            base = forecastURL
            // Two forecast days: the hour nearest a late session can fall on the next UTC day.
            items += [URLQueryItem(name: "past_days", value: "\(pastDays)"), URLQueryItem(name: "forecast_days", value: "2")]
        case .archive(let day):
            base = archiveURL
            items += [URLQueryItem(name: "start_date", value: day), URLQueryItem(name: "end_date", value: day)]
        }
        var components = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        components.queryItems = items
        return components.url!
    }

    static func utcDay(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return "\(c.year ?? 1970)-\(two(c.month ?? 1))-\(two(c.day ?? 1))"
    }

    private struct Response: Decodable {
        var hourly: Hourly?
        var error: Bool?
        var reason: String?

        struct Hourly: Decodable {
            var time: [Double]
            var temperature: [Double?]
            var humidity: [Double?]?
            var apparent: [Double?]?

            enum CodingKeys: String, CodingKey {
                case time
                case temperature = "temperature_2m"
                case humidity = "relative_humidity_2m"
                case apparent = "apparent_temperature"
            }
        }
    }

    /// The service's explanation in an error answer: `{"error": true, "reason": "…"}`.
    public static func errorReason(_ data: Data) -> String? {
        guard let response = try? JSONDecoder().decode(Response.self, from: data), response.error == true else { return nil }
        return response.reason ?? ""
    }

    /// The values at `hour`; `nil` when the answer has no temperature for it (yet).
    public static func sample(from data: Data, at hour: Date, fetchedAt: Date) throws -> WeatherSample? {
        guard let response = try? JSONDecoder().decode(Response.self, from: data) else { throw WeatherFetchError.unreadable }
        if response.error == true { throw WeatherFetchError.rejected(response.reason ?? "") }
        guard let hourly = response.hourly else { throw WeatherFetchError.unreadable }
        let target = hour.timeIntervalSince1970
        guard let index = hourly.time.firstIndex(where: { abs($0 - target) < 1 }), index < hourly.temperature.count,
              let temperature = hourly.temperature[index] else { return nil }
        func value(_ list: [Double?]?) -> Double? {
            guard let list, index < list.count else { return nil }
            return list[index]
        }
        return WeatherSample(temperatureC: temperature, relativeHumidityPercent: value(hourly.humidity),
                             apparentTemperatureC: value(hourly.apparent), source: .openMeteo,
                             time: Date(timeIntervalSince1970: hourly.time[index]), fetchedAt: fetchedAt)
    }
}

public struct OpenMeteoProvider: WeatherProvider {
    /// Loads a URL and returns the body and the HTTP status; throws `WeatherFetchError.offline`
    /// without a connection. The iOS app passes URLSession, the tests a recorded answer.
    public typealias Transport = @Sendable (URL) async throws -> (Data, Int)

    public let source = WeatherSource.openMeteo
    private let transport: Transport

    public init(transport: @escaping Transport) {
        self.transport = transport
    }

    public func sample(for lookup: WeatherLookup, now: Date) async throws -> WeatherSample? {
        let (data, status) = try await transport(OpenMeteo.url(for: lookup, now: now))
        guard status == 200 else {
            if let reason = OpenMeteo.errorReason(data) { throw WeatherFetchError.rejected(reason) }
            throw WeatherFetchError.http(status)
        }
        return try OpenMeteo.sample(from: data, at: lookup.hour, fetchedAt: now)
    }
}

/// A session still waiting for its weather. Kept on the phone only; the weather itself goes into
/// the session.
public struct PendingWeather: Codable, Sendable, Hashable {
    public var sessionID: UUID
    public var attempts: Int
    public var addedAt: Date
    public var notBefore: Date

    public init(sessionID: UUID, attempts: Int = 0, addedAt: Date, notBefore: Date) {
        self.sessionID = sessionID
        self.attempts = attempts
        self.addedAt = addedAt
        self.notBefore = notBefore
    }
}

public enum PendingWeatherQueue {
    public static let maxAttempts = 5
    public static let maxAgeDays = 30.0
    /// The first retry waits this long, each next one twice as long.
    public static let retryDelay: TimeInterval = 3600

    public enum Outcome: Sendable, Equatable {
        /// Filled in, or nothing to look up any more (no GPS, deleted, already has weather).
        case done
        /// No connection: try at the next chance, not counted.
        case offline
        /// The service failed or has no value yet: try later, counted.
        case retry
    }

    /// What a session's weather row says while it is queued (Z22).
    public enum Wait: Sendable, Equatable {
        /// The weather may still come ("Filled in from the weather once the iPhone is online.").
        case waiting
        /// `maxAttempts` failures: nothing asks again on its own; the row offers Try again.
        case gaveUp
    }

    public static func adding(_ id: UUID, to list: [PendingWeather], now: Date) -> [PendingWeather] {
        guard !list.contains(where: { $0.sessionID == id }) else { return list }
        return list + [PendingWeather(sessionID: id, addedAt: now, notBefore: now)]
    }

    public static func due(_ list: [PendingWeather], now: Date) -> [PendingWeather] {
        list.filter { $0.notBefore <= now && !isExpired($0, now: now) }
    }

    /// The next session a round tries: due and not tried in this round yet. A round asks again after every
    /// lookup, so a session queued while it runs (the watch sends two sessions at once) is tried in the same
    /// round, not only at the next app start.
    public static func next(in list: [PendingWeather], now: Date, tried: Set<UUID>) -> PendingWeather? {
        due(list, now: now).first { !tried.contains($0.sessionID) }
    }

    /// `keepsGivenUp` (the weather queue, Z22): a session that failed `maxAttempts` times stays in the list, given up and
    /// never due, until `maxAgeDays` after it was queued, so its row can offer Try again. Without it (the pitch queue) such
    /// a session leaves the list.
    public static func after(_ outcome: Outcome, for id: UUID, in list: [PendingWeather], now: Date,
                             keepsGivenUp: Bool = false) -> [PendingWeather] {
        switch outcome {
        case .done:
            return list.filter { $0.sessionID != id }
        case .offline:
            return list
        case .retry:
            return list.compactMap { item in
                guard item.sessionID == id else { return item }
                var next = item
                next.attempts += 1
                next.notBefore = now.addingTimeInterval(retryDelay * pow(2, Double(item.attempts)))
                let gone = keepsGivenUp ? isTooOld(next, now: now) : isExpired(next, now: now)
                return gone ? nil : next
            }
        }
    }

    public static func pruned(_ list: [PendingWeather], now: Date, keepsGivenUp: Bool = false) -> [PendingWeather] {
        list.filter { !(keepsGivenUp ? isTooOld($0, now: now) : isExpired($0, now: now)) }
    }

    /// The session is queued and not given up on: its weather may still come.
    static func isWaiting(_ id: UUID, in list: [PendingWeather], now: Date) -> Bool {
        list.contains { $0.sessionID == id && !isExpired($0, now: now) }
    }

    /// The session's row (Z22): `nil` when it is not queued or was queued more than `maxAgeDays` ago.
    public static func wait(for id: UUID, in list: [PendingWeather], now: Date) -> Wait? {
        guard let item = list.first(where: { $0.sessionID == id }), !isTooOld(item, now: now) else { return nil }
        return item.attempts >= maxAttempts ? .gaveUp : .waiting
    }

    /// "Try again" (Z22): the session is queued afresh with one try left, due now. A failure gives up again at once; no
    /// connection waits for the next chance, uncounted, as always. `maxAgeDays` counts from now.
    public static func retryingNow(_ id: UUID, in list: [PendingWeather], now: Date) -> [PendingWeather] {
        list.filter { $0.sessionID != id }
            + [PendingWeather(sessionID: id, attempts: maxAttempts - 1, addedAt: now, notBefore: now)]
    }

    static func isTooOld(_ item: PendingWeather, now: Date) -> Bool {
        now.timeIntervalSince(item.addedAt) > maxAgeDays * 86_400
    }

    static func isExpired(_ item: PendingWeather, now: Date) -> Bool {
        item.attempts >= maxAttempts || isTooOld(item, now: now)
    }
}

/// What an error may say in the system log. An error's own description can carry what the app sent: a URLError keeps
/// the request URL in its user info, and the weather lookup's URL holds the session's place. So the log gets the
/// error's kind and code only.
public enum ErrorLogText {
    public static func text(_ error: any Error) -> String {
        switch error {
        case let error as WeatherFetchError:
            switch error {
            case .offline: return "offline"
            case .http(let status): return "HTTP \(status)"
            case .rejected: return "rejected by the service"
            case .unreadable: return "unreadable answer"
            }
        case let error as URLError:
            return "URLError \(error.code.rawValue)"
        default:
            return String(reflecting: type(of: error))
        }
    }
}
