import AppCore
import Foundation
import Testing

struct PitchMarkingTests {
    func fix(_ coordinate: GeoCoordinate, accuracy: Double?) -> LocationSample {
        LocationSample(time: 0, coordinate: coordinate, horizontalAccuracy: accuracy)
    }

    @Test func averagerNeedsEnoughGoodFixes() {
        var averager = CornerAverager(maxAccuracy: 10, requiredFixes: 3)
        averager.add(fix(Fixture.north(0), accuracy: 25))
        averager.add(fix(Fixture.north(0), accuracy: nil))
        averager.add(fix(Fixture.north(0), accuracy: 5))
        averager.add(fix(Fixture.north(0), accuracy: 5))

        #expect(!averager.isReady)
        averager.add(fix(Fixture.north(0), accuracy: 5))
        #expect(averager.isReady)
    }

    @Test func preciseFixesWeighMore() throws {
        var averager = CornerAverager(maxAccuracy: 10, requiredFixes: 2)
        averager.add(fix(Fixture.north(0), accuracy: 2))
        averager.add(fix(Fixture.north(10), accuracy: 6))

        let estimate = try #require(averager.estimate)
        let meters = Geo.distanceMeters(Fixture.north(0), estimate)

        // weights 1/4 and 1/36: the estimate sits 10 × (1/36) / (1/4 + 1/36) = 1 m from the precise fix
        #expect(isClose(meters, 1, tolerance: 1e-6))
    }

    @Test func fourCornersMakeAPitch() throws {
        var marking = PitchMarking()
        for corner in DemoData.pitch.corners {
            let early = marking.markCorner()
            #expect(!early)
            for _ in 0..<5 {
                marking.add(fix(corner, accuracy: 4))
            }
            let marked = marking.markCorner()
            #expect(marked)
        }

        let pitch = try #require(marking.calibration(name: "Training ground"))

        #expect(marking.isComplete)
        #expect(isClose(pitch.size.length, 105, tolerance: 0.05))
        #expect(isClose(pitch.size.width, 68, tolerance: 0.05))
    }

    @Test func pitchTravelsAsUserInfo() throws {
        let pitch = DemoData.pitch

        let received = PitchMarking.pitch(fromUserInfo: try PitchMarking.userInfo(pitch))

        #expect(received == pitch)
    }
}
