import AppCore
import SwiftUI

/// The weather a session ran in: the temperature picker (the player's value wins; the first entry
/// goes back to the looked-up one) and the looked-up values with their source, linked as the
/// licence asks.
struct WeatherConditionsView: View {
    @Environment(AppModel.self) private var model
    let id: UUID
    /// Shown in front of the picker; the fitness card puts the time of day there.
    var leading: String?

    /// A session gets the row once it has a temperature, is still waiting for its weather, or its lookup gave up (Z22).
    static func shows(_ record: SessionRecord, wait: PendingWeatherQueue.Wait?) -> Bool {
        record.details.effectiveTemperatureC != nil || wait != nil
    }

    var body: some View {
        let w = L10n.weather
        let record = model.session(id)?.record
        let details = record?.details
        VStack(alignment: .leading, spacing: 6) {
            TrailingRow {
                Text(verbatim: leading ?? w.title)
            } trailing: {
                Picker(selection: temperature) {
                    Text(verbatim: details?.weather.map { w.automatic(WeatherStrings.degrees($0.temperatureC)) } ?? w.notNoted)
                        .tag(Int?.none)
                    ForEach(-10...40, id: \.self) { value in
                        Text(verbatim: "\(value) °C").tag(Int?.some(value))
                    }
                } label: {
                    Text(verbatim: w.temperature)
                }
                .pickerStyle(.menu)
                .fixedSize()
            }
            .font(.subheadline)
            if let details, details.weather != nil, let line = w.line(details) {
                Text(w.linked(line, source: details.weather?.source))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            } else if let record, details?.effectiveTemperatureC == nil, let wait = model.weatherWait(record) {
                switch wait {
                case .waiting:
                    Text(verbatim: w.pending).font(.footnote).foregroundStyle(Theme.secondary)
                case .gaveUp:
                    TrailingRow(alignment: .firstTextBaseline) {
                        Text(verbatim: w.failed).font(.footnote).foregroundStyle(Theme.secondary)
                    } trailing: {
                        Button("Try again") { model.retryWeather(record.id) }
                            .font(.footnote.weight(.semibold))
                    }
                }
            }
        }
    }

    /// Saved in the session details, so the summary and the fitness trend pick it up at once.
    private var temperature: Binding<Int?> {
        Binding(
            get: { model.session(id)?.record.details.temperatureC.map { Int($0.rounded()) } },
            set: { value in
                guard var details = model.session(id)?.record.details else { return }
                details.temperatureC = value.map { Double($0) }
                model.updateDetails(id, details: details)
            }
        )
    }
}

extension WeatherStrings {
    /// The service name links to its site and "CC BY 4.0" to the licence; both stay untranslated.
    func linked(_ line: String, source: WeatherSource?) -> AttributedString {
        var text = AttributedString(line)
        guard let source else { return text }
        let name = source == .openMeteo ? "Open-Meteo" : WeatherStrings.appleWeatherMark
        if let range = text.range(of: name) {
            text[range].link = source.attributionURL
        }
        if let licence = source.licenceURL, let range = text.range(of: "CC BY 4.0") {
            text[range].link = licence
        }
        return text
    }
}
