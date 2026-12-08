@testable import AppCore
import Foundation
import Testing

/// Answers recorded from Open-Meteo on 2026-11-29 for 50.08, 14.42 (Prague), so no test needs the network.
enum RecordedOpenMeteo {
    /// `archive?…&start_date=2026-10-10&end_date=2026-10-10&timeformat=unixtime`, complete.
    static let archive = #"""
    {"latitude":50.08787,"longitude":14.475525,"generationtime_ms":0.12099742889404297,"utc_offset_seconds":0,"timezone":"GMT","timezone_abbreviation":"GMT","elevation":208.0,"hourly_units":{"time":"unixtime","temperature_2m":"°C","relative_humidity_2m":"%","apparent_temperature":"°C"},"hourly":{"time":[1791590400,1791594000,1791597600,1791601200,1791604800,1791608400,1791612000,1791615600,1791619200,1791622800,1791626400,1791630000,1791633600,1791637200,1791640800,1791644400,1791648000,1791651600,1791655200,1791658800,1791662400,1791666000,1791669600,1791673200],"temperature_2m":[11.1,11.4,11.2,11.2,10.7,10.8,10.7,11.5,12.0,12.3,12.8,12.6,12.2,12.3,12.8,13.1,12.8,11.7,11.1,10.5,10.0,9.5,9.1,8.7],"relative_humidity_2m":[81,79,81,83,90,92,94,91,91,92,91,92,93,93,91,87,86,90,88,88,89,90,89,89],"apparent_temperature":[8.0,8.5,8.6,8.3,7.8,8.0,8.6,9.5,10.2,10.8,11.4,11.2,10.8,10.8,11.3,11.3,11.2,10.2,9.4,8.7,8.0,7.3,6.6,6.0]}}
    """#

    /// `forecast?…&past_days=1&forecast_days=1&timeformat=unixtime`, cut to its first six hours.
    static let forecast = #"""
    {"latitude":50.07752,"longitude":14.427236,"generationtime_ms":0.11444091796875,"utc_offset_seconds":0,"timezone":"GMT","timezone_abbreviation":"GMT","elevation":208.0,"hourly_units":{"time":"unixtime","temperature_2m":"°C","relative_humidity_2m":"%","apparent_temperature":"°C"},"hourly":{"time":[1795824000,1795827600,1795831200,1795834800,1795838400,1795842000],"temperature_2m":[-0.9,-0.9,-0.9,-0.8,-0.8,-0.9],"relative_humidity_2m":[85,85,85,83,83,84],"apparent_temperature":[-4.4,-4.4,-4.4,-4.1,-4.1,-4.3]}}
    """#

    /// A date after today on the archive API (HTTP 400).
    static let error = #"{"error":true,"reason":"Parameter 'start_date' is out of allowed range from 1940-01-01 to 2026-11-29"}"#

    /// Not recorded: the shape of an hour the service has no value for yet.
    static let missingValue = #"{"hourly":{"time":[1791655200],"temperature_2m":[null],"relative_humidity_2m":[null]}}"#
}

struct WeatherRequestTests {
    let now = Date(timeIntervalSince1970: 1_795_953_600) // 2026-11-29 12:00 UTC

    func query(_ url: URL) -> [String: String] {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return Dictionary(items.map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { a, _ in a })
    }

    @Test func coordinatesAreRoundedToTwoDecimals() {
        let lookup = WeatherLookup(latitude: 50.083_49, longitude: 14.416_51, hour: now)
        let q = query(OpenMeteo.url(for: lookup, now: now))
        #expect(q["latitude"] == "50.08")
        #expect(q["longitude"] == "14.42")
        let west = WeatherLookup(latitude: 51.507_4, longitude: -0.127_8, hour: now)
        let qw = query(OpenMeteo.url(for: west, now: now))
        #expect(qw["latitude"] == "51.51")
        #expect(qw["longitude"] == "-0.13")
        #expect(WeatherLookup.text(-0.004) == "0.00")
        #expect(WeatherLookup.text(7.05) == "7.05")
    }

    @Test func recentHoursUseTheForecastAPIWithPastDays() {
        let hour = now.addingTimeInterval(-(43 * 3600)) // 2026-11-27 17:00 UTC
        let url = OpenMeteo.url(for: WeatherLookup(latitude: 50.08, longitude: 14.42, hour: hour), now: now)
        #expect(url.host == "api.open-meteo.com")
        #expect(url.path == "/v1/forecast")
        let q = query(url)
        #expect(q["past_days"] == "3")
        #expect(q["forecast_days"] == "2")
        #expect(q["timeformat"] == "unixtime")
        #expect(q["hourly"] == "temperature_2m,relative_humidity_2m,apparent_temperature")
        #expect(q["start_date"] == nil)
    }

    @Test func olderHoursUseTheArchiveForTheirUTCDay() {
        let hour = Date(timeIntervalSince1970: 1_791_673_200) // 2026-10-10 23:00 UTC
        let url = OpenMeteo.url(for: WeatherLookup(latitude: 50.08, longitude: 14.42, hour: hour), now: now)
        #expect(url.host == "archive-api.open-meteo.com")
        #expect(url.path == "/v1/archive")
        let q = query(url)
        #expect(q["start_date"] == "2026-10-10")
        #expect(q["end_date"] == "2026-10-10")
        #expect(q["past_days"] == nil)
    }

    @Test func theSwitchToTheArchiveIsAtSevenDays() {
        let inside = OpenMeteo.endpoint(for: now.addingTimeInterval(-6.9 * 86_400), now: now)
        let outside = OpenMeteo.endpoint(for: now.addingTimeInterval(-7.1 * 86_400), now: now)
        #expect(inside == .forecast(pastDays: 8))
        #expect(outside == .archive(day: "2026-11-22"))
    }

    func record(start: Date, seconds: Double, fixes: Int = 60) -> SessionRecord {
        var record = SessionRecord(kind: .training, startDate: start)
        record.intervals = [ActiveInterval(period: 0, start: 0, end: seconds)]
        record.locations = (0..<fixes).map { i in
            LocationSample(time: Double(i) * seconds / Double(max(1, fixes)),
                           coordinate: GeoCoordinate(latitude: 50.0812 + Double(i) * 1e-5, longitude: 14.4187))
        }
        return record
    }

    @Test func theHourIsTheOneNearestTheMiddleOfTheSession() throws {
        let start = Date(timeIntervalSince1970: 1_795_830_000) // 2026-11-27 17:40 UTC
        let early = try #require(WeatherAutofill.lookup(for: record(start: start, seconds: 90 * 60)))
        #expect(early.hour == Date(timeIntervalSince1970: 1_795_831_200)) // 18:25 → 18:00
        let later = try #require(WeatherAutofill.lookup(for: record(start: start.addingTimeInterval(600), seconds: 90 * 60)))
        #expect(later.hour == Date(timeIntervalSince1970: 1_795_834_800)) // 18:35 → 19:00
    }

    @Test func aFitnessTestUsesTheHourOfItsStart() throws {
        var test = record(start: Date(timeIntervalSince1970: 1_795_828_800), seconds: 3600) // 17:20 UTC
        test.fitnessTest = FitnessTestRecord(kind: .submax, start: 120, completedStages: 3)
        let lookup = try #require(WeatherAutofill.lookup(for: test))
        #expect(lookup.hour == Date(timeIntervalSince1970: 1_795_827_600)) // 17:22 → 17:00, not the middle (17:50)
    }

    @Test func thePlaceIsTheMedianFixRounded() throws {
        var session = record(start: now, seconds: 3600)
        session.locations.append(LocationSample(time: 10, coordinate: GeoCoordinate(latitude: 48.2, longitude: 16.37)))
        let lookup = try #require(WeatherAutofill.lookup(for: session))
        #expect(lookup.latitude == 50.08)
        #expect(lookup.longitude == 14.42)
    }

    @Test func noLookupWithoutGPSOrOnceTheWeatherIsThere() {
        let indoor = record(start: now, seconds: 3600, fixes: WeatherAutofill.minFixes - 1)
        #expect(WeatherAutofill.lookup(for: indoor) == nil)
        var filled = record(start: now, seconds: 3600)
        filled.details.weather = WeatherSample(temperatureC: 9, source: .openMeteo, time: now, fetchedAt: now)
        #expect(WeatherAutofill.lookup(for: filled) == nil)
    }
}

struct WeatherParsingTests {
    let fetched = Date(timeIntervalSince1970: 1_795_953_600)

    @Test func readsTheHourFromTheRecordedArchiveAnswer() throws {
        let hour = Date(timeIntervalSince1970: 1_791_655_200) // 2026-10-10 18:00 UTC
        let sample = try #require(try OpenMeteo.sample(from: Data(RecordedOpenMeteo.archive.utf8), at: hour, fetchedAt: fetched))
        #expect(sample.temperatureC == 11.1)
        let humidity = sample.relativeHumidityPercent
        let apparent = sample.apparentTemperatureC
        #expect(humidity == 88)
        #expect(apparent == 9.4)
        #expect(sample.source == .openMeteo)
        #expect(sample.time == hour)
        #expect(sample.fetchedAt == fetched)
    }

    @Test func readsBelowZeroFromTheRecordedForecastAnswer() throws {
        let hour = Date(timeIntervalSince1970: 1_795_834_800)
        let sample = try #require(try OpenMeteo.sample(from: Data(RecordedOpenMeteo.forecast.utf8), at: hour, fetchedAt: fetched))
        #expect(sample.temperatureC == -0.8)
        let humidity = sample.relativeHumidityPercent
        #expect(humidity == 83)
    }

    @Test func anHourMissingOrWithoutAValueIsNotAvailableYet() throws {
        let missing = try OpenMeteo.sample(from: Data(RecordedOpenMeteo.forecast.utf8), at: Date(timeIntervalSince1970: 1_700_000_000),
                                           fetchedAt: fetched)
        #expect(missing == nil)
        let empty = try OpenMeteo.sample(from: Data(RecordedOpenMeteo.missingValue.utf8), at: Date(timeIntervalSince1970: 1_791_655_200),
                                         fetchedAt: fetched)
        #expect(empty == nil)
    }

    @Test func errorAnswersAndGarbageThrow() {
        let reason = "Parameter 'start_date' is out of allowed range from 1940-01-01 to 2026-11-29"
        #expect(throws: WeatherFetchError.rejected(reason)) {
            try OpenMeteo.sample(from: Data(RecordedOpenMeteo.error.utf8), at: fetched, fetchedAt: fetched)
        }
        #expect(throws: WeatherFetchError.unreadable) {
            try OpenMeteo.sample(from: Data("<html>".utf8), at: fetched, fetchedAt: fetched)
        }
    }

    @Test func theProviderAsksOnceAndParses() async throws {
        let asked = Asked()
        let provider = OpenMeteoProvider { url in
            await asked.add(url)
            return (Data(RecordedOpenMeteo.archive.utf8), 200)
        }
        let lookup = WeatherLookup(latitude: 50.0812, longitude: 14.4187, hour: Date(timeIntervalSince1970: 1_791_655_200))
        let sample = try await provider.sample(for: lookup, now: fetched)
        let temperature = sample?.temperatureC
        #expect(temperature == 11.1)
        let urls = await asked.urls
        #expect(urls.count == 1)
        #expect(urls.first?.host == "archive-api.open-meteo.com")
    }

    @Test func theProviderPassesErrorsOn() async {
        let lookup = WeatherLookup(latitude: 50.08, longitude: 14.42, hour: fetched)
        let rejected = OpenMeteoProvider { _ in (Data(RecordedOpenMeteo.error.utf8), 400) }
        await #expect(throws: WeatherFetchError.rejected("Parameter 'start_date' is out of allowed range from 1940-01-01 to 2026-11-29")) {
            try await rejected.sample(for: lookup, now: self.fetched)
        }
        let busy = OpenMeteoProvider { _ in (Data(), 429) }
        await #expect(throws: WeatherFetchError.http(429)) {
            try await busy.sample(for: lookup, now: self.fetched)
        }
        let offline = OpenMeteoProvider { _ in throw WeatherFetchError.offline }
        await #expect(throws: WeatherFetchError.offline) {
            try await offline.sample(for: lookup, now: self.fetched)
        }
    }
}

actor Asked {
    var urls: [URL] = []
    func add(_ url: URL) { urls.append(url) }
}

struct WeatherDetailsTests {
    let now = Date(timeIntervalSince1970: 1_795_953_600)

    var sample: WeatherSample {
        WeatherSample(temperatureC: 10.4, relativeHumidityPercent: 70, apparentTemperatureC: 8, source: .openMeteo, time: now, fetchedAt: now)
    }

    @Test func theLookedUpValueFillsInOnlyWhatIsEmpty() {
        let details = SessionDetails(name: "Training")
        let filled = WeatherAutofill.filling(details, with: sample)
        let temperature = filled.effectiveTemperatureC
        #expect(temperature == 10.4)
        var newer = sample
        newer.temperatureC = 20
        let again = WeatherAutofill.filling(filled, with: newer)
        #expect(again == filled)
    }

    @Test func theManualValueWinsOverTheWeather() {
        var details = WeatherAutofill.filling(SessionDetails(name: "Training", temperatureC: 14), with: sample)
        var temperature = details.effectiveTemperatureC
        #expect(temperature == 14)
        details.temperatureC = nil
        temperature = details.effectiveTemperatureC
        #expect(temperature == 10.4)
    }

    @Test func theFitnessTestScoresWithTheManualTemperatureAndTheLookedUpHumidity() throws {
        var record = SessionRecord(kind: .training, startDate: now)
        record.fitnessTest = FitnessTestRecord(kind: .ift3015, start: 0, completedStages: 12)
        record.details = WeatherAutofill.filling(SessionDetails(name: "IFT", temperatureC: 16), with: sample)
        let outcome = try #require(FitnessTestScorer.outcome(record))
        let temperature = outcome.temperatureC
        let humidity = outcome.humidityPercent
        #expect(temperature == 16)
        #expect(humidity == 70)
    }

    @Test func oldSessionsWithoutWeatherStillDecode() throws {
        let old = #"{"name":"Submax run","notes":"","temperatureC":14}"#
        let details = try JSONDecoder().decode(SessionDetails.self, from: Data(old.utf8))
        let temperature = details.effectiveTemperatureC
        #expect(temperature == 14)
        #expect(details.weather == nil)
        let outcome = #"{"kind":"submax","stages":[],"complete":true,"temperatureC":14}"#
        let decoded = try JSONDecoder().decode(FitnessTestOutcome.self, from: Data(outcome.utf8))
        #expect(decoded.humidityPercent == nil)
    }

    @Test func settingsSavedBeforeTheWeatherTurnItOn() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        #expect(old.automaticWeather)
        var off = AppSettings()
        off.automaticWeather = false
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(off))
        #expect(!decoded.automaticWeather)
    }

    @Test func demoSessionsCarryWeatherFromOpenMeteo() {
        let library = DemoData.library(now: now)
        #expect(library.allSatisfy { $0.details.weather?.source == .openMeteo })
        let tests = DemoData.fitnessTests(now: now)
        #expect(tests.contains { $0.details.weather != nil && $0.details.temperatureC == nil })
        #expect(tests.contains { $0.details.weather == nil && $0.details.temperatureC != nil })
    }

    @Test func theWeatherTravelsWithTheSession() throws {
        var record = SessionRecord(kind: .match, startDate: now)
        record.details.weather = sample
        let decoded = try SessionCodec.decode(SessionCodec.encode(record))
        #expect(decoded.details.weather == sample)
    }

    @Test func humidityTwentyPointsApartMakesTheConditionsDiffer() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        func test(_ days: Int, humidity: Double?) -> DatedFitnessTest {
            let stages = [SubmaxStageResult(targetKmh: 10, heartRate: 154, speedKmh: 10),
                          SubmaxStageResult(targetKmh: 11, heartRate: 160, speedKmh: 11),
                          SubmaxStageResult(targetKmh: 12, heartRate: 166, speedKmh: 12)]
            return DatedFitnessTest(date: now.addingTimeInterval(Double(days) * 86_400),
                                    outcome: FitnessTestOutcome(kind: .submax, stages: stages, complete: true, temperatureC: 12,
                                                                humidityPercent: humidity))
        }
        let humid = try #require(FitnessTestTrend.trend([test(0, humidity: 50), test(14, humidity: 72)], calendar: utc))
        #expect(humid.conditionsDiffer)
        #expect(L10n.fitness(.en).trendNotes(humid).contains(L10n.fitness(.en).trendConditions))
        let close = try #require(FitnessTestTrend.trend([test(0, humidity: 50), test(14, humidity: 65)], calendar: utc))
        #expect(!close.conditionsDiffer)
        let unknown = try #require(FitnessTestTrend.trend([test(0, humidity: nil), test(14, humidity: 90)], calendar: utc))
        #expect(!unknown.conditionsDiffer)
    }

    @Test func theLineShowsTheValuesAndWhereTheyCameFrom() {
        let s = L10n.weather(.en)
        let auto = WeatherAutofill.filling(SessionDetails(name: "Training"), with: sample)
        #expect(s.line(auto) == "10 °C · 70 % humidity · from Open-Meteo (weather data CC BY 4.0)")
        var manual = auto
        manual.temperatureC = 12
        #expect(s.line(manual) == "12 °C · 70 % humidity · temperature entered by you · humidity from Open-Meteo (weather data CC BY 4.0)")
        #expect(s.line(SessionDetails(name: "Training", temperatureC: 12)) == "12 °C · entered by you")
        #expect(s.line(SessionDetails(name: "Training")) == nil)
        #expect(L10n.weather(.cs).line(auto) == "10 °C · vlhkost 70 % · podle Open-Meteo (data o počasí CC BY 4.0)")
    }
}

struct PendingWeatherTests {
    let now = Date(timeIntervalSince1970: 1_795_953_600)
    let id = UUID()

    @Test func aSessionIsQueuedOnce() {
        let once = PendingWeatherQueue.adding(id, to: [], now: now)
        let twice = PendingWeatherQueue.adding(id, to: once, now: now.addingTimeInterval(60))
        #expect(twice == once)
        #expect(PendingWeatherQueue.due(twice, now: now).count == 1)
    }

    /// The "filled in once the iPhone is online" line belongs to queued sessions only, not to every session with GPS.
    @Test func onlyAQueuedSessionWaitsForItsWeather() {
        let list = PendingWeatherQueue.adding(id, to: [], now: now)
        #expect(PendingWeatherQueue.isWaiting(id, in: list, now: now))
        #expect(!PendingWeatherQueue.isWaiting(UUID(), in: list, now: now))
        let late = now.addingTimeInterval((PendingWeatherQueue.maxAgeDays + 1) * 86_400)
        #expect(!PendingWeatherQueue.isWaiting(id, in: list, now: late))
    }

    @Test func offlineIsNotCountedAndFailuresBackOff() {
        let list = PendingWeatherQueue.adding(id, to: [], now: now)
        #expect(PendingWeatherQueue.after(.offline, for: id, in: list, now: now) == list)
        let failed = PendingWeatherQueue.after(.retry, for: id, in: list, now: now)
        #expect(failed.first?.attempts == 1)
        #expect(PendingWeatherQueue.due(failed, now: now.addingTimeInterval(1800)).isEmpty)
        #expect(PendingWeatherQueue.due(failed, now: now.addingTimeInterval(3600)).count == 1)
        let twice = PendingWeatherQueue.after(.retry, for: id, in: failed, now: now.addingTimeInterval(3600))
        #expect(PendingWeatherQueue.due(twice, now: now.addingTimeInterval(3 * 3600 - 1)).isEmpty)
        #expect(PendingWeatherQueue.due(twice, now: now.addingTimeInterval(3 * 3600)).count == 1)
    }

    /// The watch sends two sessions at once: the second is queued while the first one's lookup runs. A round asks for
    /// the next session after every lookup, so it gets the second one too, and each session once.
    @Test func aRoundAlsoAsksForASessionQueuedWhileItRuns() {
        let second = UUID()
        let first = PendingWeatherQueue.adding(id, to: [], now: now)
        #expect(PendingWeatherQueue.next(in: first, now: now, tried: [])?.sessionID == id)
        let grown = PendingWeatherQueue.adding(second, to: first, now: now.addingTimeInterval(5))
        #expect(PendingWeatherQueue.next(in: grown, now: now.addingTimeInterval(10), tried: [id])?.sessionID == second)
        #expect(PendingWeatherQueue.next(in: grown, now: now.addingTimeInterval(10), tried: [id, second]) == nil)
        let failed = PendingWeatherQueue.after(.retry, for: second, in: grown, now: now.addingTimeInterval(10))
        #expect(PendingWeatherQueue.next(in: failed, now: now.addingTimeInterval(10), tried: [id]) == nil)
    }

    /// Without `keepsGivenUp` (the pitch queue) a given-up session leaves the list.
    @Test func doneLeavesAndTooManyFailuresGiveUp() {
        var list = PendingWeatherQueue.adding(id, to: [], now: now)
        #expect(PendingWeatherQueue.after(.done, for: id, in: list, now: now).isEmpty)
        for _ in 0..<PendingWeatherQueue.maxAttempts {
            list = PendingWeatherQueue.after(.retry, for: id, in: list, now: now)
        }
        #expect(list.isEmpty)
        let old = PendingWeatherQueue.adding(id, to: [], now: now)
        #expect(PendingWeatherQueue.pruned(old, now: now.addingTimeInterval(31 * 86_400)).isEmpty)
    }

    /// Z22: the weather queue keeps a session it gave up on, never due, so its row can offer Try again, until 30 days
    /// after it was queued.
    @Test func aGivenUpWeatherStaysForTryAgain() {
        var list = PendingWeatherQueue.adding(id, to: [], now: now)
        for _ in 0..<PendingWeatherQueue.maxAttempts {
            list = PendingWeatherQueue.after(.retry, for: id, in: list, now: now, keepsGivenUp: true)
        }
        #expect(list.count == 1)
        #expect(PendingWeatherQueue.wait(for: id, in: list, now: now) == PendingWeatherQueue.Wait.gaveUp)
        #expect(!PendingWeatherQueue.isWaiting(id, in: list, now: now))
        #expect(PendingWeatherQueue.due(list, now: now.addingTimeInterval(20 * 86_400)).isEmpty)
        #expect(PendingWeatherQueue.pruned(list, now: now.addingTimeInterval(29 * 86_400), keepsGivenUp: true).count == 1)
        #expect(PendingWeatherQueue.pruned(list, now: now.addingTimeInterval(31 * 86_400), keepsGivenUp: true).isEmpty)
        #expect(PendingWeatherQueue.pruned(list, now: now).isEmpty)
        let late = PendingWeatherQueue.wait(for: id, in: list, now: now.addingTimeInterval(31 * 86_400)) == nil
        #expect(late)
        let unknown = PendingWeatherQueue.wait(for: UUID(), in: list, now: now) == nil
        #expect(unknown)
    }

    /// Z22: Try again asks once more right away; a failure gives up again at once, no connection keeps it waiting, a
    /// weather that came leaves the queue.
    @Test func tryAgainAsksOnceMore() {
        var gaveUp = PendingWeatherQueue.adding(id, to: [], now: now)
        for _ in 0..<PendingWeatherQueue.maxAttempts {
            gaveUp = PendingWeatherQueue.after(.retry, for: id, in: gaveUp, now: now, keepsGivenUp: true)
        }
        let later = now.addingTimeInterval(40 * 86_400)
        let retried = PendingWeatherQueue.retryingNow(id, in: gaveUp, now: later)
        #expect(retried.count == 1)
        #expect(PendingWeatherQueue.wait(for: id, in: retried, now: later) == PendingWeatherQueue.Wait.waiting)
        #expect(PendingWeatherQueue.next(in: retried, now: later, tried: [])?.sessionID == id)
        let failed = PendingWeatherQueue.after(.retry, for: id, in: retried, now: later, keepsGivenUp: true)
        #expect(PendingWeatherQueue.wait(for: id, in: failed, now: later) == PendingWeatherQueue.Wait.gaveUp)
        let offline = PendingWeatherQueue.after(.offline, for: id, in: retried, now: later, keepsGivenUp: true)
        #expect(PendingWeatherQueue.wait(for: id, in: offline, now: later) == PendingWeatherQueue.Wait.waiting)
        #expect(PendingWeatherQueue.after(.done, for: id, in: retried, now: later, keepsGivenUp: true).isEmpty)
    }
}
