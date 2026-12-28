import AppCore
import CoreLocation
import Foundation
import os
import WeatherKit

/// The weather service the app asks: WeatherKit, which needs the paid Apple Developer Program and the WeatherKit
/// capability on the App ID (docs/TESTFLIGHT.md). Open-Meteo is free for non-commercial use only.
enum WeatherProviders {
    static let current: any AppCore.WeatherProvider = WeatherKitProvider()

    /// Errors that mean "no connection now", retried at the next chance without counting (also the pitch lookup).
    static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
        .cannotFindHost, .cannotConnectToHost, .timedOut,
    ]
}

/// Apple asks for the Apple Weather mark and the legal link next to the values (https://developer.apple.com/weatherkit/);
/// `WeatherConditionsView` shows both.
struct WeatherKitProvider: WeatherProvider {
    let source = WeatherSource.appleWeather

    func sample(for lookup: WeatherLookup, now: Date) async throws -> WeatherSample? {
        let location = CLLocation(latitude: lookup.latitude, longitude: lookup.longitude)
        let hours: Forecast<HourWeather>
        do {
            hours = try await WeatherService.shared.weather(
                for: location, including: .hourly(startDate: lookup.hour, endDate: lookup.hour.addingTimeInterval(3600)))
        } catch let error as URLError where WeatherProviders.offlineCodes.contains(error.code) {
            throw WeatherFetchError.offline
        }
        guard let hour = hours.first(where: { abs($0.date.timeIntervalSince(lookup.hour)) < 1800 }) else { return nil }
        return WeatherSample(temperatureC: hour.temperature.converted(to: .celsius).value,
                             relativeHumidityPercent: hour.humidity * 100,
                             apparentTemperatureC: hour.apparentTemperature.converted(to: .celsius).value,
                             source: .appleWeather, time: hour.date, fetchedAt: now)
    }
}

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
    private static let weatherLog = os.Logger(subsystem: "app.footballbuddy.player", category: "weather")

    /// After a session arrives: its weather is looked up once in the background. Sessions without
    /// GPS drop out on the first try. Before the player answers S1 it only waits in the queue.
    func queueWeather(_ id: UUID) {
        guard !demo, settings.weatherGate != .drop else { return }
        setWeatherQueue(PendingWeatherQueue.adding(id, to: PendingWeatherStore.list, now: Date()))
        Task { await fillPendingWeather() }
    }

    /// The weather row's state (Z22): waiting, given up, or `nil` when nothing is queued or lookups are off. Sessions
    /// from before the switch was on are never queued.
    func weatherWait(_ record: SessionRecord) -> PendingWeatherQueue.Wait? {
        // Read so the row redraws when the queue changes: it lives in UserDefaults, which is not observed.
        _ = weatherQueueRevision
        if demo { return demoScreen == "weatherfailed" && record.id == summaries.first?.id ? .gaveUp : nil }
        guard settings.weatherGate == .send, WeatherAutofill.lookup(for: record) != nil else { return nil }
        return PendingWeatherQueue.wait(for: record.id, in: PendingWeatherStore.list, now: Date())
    }

    func setAutomaticWeather(_ on: Bool) {
        updateWithoutReindex { $0.automaticWeather = on }
        if on {
            Task { await fillPendingWeather() }
        } else {
            setWeatherQueue([])
        }
    }

    /// "Try again" under a weather the app gave up on (Z22): one more request now.
    func retryWeather(_ id: UUID) {
        guard !demo, settings.weatherGate == .send else { return }
        setWeatherQueue(PendingWeatherQueue.retryingNow(id, in: PendingWeatherStore.list, now: Date()))
        Task { await fillPendingWeather() }
    }

    /// Every change of the weather queue goes through here, so the weather rows redraw.
    func setWeatherQueue(_ list: [PendingWeather]) {
        PendingWeatherStore.list = list
        weatherQueueRevision &+= 1
    }

    /// One request at a time; a session queued while the round runs is asked in the same round. Without a
    /// connection the round stops and the rest waits for the next time the app opens or a session arrives.
    /// Not answered yet (S1): nothing is sent and the queue waits; switched off: the queue empties. A session that
    /// failed five times stays given up in the queue for its Try again (Z22).
    func fillPendingWeather() async {
        guard !demo, !PendingWeatherStore.filling else { return }
        switch settings.weatherGate {
        case .drop:
            setWeatherQueue([])
            return
        case .hold:
            return
        case .send:
            break
        }
        PendingWeatherStore.filling = true
        defer { PendingWeatherStore.filling = false }
        setWeatherQueue(PendingWeatherQueue.pruned(PendingWeatherStore.list, now: Date(), keepsGivenUp: true))
        let provider = WeatherProviders.current
        var tried: Set<UUID> = []
        while let item = PendingWeatherQueue.next(in: PendingWeatherStore.list, now: Date(), tried: tried) {
            guard settings.weatherGate == .send else { return }
            tried.insert(item.sessionID)
            let outcome = await fillWeather(item.sessionID, provider: provider)
            setWeatherQueue(PendingWeatherQueue.after(outcome, for: item.sessionID, in: PendingWeatherStore.list, now: Date(),
                                                      keepsGivenUp: true))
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
