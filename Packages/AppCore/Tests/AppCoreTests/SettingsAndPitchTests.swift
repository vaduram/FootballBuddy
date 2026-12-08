import AppCore
import Foundation
import Testing

struct SettingsTests {
    @Test func estimatedMaxHeartRateFromAge() {
        var settings = AppSettings()
        settings.birthYear = 1992
        settings.maxHeartRateSource = .estimate

        #expect(isClose(settings.maxHeartRate(currentYear: 2026, measured: 189), 208 - 0.7 * 34))
    }

    @Test func customAndMeasuredSources() {
        var settings = AppSettings()
        settings.maxHeartRateSource = .custom(195)
        #expect(settings.maxHeartRate(currentYear: 2026, measured: 189) == 195)

        settings.maxHeartRateSource = .measured
        #expect(settings.maxHeartRate(currentYear: 2026, measured: 189) == 189)
        #expect(settings.maxHeartRate(currentYear: 2026, measured: nil) == AppSettings.fallbackMaxHeartRate)
    }

    /// Zero bands would fail the zone scale's precondition and crash the app on every analysis.
    @Test func nonPositiveMaximumIsNeverUsed() {
        var settings = AppSettings()
        settings.maxHeartRateSource = .measured
        let fromZero = settings.maxHeartRate(currentYear: 2026, measured: 0)
        settings.maxHeartRateSource = .custom(0)
        let fromCustomZero = settings.maxHeartRate(currentYear: 2026, measured: 189)

        #expect(fromZero == AppSettings.fallbackMaxHeartRate)
        #expect(fromCustomZero == AppSettings.fallbackMaxHeartRate)
    }

    @Test func importedSessionWithZeroHeartRateCanBeAnalysed() throws {
        let gpx = """
        <gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1" xmlns:ns3="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">
          <trk><trkseg>
            <trkpt lat="50.0000000" lon="15.0000000"><time>2026-11-28T10:00:00Z</time>
              <extensions><ns3:TrackPointExtension><ns3:hr>0</ns3:hr></ns3:TrackPointExtension></extensions></trkpt>
            <trkpt lat="50.0000300" lon="15.0000000"><time>2026-11-28T10:00:01Z</time>
              <extensions><ns3:TrackPointExtension><ns3:hr>0</ns3:hr></ns3:TrackPointExtension></extensions></trkpt>
            <trkpt lat="50.0000600" lon="15.0000000"><time>2026-11-28T10:00:02Z</time></trkpt>
          </trkseg></trk>
        </gpx>
        """
        let record = try GPX.importSession(Data(gpx.utf8), kind: .training)
        var settings = AppSettings()
        settings.maxHeartRateSource = .measured
        let library = SessionLibrary(store: InMemorySessionStore())

        try library.save(record, settings: settings, now: Date(timeIntervalSince1970: 1_795_900_000))
        let analysis = try library.analyze(record, settings: settings, now: Date(timeIntervalSince1970: 1_795_900_000))

        #expect(record.heartRates.isEmpty)
        #expect(analysis.maxHeartRateUsed > 0)
    }

    @Test func personalZonesScaleWithTopSpeed() {
        var settings = AppSettings()
        settings.speedZoneMode = .personal

        let zones = settings.speedZones(personalTopSpeedKmh: 30.4)

        #expect(zones.bands.map(\.id) == ["walk", "jog", "run", "hsr", "sprint"])
        #expect(isClose(zones.bands[4].lowerBound, 24.32, tolerance: 0.001))
        #expect(isClose(settings.sprintRule(personalTopSpeedKmh: 30.4).thresholdKmh, 24.32, tolerance: 0.001))
    }

    @Test func personalModeWithoutTopSpeedFallsBackToFixed() {
        var settings = AppSettings()
        settings.speedZoneMode = .personal

        #expect(settings.speedZones(personalTopSpeedKmh: nil) == .footballSpeedKmh)
    }

    @Test func settingsFromOlderVersionKeepDefaults() throws {
        let json = #"{"onboardingDone":true,"birthYear":1990}"#.data(using: .utf8)!

        let settings = try JSONDecoder().decode(AppSettings.self, from: json)

        #expect(settings.onboardingDone && settings.birthYear == 1990)
        #expect(settings.maxHeartRateSource == .estimate && settings.defaultHalfMinutes == 45)
    }

    @Test func watchSettingsTravelAsContext() throws {
        var settings = AppSettings()
        settings.defaultHalfMinutes = 40
        let sent = WatchSettings(settings: settings, maxHeartRate: 193)

        let received = WatchSettings(context: try sent.context())

        #expect(received == sent)
        #expect(WatchSettings(context: ["other": 1]) == nil)
    }

    @Test func settingsRoundTrip() throws {
        var settings = AppSettings()
        settings.maxHeartRateSource = .custom(193)
        settings.pitches = [DemoData.pitch]

        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))

        #expect(decoded == settings)
    }
}

struct PitchTests {
    @Test func homographyMapsCornersExactly() throws {
        let source = [(0.0, 0.0), (100.0, 5.0), (95.0, 70.0), (-3.0, 64.0)]
        let target = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
        let h = try #require(Homography(from: source, to: target))

        for (s, t) in zip(source, target) {
            let (u, v) = h.apply(s.0, s.1)
            #expect(isClose(u, t.0, tolerance: 1e-9) && isClose(v, t.1, tolerance: 1e-9))
        }
    }

    @Test func degeneratePointsGiveNoHomography() {
        let line = [(0.0, 0.0), (1.0, 0.0), (2.0, 0.0), (3.0, 0.0)]
        #expect(Homography(from: line, to: [(0, 0), (1, 0), (1, 1), (0, 1)]) == nil)
    }

    @Test func calibratedPitchSizeAndCentre() throws {
        let pitch = DemoData.pitch
        let projector = try #require(PitchProjector(calibration: pitch))
        let centre = GeoCoordinate(
            latitude: pitch.corners.map(\.latitude).reduce(0, +) / 4,
            longitude: pitch.corners.map(\.longitude).reduce(0, +) / 4
        )

        let (u, v) = projector.project(centre)

        #expect(isClose(pitch.size.length, 105, tolerance: 0.05))
        #expect(isClose(pitch.size.width, 68, tolerance: 0.05))
        #expect(isClose(u, 0.5, tolerance: 1e-6) && isClose(v, 0.5, tolerance: 1e-6))
    }

    @Test func cornersStartingOnAGoalLineStillMapLengthToU() throws {
        let c = DemoData.pitch.corners
        let rotated = PitchCalibration(name: "Rotated", corners: [c[1], c[2], c[3], c[0]])
        let projector = try #require(PitchProjector(calibration: rotated))

        let (u, _) = projector.project(c[1])
        let (u2, _) = projector.project(c[0])

        #expect(isClose(abs(u - u2), 1, tolerance: 1e-6))
    }

    /// Z8 (#148): the outline estimated from the track leaves out at most the outermost 1 % of the fixes.
    @Test func fittedPitchLeavesOutOnlyTheOutermostOnePercent() throws {
        let samples = DemoData.locations()
        let projector = try #require(PitchProjector(fitting: samples))

        let outside = samples.filter { sample in
            let (u, v) = projector.project(sample.coordinate)
            return !(u >= -1e-6 && u <= 1 + 1e-6 && v >= -1e-6 && v <= 1 + 1e-6)
        }.count
        #expect(outside <= Int(Double(samples.count) * PitchFinder.estimateTrimShare))
    }

    @Test func heatmapPutsTimeInTheRightCell() throws {
        let projector = try #require(PitchProjector(calibration: DemoData.pitch))
        let spot = DemoData.pitch.corners[0]
        let nearCorner = GeoCoordinate(latitude: spot.latitude + 0.00002, longitude: spot.longitude + 0.00002)
        let samples = (0..<10).map { LocationSample(time: Double($0), coordinate: nearCorner) }

        let plain = Heatmap.build(samples: samples, projector: projector, columns: 10, rows: 5)
        let mirrored = Heatmap.build(samples: samples, projector: projector, columns: 10, rows: 5) { _ in true }

        // Attacking east from the south-west corner, the south touchline is on the right: the last row.
        #expect(plain.value(column: 0, row: 4) == 1)
        #expect(plain.values.filter { $0 > 0 }.count == 1)
        #expect(mirrored.value(column: 9, row: 0) == 1)
    }
}
