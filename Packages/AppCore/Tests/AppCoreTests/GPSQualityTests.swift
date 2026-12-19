@testable import AppCore
import Foundation
import Testing

struct GPSQualityTests {
    @Test func theSplitIsTheSeasonsOwnGPSMinimum() {
        let edge = SeasonCalculator.minimumGPSShare
        #expect(GPSQuality(share: edge) == .good)
        #expect(GPSQuality(share: 1) == .good)
        #expect(GPSQuality(share: edge - 0.01) == .weak)
        #expect(GPSQuality(share: 0.2) == .weak)
    }

    @Test func aRecordingWithoutGPSShowsNothing() {
        #expect(GPSQuality.assess(share: 0, hasGPS: false) == nil)
        #expect(GPSQuality.assess(share: nil, hasGPS: true) == nil)
        let weak = GPSQuality.assess(share: 0.5, hasGPS: true)
        #expect(weak?.quality == .weak && weak?.percent == 50)
        #expect(GPSQuality.assess(share: 0.936, hasGPS: true)?.percent == 94)
    }

    /// A run with fixes every second is good; one where the watch lost the signal for two thirds of it is weak.
    @Test func theLevelFollowsTheRecordedFixes() {
        func record(lostAfter: Int) -> SessionRecord {
            let projection = LocalProjection(origin: GeoCoordinate(latitude: 50, longitude: 14))
            let times = Array(0..<lostAfter) + Array(stride(from: lostAfter, to: 600, by: 30))
            let fixes = times.map {
                LocationSample(time: Double($0), coordinate: projection.coordinate(x: Double($0) * 3, y: 0), horizontalAccuracy: 5)
            }
            return SessionRecord(kind: .training, startDate: Date(timeIntervalSince1970: 1_800_000_000), locations: fixes)
        }
        func quality(_ record: SessionRecord) -> GPSQuality? {
            let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
            return GPSQuality.assess(share: analysis.report.gpsShare, hasGPS: analysis.report.movement.meters > 0)?.quality
        }
        #expect(quality(record(lostAfter: 600)) == .good)
        #expect(quality(record(lostAfter: 200)) == .weak)
    }

    @Test func theWordsCarryTheLimitsOfTheTrackFilter() {
        for language in AppLanguage.allCases {
            let strings = GPSQualityStrings.strings(language)
            #expect(strings.why.contains("20") && strings.why.contains("10") && strings.why.contains("75"))
            #expect(strings.label(.good) != strings.label(.weak))
        }
    }
}
