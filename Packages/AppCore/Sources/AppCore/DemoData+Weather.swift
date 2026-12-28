import Foundation

extension DemoData {
    /// What the weather service could have said for the session's hour; demo mode never asks it.
    static func weather(for record: SessionRecord, temperatureC: Double, humidity: Double) -> WeatherSample? {
        guard let lookup = WeatherAutofill.lookup(for: record) else { return nil }
        return WeatherSample(temperatureC: temperatureC, relativeHumidityPercent: humidity, apparentTemperatureC: temperatureC - 2,
                             source: .appleWeather, time: lookup.hour, fetchedAt: lookup.hour.addingTimeInterval(2 * 3600))
    }

    /// The submax runs of the last four weeks got their weather automatically; older tests keep the typed value.
    static func withLookedUpWeather(_ record: SessionRecord, daysAgo: Int) -> SessionRecord {
        guard daysAgo < 28, let temperature = record.details.temperatureC,
              let sample = weather(for: record, temperatureC: temperature, humidity: daysAgo < 10 ? 78 : 66) else { return record }
        var out = record
        out.details.temperatureC = nil
        out.details.weather = sample
        return out
    }
}
