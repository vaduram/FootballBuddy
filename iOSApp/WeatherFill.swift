import AppCore
import Foundation
import os
#if FOOTBALLBUDDY_WEATHERKIT
import CoreLocation
import WeatherKit
#endif

/// The weather service the app asks. Open-Meteo today (free, non-commercial use only). Switching
/// to WeatherKit takes the paid Apple Developer Program, the WeatherKit capability on the App ID,
/// `SWIFT_ACTIVE_COMPILATION_CONDITIONS: FOOTBALLBUDDY_WEATHERKIT` in project.yml and the
/// Apple Weather attribution with its legal link wherever the values show.
enum WeatherProviders {
    static var current: any WeatherProvider {
        #if FOOTBALLBUDDY_WEATHERKIT
        return WeatherKitProvider()
        #else
        return OpenMeteoProvider(transport: urlSessionTransport)
        #endif
    }

    private static let userAgent = "FootballBuddy/1.0 (iOS app; session weather)"

    /// Errors that mean "no connection now", retried at the next chance without counting (also the pitch lookup).
    static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
        .cannotFindHost, .cannotConnectToHost, .timedOut,
    ]

    static let urlSessionTransport: OpenMeteoProvider.Transport = { url in
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
        } catch let error as URLError where offlineCodes.contains(error.code) {
            throw WeatherFetchError.offline
        }
    }
}

#if FOOTBALLBUDDY_WEATHERKIT
/// Stub for later; not built while the flag is off. Apple asks for the Apple Weather mark and the
/// legal attribution link next to the values (https://developer.apple.com/weatherkit/get-started/).
struct WeatherKitProvider: WeatherProvider {
    let source = WeatherSource.appleWeather

    func sample(for lookup: WeatherLookup, now: Date) async throws -> WeatherSample? {
        let location = CLLocation(latitude: lookup.latitude, longitude: lookup.longitude)
        let hours = try await WeatherService.shared.weather(
            for: location, including: .hourly(startDate: lookup.hour, endDate: lookup.hour.addingTimeInterval(3600)))
        guard let hour = hours.first(where: { abs($0.date.timeIntervalSince(lookup.hour)) < 1800 }) else { return nil }
        return WeatherSample(temperatureC: hour.temperature.converted(to: .celsius).value,
                             relativeHumidityPercent: hour.humidity * 100,
                             apparentTemperatureC: hour.apparentTemperature.converted(to: .celsius).value,
                             source: .appleWeather, time: hour.date, fetchedAt: now)
    }
}
#endif

/// Sessions still waiting for their weather. Device-local, like the pending Health efforts: the
/// weather itself goes into the session.
@MainActor
enum PendingWeatherStore {
    private static let key = "pendingWeather"

    static var list: [PendingWeather] = UserDefaults.standard.data(forKey: key)
        .flatMap { try? JSONDecoder().decode([PendingWeather].self, from: $0) } ?? [] {
        didSet {
            guard let data = try? JSONEncoder().encode(list) else { return }
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static var filling = false
}

extension AppModel {
    private static let weatherLog = os.Logger(subsystem: "com.martin.footballbuddy", category: "weather")

    /// After a session arrives: its weather is looked up once in the background. Sessions without
    /// GPS drop out on the first try.
    func queueWeather(_ id: UUID) {
        guard !demo, settings.automaticWeather else { return }
        PendingWeatherStore.list = PendingWeatherQueue.adding(id, to: PendingWeatherStore.list, now: Date())
        Task { await fillPendingWeather() }
    }

    /// The session is queued and its weather may still come. Sessions from before the switch was on never are.
    func weatherPending(_ record: SessionRecord) -> Bool {
        settings.automaticWeather && WeatherAutofill.lookup(for: record) != nil
            && PendingWeatherQueue.isWaiting(record.id, in: PendingWeatherStore.list, now: Date())
    }

    func setAutomaticWeather(_ on: Bool) {
        updateWithoutReindex { $0.automaticWeather = on }
        if on {
            Task { await fillPendingWeather() }
        } else {
            PendingWeatherStore.list = []
        }
    }

    /// One request at a time; a session queued while the round runs is asked in the same round. Without a
    /// connection the round stops and the rest waits for the next time the app opens or a session arrives.
    func fillPendingWeather() async {
        guard !demo, settings.automaticWeather, !PendingWeatherStore.filling else { return }
        PendingWeatherStore.filling = true
        defer { PendingWeatherStore.filling = false }
        PendingWeatherStore.list = PendingWeatherQueue.pruned(PendingWeatherStore.list, now: Date())
        let provider = WeatherProviders.current
        var tried: Set<UUID> = []
        while let item = PendingWeatherQueue.next(in: PendingWeatherStore.list, now: Date(), tried: tried) {
            guard settings.automaticWeather else { return }
            tried.insert(item.sessionID)
            let outcome = await fillWeather(item.sessionID, provider: provider)
            PendingWeatherStore.list = PendingWeatherQueue.after(outcome, for: item.sessionID, in: PendingWeatherStore.list, now: Date())
            if outcome == .offline { return }
        }
    }

    private func fillWeather(_ id: UUID, provider: any WeatherProvider) async -> PendingWeatherQueue.Outcome {
        guard let record = try? library.store.record(id), let lookup = WeatherAutofill.lookup(for: record) else { return .done }
        do {
            guard let sample = try await provider.sample(for: lookup, now: Date()) else { return .retry }
            // Read again: the player may have edited the session while the request ran.
            guard let current = try? library.store.record(id) else { return .done }
            let filled = WeatherAutofill.filling(current.details, with: sample)
            if filled != current.details {
                updateDetails(id, details: filled)
            }
            return .done
        } catch WeatherFetchError.offline {
            return .offline
        } catch {
            Self.weatherLog.notice("Weather lookup failed: \(ErrorLogText.text(error), privacy: .public)")
            return .retry
        }
    }
}
