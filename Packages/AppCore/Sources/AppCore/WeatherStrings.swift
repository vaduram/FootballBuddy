import Foundation

extension L10n {
    /// Text for a session's weather in the current language.
    public static var weather: WeatherStrings { weather(.current) }

    public static func weather(_ language: AppLanguage) -> WeatherStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

/// The weather line under a session or fitness test, in the six app languages. Kept apart from
/// `Strings` so this work stays in its own file.
public struct WeatherStrings: Sendable {
    public let title: String
    public let temperature: String
    public let notNoted: String
    /// "70 % humidity".
    public let humidity: @Sendable (Int) -> String
    /// "from Open-Meteo (weather data CC BY 4.0)"; the argument is `openMeteo` or `appleWeather`.
    public let from: @Sendable (String) -> String
    public let humidityFrom: @Sendable (String) -> String
    public let enteredByYou: String
    public let temperatureByYou: String
    /// The names stay untranslated: the attribution links them.
    public let openMeteo: String
    public let appleWeather: String
    /// Apple's mark for its weather data: the logo character and the word (https://developer.apple.com/weatherkit/).
    public static let appleWeatherMark = "\u{F8FF} Weather"
    /// Picker entry that goes back to the looked-up value: "Auto · 10 °C".
    public let automatic: @Sendable (String) -> String
    public let pending: String
    /// The lookup gave up after `PendingWeatherQueue.maxAttempts` failures (Z22); the row shows Try again next to it.
    public let failed: String

    public static func degrees(_ celsius: Double) -> String {
        "\(Int(celsius.rounded())) °C"
    }

    public func sourceName(_ source: WeatherSource) -> String {
        switch source {
        case .openMeteo: openMeteo
        case .appleWeather: appleWeather
        }
    }

    /// "10 °C · 70 % humidity", or `nil` with neither a looked-up nor an own temperature.
    public func values(_ details: SessionDetails) -> String? {
        guard let temperature = details.effectiveTemperatureC else { return nil }
        var parts = [Self.degrees(temperature)]
        if let percent = details.relativeHumidityPercent { parts.append(humidity(Int(percent.rounded()))) }
        return parts.joined(separator: " · ")
    }

    /// Who the shown values come from. Every value from a weather service carries its source.
    public func attribution(_ details: SessionDetails) -> String? {
        let manual = details.temperatureC != nil
        guard let weather = details.weather else { return manual ? enteredByYou : nil }
        let name = sourceName(weather.source)
        if !manual { return from(name) }
        if weather.relativeHumidityPercent != nil { return "\(temperatureByYou) · \(humidityFrom(name))" }
        return enteredByYou
    }

    /// "10 °C · 70 % humidity · from Open-Meteo (weather data CC BY 4.0)".
    public func line(_ details: SessionDetails) -> String? {
        guard let shown = values(details) else { return nil }
        return [shown, attribution(details)].compactMap { $0 }.joined(separator: " · ")
    }
}

extension WeatherStrings {
    static let en = WeatherStrings(
        title: "Weather",
        temperature: "Temperature",
        notNoted: "Not noted",
        humidity: { "\($0) % humidity" },
        from: { "from \($0)" },
        humidityFrom: { "humidity from \($0)" },
        enteredByYou: "entered by you",
        temperatureByYou: "temperature entered by you",
        openMeteo: "Open-Meteo (weather data CC BY 4.0)",
        appleWeather: appleWeatherMark,
        automatic: { "Auto · \($0)" },
        pending: "Filled in from the weather once the iPhone is online.",
        failed: "Couldn't get the weather."
    )

    static let cs = WeatherStrings(
        title: "Počasí",
        temperature: "Teplota",
        notNoted: "Nezadáno",
        humidity: { "vlhkost \($0) %" },
        from: { "podle \($0)" },
        humidityFrom: { "vlhkost podle \($0)" },
        enteredByYou: "zadáno ručně",
        temperatureByYou: "teplota zadaná ručně",
        openMeteo: "Open-Meteo (data o počasí CC BY 4.0)",
        appleWeather: appleWeatherMark,
        automatic: { "Automaticky · \($0)" },
        pending: "Doplní se z počasí, až bude iPhone online.",
        failed: "Počasí se nepodařilo zjistit."
    )

    static let de = WeatherStrings(
        title: "Wetter",
        temperature: "Temperatur",
        notNoted: "Nicht eingetragen",
        humidity: { "\($0) % Luftfeuchte" },
        from: { "laut \($0)" },
        humidityFrom: { "Luftfeuchte laut \($0)" },
        enteredByYou: "selbst eingetragen",
        temperatureByYou: "Temperatur selbst eingetragen",
        openMeteo: "Open-Meteo (Wetterdaten CC BY 4.0)",
        appleWeather: appleWeatherMark,
        automatic: { "Automatisch · \($0)" },
        pending: "Wird aus dem Wetter ergänzt, sobald das iPhone online ist.",
        failed: "Das Wetter konnte nicht abgerufen werden."
    )

    static let fr = WeatherStrings(
        title: "Météo",
        temperature: "Température",
        notNoted: "Non noté",
        humidity: { "\($0) % d’humidité" },
        from: { "selon \($0)" },
        humidityFrom: { "humidité selon \($0)" },
        enteredByYou: "saisie par toi",
        temperatureByYou: "température saisie par toi",
        openMeteo: "Open-Meteo (données météo CC BY 4.0)",
        appleWeather: appleWeatherMark,
        automatic: { "Auto · \($0)" },
        pending: "Complétée d’après la météo dès que l’iPhone est en ligne.",
        failed: "Impossible de récupérer la météo."
    )

    static let es = WeatherStrings(
        title: "Tiempo",
        temperature: "Temperatura",
        notNoted: "Sin anotar",
        humidity: { "\($0) % de humedad" },
        from: { "según \($0)" },
        humidityFrom: { "humedad según \($0)" },
        enteredByYou: "introducida por ti",
        temperatureByYou: "temperatura introducida por ti",
        openMeteo: "Open-Meteo (datos meteorológicos CC BY 4.0)",
        appleWeather: appleWeatherMark,
        automatic: { "Automática · \($0)" },
        pending: "Se completa con el tiempo cuando el iPhone tenga conexión.",
        failed: "No se ha podido obtener el tiempo."
    )

    static let pl = WeatherStrings(
        title: "Pogoda",
        temperature: "Temperatura",
        notNoted: "Nie wpisano",
        humidity: { "wilgotność \($0) %" },
        from: { "według \($0)" },
        humidityFrom: { "wilgotność według \($0)" },
        enteredByYou: "wpisana przez ciebie",
        temperatureByYou: "temperatura wpisana przez ciebie",
        openMeteo: "Open-Meteo (dane pogodowe CC BY 4.0)",
        appleWeather: appleWeatherMark,
        automatic: { "Automatycznie · \($0)" },
        pending: "Uzupełni się z pogody, gdy iPhone będzie online.",
        failed: "Nie udało się pobrać pogody."
    )
}
