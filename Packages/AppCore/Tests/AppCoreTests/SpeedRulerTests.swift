import Testing
@testable import AppCore

struct SpeedRulerTests {
    private func bands(_ bounds: [Double]) -> [ZoneBand] {
        bounds.enumerated().map { ZoneBand(id: "z\($0.offset)", title: "Zone \($0.offset)", lowerBound: $0.element) }
    }

    @Test func standardZonesFillTheRuler() {
        let ruler = SpeedRuler(bands: bands([0, 7.2, 14.4, 19.8, 25.2]), topSpeedKmh: 28.6, language: .cs)
        #expect(ruler.segments.map(\.name) == ["chůze", "klus", "běh", "rychle", "sprint"])
        #expect(ruler.segments.first?.start == 0)
        #expect(ruler.segments.last?.end == 1)
        #expect(zip(ruler.segments, ruler.segments.dropFirst()).allSatisfy { $0.end == $1.start })
        #expect(ruler.bounds.map(\.label) == ["7,2", "14,4", "19,8", "25,2"])
        #expect(ruler.bounds.allSatisfy { $0.line == 0 })
        #expect(ruler.topSpeed?.label == "ty 28,6")
        #expect(abs((ruler.topSpeed?.place ?? 0) - 28.6 / 31.5) < 1e-9)
        #expect(ruler.namesFit)
    }

    @Test func aFasterPlayerStretchesTheRuler() {
        let ruler = SpeedRuler(bands: bands([0, 7.2, 14.4, 19.8, 25.2]), topSpeedKmh: 35, language: .en)
        #expect(abs((ruler.topSpeed?.place ?? 0) - 1 / 1.06) < 1e-9)
    }

    @Test func noMarkWithoutATopSpeed() {
        for speed in [nil, 0.0] {
            #expect(SpeedRuler(bands: bands([0, 7.2, 14.4, 19.8, 25.2]), topSpeedKmh: speed, language: .en).topSpeed == nil)
        }
    }

    @Test func closeBoundsGetTheirOwnLineAndNoNames() {
        let ruler = SpeedRuler(bands: bands([0, 7.2, 14.4, 20, 21.5]), topSpeedKmh: nil, language: .en)
        #expect(ruler.bounds.map(\.label) == ["7.2", "14.4", "20", "21.5"])
        #expect(ruler.bounds.map(\.line) == [0, 0, 0, 1])
        #expect(!ruler.namesFit)
    }

    @Test func everyLanguageNamesAllFiveZones() {
        for language in AppLanguage.allCases {
            #expect(SpeedRuler.names(language).count == ZoneScale.footballSpeedKmh.bands.count)
        }
    }
}
