import Testing
@testable import AppCore

struct PitchValidityTests {
    let center = GeoCoordinate(latitude: 49.2, longitude: 16.6)

    func pitch(_ corners: [GeoCoordinate]) -> PitchCalibration {
        PitchCalibration(name: "P", corners: corners, source: .manual)
    }

    func rectangle(length: Double = 100, width: Double = 60) -> [GeoCoordinate] {
        PitchFinder.rectangle(center: center, length: length, width: width, bearingDegrees: 30)
    }

    @Test func aRegularPitchIsValid() {
        #expect(pitch(rectangle()).problem == nil)
        #expect(pitch(rectangle(length: 40, width: 25)).problem == nil)
    }

    @Test func swappedCornersCross() {
        let r = rectangle()
        #expect(pitch([r[0], r[2], r[1], r[3]]).problem == .crossed)
    }

    @Test func threeCornersInALineAreDegenerate() {
        let r = rectangle()
        let middle = GeoCoordinate(latitude: (r[0].latitude + r[2].latitude) / 2, longitude: (r[0].longitude + r[2].longitude) / 2)
        #expect(pitch([r[0], middle, r[2], r[3]]).problem != nil)
    }

    @Test func sizeOutsideAFootballPitchIsRefused() {
        #expect(pitch(rectangle(length: 400, width: 5)).problem != nil)
        #expect(pitch(rectangle(length: 10, width: 8)).problem == .tooSmall)
        #expect(pitch(rectangle(length: 300, width: 80)).problem == .tooLarge)
    }

    @Test func anyOutlineAWatchOrMapEditorProducesFromAGoodRectangleIsValid() {
        for bearing in stride(from: 0.0, to: 360.0, by: 45.0) {
            let corners = PitchFinder.rectangle(center: center, length: 105, width: 68, bearingDegrees: bearing)
            #expect(pitch(corners).problem == nil)
            #expect(pitch(corners.reversed()).problem == nil)
        }
    }
}
